class_name PropLights
extends Node2D
## Pool di luci ambra delle lampade da cantiere (codice `decor` LAMP) vicine al giocatore.
##
## Il coordinatore istanzia il nodo, lo aggiunge alla scena, chiama `setup(chunks)` una volta,
## `refresh(centro_giocatore)` a ogni frame (o al cambio di cella) e `set_level_color(c)` al
## cambio di livello. Le luci non proiettano ombre (come quelle dei cristalli) e palpitano
## lentamente (≤ 0,5 Hz, ±8%): con `reduced_effects` restano ferme (versione ridotta).

const GLOW_PATH: String = "res://assets/art/light_glow.png"
## Numero di luci del pool (le lampade più vicine al giocatore).
const POOL_SIZE: int = 4
## Raggio di ricerca (px, mondo): oltre la luce della lampada non arriva comunque.
const SEARCH_RANGE: float = 220.0
const BASE_COLOR: Color = Color(1.0, 0.66, 0.28)
const BASE_ENERGY: float = 0.85
## Dimensione dell'alone: la maschera da 96 px (raggio 48) scalata.
const TEXTURE_SCALE: float = 2.4
## Frequenza del palpito (Hz, ≤ 0,5) e ampiezza relativa.
const PULSE_HZ: float = 0.4
const PULSE_AMPLITUDE: float = 0.08
## Peso della tinta del livello nel colore della luce (0 = solo ambra).
const LEVEL_TINT_WEIGHT: float = 0.18
## Sfasamento tra luci vicine, così non palpitano all'unisono.
const PHASE_STEP: float = 1.7

## Versione ridotta: nessun palpito (la luce resta ferma all'energia base).
var reduced_effects: bool = false:
	set(value):
		reduced_effects = value
		if value:
			_apply_energy(1.0)

var _chunks: ChunkManager
var _lights: Array[PointLight2D] = []
var _color: Color = BASE_COLOR
var _time: float = 0.0
var _active: int = 0


func _init() -> void:
	set_process(false)


## Collega il gestore dei chunk e crea il pool (idempotente).
func setup(chunks: ChunkManager) -> void:
	_chunks = chunks
	if not _lights.is_empty():
		return
	var glow: Texture2D = load(GLOW_PATH) as Texture2D
	for i: int in POOL_SIZE:
		var light: PointLight2D = PointLight2D.new()
		light.texture = glow
		light.color = _color
		light.energy = BASE_ENERGY
		light.texture_scale = TEXTURE_SCALE
		light.shadow_enabled = false
		light.range_item_cull_mask = 1 | ChunkView.WALL_LIGHT_LAYER
		light.enabled = false
		add_child(light)
		_lights.append(light)


## Posiziona le luci sulle lampade più vicine a `player_center` (px, mondo).
func refresh(player_center: Vector2) -> void:
	if _chunks == null:
		return
	var points: PackedVector2Array = _chunks.nearest_lamps(
		player_center, _lights.size(), SEARCH_RANGE
	)
	_active = points.size()
	for i: int in _lights.size():
		var light: PointLight2D = _lights[i]
		light.enabled = i < _active
		if light.enabled:
			light.position = points[i]
	set_process(_active > 0 and not reduced_effects)


## Tinta delle luci: l'ambra, spostata di poco verso il colore ambiente del livello.
func set_level_color(level_color: Color) -> void:
	var peak: float = maxf(level_color.r, maxf(level_color.g, level_color.b))
	var tint: Color = BASE_COLOR
	if peak > 0.0001:
		tint = Color(level_color.r / peak, level_color.g / peak, level_color.b / peak)
	_color = BASE_COLOR.lerp(tint, LEVEL_TINT_WEIGHT)
	for light: PointLight2D in _lights:
		light.color = _color


## Numero di luci attualmente accese.
func active_count() -> int:
	return _active


## Colore attuale delle luci (per i test).
func light_color() -> Color:
	return _color


## Energia della luce `index` (per i test).
func energy_of(index: int) -> float:
	return _lights[index].energy


func _process(delta: float) -> void:
	_time += delta
	for i: int in _lights.size():
		_lights[i].energy = BASE_ENERGY * _pulse(_time + float(i) * PHASE_STEP)


func _pulse(t: float) -> float:
	return 1.0 + PULSE_AMPLITUDE * sin(TAU * PULSE_HZ * t)


func _apply_energy(factor: float) -> void:
	for light: PointLight2D in _lights:
		light.energy = BASE_ENERGY * factor
