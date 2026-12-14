class_name WorldRoot
extends Node2D
## Radice del mondo giocabile: costruisce il grafo di nodi, collega i sistemi e salva.
##
## Ordine di disegno (dal basso): chunk (pavimento, pareti) → crepe e particelle →
## entità ordinate per y (cristalli, giocatore); luci sopra. La post-elaborazione è un
## materiale del contenitore del viewport (main.gd).
## Il grafo è creato in codice: nessun contenuto di scena da mantenere in sincrono.

## Azione contestuale corrente (priorità: oggetto > giacimento > roccia, GDD §5.3).
enum Context { NONE, DIG, EXTRACT, BACKPACK, SHAFT }

const AMBIENT_COLOR: Color = Color(0.10, 0.12, 0.18)
const CRYSTAL_LIGHT_COUNT: int = 6
const CRYSTAL_LIGHT_RANGE: float = 220.0
const CRYSTAL_LIGHT_COLOR: Color = Color(0.35, 0.88, 0.92)
const CRYSTAL_LIGHT_ENERGY: float = 0.95
const CRYSTAL_LIGHT_REFRESH: float = 0.2
const GLOW_PATH: String = "res://assets/art/light_glow.png"
## Salvataggio automatico ≈ 3 min (B-18); in più a ogni evento importante e in pausa.
const AUTOSAVE_INTERVAL: float = 180.0
## Distanza tra due passi udibili (px, provvisorio).
const STEP_DISTANCE_PX: float = 20.0
## Distanza (px) entro cui uno zaino lasciato si può recuperare, e durata della pressione tenuta.
const BACKPACK_REACH_PX: float = 22.0
const RECOVER_HOLD_S: float = 0.6
## Distanza (px) dal centro del pozzo entro cui l'azione tenuta scende o sale.
const SHAFT_REACH_PX: float = 20.0
## Livello che ospita la creatura (M2: una sola creatura, nel livello superiore).
const CREATURE_LEVEL: int = 0
## Raggio (celle) della ricerca di una cella libera se l'arrivo è ostruito.
const ARRIVAL_SEARCH_RADIUS: int = 12
## Transizione di morte (s): dissolvenza in nero e ritorno (GDD §5.8).
const DEATH_FADE_S: float = 0.6

## Percorso del salvataggio; vuoto = sessione effimera (nessuna lettura/scrittura).
var save_path: String = ""
var world_seed: int = WorldParams.DEFAULT_SEED
var reduced_effects: bool = false

var model: WorldModel
var player: Player
var chunks: ChunkManager
var camera: CameraRig
var fx: DigEffects
var marker: TargetMarker
var creature: CreatureActor
## Effetti sonori segnaposto (M2): dentro il SubViewport del mondo, che ha
## `audio_listener_enable_2d` attivo (main.tscn): l'ascoltatore 2D segue la camera.
var audio: AudioDirector
var collapse: CollapseSystem
var director: TensionDirector = TensionDirector.new()
var backpacks: BackpackStore = BackpackStore.new()

## Stato letto dalla HUD.
var context: int = Context.NONE
var recover_fraction: float = 0.0
var fade: float = 0.0
## Direzione (mondo) e tempo residuo dell'indicatore visivo del «suono senza fonte».
var sound_direction: Vector2 = Vector2.ZERO
var sound_left: float = 0.0
## Quante volte il giocatore è morto in questa sessione (test, diagnostica).
var deaths: int = 0
## Quante volte il giocatore ha cambiato livello in questa sessione (test, diagnostica).
var level_changes: int = 0

