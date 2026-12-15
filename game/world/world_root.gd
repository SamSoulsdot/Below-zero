# gdlint: disable=max-file-lines
class_name WorldRoot
extends Node2D
## Radice del mondo giocabile: costruisce il grafo di nodi, collega i sistemi e salva.
##
## Ordine di disegno (dal basso): chunk (pavimento, pareti) → crepe e particelle →
## entità ordinate per y (cristalli, giocatore); luci sopra. La post-elaborazione è un
## materiale del contenitore del viewport (main.gd).
## Il grafo è creato in codice: nessun contenuto di scena da mantenere in sincrono.

## Il giocatore ha usato il terminale della stazione (la UI apre il pannello).
signal station_requested
## Un messaggio breve è stato mostrato (chiave, argomenti).
signal toast_shown(key: StringName, args: Dictionary)

## Azione contestuale corrente (priorità: oggetto > giacimento > roccia, GDD §5.3).
enum Context { NONE, DIG, EXTRACT, BACKPACK, SHAFT, USE }
## Fase dell'animazione del pozzo: discesa/salita della figura, poi arrivo.
enum Travel { NONE, OUT, IN }

const AMBIENT_COLOR: Color = Color(0.10, 0.12, 0.18)
const CRYSTAL_LIGHT_COUNT: int = 6
const CRYSTAL_LIGHT_RANGE: float = 220.0
const CRYSTAL_LIGHT_COLOR: Color = Color(0.35, 0.88, 0.92)
const CRYSTAL_LIGHT_ENERGY: float = 0.95
const CRYSTAL_LIGHT_REFRESH: float = 0.2
const GLOW_PATH: String = "res://assets/art/light_glow.png"
## Distanza (px) entro cui un oggetto interagibile si può usare.
## Raggio (px) della zona della stazione: dentro, la spedizione è conclusa (rientro).
const STATION_RADIUS_PX: float = 112.0
## Raggio (celle) di un rifugio (lampada di servizio accesa) per l'indicazione dell'HUD.
const REFUGE_RADIUS_CELLS: int = 5
## Durata (s) dei messaggi brevi a schermo.
const TOAST_S: float = 2.8
## Salvataggio automatico ≈ 3 min (B-18); in più a ogni evento importante e in pausa.
const AUTOSAVE_INTERVAL: float = 180.0
## Distanza tra due passi udibili (px, provvisorio).
const STEP_DISTANCE_PX: float = 20.0
## Distanza (px) entro cui uno zaino lasciato si può recuperare, e durata della pressione tenuta.
const BACKPACK_REACH_PX: float = 22.0
const RECOVER_HOLD_S: float = 0.6
## Distanza (px) dal centro del pozzo entro cui l'azione tenuta scende o sale.
const SHAFT_REACH_PX: float = 20.0
## Raggio (celle) della ricerca di una cella libera se l'arrivo è ostruito.
const ARRIVAL_SEARCH_RADIUS: int = 12
## Transizione di morte (s): dissolvenza in nero e ritorno (GDD §5.8).
const DEATH_FADE_S: float = 0.6
## Animazione del pozzo (≤ 0,9 s in tutto, dopo la pressione tenuta): uscita e arrivo.
const SHAFT_OUT_S: float = 0.40
const SHAFT_IN_S: float = 0.45
## Spostamento in pixel della figura che scende/sale e tempo prima di restituire i comandi.
const DIVE_PX: float = 12.0
const ARRIVAL_FREEZE_S: float = 0.15

## Nessun oggetto usabile vicino.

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
## Minaccia: una creatura per livello, che può seguire dal pozzo (TD §12).
var threats: ThreatManager
## Creatura del livello 0 (compatibilità con il prototipo a una creatura).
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
## Memoria della mappa: celle viste per livello (P-10).
var map_memory: MapMemory
## Registro della spedizione (luoghi raggiunti, reperti, scorta).
var journal: Journal = Journal.new()
## Messaggio breve (chiave di `UiStrings` + argomenti) e tempo residuo.
var toast_key: StringName = &""
var toast_args: Dictionary = {}
var toast_left: float = 0.0
## True se il giocatore è dentro il raggio di una lampada di servizio accesa.
var in_refuge: bool = false
## Cella dell'oggetto usabile più vicino (`NO_OBJECT` se nessuno).
var object_cell: Vector2i = ObjectEffects.NO_OBJECT
## Fase dell'animazione del pozzo in corso.
var travel_phase: int = Travel.NONE

