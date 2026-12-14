extends TestCase
## Volumi separati (C-34), pulsante «nuova spedizione» e shader leggero.

const PATH: String = "user://test_saves/settings_audio_test.cfg"

var _panel: SettingsPanel
var _requests: int = 0


func after_each() -> void:
	DirAccess.remove_absolute(PATH)
	if _panel != null:
		tree.root.remove_child(_panel)
		_panel.free()
		_panel = null


func _on_requested() -> void:
	_requests += 1


func _open_panel() -> void:
	_requests = 0
	_panel = SettingsPanel.new()
	tree.root.add_child(_panel)
	_panel.new_expedition_requested.connect(_on_requested)
	await tree.process_frame
	_panel.toggle()


func test_volumes_default_round_trip_and_clamp() -> void:
	var fresh: GameSettings = GameSettings.new()
	assert_eq(fresh.master_volume, 1.0)
	assert_eq(fresh.music_volume, 1.0)
	assert_eq(fresh.effects_volume, 1.0)
	fresh.set_master_volume(0.5)
	fresh.set_music_volume(-3.0)
	fresh.set_effects_volume(7.0)
	assert_eq(fresh.music_volume, 0.0)
	assert_eq(fresh.effects_volume, 1.0)
	assert_eq(fresh.save_to(PATH), OK)
	var loaded: GameSettings = GameSettings.load_from(PATH)
	assert_almost_eq(loaded.master_volume, 0.5, 0.001)
	assert_eq(loaded.music_volume, 0.0)
	assert_eq(loaded.effects_volume, 1.0)


func test_invalid_volumes_fall_back_to_defaults() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("audio", "master_volume", "alto")
	file.set_value("audio", "music_volume", NAN)
	file.set_value("audio", "effects_volume", 5.0)
	file.save(PATH)
	var loaded: GameSettings = GameSettings.load_from(PATH)
	assert_eq(loaded.master_volume, 1.0, "tipo sbagliato")
	assert_eq(loaded.music_volume, 1.0, "non finito")
	assert_eq(loaded.effects_volume, 1.0, "fuori range limitato")


func test_apply_volumes_sets_the_buses() -> void:
	AudioDirector.ensure_buses()
	assert_true(AudioServer.get_bus_index(AudioDirector.BUS_MUSIC) != -1, "bus Music")
	var settings: GameSettings = GameSettings.new()
	settings.master_volume = 0.5
	settings.music_volume = 0.0
	settings.effects_volume = 0.25
	AudioDirector.apply_volumes(settings)
	var master: int = AudioServer.get_bus_index(AudioDirector.BUS_MASTER)
	var music: int = AudioServer.get_bus_index(AudioDirector.BUS_MUSIC)
	var sfx: int = AudioServer.get_bus_index(AudioDirector.BUS_SFX)
	var amb: int = AudioServer.get_bus_index(AudioDirector.BUS_AMBIENCE)
	assert_almost_eq(AudioServer.get_bus_volume_db(master), linear_to_db(0.5), 0.01)
	assert_true(AudioServer.is_bus_mute(music), "musica muta a 0")
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx), linear_to_db(0.25), 0.01)
	assert_almost_eq(AudioServer.get_bus_volume_db(amb), linear_to_db(0.25), 0.01)
	assert_false(AudioServer.is_bus_mute(sfx))
	AudioDirector.apply_volumes(GameSettings.new())
	assert_false(AudioServer.is_bus_mute(music))
	assert_almost_eq(AudioServer.get_bus_volume_db(master), 0.0, 0.01)


func test_panel_volume_sliders_commit_to_settings() -> void:
	await _open_panel()
	_panel.save_path = PATH
	_panel._volume_sliders[0].value = 40.0
	_panel._volume_sliders[2].value = 0.0
	assert_almost_eq(_panel.settings.master_volume, 0.4, 0.001)
	assert_eq(_panel.settings.effects_volume, 0.0)
	assert_true(_panel._volume_sliders[1].custom_minimum_size.y >= 48.0)
	assert_almost_eq(GameSettings.load_from(PATH).master_volume, 0.4, 0.001, "salvato")


func test_new_expedition_needs_two_taps_and_closing_cancels() -> void:
	await _open_panel()
	_panel._new_expedition.pressed.emit()
	assert_eq(_requests, 0, "il primo tocco non basta")
	var first_text: String = _panel._new_expedition.text
	_panel.toggle()
	_panel.toggle()
	assert_true(_panel._new_expedition.text != first_text, "conferma annullata alla chiusura")
	_panel._new_expedition.pressed.emit()
	assert_eq(_requests, 0, "dopo la chiusura serve di nuovo il primo tocco")
	_panel._new_expedition.pressed.emit()
	assert_eq(_requests, 1, "il secondo tocco emette il segnale")


func test_light_postfx_shader_loads_and_compiles() -> void:
	var shader: Shader = load("res://shaders/postfx_view.gdshader") as Shader
	assert_true(shader != null, "shader caricato")
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	var names: PackedStringArray = PackedStringArray()
	for uniform: Dictionary in shader.get_shader_uniform_list():
		names.append(str(uniform["name"]))
	names.sort()
	assert_eq(",".join(names), "dither_strength,levels,vignette", "stessi uniform di postfx")
	assert_true(shader.code.find("uniform sampler2D") == -1, "nessuna copia dello schermo")