var _entities: Node2D
var _warning: CollapseWarning
var _markers: BackpackMarkers
var _shades: Array[ShadeActor] = []
var _loaded_state: PlayerState = null
## Stato salvato della creatura (vuoto: nessuno, la creatura parte dormiente).
var _loaded_creature: Dictionary = {}
## Livello attivo del salvataggio caricato (applicato dopo il ripristino della creatura).
var _loaded_level: int = 0
var _shaft_marker: ShaftMarker
## Dopo un viaggio nel pozzo serve rilasciare l'azione prima di poterne iniziare un altro
## (tenendo premuto si rimbalzava tra i livelli: revisione del ciclo 2).
var _shaft_needs_release: bool = false
## Distanza percorsa dall'ultimo passo udibile (px).
var _step_accum: float = 0.0
var _last_step_pos: Vector2 = Vector2.ZERO
var _last_energy_state: int = 0
var _state_dirty: bool = false
var _recover_hold: float = 0.0
var _dying: bool = false
var _fade_dir: float = 0.0
var _crystal_lights: Array[PointLight2D] = []
var _light_timer: float = 0.0
var _save_timer: float = 0.0
var _first_frame: bool = true
var _target_terrain: int = Terrain.OPEN


## Imposta seed e percorso di salvataggio prima di aggiungere il nodo all'albero.
func configure(seed_value: int, path: String) -> void:
	world_seed = seed_value & Rng.MASK32
	save_path = path


func _ready() -> void:
	var start: Vector2 = _load_or_create()
	_build_nodes()
	player.world = model
	player.reduced_effects = reduced_effects
	fx.reduced_effects = reduced_effects
	marker.reduced_effects = reduced_effects
	player.place_at(start)
	_apply_state(_loaded_state)
	_connect_gameplay()
	if _loaded_level != model.level:
		model.set_level(_loaded_level)
	_on_level_entered()
	chunks.load_around(player.position)
	player.cell_dug.connect(_on_cell_dug)
	player.dig_impact.connect(_on_dig_impact)
	player.dig_blocked.connect(fx.sparks)
	player.extract_blocked.connect(fx.sparks)
	Game.change_state(Game.State.EXPEDITION)


func _process(delta: float) -> void:
	var step: float = minf(delta, PlayerMotion.MAX_STEP)
	_update_fade(step)
	if not _dying:
		_update_context(step)
		if player.dig.target != DigTargeting.NONE:
			_target_terrain = model.terrain_at(player.dig.target)
		player.advance(step)
		_update_steps(step)
		_update_place_support()
		_update_world_systems(step)
	chunks.update_focus(player.position)
	var ahead: Vector2 = (player.velocity / PlayerMotion.WALK_SPEED).limit_length(1.0)
	camera.follow(player.position, ahead, _view_size(), step, _first_frame)
	_first_frame = false
	_update_cracks()
	_update_marker()
	_light_timer -= step
	if _light_timer <= 0.0:
		_light_timer = CRYSTAL_LIGHT_REFRESH
		_refresh_crystal_lights()
	_save_timer += step
	if _save_timer >= AUTOSAVE_INTERVAL:
		_save_timer = 0.0
		_state_dirty = true
		save_now()


func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event.is_pressed() or event.is_echo():
		return
	var key: InputEventKey = event
	if key.keycode == KEY_F5:
		save_now()
	elif key.keycode == KEY_F9:
		reset_world()
	elif key.keycode == KEY_F6:
		director.fire()


func _notification(what: int) -> void:
	if (
		what == NOTIFICATION_APPLICATION_PAUSED
		or what == NOTIFICATION_APPLICATION_FOCUS_OUT
		or what == NOTIFICATION_WM_CLOSE_REQUEST
	):
		# Posizione, Energia e Salute cambiano di continuo: in pausa si salva sempre.
		_state_dirty = true
		save_now()


## Stato del giocatore da salvare (riferimenti, non copie).
func snapshot() -> PlayerState:
	var state: PlayerState = PlayerState.new()
	state.stats = player.stats
	state.inventory = player.inventory
	state.backpacks = backpacks
	state.supports = player.supports
	return state


