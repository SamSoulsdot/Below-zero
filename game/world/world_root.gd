class_name WorldRoot
extends Node2D
## Radice del mondo giocabile: costruisce il grafo di nodi, collega i sistemi e salva.
##
## Ordine di disegno (dal basso): chunk (pavimento, pareti) → crepe e particelle →
## entità ordinate per y (cristalli, giocatore); luci e post-elaborazione sopra.
## Il grafo è creato in codice: nessun contenuto di scena da mantenere in sincrono.

const AMBIENT_COLOR: Color = Color(0.10, 0.12, 0.18)
const CRYSTAL_LIGHT_COUNT: int = 6
const CRYSTAL_LIGHT_RANGE: float = 220.0
const CRYSTAL_LIGHT_COLOR: Color = Color(0.35, 0.88, 0.92)
const CRYSTAL_LIGHT_ENERGY: float = 0.95
const CRYSTAL_LIGHT_REFRESH: float = 0.2
const GLOW_PATH: String = "res://assets/art/light_glow.png"
const POSTFX_SHADER: String = "res://shaders/postfx.gdshader"
const AUTOSAVE_INTERVAL: float = 20.0

## Percorso del salvataggio; vuoto = sessione effimera (nessuna lettura/scrittura).
var save_path: String = ""
var world_seed: int = WorldParams.DEFAULT_SEED
var reduced_effects: bool = false

var model: WorldModel
var player: Player
var chunks: ChunkManager
var camera: CameraRig
var fx: DigEffects

var _entities: Node2D
var _crystal_lights: Array[PointLight2D] = []
var _postfx: ColorRect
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
	player.place_at(start)
	chunks.load_around(player.position)
	player.cell_dug.connect(_on_cell_dug)
	player.dig_impact.connect(_on_dig_impact)
	player.dig_blocked.connect(fx.sparks)
	get_viewport().size_changed.connect(_fit_postfx)
	_fit_postfx()
	Game.change_state(Game.State.EXPEDITION)


func _process(delta: float) -> void:
	var step: float = minf(delta, PlayerMotion.MAX_STEP)
	if player.dig.target != DigTargeting.NONE:
		_target_terrain = model.terrain_at(player.dig.target)
	player.advance(step)
	chunks.update_focus(player.position)
	var ahead: Vector2 = (player.velocity / PlayerMotion.WALK_SPEED).limit_length(1.0)
	camera.follow(player.position, ahead, _view_size(), step, _first_frame)
	_first_frame = false
	_update_cracks()
	_light_timer -= step
	if _light_timer <= 0.0:
		_light_timer = CRYSTAL_LIGHT_REFRESH
		_refresh_crystal_lights()
	_save_timer += step
	if _save_timer >= AUTOSAVE_INTERVAL:
		_save_timer = 0.0
		save_now()


func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event.is_pressed() or event.is_echo():
		return
	var key: InputEventKey = event
	if key.keycode == KEY_F5:
		save_now()
	elif key.keycode == KEY_F9:
		reset_world()


func _notification(what: int) -> void:
	if (
		what == NOTIFICATION_APPLICATION_PAUSED
		or what == NOTIFICATION_APPLICATION_FOCUS_OUT
		or what == NOTIFICATION_WM_CLOSE_REQUEST
	):
		save_now()


## Salva se c'è un percorso e ci sono modifiche. Restituisce true se ha scritto.
func save_now() -> bool:
	if save_path == "" or model == null or not model.deltas.is_dirty():
		return false
	DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	var error: Error = WorldSave.save(save_path, model.world_seed, model.deltas, player.position)
	if error != OK:
		push_warning("Salvataggio non riuscito: %s" % error_string(error))
		return false
	model.deltas.mark_clean()
	return true


## Cancella il salvataggio e ricarica la scena (solo strumenti di sviluppo).
func reset_world() -> void:
	if save_path != "":
		WorldSave.delete(save_path)
	get_tree().reload_current_scene()


func _view_size() -> Vector2i:
	return Vector2i(get_viewport().get_visible_rect().size)


func _load_or_create() -> Vector2:
	model = WorldModel.new(world_seed)
	if save_path != "" and WorldSave.exists(save_path):
		var loaded: Dictionary = WorldSave.load_world(save_path)
		if loaded["ok"] and loaded["seed"] == model.world_seed:
			model.load_deltas(loaded["delta"])
			return loaded["player"]
		# Non si sovrascrive mai un salvataggio che non si riesce a leggere (TD §16.4).
		var reason: String = "seed" if loaded["ok"] else String(loaded["reason"])
		push_warning("Salvataggio non caricabile (%s): messo da parte, nuovo mondo." % reason)
		WorldSave.quarantine(save_path)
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
	add_child(_entities)
	player = Player.new()
	_entities.add_child(player)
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
	_build_postfx()


func _build_postfx() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_postfx = ColorRect.new()
	_postfx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(POSTFX_SHADER) as Shader
	_postfx.material = material
	layer.add_child(_postfx)


func _fit_postfx() -> void:
	_postfx.position = Vector2.ZERO
	_postfx.size = Vector2(_view_size())


func _update_cracks() -> void:
	var stage: int = 0
	if not player.dig.too_hard:
		stage = player.dig.crack_stage(model)
	fx.show_cracks(player.dig.target, stage)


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
	EventBus.cell_dug.emit(0, cell)


func _on_dig_impact(cell: Vector2i) -> void:
	fx.chips(cell, _target_terrain)
