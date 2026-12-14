class_name DistanceMap
extends RefCounted
## Mappa di distanze (BFS 4-connessa, costo 1) dal bersaglio su una finestra locale
## (TECHNICAL_DESIGN §12.5). Pura e deterministica; la solidità è iniettata.

const DEFAULT_SIZE: int = 64

## Ordine di spareggio: destra, giù, sinistra, su.
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)
]

var _size: int
var _origin: Vector2i = Vector2i.ZERO
var _dist: PackedInt32Array
var _queue: PackedInt32Array


func _init(size: int = DEFAULT_SIZE) -> void:
	_size = maxi(size, 1)
	_dist = PackedInt32Array()
	_dist.resize(_size * _size)
	_dist.fill(-1)
	_queue = PackedInt32Array()
	_queue.resize(_size * _size)


## Ricostruisce la mappa centrata su `target_cell`. `is_solid` è Callable(Vector2i) -> bool.
func rebuild(is_solid: Callable, target_cell: Vector2i) -> void:
	_origin = target_cell - Vector2i(_size / 2, _size / 2)
	_dist.fill(-1)
	var head: int = 0
	var tail: int = 0
	var start: int = (target_cell.y - _origin.y) * _size + (target_cell.x - _origin.x)
	_dist[start] = 0
	_queue[tail] = start
	tail += 1
	while head < tail:
		var index: int = _queue[head]
		head += 1
		var lx: int = index % _size
		var ly: int = index / _size
		var next_d: int = _dist[index] + 1
		for dir: Vector2i in DIRECTIONS:
			var nx: int = lx + dir.x
			var ny: int = ly + dir.y
			if nx < 0 or ny < 0 or nx >= _size or ny >= _size:
				continue
			var n_index: int = ny * _size + nx
			if _dist[n_index] != -1:
				continue
			if is_solid.call(Vector2i(_origin.x + nx, _origin.y + ny)):
				continue
			_dist[n_index] = next_d
			_queue[tail] = n_index
			tail += 1


## Vero se la cella è dentro la finestra.
func contains(cell: Vector2i) -> bool:
	var local: Vector2i = cell - _origin
	return local.x >= 0 and local.y >= 0 and local.x < _size and local.y < _size


## Angolo in alto a sinistra della finestra (coordinate di cella).
func window_origin() -> Vector2i:
	return _origin


## Lato della finestra in celle.
func window_size() -> int:
	return _size


## Distanza in passi dal bersaglio; -1 se fuori finestra o non raggiungibile.
func distance_at(cell: Vector2i) -> int:
	if not contains(cell):
		return -1
	return _dist[(cell.y - _origin.y) * _size + (cell.x - _origin.x)]


## Cella adiacente con distanza minore (spareggio: destra, giù, sinistra, su).
## Restituisce `from` se già sul bersaglio o senza gradiente.
func next_step(from: Vector2i) -> Vector2i:
	var best: int = distance_at(from)
	if best <= 0:
		return from
	var result: Vector2i = from
	for dir: Vector2i in DIRECTIONS:
		var candidate: Vector2i = from + dir
		var d: int = distance_at(candidate)
		if d >= 0 and d < best:
			best = d
			result = candidate
	return result
