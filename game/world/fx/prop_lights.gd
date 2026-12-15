class_name PropLights
extends Node2D
## Pool di luci ambra delle lampade da cantiere (codice `decor` LAMP) vicine al giocatore.
##
## Il coordinatore istanzia il nodo, lo aggiunge alla scena, chiama `setup(chunks)` una volta,
## `refresh(centro_giocatore)` a ogni frame (o al cambio di cella), `set_level_color(c)` al
## cambio di livello e `set_menace(m)` con la minaccia percepita (0..1). Le luci non proiettano
## ombre (come quelle dei cristalli) e palpitano lentamente (≤ 0,5 Hz, ±8%): con
## `reduced_effects` restano ferme (versione ridotta).
##
## Minaccia: con `m` alta le luci perdono intensità (fino a `MENACE_DIM` in meno) e «tremano»
## con un jitter lento (componenti a ≤ 2 Hz, mai lampeggio > 3 Hz); in versione ridotta resta
## solo il calo di intensità, senza tremolio. Le lampade di servizio accese (rifugio) hanno un
## alone più ampio e più caldo e sono poco toccate dalla minaccia: restano il punto fermo.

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
## Rifugio (lampada di servizio accesa): alone più ampio, luce più calda e piena.
const REFUGE_COLOR: Color = Color(1.0, 0.58, 0.2)
const REFUGE_SCALE_MUL: float = 1.3
const REFUGE_ENERGY_MUL: float = 1.15
## Quanta parte della minaccia arriva alle luci di rifugio (le altre la ricevono per intero).
const REFUGE_MENACE_SHARE: float = 0.3
## Minaccia: calo massimo di intensità (relativo) e ampiezza del tremolio a minaccia 1.
const MENACE_DIM: float = 0.55
const JITTER_AMPLITUDE: float = 0.22
## Componenti del tremolio (Hz, entrambe ≤ 2) e loro pesi.
const JITTER_HZ_A: float = 1.1
const JITTER_HZ_B: float = 1.9
const JITTER_WEIGHT_A: float = 0.6
const JITTER_WEIGHT_B: float = 0.4

## Versione ridotta: nessun palpito (la luce resta ferma all'energia base).
var reduced_effects: bool = false:
	set(value):
		reduced_effects = value
		if value:
			_apply_static_energy()

var _chunks: ChunkManager
var _lights: Array[PointLight2D] = []
var _color: Color = BASE_COLOR
var _time: float = 0.0
var _active: int = 0
var _menace: float = 0.0
var _points: PackedVector2Array = PackedVector2Array()
var _flags: PackedByteArray = PackedByteArray()
## 1 se la luce `i` è attualmente un rifugio (per riapplicare scala e colore solo al cambio).
var _refuge: PackedByteArray = PackedByteArray()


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
	_points.resize(POOL_SIZE)
	_flags.resize(POOL_SIZE)
	_refuge.resize(POOL_SIZE)


## Posiziona le luci sulle lampade più vicine a `player_center` (px, mondo).
func refresh(player_center: Vector2) -> void:
	if _chunks == null:
		return
	_active = _chunks.fill_nearest_lamps(player_center, SEARCH_RANGE, _points, _flags)
	for i: int in _lights.size():
		var light: PointLight2D = _lights[i]
		light.enabled = i < _active
		if light.enabled:
			light.position = _points[i]
			_set_refuge(i, _flags[i])
	set_process(_active > 0 and not reduced_effects)
	if reduced_effects:
		_apply_static_energy()


## Minaccia percepita 0..1: le luci calano e (se non ridotto) tremano lentamente.
func set_menace(value: float) -> void:
	_menace = clampf(value, 0.0, 1.0)
	if reduced_effects or not is_processing():
		_apply_static_energy()


## Minaccia attuale (per i test).
func menace() -> float:
	return _menace


## Vero se la luce `index` è attualmente nello stato di rifugio (per i test).
func is_refuge_light(index: int) -> bool:
	return _refuge[index] == 1


## Scala dell'alone della luce `index` (per i test).
func scale_of(index: int) -> float:
	return _lights[index].texture_scale


## Tinta delle luci: l'ambra, spostata di poco verso il colore ambiente del livello.
func set_level_color(level_color: Color) -> void:
	var peak: float = maxf(level_color.r, maxf(level_color.g, level_color.b))
	var tint: Color = BASE_COLOR
	if peak > 0.0001:
		tint = Color(level_color.r / peak, level_color.g / peak, level_color.b / peak)
	_color = BASE_COLOR.lerp(tint, LEVEL_TINT_WEIGHT)
	for i: int in _lights.size():
		_lights[i].color = refuge_light_color() if _refuge[i] == 1 else _color


## Numero di luci attualmente accese.
func active_count() -> int:
	return _active


## Colore attuale delle luci (per i test).
func light_color() -> Color:
	return _color


## Colore della luce di rifugio: ambra più calda, con la stessa piccola tinta del livello.
func refuge_light_color() -> Color:
	return REFUGE_COLOR.lerp(_color, LEVEL_TINT_WEIGHT)


## Energia della luce `index` (per i test).
func energy_of(index: int) -> float:
	return _lights[index].energy


func _process(delta: float) -> void:
	_time += delta
	for i: int in _lights.size():
		_lights[i].energy = _energy_of_light(i, _time)


func _pulse(t: float) -> float:
	return 1.0 + PULSE_AMPLITUDE * sin(TAU * PULSE_HZ * t)


## Energia della luce `i` al tempo `t`: palpito lento, calo e tremolio della minaccia.
func _energy_of_light(i: int, t: float) -> float:
	var refuge: bool = _refuge[i] == 1
	var share: float = _menace * (REFUGE_MENACE_SHARE if refuge else 1.0)
	var phase: float = t + float(i) * PHASE_STEP
	var energy: float = BASE_ENERGY * _pulse(phase)
	energy *= REFUGE_ENERGY_MUL if refuge else 1.0
	energy *= 1.0 - MENACE_DIM * share
	energy *= 1.0 + JITTER_AMPLITUDE * share * _jitter(phase)
	return energy


## Tremolio lento in -1..1: due sinusoidi a ≤ 2 Hz (nessun lampeggio rapido).
func _jitter(t: float) -> float:
	return (
		JITTER_WEIGHT_A * sin(TAU * JITTER_HZ_A * t)
		+ JITTER_WEIGHT_B * sin(TAU * JITTER_HZ_B * t + 1.3)
	)


## Versione ferma: energia base con il solo calo della minaccia (nessun palpito, nessun tremolio).
func _apply_static_energy() -> void:
	for i: int in _lights.size():
		var refuge: bool = _refuge[i] == 1
		var share: float = _menace * (REFUGE_MENACE_SHARE if refuge else 1.0)
		var energy: float = BASE_ENERGY * (REFUGE_ENERGY_MUL if refuge else 1.0)
		_lights[i].energy = energy * (1.0 - MENACE_DIM * share)


func _set_refuge(index: int, flag: int) -> void:
	if _refuge[index] == flag:
		return
	_refuge[index] = flag
	var light: PointLight2D = _lights[index]
	light.texture_scale = TEXTURE_SCALE * (REFUGE_SCALE_MUL if flag == 1 else 1.0)
	light.color = refuge_light_color() if flag == 1 else _color
