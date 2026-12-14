class_name GameSettings
extends RefCounted
## Impostazioni di accessibilità (GDD §5.24): effetti ridotti e scala della HUD.
## Salvate a parte dal mondo (`user://settings.cfg`). Tre volumi separati 0–1 (C-34):
## generale, musica (il cursore esiste ma non c'è musica: Q-06 aperta) ed effetti.

const PATH: String = "user://settings.cfg"
const HUD_SCALE_MIN: float = 0.8
const HUD_SCALE_MAX: float = 1.5

var reduced_effects: bool = false
var hud_scale: float = 1.0
var master_volume: float = 1.0
var music_volume: float = 1.0
var effects_volume: float = 1.0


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
	settings.master_volume = _read_volume(file, "master_volume")
	settings.music_volume = _read_volume(file, "music_volume")
	settings.effects_volume = _read_volume(file, "effects_volume")
	return settings


func save_to(path: String) -> Error:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("accessibility", "reduced_effects", reduced_effects)
	file.set_value("accessibility", "hud_scale", hud_scale)
	file.set_value("audio", "master_volume", master_volume)
	file.set_value("audio", "music_volume", music_volume)
	file.set_value("audio", "effects_volume", effects_volume)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	return file.save(path)


func set_hud_scale(value: float) -> void:
	hud_scale = clampf(value, HUD_SCALE_MIN, HUD_SCALE_MAX)


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)


func set_effects_volume(value: float) -> void:
	effects_volume = clampf(value, 0.0, 1.0)


static func _read_volume(file: ConfigFile, key: String) -> float:
	var value: Variant = file.get_value("audio", key, 1.0)
	if (value is float or value is int) and is_finite(float(value)):
		return clampf(float(value), 0.0, 1.0)
	return 1.0
