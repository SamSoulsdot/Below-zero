extends TestCase
## Mappa nel gioco (ciclo 3): si riempie camminando su entrambi i livelli, si apre dal
## pulsante fermando il mondo, e sopravvive al salvataggio.

const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const SAVE_PATH: String = "user://test_saves/map_integration.bzw"
const DT: float = 1.0 / 30.0

var _main: Node
var _world: WorldRoot
var _second: WorldRoot


func _boot() -> void:
	_main = MAIN_SCENE.instantiate()
	tree.root.add_child(_main)
	await tree.process_frame
	_world = _main.get("world_root")
	_world.set_process(false)
	_world.save_path = SAVE_PATH


func after_each() -> void:
	WorldSave.delete(SAVE_PATH)
	if _second != null:
		tree.root.remove_child(_second)
		_second.free()
		_second = null
	if _main != null:
		tree.root.remove_child(_main)
		_main.free()
		_main = null


func _tick(frames: int) -> void:
	for i: int in frames:
		_world.player.stats.health = PlayerStats.MAX_HEALTH
		_world._process(DT)


func test_map_fills_on_both_levels_and_survives_a_save() -> void:
	await _boot()
	_tick(3)
	var upper: int = _world.map_memory.known_count(0)
	assert_true(upper > 50, "il livello 0 si rivela attorno al giocatore (%d)" % upper)
	assert_eq(_world.map_memory.known_count(1), 0, "il livello 1 è ancora ignoto")
	assert_true(_world.travel_through_shaft())
	_tick(3)
	var lower: int = _world.map_memory.known_count(1)
	assert_true(lower > 50, "il livello 1 si rivela dopo la discesa (%d)" % lower)
	assert_eq(_world.map_memory.known_count(0), upper, "il livello 0 non cambia da lontano")
	_world._state_dirty = true
	assert_true(_world.save_now())
	_second = WorldRoot.new()
	_second.configure(_world.world_seed, SAVE_PATH)
	tree.root.add_child(_second)
	await tree.process_frame
	_second.set_process(false)
	assert_eq(_second.map_memory.known_count(0), upper, "mappa del livello 0 ripristinata")
	assert_eq(_second.map_memory.known_count(1), lower, "mappa del livello 1 ripristinata")
	assert_eq(_second.model.level, 1, "e il livello attivo")


func test_map_button_opens_the_map_and_pauses_the_world() -> void:
	await _boot()
	var button: MapButton = _main.get("map_button")
	var view: MapView = _main.get("map_view")
	var panel: SettingsPanel = _main.get("settings_panel")
	assert_false(view.is_open())
	button.pressed.emit()
	assert_true(view.is_open(), "mappa aperta")
	assert_eq(_world.process_mode, Node.PROCESS_MODE_DISABLED, "tempo fermo (C-31)")
	assert_true(panel.blocked, "impostazioni non apribili sopra la mappa")
	button.pressed.emit()
	assert_false(view.is_open())
	assert_eq(_world.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_false(panel.blocked)


func test_map_button_does_nothing_while_settings_are_open_and_the_world_stays_paused() -> void:
	await _boot()
	var button: MapButton = _main.get("map_button")
	var view: MapView = _main.get("map_view")
	var panel: SettingsPanel = _main.get("settings_panel")
	panel.toggle()
	assert_eq(_world.process_mode, Node.PROCESS_MODE_DISABLED, "impostazioni: mondo in pausa")
	button.pressed.emit()
	assert_false(view.is_open(), "la mappa non si apre sopra le impostazioni")
	assert_eq(_world.process_mode, Node.PROCESS_MODE_DISABLED, "il mondo resta in pausa")
	panel.toggle()
	assert_eq(_world.process_mode, Node.PROCESS_MODE_INHERIT)


func test_threat_cues_also_raise_the_visual_direction_indicator() -> void:
	await _boot()
	_world.sound_left = 0.0
	var origin: Vector2 = _world.player.center()
	_world._on_threat_cue(&"shaft_scrape", origin + Vector2(80.0, 0.0), 1)
	assert_eq(_world.sound_left, 0.0, "livello diverso: nessun indicatore")
	_world._on_threat_cue(&"shaft_scrape", origin + Vector2(80.0, 0.0), _world.model.level)
	assert_true(_world.sound_left > 0.0, "indicatore visivo acceso")
	assert_vec2_almost_eq(_world.sound_direction, Vector2.RIGHT, 0.01, "direzione verso la fonte")


func test_direct_shaft_api_refuses_while_the_animation_runs() -> void:
	await _boot()
	assert_true(_world.begin_shaft_travel())
	assert_false(_world.travel_through_shaft(), "niente doppio cambio di livello")
	assert_eq(_world.model.level, 0)
