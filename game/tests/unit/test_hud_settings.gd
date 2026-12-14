extends TestCase
## Impostazioni di accessibilità e HUD (GDD §5.24, §5.26).

const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const PATH: String = "user://test_saves/settings_test.cfg"

var _main: Node


func after_each() -> void:
	DirAccess.remove_absolute(PATH)
	if _main != null:
		tree.root.remove_child(_main)
		_main.free()
		_main = null


func _boot() -> void:
	_main = MAIN_SCENE.instantiate()
	tree.root.add_child(_main)
	await tree.process_frame


func test_settings_round_trip_and_clamping() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.reduced_effects = true
	settings.set_hud_scale(9.0)
	assert_eq(settings.hud_scale, GameSettings.HUD_SCALE_MAX, "limite superiore 150%")
	settings.set_hud_scale(0.1)
	assert_eq(settings.hud_scale, GameSettings.HUD_SCALE_MIN, "limite inferiore 80%")
	settings.set_hud_scale(1.25)
	assert_eq(settings.save_to(PATH), OK)
	var loaded: GameSettings = GameSettings.load_from(PATH)
	assert_true(loaded.reduced_effects)
	assert_almost_eq(loaded.hud_scale, 1.25, 0.001)


func test_missing_or_invalid_settings_fall_back_to_defaults() -> void:
	var missing: GameSettings = GameSettings.load_from("user://test_saves/non_existing.cfg")
	assert_false(missing.reduced_effects)
	assert_eq(missing.hud_scale, 1.0)
	var file: ConfigFile = ConfigFile.new()
	file.set_value("accessibility", "hud_scale", 40.0)
	file.set_value("accessibility", "reduced_effects", "sì")
	file.save(PATH)
	var bad: GameSettings = GameSettings.load_from(PATH)
	assert_eq(bad.hud_scale, GameSettings.HUD_SCALE_MAX, "valore fuori range limitato")
	assert_false(bad.reduced_effects, "tipo sbagliato ignorato")


func test_hud_icons_are_touch_sized_and_scale_with_the_setting() -> void:
	await _boot()
	var hud: Hud = _main.get("hud")
	hud.size = Vector2(1080.0, 2400.0)
	hud.set_hud_scale(1.0)
	assert_true(hud.icon_size() >= 48.0, "icona ≥ 48 px a 1080 px: %.1f" % hud.icon_size())
	var base: float = hud.icon_size()
	hud.set_hud_scale(1.5)
	assert_almost_eq(hud.icon_size(), base * 1.5, 0.01, "scala 150%")
	hud.set_hud_scale(0.8)
	assert_almost_eq(hud.icon_size(), base * 0.8, 0.01, "scala 80%")


func test_reduced_effects_reach_every_effect_source() -> void:
	await _boot()
	var world: WorldRoot = _main.get("world_root")
	var settings: GameSettings = GameSettings.new()
	settings.reduced_effects = true
	world.apply_settings(settings)
	assert_true(world.player.reduced_effects)
	assert_true(world.fx.reduced_effects)
	assert_true(world.marker.reduced_effects)
	assert_true(world.director.reduced_effects)
	assert_true(world._warning.reduced_effects, "anche l'area di avviso dei crolli")
	world.player.disturb(2.0)
	for i: int in 10:
		world.player.advance(0.05)
	assert_almost_eq(world.player._lamp.energy, Player.LAMP_ENERGY, 0.0001, "nessuno sfarfallio")


func test_settings_panel_opens_pauses_the_world_and_applies_changes() -> void:
	await _boot()
	var panel: SettingsPanel = _main.get("settings_panel")
	var world: WorldRoot = _main.get("world_root")
	assert_false(panel.is_open())
	panel.toggle()
	assert_true(panel.is_open())
	assert_eq(world.process_mode, Node.PROCESS_MODE_DISABLED, "mondo in pausa")
	panel._effects.button_pressed = true
	assert_true(world.player.reduced_effects, "effetto applicato subito")
	panel._scale.value = 130.0
	assert_almost_eq((_main.get("hud") as Hud).hud_scale, 1.3, 0.001)
	panel.toggle()
	assert_eq(world.process_mode, Node.PROCESS_MODE_INHERIT)


func test_lamp_factor_shrinks_the_lamp_but_never_turns_it_off() -> void:
	await _boot()
	var world: WorldRoot = _main.get("world_root")
	var lamp: PointLight2D = world.player._lamp
	world.player.advance(0.02)
	var full: float = lamp.texture_scale
	world.player.stats.energy = PlayerStats.MAX_ENERGY * 0.2
	world.player.advance(0.02)
	var low: float = lamp.texture_scale
	world.player.stats.energy = 0.0
	world.player.advance(0.02)
	var empty: float = lamp.texture_scale
	assert_true(full > low and low > empty and empty > 0.0, "scende ma non si spegne mai")
	assert_true(world.player._lamp.visible and world.player._lamp.energy > 0.0)
