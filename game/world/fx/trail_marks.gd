class_name TrailMarks
extends Node2D
## Tracce di passaggio di una creatura: piccoli segni scuri sul pavimento che svaniscono in
## `LIFETIME` s. Segni leggibili ma non esplicativi: nessuna forma riconoscibile, nessuna
## informazione sulla natura di chi è passato. Pool a capienza fissa (buffer circolare di
## `CAPACITY` segni, il più vecchio viene riutilizzato), nessuna allocazione per fotogramma, il
## ridisegno avviene a 4 Hz. Con `reduced_effects` i segni sono la metà, più tenui e più brevi.
## Va posto nel mondo a origine (0, 0): le posizioni sono in pixel di mondo.

## Segni massimi contemporanei.
const CAPACITY: int = 128
## Durata (s) di un segno prima di svanire del tutto.
const LIFETIME: float = 40.0
## Versione ridotta: durata (s), opacità e passo (si accetta un segno ogni N).
const REDUCED_LIFETIME: float = 24.0
const REDUCED_ALPHA_SCALE: float = 0.6
const REDUCED_STRIDE: int = 2
## Il ridisegno non è per fotogramma: al più ogni questo tempo (s). Nessun lampeggio.
const REDRAW_INTERVAL: float = 0.25
## Opacità massima e dissolvenza in ingresso (s).
const MAX_ALPHA: float = 0.55
const FADE_IN: float = 0.6
## Semi-lunghezza (px) del segno e scostamento laterale del puntino.
const HALF_LENGTH: float = 1.6
const SPECK_OFFSET: float = 2.2
const COLOR_BASE: Color = Color(0.02, 0.03, 0.04, 1.0)

## Vero per la versione ridotta degli effetti.
var reduced_effects: bool = false

var _positions: PackedVector2Array = PackedVector2Array()
var _directions: PackedVector2Array = PackedVector2Array()
var _ages: PackedFloat32Array = PackedFloat32Array()
var _levels: PackedInt32Array = PackedInt32Array()
var _head: int = 0
var _alive: int = 0
var _shown_level: int = 0
var _redraw_clock: float = 0.0
var _accept_count: int = 0
var _bound: ThreatManager


func _init() -> void:
	_positions.resize(CAPACITY)
	_directions.resize(CAPACITY)
	_ages.resize(CAPACITY)
	_ages.fill(INF)
	_levels.resize(CAPACITY)
	set_process(false)


func _process(delta: float) -> void:
	advance(delta)


## Collega le tracce al `ThreatManager`: un segno per ogni `trail_point`. Idempotente.
func bind_threats(manager: ThreatManager) -> void:
	if _bound == manager:
		return
	if _bound != null and _bound.trail_point.is_connected(add_mark):
		_bound.trail_point.disconnect(add_mark)
	_bound = manager
	if manager != null:
		manager.trail_point.connect(add_mark)


## Aggiunge un segno in `world_pos` lungo `direction` per il livello `mark_level`. Con la pool
## piena sostituisce il più vecchio.
func add_mark(world_pos: Vector2, direction: Vector2, mark_level: int) -> void:
	_accept_count += 1
	if reduced_effects and _accept_count % REDUCED_STRIDE != 0:
		return
	_positions[_head] = world_pos
	_directions[_head] = (
		direction.normalized() if direction.length_squared() > 0.0001 else Vector2.RIGHT
	)
	_levels[_head] = mark_level
	_ages[_head] = 0.0
	_head = (_head + 1) % CAPACITY
	_alive = _count_alive()
	set_process(true)


## Livello di cui si mostrano i segni (gli altri restano in pool e svaniscono comunque).
func set_level(new_level: int) -> void:
	_shown_level = new_level
	queue_redraw()


## Toglie tutti i segni (nuova partita, morte).
func clear() -> void:
	_ages.fill(INF)
	_alive = 0
	_head = 0
	queue_redraw()
	set_process(false)


## Invecchia i segni e ridisegna a 4 Hz. Pubblica per i test; `_process` la chiama ogni frame.
func advance(delta: float) -> void:
	if _alive == 0:
		set_process(false)
		return
	var life: float = REDUCED_LIFETIME if reduced_effects else LIFETIME
	var remaining: int = 0
	for i: int in CAPACITY:
		var age: float = _ages[i]
		if age == INF:
			continue
		age += delta
		if age >= life:
			_ages[i] = INF
			continue
		_ages[i] = age
		remaining += 1
	_alive = remaining
	_redraw_clock += delta
	if _redraw_clock >= REDRAW_INTERVAL or remaining == 0:
		_redraw_clock = 0.0
		queue_redraw()


## Segni vivi (di qualunque livello).
func alive_count() -> int:
	return _alive


## Capienza fissa della pool.
func capacity() -> int:
	return CAPACITY


## Segni vivi del livello mostrato.
func visible_count() -> int:
	var count: int = 0
	for i: int in CAPACITY:
		if _ages[i] != INF and _levels[i] == _shown_level:
			count += 1
	return count


## Opacità del segno `index` (0 se non vivo): dissolvenza lineare in uscita, breve in ingresso.
func alpha_of(index: int) -> float:
	var age: float = _ages[index]
	if age == INF:
		return 0.0
	var life: float = REDUCED_LIFETIME if reduced_effects else LIFETIME
	var fade_out: float = clampf(1.0 - age / life, 0.0, 1.0)
	var fade_in: float = clampf(age / FADE_IN, 0.0, 1.0)
	var peak: float = MAX_ALPHA * (REDUCED_ALPHA_SCALE if reduced_effects else 1.0)
	return peak * fade_out * fade_in


func _count_alive() -> int:
	var count: int = 0
	for i: int in CAPACITY:
		if _ages[i] != INF:
			count += 1
	return count


func _draw() -> void:
	for i: int in CAPACITY:
		if _ages[i] == INF or _levels[i] != _shown_level:
			continue
		var alpha: float = alpha_of(i)
		if alpha <= 0.01:
			continue
		var color: Color = Color(COLOR_BASE.r, COLOR_BASE.g, COLOR_BASE.b, alpha)
		var center: Vector2 = _positions[i]
		var along: Vector2 = _directions[i] * HALF_LENGTH
		var side: Vector2 = Vector2(-_directions[i].y, _directions[i].x)
		draw_line(center - along, center + along, color, 1.5)
		# Il puntino cambia lato in modo irregolare (dall'indice), senza ritmo riconoscibile.
		var sign_side: float = 1.0 if (i * 7 + int(center.x)) % 3 != 0 else -1.0
		draw_rect(
			Rect2(center + side * SPECK_OFFSET * sign_side - Vector2(0.5, 0.5), Vector2(1.0, 1.0)),
			color
		)