## Salva se c'è un percorso e c'è qualcosa di cambiato. Restituisce true se ha scritto.
func save_now() -> bool:
	# Durante la transizione di morte lo stato è incoerente (Salute 0, zaino ancora pieno).
	if save_path == "" or model == null or _dying:
		return false
	if not (model.is_dirty() or backpacks.is_dirty() or _state_dirty):
		return false
	var stores: Array[DeltaStore] = []
	for z: int in model.level_count():
		stores.append(model.deltas_of(z))
	var error: Error = WorldSave.save_levels(
		save_path,
		model.world_seed,
		model.gen_version,
		model.plan,
		model.level,
		stores,
		player.position,
		snapshot(),
		creature.save_state()
	)
	if error != OK:
		push_warning("Salvataggio non riuscito: %s" % error_string(error))
		return false
	model.mark_clean()
	backpacks.mark_clean()
	_state_dirty = false
	return true


## Applica le impostazioni di accessibilità (effetti ridotti).
func apply_settings(settings: GameSettings) -> void:
	reduced_effects = settings.reduced_effects
	if player == null:
		return
	player.reduced_effects = reduced_effects
	fx.reduced_effects = reduced_effects
	marker.reduced_effects = reduced_effects
	_warning.reduced_effects = reduced_effects
	director.reduced_effects = reduced_effects
	audio.reduced_effects = reduced_effects


## Cancella il salvataggio e ricarica la scena (solo strumenti di sviluppo).
func reset_world() -> void:
	if save_path != "":
		WorldSave.delete(save_path)
	get_tree().reload_current_scene()


func _view_size() -> Vector2i:
	return Vector2i(get_viewport().get_visible_rect().size)


## Carica il salvataggio (gen 2 a un livello o gen 3 a due livelli, Q-19) o crea un mondo
## nuovo (gen 3). Il livello salvato si attiva dopo il ripristino della creatura.
func _load_or_create() -> Vector2:
	if save_path != "" and WorldSave.exists(save_path):
		var loaded: Dictionary = WorldSave.load_world(save_path)
		if loaded["ok"] and loaded["seed"] == world_seed:
			model = WorldModel.new(world_seed, loaded["gen_version"], loaded["plan"])
			var stores: Array[DeltaStore] = []
			stores.assign(loaded["levels"])
			if model.load_level_deltas(stores):
				_loaded_state = loaded["state"]
				_loaded_creature = loaded["creature"]
				_loaded_level = loaded["level"]
				return loaded["player"]
			loaded = {"ok": false, "reason": "levels"}
		# Non si sovrascrive mai un salvataggio che non si riesce a leggere (TD §16.4).
		var reason: String = "seed" if loaded["ok"] else String(loaded["reason"])
		push_warning("Salvataggio non caricabile (%s): messo da parte, nuovo mondo." % reason)
		WorldSave.quarantine(save_path)
	model = WorldModel.new(world_seed)
	return model.spawn_position()


func _build_nodes() -> void:
	var modulate_node: CanvasModulate = CanvasModulate.new()
	modulate_node.color = AMBIENT_COLOR
	add_child(modulate_node)
	_entities = Node2D.new()
	_entities.y_sort_enabled = true
	chunks = ChunkManager.new()
	add_child(chunks)
	chunks.setup(model, _entities)
	fx = DigEffects.new()
	add_child(fx)
	marker = TargetMarker.new()
	add_child(marker)
	_shaft_marker = ShaftMarker.new()
	_shaft_marker.visible = false
	add_child(_shaft_marker)
	_markers = BackpackMarkers.new()
	add_child(_markers)
	_warning = CollapseWarning.new()
	add_child(_warning)
	add_child(_entities)
	player = Player.new()
	_entities.add_child(player)
	creature = CreatureActor.new()
	_entities.add_child(creature)
	audio = AudioDirector.new()
	audio.reduced_effects = reduced_effects
	add_child(audio)
	var glow: Texture2D = load(GLOW_PATH) as Texture2D
	for i: int in CRYSTAL_LIGHT_COUNT:
		var light: PointLight2D = PointLight2D.new()
		light.texture = glow
		light.color = CRYSTAL_LIGHT_COLOR
		light.energy = CRYSTAL_LIGHT_ENERGY
		light.texture_scale = 1.0
		light.shadow_enabled = false
		light.range_item_cull_mask = 1 | ChunkView.WALL_LIGHT_LAYER
		light.enabled = false
		add_child(light)
		_crystal_lights.append(light)
	camera = CameraRig.new()
	add_child(camera)
	camera.make_current()


