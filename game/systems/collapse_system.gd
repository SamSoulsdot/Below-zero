class_name CollapseSystem
extends RefCounted
## Crolli in geologia fragile (GDD §5.10, P-20, B-12; TECHNICAL_DESIGN §9.4).
##
## Stati per zona (blocco 4×4): STABLE → UNSTABLE (avviso con area marcata) → crollo
## dopo `WARNING_SECONDS` (≥ 2,5 s). La tensione di una zona cresce di 1 a ogni cella di
## roccia scavata al suo interno (solo su `cell_dug`: nessun calcolo per frame). Un
## puntello entro `SUPPORT_RADIUS` celle dal centro della zona alza la soglia di
## `SUPPORT_BONUS`; durante l'avviso, rinforzare la zona annulla il crollo.
## Il crollo trasforma le celle percorribili della zona in macerie (solide, scavabili),
## salvo la cella del giocatore, che resta libera per non intrappolarlo; chi è nell'area
## marcata subisce danno (una sola volta, rispetta l'invulnerabilità).
## Tutti i valori sono provvisori (prototipo M2) e vanno bilanciati.

signal warning_started(zone: Vector2i, cells: Array[Vector2i])
signal warning_cancelled(zone: Vector2i)
signal collapsed(zone: Vector2i, cells: Array[Vector2i])

const WARNING_SECONDS: float = 3.0
## Celle di roccia scavate in una zona prima che diventi instabile.
const BASE_THRESHOLD: int = 3
const SUPPORT_RADIUS: int = 3
const SUPPORT_BONUS: int = 4
const DAMAGE: int = 25

var world: WorldModel

## zona → tensione (celle scavate)
var _stress: Dictionary[Vector2i, int] = {}
## zona → secondi rimasti all'avviso
var _warnings: Dictionary[Vector2i, float] = {}


func _init(world_model: WorldModel) -> void:
	world = world_model


## Zone con un avviso in corso.
func warning_zones() -> Array[Vector2i]:
	var zones: Array[Vector2i] = []
	zones.assign(_warnings.keys())
	zones.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x)
	)
	return zones


func is_warning(zone: Vector2i) -> bool:
	return _warnings.has(zone)


func warning_left(zone: Vector2i) -> float:
	return _warnings.get(zone, 0.0)


func stress_of(zone: Vector2i) -> int:
	return _stress.get(zone, 0)


## Celle (della zona) che crolleranno: quelle non solide.
func area_cells(zone: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	for dy: int in FragileZones.ZONE_SIZE:
		for dx: int in FragileZones.ZONE_SIZE:
			var cell: Vector2i = origin + Vector2i(dx, dy)
			if not world.is_solid(cell):
				cells.append(cell)
	return cells


## Soglia di tensione della zona: base più il bonus dei puntelli vicini.
func threshold_of(zone: Vector2i) -> int:
	return BASE_THRESHOLD + SUPPORT_BONUS * supports_near(zone)


## Numero di puntelli entro il raggio dal centro della zona.
func supports_near(zone: Vector2i) -> int:
	var center: Vector2i = FragileZones.zone_center(zone)
	var count: int = 0
	for dy: int in range(-SUPPORT_RADIUS, SUPPORT_RADIUS + 1):
		for dx: int in range(-SUPPORT_RADIUS, SUPPORT_RADIUS + 1):
			if dx * dx + dy * dy > SUPPORT_RADIUS * SUPPORT_RADIUS:
				continue
			if world.terrain_at(center + Vector2i(dx, dy)) == Terrain.SUPPORT:
				count += 1
	return count


## Da chiamare quando il giocatore scava `cell` (terreno `was` prima dello scavo).
func on_cell_dug(cell: Vector2i, was: int) -> void:
	if not world.is_fragile(cell) or was == Terrain.DEBRIS:
		return
	var zone: Vector2i = FragileZones.zone_of(cell)
	_stress[zone] = stress_of(zone) + 1
	_evaluate(zone)


## Da chiamare quando si posa un puntello: può annullare un avviso in corso.
func on_support_placed(cell: Vector2i) -> void:
	var zone: Vector2i = FragileZones.zone_of(cell)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var near: Vector2i = zone + Vector2i(dx, dy)
			if _warnings.has(near) and stress_of(near) < threshold_of(near):
				_warnings.erase(near)
				warning_cancelled.emit(near)


## Fa scorrere gli avvisi. `occupied` = celle da non riempire (giocatore).
## Restituisce le zone crollate in questo passo. Lo stato dei crolli non si salva: dopo un
## caricamento le tensioni ripartono da zero (limite noto).
func update(delta: float, occupied: Array[Vector2i]) -> Array[Vector2i]:
	var fallen: Array[Vector2i] = []
	for zone: Vector2i in warning_zones():
		_warnings[zone] = _warnings[zone] - delta
		if _warnings[zone] <= 0.0:
			_warnings.erase(zone)
			_collapse(zone, occupied)
			fallen.append(zone)
	return fallen


## Cambio di livello: gli avvisi in corso crollano subito (andarsene non annulla un crollo),
## poi le tensioni si azzerano (le zone appartengono al livello lasciato). `occupied` =
## celle da non riempire. Restituisce le zone crollate.
func flush(occupied: Array[Vector2i]) -> Array[Vector2i]:
	var fallen: Array[Vector2i] = warning_zones()
	for zone: Vector2i in fallen:
		_warnings.erase(zone)
		_collapse(zone, occupied)
	_stress.clear()
	return fallen


func _evaluate(zone: Vector2i) -> void:
	if _warnings.has(zone) or stress_of(zone) < threshold_of(zone):
		return
	var cells: Array[Vector2i] = area_cells(zone)
	if cells.is_empty():
		return
	_warnings[zone] = WARNING_SECONDS
	warning_started.emit(zone, cells)


func _collapse(zone: Vector2i, occupied: Array[Vector2i]) -> void:
	var cells: Array[Vector2i] = area_cells(zone)
	var filled: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if occupied.has(cell) or world.terrain_at(cell) == Terrain.SUPPORT:
			continue
		world.set_terrain(cell, Terrain.DEBRIS)
		filled.append(cell)
	_stress[zone] = 0
	collapsed.emit(zone, cells)