var _entities: Node2D
var _warning: CollapseWarning
var _markers: BackpackMarkers
var _shades: Array[ShadeActor] = []
var _loaded_state: PlayerState = null
## Stato salvato della creatura (vuoto: nessuno, la creatura parte dormiente).
var _loaded_creature: Dictionary = {}
var _loaded_map: Array = []
var _loaded_journal: Dictionary = {}
var _lit_lamps: Array[Vector2i] = []
var _ignored_object: Vector2i = ObjectEffects.NO_OBJECT
var _object_needs_release: bool = false
var _in_station: bool = true
var _last_reveal_cell: Vector2i = Vector2i(-99999, -99999)
## Livello attivo del salvataggio caricato (applicato dopo il ripristino della creatura).
var _loaded_level: int = 0
## Seed da non riproporre quando se ne sceglie uno nuovo (spedizione appena archiviata).
var _avoid_seeds: Array[int] = []
var _shaft_marker: ShaftMarker
var _ambient: CanvasModulate
var _prop_lights: PropLights
var _trails: TrailMarks
## Dopo un viaggio nel pozzo serve rilasciare l'azione prima di poterne iniziare un altro
## (tenendo premuto si rimbalzava tra i livelli: revisione del ciclo 2).
var _shaft_needs_release: bool = false
var _travel_t: float = 0.0
var _travel_down: bool = true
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
## `ExpeditionSeed.AUTO` come seed: si usa quello del salvataggio, o se ne sceglie uno nuovo.
func configure(seed_value: int, path: String, avoid: Array[int] = []) -> void:
	world_seed = seed_value if seed_value == ExpeditionSeed.AUTO else seed_value & Rng.MASK32
	save_path = path
	_avoid_seeds = avoid


func _ready() -> void:
	var start: Vector2 = _load_or_create()
	if not _loaded_map.is_empty():
		map_memory = MapMemory.from_packed(_loaded_map, model.level_count())
	if map_memory == null:
		map_memory = MapMemory.new(model.level_count())
	journal = Journal.from_dict(_loaded_journal)
	_build_nodes()
	player.world = model
	player.reduced_effects = reduced_effects
	fx.reduced_effects = reduced_effects
	marker.reduced_effects = reduced_effects
	player.place_at(start)
	_apply_state(_loaded_state)
	# Il livello salvato è attivo prima di ripristinare le creature (lo stato di quelle del
	# livello attivo si controlla sul terreno di quel livello).
	if _loaded_level != model.level:
		model.set_level(_loaded_level)
	_connect_gameplay()
	_on_level_entered()
	chunks.load_around(player.position)
	player.cell_dug.connect(_on_cell_dug)
	player.dig_impact.connect(_on_dig_impact)
	player.dig_blocked.connect(fx.sparks)
	player.extract_blocked.connect(fx.sparks)
	Game.change_state(Game.State.EXPEDITION)
	save_now()