func _update_cracks() -> void:
	var stage: int = 0
	var target: Vector2i = player.dig.target
	if player.extract.progress > 0.0 and not player.extract.blocked:
		var f: float = player.extract.fraction(model)
		stage = mini(int(f * DigSystem.CRACK_STAGES) + 1, DigSystem.CRACK_STAGES)
		target = player.extract.target
	elif not player.dig.too_hard:
		stage = player.dig.crack_stage(model)
	fx.show_cracks(target, stage)


func _update_marker() -> void:
	var cell: Vector2i = player.aim_cell
	var blocked: bool = (
		cell != DigTargeting.NONE
		and (
			Terrain.hardness(model.terrain_at(cell)) > player.dig.max_hardness
			or (player.extract.blocked and cell == player.extract.target)
		)
	)
	marker.show_target(cell, blocked)


func _refresh_crystal_lights() -> void:
	var points: PackedVector2Array = chunks.nearest_crystals(
		player.center(), CRYSTAL_LIGHT_COUNT, CRYSTAL_LIGHT_RANGE
	)
	for i: int in _crystal_lights.size():
		var light: PointLight2D = _crystal_lights[i]
		light.enabled = i < points.size()
		if light.enabled:
			light.position = points[i]


func _on_cell_dug(cell: Vector2i) -> void:
	fx.dust(cell, _target_terrain)
	EventBus.cell_dug.emit(model.level, cell)
	collapse.on_cell_dug(cell, _target_terrain)


func _on_dig_impact(cell: Vector2i) -> void:
	fx.chips(cell, model.terrain_at(cell))
	audio.play(SfxSynth.PICK, WorldParams.cell_center(cell))


## Passi udibili in base allo spostamento effettivo (rumore percepito: GDD §5.11):
## spingendo contro una parete la velocità resta, lo spostamento no.
func _update_steps(_step: float) -> void:
	_step_accum += player.position.distance_to(_last_step_pos)
	_last_step_pos = player.position
	if _step_accum >= STEP_DISTANCE_PX:
		_step_accum = 0.0
		audio.play(SfxSynth.STEP, player.center())


func _on_creature_event(event: StringName) -> void:
	if event == &"telegraph_started":
		audio.play(SfxSynth.CREATURE_TELEGRAPH, creature.position)


func _on_player_damaged(_amount: int, _source: StringName) -> void:
	audio.play(SfxSynth.HIT_TAKEN)


## Avviso solo quando l'Energia scende di soglia (stato più alto), non quando risale.
func _on_energy_state_changed(state: int) -> void:
	if state >= 1 and state > _last_energy_state:
		audio.play(SfxSynth.LOW_ENERGY)
	_last_energy_state = state


func _connect_gameplay() -> void:
	collapse = CollapseSystem.new(model)
	collapse.warning_started.connect(_on_warning_started)
	collapse.warning_cancelled.connect(_warning.hide_zone)
	collapse.collapsed.connect(_on_collapsed)
	creature.setup(model)
	# Dopo setup e con le celle scavate già nel modello (la posizione in roccia è scartata).
	if not _loaded_creature.is_empty() and not creature.restore_state(_loaded_creature):
		push_warning("Stato della creatura non ripristinabile: la creatura riparte dormiente.")
	creature.hit_player.connect(_on_creature_hit)
	creature.event_raised.connect(_on_creature_event)
	player.stats.damaged.connect(_on_player_damaged)
	_last_energy_state = player.stats.energy_state()
	_last_step_pos = player.position
	player.stats.energy_state_changed.connect(_on_energy_state_changed)
	player.stats.died.connect(_on_player_died)
	player.extracted.connect(_on_extracted)
	director.world_seed = model.world_seed
	director.event_requested.connect(_on_horror_event)
	_warning.reduced_effects = reduced_effects
	director.reduced_effects = reduced_effects


