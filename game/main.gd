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

var world_root: WorldRoot
var touch_controls: TouchControls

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
	world_root = WorldRoot.new()
	world_root.configure(seed_value, "" if ephemeral else SAVE_PATH)
	_viewport.add_child(world_root)
	touch_controls = TouchControls.new()
	_ui_layer.add_child(touch_controls)
	touch_controls.bind(world_root.player.input)
	get_window().size_changed.connect(_apply_scale)
	_apply_scale()
	if OS.is_debug_build():
		print(BOOT_MARKER)


## Ricalcola la scala intera del mondo per la finestra corrente.
func _apply_scale() -> void:
	var physical: Vector2i = get_window().size
	var result: Dictionary = ViewScale.compute(physical)
	_container.stretch_shrink = result["k"]
