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
## Post-elaborazione applicata al contenitore del viewport: campiona la texture del mondo
## senza copia del backbuffer (più leggera su mobile del vecchio ColorRect con
## `hint_screen_texture` dentro il viewport).
const POSTFX_SHADER: String = "res://shaders/postfx_view.gdshader"

var world_root: WorldRoot
var touch_controls: TouchControls
var hud: Hud
var settings_panel: SettingsPanel
var map_button: MapButton
var map_view: MapView
var station_panel: StationPanel
var settings: GameSettings = GameSettings.new()

@onready var _container: SubViewportContainer = $WorldViewportContainer
@onready var _viewport: SubViewport = $WorldViewportContainer/WorldViewport
@onready var _ui_layer: CanvasLayer = $UILayer


func _ready() -> void:
	var ephemeral: bool = DisplayServer.get_name() == "headless"
	var seed_value: int = ExpeditionSeed.AUTO
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--ephemeral":
			ephemeral = true
		elif arg.begins_with("--seed="):
			var text: String = arg.trim_prefix("--seed=")
			seed_value = ExpeditionSeed.parse(text) if text.contains("-") else text.to_int()
	# Le prove automatiche (senza salvataggio) usano il seed predefinito, riproducibile;
	# il gioco normale carica il seed del salvataggio o ne sceglie uno nuovo.
	if ephemeral and seed_value == ExpeditionSeed.AUTO:
		seed_value = WorldParams.DEFAULT_SEED
	var avoid: Array[int] = []
	var previous: int = ExpeditionSeed.take_pending_avoid()
	if previous != ExpeditionSeed.AUTO:
		avoid.append(previous)
	if not ephemeral:
		settings = GameSettings.load_from(GameSettings.PATH)
	world_root = WorldRoot.new()
	world_root.configure(seed_value, "" if ephemeral else SAVE_PATH, avoid)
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
	settings_panel.set_expedition_seed(world_root.world_seed)
	settings_panel.settings_changed.connect(_on_settings_changed)
	settings_panel.visibility_toggled.connect(_on_settings_toggled)
	settings_panel.new_expedition_requested.connect(_on_new_expedition)
	map_button = MapButton.new()
	_ui_layer.add_child(map_button)
	touch_controls.guard(map_button)
	# La vista della mappa va aggiunta per ultima: sta sopra tutto il resto dell'interfaccia.
	map_view = MapView.new()
	_ui_layer.add_child(map_view)
	map_view.bind(world_root)
	map_view.bind_controls(touch_controls)
	map_button.pressed.connect(_on_map_button_pressed)
	map_view.visibility_toggled.connect(_on_map_toggled)
	station_panel = StationPanel.new()
	_ui_layer.add_child(station_panel)
	station_panel.bind(world_root)
	station_panel.bind_controls(touch_controls)
	station_panel.visibility_toggled.connect(_on_station_toggled)
	world_root.station_requested.connect(_on_station_requested)
	world_root.apply_settings(settings)
	AudioDirector.apply_volumes(settings)
	var postfx: ShaderMaterial = ShaderMaterial.new()
	postfx.shader = load(POSTFX_SHADER) as Shader
	_container.material = postfx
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
	AudioDirector.apply_volumes(settings)
	EventBus.setting_changed.emit(&"accessibility")


## Nuova spedizione: il salvataggio attuale viene archiviato (mai cancellato) e la scena
## riparte con un mondo nuovo della versione corrente e un seed diverso da quello archiviato.
func _on_new_expedition() -> void:
	var path: String = world_root.save_path
	world_root.save_path = ""
	if path != "":
		var error: Error = WorldSave.archive(path)
		if error != OK:
			push_warning("Archiviazione non riuscita: %s" % error_string(error))
			world_root.save_path = path
			return
	ExpeditionSeed.request_new_after(world_root.world_seed)
	get_tree().reload_current_scene()


## Il tempo di spedizione si ferma con la mappa aperta (C-31); il pannello impostazioni
## non si apre sopra la mappa.
func _on_map_toggled(_open: bool) -> void:
	_apply_pause()


## Il terminale della stazione apre il pannello (il mondo si ferma finché è aperto).
func _on_station_requested() -> void:
	if map_view.is_open() or settings_panel.is_open():
		return
	station_panel.open()


func _on_station_toggled(_open: bool) -> void:
	_apply_pause()


## Il mondo è fermo se la mappa, la stazione o le impostazioni sono aperte; le impostazioni
## non si aprono sopra la mappa né sopra la stazione.
func _apply_pause() -> void:
	var overlay: bool = map_view.is_open() or station_panel.is_open()
	world_root.process_mode = (
		Node.PROCESS_MODE_DISABLED
		if overlay or settings_panel.is_open()
		else Node.PROCESS_MODE_INHERIT
	)
	settings_panel.blocked = overlay


## Il pulsante mappa non agisce mentre il pannello impostazioni è aperto (il mondo
## resterebbe in pausa solo per metà).
func _on_map_button_pressed() -> void:
	if settings_panel.is_open() or station_panel.is_open():
		return
	map_view.toggle()


## Il mondo resta in pausa mentre il pannello è aperto.
func _on_settings_toggled(_open: bool) -> void:
	_apply_pause()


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