func _process(delta: float) -> void:
	var step: float = minf(delta, PlayerMotion.MAX_STEP)
	_update_fade(step)
	_update_travel(step)
	if not _dying:
		_update_context(step)
		if player.dig.target != DigTargeting.NONE:
			_target_terrain = model.terrain_at(player.dig.target)
		player.advance(step)
		_update_map()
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
		threats.save_state(),
		{"map": map_memory.to_packed(), "journal": journal.to_dict()}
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
	if _prop_lights != null:
		_prop_lights.reduced_effects = reduced_effects
	if _trails != null:
		_trails.reduced_effects = reduced_effects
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
## nuovo (gen 4). Il livello salvato si attiva prima del ripristino delle creature.
func _load_or_create() -> Vector2:
	if save_path != "" and WorldSave.exists(save_path):
		var loaded: Dictionary = WorldSave.load_world(save_path)
		if loaded["ok"] and world_seed == ExpeditionSeed.AUTO:
			world_seed = loaded["seed"]
		if loaded["ok"] and loaded["seed"] == world_seed:
			model = WorldModel.new(world_seed, loaded["gen_version"], loaded["plan"])
			var stores: Array[DeltaStore] = []
			stores.assign(loaded["levels"])
			if model.load_level_deltas(stores):
				_loaded_state = loaded["state"]
				_loaded_creature = loaded["creature"]
				_loaded_map = loaded["map"]
				_loaded_journal = loaded.get("journal", {})
				_loaded_level = loaded["level"]
				return loaded["player"]
			loaded = {"ok": false, "reason": "levels"}
		# Non si sovrascrive mai un salvataggio che non si riesce a leggere (TD §16.4).
		var reason: String = "seed" if loaded["ok"] else String(loaded["reason"])
		push_warning("Salvataggio non caricabile (%s): messo da parte, nuovo mondo." % reason)
		WorldSave.quarantine(save_path)
	if world_seed == ExpeditionSeed.AUTO:
		world_seed = ExpeditionSeed.fresh(_avoid_seeds)
	model = WorldModel.new(world_seed)
	# Un mondo nuovo si scrive subito: il seed scelto non deve cambiare al prossimo avvio.
	_state_dirty = true
	return model.spawn_position()


func _build_nodes() -> void:
	_ambient = CanvasModulate.new()
	_ambient.color = AMBIENT_COLOR
	add_child(_ambient)
	_entities = Node2D.new()
	_entities.y_sort_enabled = true
	chunks = ChunkManager.new()
	add_child(chunks)
	chunks.setup(model, _entities)
	_prop_lights = PropLights.new()
	_prop_lights.reduced_effects = reduced_effects
	add_child(_prop_lights)
	_prop_lights.setup(chunks)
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
	_trails = TrailMarks.new()
	_trails.reduced_effects = reduced_effects
	add_child(_trails)
	add_child(_entities)
	player = Player.new()
	_entities.add_child(player)
	threats = ThreatManager.new()
	_entities.add_child(threats)
	_trails.bind_threats(threats)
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
	_prop_lights.refresh(player.center())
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
## Rivela le celle attorno al giocatore quando cambia cella (anche dopo un cambio di livello).
func _update_map() -> void:
	var cell: Vector2i = WorldParams.cell_of_point(player.center())
	if cell == _last_reveal_cell:
		return
	_last_reveal_cell = cell
	map_memory.reveal(model, cell, MapMemory.DEFAULT_RADIUS)
	_check_places(cell)
	var layout: WorldLayout = model.layout_of(model.level)
	if layout != null:
		audio.set_area_theme(layout.theme_at(cell))


func _update_steps(_step: float) -> void:
	_step_accum += player.position.distance_to(_last_step_pos)
	_last_step_pos = player.position
	if _step_accum >= STEP_DISTANCE_PX:
		_step_accum = 0.0
		audio.play(SfxSynth.STEP, player.center())


## Comparsa breve e non violenta della creatura (nessun danno): un rombo dalla sua direzione.
func _on_glimpse_started(world_pos: Vector2) -> void:
	audio.play(SfxSynth.AMB_RUMBLE, world_pos)


func _on_creature_event(event: StringName, level: int) -> void:
	if event == &"telegraph_started" and level == model.level:
		audio.play(SfxSynth.CREATURE_TELEGRAPH, _nearest_threat_position())


## Cue direzionali della minaccia (graffi, respiro, avviso dal pozzo): solo sul livello
## in cui si trova il giocatore, posizionali così da sentirne la direzione.
func _on_threat_cue(cue: StringName, world_pos: Vector2, level: int) -> void:
	if level != model.level:
		return
	audio.play_cue(cue, world_pos)
	# Parità visiva (C-34): l'avviso sonoro si aggiunge all'indicatore di direzione sul bordo.
	var offset: Vector2 = world_pos - player.center()
	if offset.length_squared() > 1.0:
		sound_direction = offset.normalized()
		sound_left = 2.5


