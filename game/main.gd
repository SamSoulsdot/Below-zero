extends Node
## Scena principale (TECHNICAL_DESIGN §3.1).
##
## Contenitore del mondo a bassa risoluzione (scala intera `k`, P-01), livello UI a
## risoluzione nativa con i controlli touch e livello overlay. Istanzia `WorldRoot`
## nel SubViewport. Opzioni da riga di comando (dopo `--`): `--ephemeral` (nessun
## salvataggio), `--seed=N`.

## Segnale di avvio riconosciuto da tools/check_game.py (solo build di debug).
const BOOT_MARKER: String = "BOOT_OK main_scene_ready"
const SAVE_PATH: String = "user://saves/world_slot1.bzw"
## Attesa prima dell'autocontrollo di rendering (solo debug, vedi `RenderProbe`).
const RENDER_CHECK_DELAY_S: float = 2.5

var world_root: WorldRoot
var touch_controls: TouchControls
var hud: Hud
var settings_panel: SettingsPanel
var settings: GameSettings = GameSettings.new()

@onready var _container: SubViewportContainer = $WorldViewportContainer
@onready var _viewport: SubViewport = $WorldViewportContainer/WorldViewport
@onready var _ui_layer: CanvasLayer = $UILayer


func _ready() -> void:
	var ephemeral: bool = DisplayServer.get_name() == "headless"
	var seed_value: int = WorldParams.DEFAULT_SEED
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--ephemeral":
			ephemeral = true
		elif arg.begins_with("--seed="):
			seed_value = arg.trim_prefix("--seed=").to_int()
	if not ephemeral:
		settings = GameSettings.load_from(GameSettings.PATH)
	world_root = WorldRoot.new()
	world_root.configure(seed_value, "" if ephemeral else SAVE_PATH)
	world_root.reduced_effects = settings.reduced_effects
	_viewport.add_child(world_root)
	touch_controls = TouchControls.new()
	_ui_layer.add_child(touch_controls)
	touch_controls.bind(world_root.player.input)
	hud = Hud.new()
	_ui_layer.add_child(hud)
	hud.bind(world_root, touch_controls)
	hud.set_hud_scale(settings.hud_scale)
	UiStrings.install()
	settings_panel = SettingsPanel.new()
	settings_panel.save_path = "" if ephemeral else GameSettings.PATH
	_ui_layer.add_child(settings_panel)
	settings_panel.load_values(settings)
	settings_panel.settings_changed.connect(_on_settings_changed)
	settings_panel.visibility_toggled.connect(_on_settings_toggled)
	world_root.apply_settings(settings)
	get_window().size_changed.connect(_apply_scale)
	_apply_scale()
	if OS.is_debug_build():
		print(BOOT_MARKER)
		if DisplayServer.get_name() != "headless":
			get_tree().create_timer(RENDER_CHECK_DELAY_S).timeout.connect(_render_self_check)


func _on_settings_changed(changed: GameSettings) -> void:
	settings = changed
	hud.set_hud_scale(settings.hud_scale)
	world_root.apply_settings(settings)
	EventBus.setting_changed.emit(&"accessibility")


## Il mondo resta in pausa mentre il pannello è aperto.
func _on_settings_toggled(open: bool) -> void:
	world_root.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT


## Ricalcola la scala intera del mondo per la finestra corrente.
func _apply_scale() -> void:
	var physical: Vector2i = get_window().size
	var result: Dictionary = ViewScale.compute(physical)
	_container.stretch_shrink = result["k"]


## Immagine corrente della vista del mondo (bassa risoluzione, post-elaborazione inclusa).
func world_image() -> Image:
	return _viewport.get_texture().get_image()


## Solo build di debug: verifica che il driver disegni gli elementi 2D illuminati
## (`RenderProbe`, indipendente dallo stato) e scrive l'esito nel log (marcatore
## `RENDER_CHECK`), così il test su dispositivo/emulatore lo rileva. Il controllo
## dell'immagine del mondo (`WORLD_CHECK`) è solo informativo: dipende da Energia e
## posizione e darebbe falsi allarmi con la lampada al minimo.
func _render_self_check() -> void:
	var probe: RenderProbe = RenderProbe.new()
	add_child(probe)
	var result: Dictionary = await probe.run()
	probe.queue_free()
	if result["ok"] or result["skipped"]:
		print(RenderProbe.format(result))
	else:
		push_error(RenderProbe.format(result))
	print(RenderCheck.format(RenderCheck.evaluate(world_image())))