## Applica lo stato caricato (statistiche, zaino, puntelli, zaini lasciati).
func _apply_state(state: PlayerState) -> void:
	if state == null:
		return
	player.stats = state.stats
	player.inventory = state.inventory
	player.supports = state.supports
	backpacks = state.backpacks
	if player.stats.is_dead():
		# Salvataggio con Salute 0 (non dovrebbe esistere): si completa la morte ora.
		_dying = true
		_fade_dir = 1.0
		fade = 1.0


func _update_fade(step: float) -> void:
	if _fade_dir == 0.0:
		return
	fade = clampf(fade + _fade_dir * step / DEATH_FADE_S, 0.0, 1.0)
	if _fade_dir > 0.0 and fade >= 1.0:
		_respawn()
		_fade_dir = -1.0
	elif _fade_dir < 0.0 and fade <= 0.0:
		_fade_dir = 0.0
		_dying = false


## Azione contestuale: recupero dello zaino e pozzo con pressione tenuta (≈ 0,6 s,
## nessuna attivazione accidentale), poi giacimento e scavo.
func _update_context(step: float) -> void:
	var near: int = _nearest_backpack()
	var aim: Vector2i = player.aim_cell
	if near != -1:
		context = Context.BACKPACK
	elif near_shaft():
		context = Context.SHAFT
	elif aim != DigTargeting.NONE and model.has_intact_deposit(aim):
		context = Context.EXTRACT
	elif aim != DigTargeting.NONE:
		context = Context.DIG
	else:
		context = Context.NONE
	var holding: bool = context == Context.BACKPACK or context == Context.SHAFT
	player.action_suppressed = holding
	if _shaft_needs_release and not player.input.is_action_held():
		_shaft_needs_release = false
	if context == Context.SHAFT and _shaft_needs_release:
		_recover_hold = 0.0
	elif holding and player.input.is_action_held():
		_recover_hold += step
		if _recover_hold >= RECOVER_HOLD_S:
			_recover_hold = 0.0
			if context == Context.BACKPACK:
				_recover_backpack(near)
			else:
				travel_through_shaft()
	else:
		_recover_hold = maxf(0.0, _recover_hold - step * 2.0)
	recover_fraction = clampf(_recover_hold / RECOVER_HOLD_S, 0.0, 1.0)


## True se nello zaino lasciato c'è almeno una riga che il giocatore può ancora raccogliere.
func _backpack_has_pickable(id: int) -> bool:
	var contents: Dictionary = backpacks.get_contents(id)
	for item: int in contents:
		if player.inventory.can_pick(item):
			return true
	return false


func _nearest_backpack() -> int:
	var best: int = -1
	var best_distance: float = BACKPACK_REACH_PX
	for id: int in backpacks.ids():
		if backpacks.level_of(id) != model.level:
			continue
		var distance: float = WorldParams.cell_center(backpacks.cell_of(id)).distance_to(
			player.center()
		)
		if distance <= best_distance and _backpack_has_pickable(id):
			best = id
			best_distance = distance
	return best


func _recover_backpack(id: int) -> void:
	var rest: Dictionary = player.inventory.absorb(backpacks.get_contents(id))
	if rest.is_empty():
		backpacks.remove(id)
	else:
		backpacks.set_contents(id, rest)
	_markers.sync(backpacks, model.level)
	audio.play(SfxSynth.PICKUP)
	_state_dirty = true
	save_now()


## Posa del puntello sulla cella davanti (consumabile, GDD §5.10).
func _update_place_support() -> void:
	if not player.input.consume_place() or player.supports <= 0:
		return
	var origin: Vector2i = WorldParams.cell_of_point(player.center())
	var ahead: Vector2i = origin
	if player.move_axis == Vector2i.RIGHT:
		ahead += Vector2i(1 if player.facing.x >= 0.0 else -1, 0)
	else:
		ahead += Vector2i(0, 1 if player.facing.y >= 0.0 else -1)
	var cell: Vector2i = ahead
	var terrain: int = model.terrain_at(cell)
	if terrain != Terrain.OPEN and terrain != Terrain.RUBBLE:
		return
	# Il pozzo resta sempre libero: arrivo e partenza non si possono ostruire.
	if model.is_shaft_zone(cell):
		return
	model.set_terrain(cell, Terrain.SUPPORT)
	player.supports -= 1
	collapse.on_support_placed(cell)
	audio.play(SfxSynth.PROP_PLACED, WorldParams.cell_center(cell))
	_state_dirty = true
	save_now()