## Posizione della creatura del livello attivo più vicina al giocatore.
func _nearest_threat_position() -> Vector2:
	var best: Vector2 = player.center()
	var best_distance: float = INF
	for actor: CreatureActor in threats.actors_on_level(model.level):
		var distance: float = actor.position.distance_to(player.center())
		if distance < best_distance:
			best_distance = distance
			best = actor.position
	return best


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
	threats.setup(model)
	creature = threats.primary()
	# Dopo setup, con il livello salvato già attivo e le celle scavate nel modello (la
	# posizione in roccia è scartata).
	if not _loaded_creature.is_empty() and not threats.restore_state(_loaded_creature):
		push_warning("Stato delle creature non ripristinabile: le creature ripartono dormienti.")
	threats.hit_player.connect(_on_creature_hit)
	threats.event_raised.connect(_on_creature_event)
	threats.cue_requested.connect(_on_threat_cue)
	threats.glimpse_started.connect(_on_glimpse_started)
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
	var previous_object: Vector2i = object_cell
	object_cell = ObjectEffects.nearest_object(model, player.center())
	if near != -1:
		context = Context.BACKPACK
	elif near_shaft():
		context = Context.SHAFT
	elif _object_needs_release:
		# Dopo un uso la pressione ancora tenuta non deve passare allo scavo.
		context = Context.NONE
	elif object_cell != ObjectEffects.NO_OBJECT and object_cell != _ignored_object:
		context = Context.USE
	elif aim != DigTargeting.NONE and model.has_intact_deposit(aim):
		context = Context.EXTRACT
	elif aim != DigTargeting.NONE:
		context = Context.DIG
	else:
		context = Context.NONE
	var holding: bool = (
		context == Context.BACKPACK or context == Context.SHAFT or context == Context.USE
	)
	player.action_suppressed = holding or (_object_needs_release and context == Context.NONE)
	if object_cell != _ignored_object:
		_ignored_object = ObjectEffects.NO_OBJECT
	if object_cell != previous_object:
		_recover_hold = 0.0
	if is_traveling():
		_recover_hold = 0.0
		recover_fraction = 0.0
		return
	if _object_needs_release and not player.input.is_action_held():
		_object_needs_release = false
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
			elif context == Context.USE:
				_use_object(object_cell)
			else:
				begin_shaft_travel()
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
	threats.advance(
		step, player.center(), player.noise_level(), player.stats.lamp_factor(), player.facing
	)
	_set_refuge(threats.player_in_refuge())
	var menace: float = threats.menace()
	audio.set_menace(menace)
	_prop_lights.set_menace(menace)
	audio.tick(step, player.center())
	var active: bool = threats.is_in_action()
	if active:
		# B-08: niente recupero lento mentre la creatura è in azione.
		player.stats.note_danger()
	var lamp_low: bool = player.stats.energy_state() >= 1
	director.update(step, lamp_low, active or player.stats.is_invulnerable())
	sound_left = maxf(0.0, sound_left - step)
	toast_left = maxf(0.0, toast_left - step)
	_update_expedition()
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
	journal.expedition_active = false
	journal.expedition_no += 1
	_in_station = true
	player.supports = PlayerState.START_SUPPORTS
	if model.level != 0:
		_switch_level(0)
	player.place_at(model.station_position())
	_last_step_pos = player.position
	_markers.sync(backpacks, model.level)
	player.dig.progress = 0.0
	player.extract.progress = 0.0
	threats.reset()
	_warning.clear()
	_recover_hold = 0.0
	_state_dirty = true
	save_now()


## Usa l'oggetto della cella: effetto, stato persistente, suono e messaggio.
func _use_object(cell: Vector2i) -> void:
	var code: int = model.object_at(cell)
	if code == ChunkData.DECOR_NONE:
		return
	_object_needs_release = true
	if code == ChunkData.DECOR_TERMINAL:
		audio.play(ObjectEffects.sound_for(code, ObjectEffects.Result.OK))
		station_requested.emit()
		return
	var supports_before: int = player.supports
	var result: int = ObjectEffects.apply(code, player)
	audio.play(ObjectEffects.sound_for(code, result), WorldParams.cell_center(cell))
	if result == ObjectEffects.Result.NOT_NEEDED:
		_ignored_object = cell
	if result == ObjectEffects.Result.OK:
		model.use_object(cell)
		if code == ChunkData.DECOR_FIND:
			journal.add_find(model.level, cell)
		_refresh_lamps()
		_state_dirty = true
		save_now()
	show_toast(ObjectEffects.message_key(code, result), {"n": player.supports - supports_before})


