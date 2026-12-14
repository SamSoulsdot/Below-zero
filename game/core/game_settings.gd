class_name GameSettings
extends RefCounted
## Impostazioni di accessibilità (GDD §5.24): effetti ridotti e scala della HUD.
## Salvate a parte dal mondo (`user://settings.cfg`). I volumi separati non esistono
## ancora: in M2 non c'è audio da regolare.

const PATH: String = "user://settings.cfg"
const HUD_SCALE_MIN: float = 0.8
const HUD_SCALE_MAX: float = 1.5

var reduced_effects: bool = false
var hud_scale: float = 1.0


## Carica da `path`; valori mancanti o fuori range tornano ai predefiniti/limiti.
static func load_from(path: String) -> GameSettings:
	var settings: GameSettings = GameSettings.new()
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return settings
	var reduced: Variant = file.get_value("accessibility", "reduced_effects", false)
	if reduced is bool:
		settings.reduced_effects = reduced
	var scale: Variant = file.get_value("accessibility", "hud_scale", 1.0)
	if scale is float or scale is int:
		settings.hud_scale = clampf(float(scale), HUD_SCALE_MIN, HUD_SCALE_MAX)
	return settings


func save_to(path: String) -> Error:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("accessibility", "reduced_effects", reduced_effects)
	file.set_value("accessibility", "hud_scale", hud_scale)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	return file.save(path)


func set_hud_scale(value: float) -> void:
	hud_scale = clampf(value, HUD_SCALE_MIN, HUD_SCALE_MAX)