## Sistemi che avanzano ogni frame: crolli, creatura, tensione, sagome.
func _update_world_systems(step: float) -> void:
	var occupied: Array[Vector2i] = player.covered_cells()
	collapse.update(step, occupied)
	var creature_here: bool = model.level == CREATURE_LEVEL
	if creature_here:
		creature.advance(
			step, player.center(), player.noise_level(), player.stats.lamp_factor(), player.facing
		)
	var active: bool = creature_here and creature.state != CreatureBrain.State.DORMANT
	if active:
		# B-08: niente recupero lento mentre la creatura è in azione.
		player.stats.note_danger()
	var lamp_low: bool = player.stats.energy_state() >= 1
	director.update(step, lamp_low, active or player.stats.is_invulnerable())
	sound_left = maxf(0.0, sound_left - step)
	for i: int in range(_shades.size() - 1, -1, -1):
		var shade: ShadeActor = _shades[i]
		if is_instance_valid(shade) and not shade.is_gone():
			shade.advance(step, player.center())
		else:
			_shades.remove_at(i)


func _on_warning_started(zone: Vector2i, cells: Array[Vector2i]) -> void:
	_warning.show_zone(zone, cells)
	if not cells.is_empty():
		audio.play(SfxSynth.COLLAPSE_WARNING, WorldParams.cell_center(cells[0]))
	for dust_cell: Vector2i in cells:
		fx.dust(dust_cell, Terrain.ROCK_H2)


func _on_collapsed(zone: Vector2i, cells: Array[Vector2i]) -> void:
	_warning.hide_zone(zone)
	if not cells.is_empty():
		audio.play(SfxSynth.COLLAPSE, WorldParams.cell_center(cells[0]))
	var inside: bool = false
	for covered: Vector2i in player.covered_cells():
		inside = inside or cells.has(covered)
	if inside:
		player.stats.damage(CollapseSystem.DAMAGE, &"collapse")
	_state_dirty = true
	save_now()


func _on_creature_hit(damage: int) -> void:
	player.stats.damage(float(damage), &"creature")


func _on_extracted(cell: Vector2i, _units: int) -> void:
	audio.play(SfxSynth.EXTRACT, WorldParams.cell_center(cell))
	_state_dirty = true


## Evento orrorifico: sagoma al bordo della luce, indicatore visivo, lampada disturbata.
func _on_horror_event(angle_index: int, intensity: float) -> void:
	var radius: float = CreatureActor.LAMP_RADIUS_PX * player.stats.lamp_factor() * 0.85
	for k: int in TensionDirector.ANGLE_STEPS:
		var angle: float = (
			float((angle_index + k) % TensionDirector.ANGLE_STEPS)
			/ float(TensionDirector.ANGLE_STEPS)
			* TAU
		)
		var direction: Vector2 = Vector2.from_angle(angle)
		var spot: Vector2 = player.center() + direction * radius
		if model.is_solid(WorldParams.cell_of_point(spot)):
			continue
		if not GridCollision.line_clear(model, player.center(), spot):
			continue
		var shade: ShadeActor = ShadeActor.new()
		shade.duration = ShadeActor.LIFETIME_S * (0.6 if intensity < 1.0 else 1.0)
		shade.position = spot
		_entities.add_child(shade)
		_shades.append(shade)
		sound_direction = direction
		sound_left = 2.5
		# Il suono si aggiunge all'indicatore visivo di direzione (parità C-34).
		audio.play(SfxSynth.SOURCELESS, spot)
		player.disturb(1.2 * intensity)
		return