## Mostra un messaggio breve (chiave di `UiStrings`; `args` sostituisce i segnaposto).
func show_toast(key: StringName, args: Dictionary = {}) -> void:
	if key == &"":
		return
	toast_key = key
	toast_args = args
	toast_left = TOAST_S
	toast_shown.emit(key, args)


## Aggiorna l'elenco delle lampade di servizio accese del livello attivo (rifugi).
func _refresh_lamps() -> void:
	_lit_lamps = model.lit_lamp_cells(model.level)
	if threats != null:
		threats.set_refuges(_lit_lamps)
	if player != null:
		_set_refuge(threats.player_in_refuge())


## Imposta lo stato di rifugio; l'ingresso ha un suono breve.
func _set_refuge(value: bool) -> void:
	if value and not in_refuge:
		audio.play(SfxSynth.REFUGE_ENTER)
	in_refuge = value


## Celle delle lampade accese del livello attivo.
func lit_lamps() -> Array[Vector2i]:
	return _lit_lamps


## Al banco della stazione: un puntello per `ORE_PER_SUPPORT` minerale della scorta.
## False se la scorta non basta o i puntelli sono al massimo.
func craft_support() -> bool:
	if not ObjectEffects.craft_support(player, journal):
		return false
	audio.play(&"terminal_tick")
	_state_dirty = true
	save_now()
	return true


## True se il giocatore è nella zona della stazione (livello 0, vicino alla partenza).
func in_station_zone() -> bool:
	return (
		model.level == 0
		and player.center().distance_to(model.station_position()) <= STATION_RADIUS_PX
	)


## Spedizione: si apre lasciando la stazione e si chiude rientrando (o morendo).
func _update_expedition() -> void:
	# Nei mondi precedenti alla gen 5 non c'è il banco della stazione: la scorta sarebbe inutile.
	if not WorldParams.uses_objects(model.gen_version):
		return
	var inside: bool = in_station_zone()
	if inside == _in_station:
		return
	_in_station = inside
	if inside and journal.expedition_active:
		_complete_return()
	elif not inside and not journal.expedition_active:
		journal.expedition_active = true
		_state_dirty = true


## Rientro alla stazione: il minerale entra nella scorta, Salute ed Energia si ripristinano.
func _complete_return() -> void:
	var ore: int = ObjectEffects.bank_return(player, journal)
	audio.play(&"terminal_tick")
	show_toast(&"ui.toast.return" if ore > 0 else &"ui.toast.return_none", {"n": ore})
	_state_dirty = true
	save_now()


## Segna come raggiunto il luogo in cui si trova `cell`, se nuovo.
func _check_places(cell: Vector2i) -> void:
	var secret: Dictionary = Survey.secret_at(model, cell)
	if not secret.is_empty() and journal.visit(secret["id"] as int):
		show_toast(&"ui.toast.secret")
		_state_dirty = true
	var place: Dictionary = Survey.place_at(model, cell)
	if place.is_empty() or not journal.visit(place["id"] as int):
		return
	show_toast(&"ui.toast.place", {"name": tr(StringName("poi." + String(place["module_id"])))})
	_state_dirty = true


## True se il giocatore è abbastanza vicino al pozzo del livello attivo.
func near_shaft() -> bool:
	if not model.has_shaft() or model.other_level() < 0:
		return false
	return player.center().distance_to(model.shaft_position()) <= SHAFT_REACH_PX


