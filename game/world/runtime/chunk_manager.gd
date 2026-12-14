class_name ChunkManager
extends Node2D
## Caricamento a anello dei chunk attorno al giocatore (TECHNICAL_DESIGN §4).
##
## Anello di raggio 1 (3×3) richiesto, scarico oltre il raggio 2. Dopo il caricamento
## iniziale sincrono, i chunk mancanti si costruiscono al ritmo di uno per frame per
## non creare picchi. Reagisce a `WorldModel.cell_changed` aggiornando cella e vicine.
## Un solo livello attivo (TECHNICAL_DESIGN §7.6): al cambio di livello tutte le viste
## vengono scaricate; i `ChunkData` restano nella cache del modello.

const LOAD_RADIUS: int = 1
const UNLOAD_RADIUS: int = 2
const BUILDS_PER_FRAME: int = 1

var model: WorldModel

var _entities: Node2D
var _views: Dictionary[Vector2i, ChunkView] = {}
var _focus_chunk: Vector2i = Vector2i(-9999, -9999)
var _queue: Array[Vector2i] = []
var _level: int = 0


## Collega il modello e il nodo (ordinato per y) che ospita i cristalli.
func setup(world_model: WorldModel, entities: Node2D) -> void:
	model = world_model
	_entities = entities
	model.cell_changed.connect(_on_cell_changed)
	model.level_changed.connect(_on_level_changed)
	_level = model.level


## Carica in modo sincrono l'anello attorno a `point` (px, mondo).
func load_around(point: Vector2) -> void:
	_set_focus(point)
	while not _queue.is_empty():
		_build_next()


## Aggiorna il fuoco e costruisce al massimo `BUILDS_PER_FRAME` chunk.
func update_focus(point: Vector2) -> void:
	_set_focus(point)
	for i: int in BUILDS_PER_FRAME:
		if _queue.is_empty():
			break
		_build_next()


## Numero di viste attualmente caricate.
func loaded_count() -> int:
	return _views.size()


## Chunk in coda di costruzione.
func pending_count() -> int:
	return _queue.size()


## Fino a `max_count` cristalli visibili entro `max_distance` da `point`, i più vicini prima.
func nearest_crystals(point: Vector2, max_count: int, max_distance: float) -> PackedVector2Array:
	var found: Array[Vector2] = []
	var limit: float = max_distance * max_distance
	for view: ChunkView in _views.values():
		for crystal: Vector2 in view.crystal_points():
			if crystal.distance_squared_to(point) <= limit:
				found.append(crystal)
	found.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return a.distance_squared_to(point) < b.distance_squared_to(point)
	)
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in mini(max_count, found.size()):
		out.append(found[i])
	return out


## Fino a `count` lampadine di lampade visibili entro `max_range` da `center`, le più vicine
## prima (posizioni in px di mondo; il chiamante vi pone luci ambra).
func nearest_lamps(center: Vector2, count: int, max_range: float) -> PackedVector2Array:
	var found: Array[Vector2] = []
	var limit: float = max_range * max_range
	for view: ChunkView in _views.values():
		for lamp: Vector2 in view.lamp_points():
			if lamp.distance_squared_to(center) <= limit:
				found.append(lamp)
	found.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return a.distance_squared_to(center) < b.distance_squared_to(center)
	)
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in mini(count, found.size()):
		out.append(found[i])
	return out


func _set_focus(point: Vector2) -> void:
	var chunk: Vector2i = WorldParams.chunk_of(WorldParams.cell_of_point(point))
	if chunk == _focus_chunk:
		return
	_focus_chunk = chunk
	for key: Vector2i in _views.keys():
		var distance: int = maxi(absi(key.x - chunk.x), absi(key.y - chunk.y))
		if distance > UNLOAD_RADIUS:
			_views[key].release()
			_views.erase(key)
			EventBus.chunk_unloaded.emit(Vector3i(key.x, key.y, _level))
	_queue.clear()
	for dy: int in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
		for dx: int in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
			var key: Vector2i = chunk + Vector2i(dx, dy)
			if WorldParams.chunk_in_section(key) and not _views.has(key):
				_queue.append(key)
	_queue.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool: return _ring_distance(a) < _ring_distance(b)
	)


func _ring_distance(key: Vector2i) -> int:
	return absi(key.x - _focus_chunk.x) + absi(key.y - _focus_chunk.y)


func _build_next() -> void:
	var key: Vector2i = _queue.pop_front()
	if _views.has(key):
		return
	var view: ChunkView = ChunkView.new()
	add_child(view)
	view.build(model, key, _entities)
	_views[key] = view
	EventBus.chunk_loaded.emit(Vector3i(key.x, key.y, _level))


## Cambio di livello: scarica tutte le viste del livello lasciato (il chiamante ricarica
## l'anello con `load_around` alla nuova posizione).
func _on_level_changed(level: int) -> void:
	for key: Vector2i in _views.keys():
		_views[key].release()
		EventBus.chunk_unloaded.emit(Vector3i(key.x, key.y, _level))
	_views.clear()
	_queue.clear()
	_focus_chunk = Vector2i(-9999, -9999)
	_level = level


func _on_cell_changed(cell: Vector2i, _terrain: int) -> void:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var neighbour: Vector2i = cell + Vector2i(dx, dy)
			var view: ChunkView = _views.get(WorldParams.chunk_of(neighbour))
			if view != null:
				view.update_cell(model, neighbour)