func _on_player_died(_source: StringName) -> void:
	if _dying:
		return
	_dying = true
	_fade_dir = 1.0
	deaths += 1
	player.velocity = Vector2.ZERO
	audio.play(SfxSynth.DEATH)


## Ritorno alla base: lo zaino resta nel punto della morte, l'equipaggiamento no (GDD §5.9).
## Su un livello inferiore lo zaino resta lì e il ritorno è alla stazione del livello 0.
func _respawn() -> void:
	var death_cell: Vector2i = WorldParams.cell_of_point(player.center())
	var contents: Dictionary = player.inventory.take_all()
	var reachable: PackedByteArray = BackpackPlacer.reachable_from_spawn(model)
	var safe: Vector2i = BackpackPlacer.nearest_safe_cell(model, death_cell, 24, reachable)
	backpacks.drop(safe, contents, model.level)
	player.stats.restore_at_base()
	player.supports = PlayerState.START_SUPPORTS
	if model.level != 0:
		_switch_level(0)
	player.place_at(model.station_position())
	_last_step_pos = player.position
	_markers.sync(backpacks, model.level)
	player.dig.progress = 0.0
	player.extract.progress = 0.0
	creature.reset()
	_warning.clear()
	_recover_hold = 0.0
	_state_dirty = true
	save_now()


## True se il giocatore è abbastanza vicino al pozzo del livello attivo.
func near_shaft() -> bool:
	if not model.has_shaft() or model.other_level() < 0:
		return false
	return player.center().distance_to(model.shaft_position()) <= SHAFT_REACH_PX


## Scende o sale dal pozzo: stesso (x, y) sull'altro livello (TECHNICAL_DESIGN §7.6).
## Restituisce false se dal livello attivo non c'è un collegamento verticale.
func travel_through_shaft() -> bool:
	var target: int = model.other_level()
	if target < 0 or _dying:
		return false
	_switch_level(target)
	_shaft_needs_release = true
	player.place_at(_free_arrival(model.shaft_cell()))
	_last_step_pos = player.position
	chunks.load_around(player.position)
	_first_frame = true
	# Breve dissolvenza dal nero (≤ 0,6 s, GDD §5.16): nasconde il ricaricamento delle viste.
	fade = 1.0
	_fade_dir = -1.0
	audio.play(SfxSynth.STEP, player.center())
	_state_dirty = true
	save_now()
	return true


## Cambia il livello attivo: annulla crolli e scavi in corso, scarica le viste (tramite il
## segnale del modello) e allinea marcatori, creatura e luci al nuovo livello.
func _switch_level(target: int) -> void:
	var old_level: int = model.level
	# Gli avvisi in corso crollano subito: cambiare livello non è una via di fuga dai crolli
	# (il pozzo è fuori dalle zone fragili, quindi il giocatore non ne è colpito).
	collapse.flush(player.covered_cells())
	_warning.clear()
	player.dig.progress = 0.0
	player.extract.progress = 0.0
	_recover_hold = 0.0
	model.set_level(target)
	level_changes += 1
	_on_level_entered()
	EventBus.level_changed.emit(old_level, target)


## Allinea al livello attivo ciò che dipende da esso (pozzo, zaini, creatura, luci).
func _on_level_entered() -> void:
	if model.has_shaft():
		_shaft_marker.show_at(model.shaft_cell(), model.level < model.other_level())
	else:
		_shaft_marker.visible = false
	_markers.sync(backpacks, model.level)
	creature.visible = model.level == CREATURE_LEVEL
	_light_timer = 0.0


## Cella libera per l'arrivo: il pozzo stesso, oppure la cella aperta più vicina
## (difesa contro dati incoerenti; la generazione garantisce il pozzo aperto).
func _free_arrival(cell: Vector2i) -> Vector2:
	if not model.is_solid(cell):
		return WorldParams.cell_center(cell)
	for radius: int in range(1, ARRIVAL_SEARCH_RADIUS + 1):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				var candidate: Vector2i = cell + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == radius and not model.is_solid(candidate):
					return WorldParams.cell_center(candidate)
	return model.spawn_position()
