extends TestCase
## Integrazione del ciclo 1 di M2: salvataggio della creatura nel mondo e regia audio in scena.

const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const SAVE_PATH: String = "user://test_saves/cycle1_integration.bzw"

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


## Un secondo mondo che carica il salvataggio scritto dal primo.
func _reload() -> WorldRoot:
	_second = WorldRoot.new()
	_second.configure(_world.world_seed, SAVE_PATH)
	tree.root.add_child(_second)
	_second.set_process(false)
	return _second


func _alert_state_away_from_lair() -> Dictionary:
	var data: Dictionary = _world.creature.save_state()
	var brain: Dictionary = data["brain"]
	brain["state"] = CreatureBrain.State.ALERT
	brain["state_time"] = 0.1
	data["pos"] = [_world.creature.position.x, _world.creature.position.y]
	return data


func test_creature_state_is_written_and_restored_with_the_world() -> void:
	await _boot()
	assert_true(_world.creature.restore_state(_alert_state_away_from_lair()))
	_world._state_dirty = true
	assert_true(_world.save_now(), "salvataggio scritto")
	var loaded: Dictionary = WorldSave.load_world(SAVE_PATH)
	assert_true(loaded["ok"])
	var entries: Array = loaded["creature"]["actors"]
	var stored: Dictionary = (entries[0] as Dictionary)["state"]
	assert_eq(int(stored["brain"]["state"]), CreatureBrain.State.ALERT)
	var other: WorldRoot = _reload()
	assert_eq(other.creature.state, CreatureBrain.State.ALERT, "stato ripristinato al caricamento")
	assert_vec2_almost_eq(other.creature.position, _world.creature.position, 0.01)


func test_a_save_without_creature_loads_with_a_dormant_creature() -> void:
	await _boot()
	var error: Error = WorldSave.save(
		SAVE_PATH, _world.world_seed, _world.model.deltas, _world.player.position, _world.snapshot()
	)
	assert_eq(error, OK)
	var loaded: Dictionary = WorldSave.load_world(SAVE_PATH)
	assert_true(loaded["ok"], "un salvataggio senza creatura resta valido")
	assert_true((loaded["creature"] as Dictionary).is_empty())
	var other: WorldRoot = _reload()
	assert_eq(other.creature.state, CreatureBrain.State.DORMANT)


func test_an_invalid_creature_state_does_not_discard_the_world() -> void:
	await _boot()
	var bad: Dictionary = {"v": 99, "pos": [1.0, 2.0], "brain": {}}
	var error: Error = WorldSave.save(
		SAVE_PATH,
		_world.world_seed,
		_world.model.deltas,
		_world.player.position,
		_world.snapshot(),
		bad
	)
	assert_eq(error, OK)
	var other: WorldRoot = _reload()
	assert_eq(other.creature.state, CreatureBrain.State.DORMANT, "creatura dormiente")
	assert_vec2_almost_eq(other.player.position, _world.player.position, 0.01, "mondo caricato")


func test_audio_director_lives_in_the_world_and_follows_reduced_effects() -> void:
	await _boot()
	assert_true(_world.audio != null and _world.audio.is_inside_tree())
	assert_eq(_world.audio.get_viewport(), _world.get_viewport(), "ascoltatore del mondo")
	var settings: GameSettings = GameSettings.new()
	settings.reduced_effects = true
	_world.apply_settings(settings)
	assert_true(_world.audio.reduced_effects)
	assert_true(_world.audio.play(SfxSynth.PICKUP), "un effetto non posizionale suona")


## Picco catturato sul bus `bus` mentre suona `id` vicino al giocatore (driver Dummy:
## il mixer gira anche in headless). Regressione: il SubViewport del mondo non era un
## ascoltatore 2D e ogni effetto posizionale mixava a volume zero.
func _positional_peak(id: StringName, bus: StringName) -> float:
	var index: int = AudioServer.get_bus_index(bus)
	var capture: AudioEffectCapture = AudioEffectCapture.new()
	AudioServer.add_bus_effect(index, capture)
	var effect_index: int = AudioServer.get_bus_effect_count(index) - 1
	capture.clear_buffer()
	_world.audio.play(id, _world.player.center())
	var peak: float = 0.0
	for i: int in 20:
		await tree.create_timer(0.02).timeout
		var frames: PackedVector2Array = capture.get_buffer(capture.get_frames_available())
		for frame: Vector2 in frames:
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	AudioServer.remove_bus_effect(index, effect_index)
	return peak


func test_positional_effects_are_audible_in_the_world_viewport() -> void:
	await _boot()
	assert_true(_world.get_viewport().audio_listener_enable_2d, "ascoltatore 2D attivo")
	var pick: float = await _positional_peak(SfxSynth.PICK, AudioDirector.BUS_SFX)
	assert_true(pick > 0.05, "PICK posizionale udibile (picco %.3f)" % pick)
	var sourceless: float = await _positional_peak(SfxSynth.SOURCELESS, AudioDirector.BUS_AMBIENCE)
	assert_true(sourceless > 0.01, "SOURCELESS posizionale udibile (picco %.3f)" % sourceless)
