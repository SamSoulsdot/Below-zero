extends TestCase
## Configurazione del progetto richiesta da TECHNICAL_DESIGN e dalle regole di architettura.

const MAX_AUTOLOADS: int = 6
const REQUIRED_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"action", &"run"
]


func test_engine_is_godot_4_8() -> void:
	var info: Dictionary = Engine.get_version_info()
	assert_eq(info["major"], 4, "versione maggiore")
	assert_eq(info["minor"], 8, "versione minore")
	assert_eq(info["status"], "stable", "stato della versione")


func test_renderer_is_compatibility() -> void:
	assert_eq(
		ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility"
	)
	assert_eq(
		ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile"),
		"gl_compatibility"
	)


func test_pixel_art_rendering_settings() -> void:
	assert_eq(
		ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"),
		0,
		"filtro NEAREST"
	)
	assert_true(
		ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"),
		"snap trasformazioni"
	)
	assert_true(
		ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel"), "snap vertici"
	)


func test_portrait_and_touch_settings() -> void:
	assert_eq(
		ProjectSettings.get_setting("display/window/handheld/orientation"),
		1,
		"orientamento portrait"
	)
	assert_true(
		ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse"),
		"touch emulato da mouse"
	)
	assert_false(
		ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch"),
		"mouse non emulato da touch"
	)


func test_main_scene_is_set_and_exists() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_eq(path, "res://main.tscn")
	assert_true(ResourceLoader.exists(path), "la scena principale esiste")


func test_autoload_budget_and_names() -> void:
	var names: Array[String] = []
	for prop: Dictionary in ProjectSettings.get_property_list():
		var prop_name: String = prop["name"]
		if prop_name.begins_with("autoload/"):
			names.append(prop_name.trim_prefix("autoload/"))
	names.sort()
	assert_true(names.size() <= MAX_AUTOLOADS, "al massimo 6 autoload")
	assert_eq(names, ["EventBus", "Game"] as Array[String], "autoload di M0")


func test_input_actions_exist_with_events() -> void:
	for action: StringName in REQUIRED_ACTIONS:
		assert_true(InputMap.has_action(action), "azione mancante: %s" % action)
		if InputMap.has_action(action):
			assert_true(
				InputMap.action_get_events(action).size() >= 1, "azione senza tasti: %s" % action
			)


func test_strict_typing_is_enforced() -> void:
	assert_eq(
		ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration"),
		2,
		"dichiarazioni senza tipo = errore"
	)