## Scende o sale dal pozzo subito, con una dissolvenza dal nero (API diretta, senza
## l'animazione della figura: la usano i test e i salvataggi di emergenza).
## Restituisce false se dal livello attivo non c'è un collegamento verticale.
func travel_through_shaft() -> bool:
	if is_traveling() or not _commit_shaft_travel():
		return false
	# Breve dissolvenza dal nero (≤ 0,6 s, GDD §5.16): nasconde il ricaricamento delle viste.
	fade = 1.0
	_fade_dir = -1.0
	audio.play(SfxSynth.STEP, player.center())
	return true


## True durante l'animazione del pozzo (la figura scende o sale, poi arriva).
func is_traveling() -> bool:
	return travel_phase != Travel.NONE


## Avvia l'animazione del pozzo: la figura scende (o sale) nel passaggio con i pioli e
## l'aria del pozzo, lo schermo si oscura, poi si arriva sull'altro livello (TD §7.6).
## Restituisce false se non c'è un collegamento o un'animazione è già in corso.
func begin_shaft_travel() -> bool:
	if _dying or is_traveling() or model.other_level() < 0:
		return false
	travel_phase = Travel.OUT
	_travel_t = 0.0
	_travel_down = model.other_level() > model.level
	player.frozen = true
	audio.play(SfxSynth.LADDER, player.center())
	audio.play(SfxSynth.WHOOSH)
	return true


## Cambio di livello vero e proprio: stesso (x, y) sull'altro livello (TD §7.6).
func _commit_shaft_travel() -> bool:
	var target: int = model.other_level()
	if target < 0 or _dying:
		return false
	var origin: int = model.level
	_switch_level(target)
	_shaft_needs_release = true
	player.place_at(_free_arrival(model.shaft_cell()))
	threats.on_level_changed(origin, target, WorldParams.cell_of_point(player.center()))
	# `on_level_changed` dimentica i rifugi: si reimpostano quelli del nuovo livello.
	_refresh_lamps()
	_last_step_pos = player.position
	chunks.load_around(player.position)
	_first_frame = true
	_state_dirty = true
	save_now()
	return true


## Fasi dell'animazione: uscita (oscuramento), cambio di livello, arrivo (schiarita).
func _update_travel(step: float) -> void:
	if travel_phase == Travel.NONE:
		return
	if _dying:
		_end_travel()
		return
	_travel_t += step
	var direction: float = 1.0 if _travel_down else -1.0
	if travel_phase == Travel.OUT:
		var k: float = clampf(_travel_t / SHAFT_OUT_S, 0.0, 1.0)
		fade = k * k
		player.set_dive(Vector2(0.0, direction * DIVE_PX * k), 1.0 - 0.7 * k)
		if k >= 1.0:
			if not _commit_shaft_travel():
				_end_travel()
				return
			fade = 1.0
			travel_phase = Travel.IN
			_travel_t = 0.0
		return
	var progress: float = clampf(_travel_t / SHAFT_IN_S, 0.0, 1.0)
	var eased: float = 1.0 - (1.0 - progress) * (1.0 - progress)
	fade = 1.0 - eased
	# Scendendo si arriva dall'alto (si cade sulla pedana), salendo si esce dal basso.
	var start_offset: float = -DIVE_PX * 1.5 if _travel_down else DIVE_PX
	player.set_dive(Vector2(0.0, start_offset * (1.0 - eased)), 0.4 + 0.6 * eased)
	if _travel_t >= ARRIVAL_FREEZE_S:
		player.frozen = false
	if progress >= 1.0:
		fx.dust(WorldParams.cell_of_point(player.center()), Terrain.ROCK_H1)
		audio.play(SfxSynth.LAND, player.center())
		_end_travel()


## Chiude l'animazione (fine normale, morte o collegamento perso): comandi e figura ripristinati.
func _end_travel() -> void:
	travel_phase = Travel.NONE
	player.frozen = false
	player.set_dive(Vector2.ZERO, 1.0)
	if _fade_dir == 0.0:
		fade = 0.0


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
	_last_reveal_cell = Vector2i(-99999, -99999)
	journal.note_level(model.level)
	_refresh_lamps()
	audio.set_ambience(model.level)
	var region: RegionDef = model.region_of_level(model.level)
	if region != null:
		_ambient.color = region.ambient
		_prop_lights.set_level_color(region.ambient)
	_trails.set_level(model.level)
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
