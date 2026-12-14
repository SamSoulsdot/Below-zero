class_name BackpackStore
extends RefCounted
## Zaini lasciati alla morte (C-18): uno per morte, mai uniti.
##
## Record: id progressivo, cella, livello (0 = superficie/legacy), contenuto (item → quantità),
## numero d'ordine di morte.
## Uno zaino il cui contenuto diventa vuoto viene rimosso. Serializzazione canonica.

## id → { "cell": Vector2i, "level": int, "contents": Dictionary, "order": int }
var _records: Dictionary[int, Dictionary] = {}
var _next_id: int = 1
var _next_order: int = 1
var _dirty: bool = false


## Lascia uno zaino in `cell` sul livello `level`. Restituisce l'id, o -1 se il contenuto è
## vuoto o il livello è negativo.
func drop(cell: Vector2i, contents: Dictionary, level: int = 0) -> int:
	if level < 0:
		return -1
	var clean: Dictionary = _clean(contents)
	if clean.is_empty():
		return -1
	var id: int = _next_id
	_next_id += 1
	_records[id] = {"cell": cell, "level": level, "contents": clean, "order": _next_order}
	_next_order += 1
	_dirty = true
	return id


## Id dello zaino più vecchio nella cella, o -1.
func at(cell: Vector2i) -> int:
	for id: int in ids():
		if _records[id]["cell"] == cell:
			return id
	return -1


func get_contents(id: int) -> Dictionary:
	if not _records.has(id):
		return {}
	var contents: Dictionary = _records[id]["contents"]
	return contents.duplicate()


## Sostituisce il contenuto; se diventa vuoto lo zaino viene rimosso.
func set_contents(id: int, contents: Dictionary) -> void:
	if not _records.has(id):
		return
	var clean: Dictionary = _clean(contents)
	if clean.is_empty():
		remove(id)
		return
	_records[id]["contents"] = clean
	_dirty = true


func remove(id: int) -> void:
	if _records.erase(id):
		_dirty = true


## Id in ordine crescente.
func ids() -> Array[int]:
	var out: Array[int] = []
	for id: int in _records:
		out.append(id)
	out.sort()
	return out


func cell_of(id: int) -> Vector2i:
	if not _records.has(id):
		return Vector2i(-1, -1)
	return _records[id]["cell"]


## Livello dello zaino (0 se l'id non esiste).
func level_of(id: int) -> int:
	if not _records.has(id):
		return 0
	return _records[id]["level"]


## Livello più alto tra gli zaini (0 se non ce ne sono).
func max_level() -> int:
	var highest: int = 0
	for id: int in _records:
		highest = maxi(highest, _records[id]["level"])
	return highest


## Numero d'ordine di morte dello zaino (0 se l'id non esiste).
func order_of(id: int) -> int:
	if not _records.has(id):
		return 0
	return _records[id]["order"]


func count() -> int:
	return _records.size()


func is_dirty() -> bool:
	return _dirty


func mark_clean() -> void:
	_dirty = false


## Forma canonica: [next_id, next_order, n, poi per ciascuno (id crescente):
## id, order, [level,] cell.x, cell.y, n_righe, (item, qty)* con item crescente].
## `with_levels` = false produce la forma del formato di salvataggio 2 (senza livello).
func to_packed(with_levels: bool = false) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array([_next_id, _next_order, _records.size()])
	for id: int in ids():
		var rec: Dictionary = _records[id]
		var cell: Vector2i = rec["cell"]
		var contents: Dictionary = rec["contents"]
		var items: Array = contents.keys()
		items.sort()
		out.append(id)
		out.append(rec["order"])
		if with_levels:
			out.append(rec["level"])
		out.append(cell.x)
		out.append(cell.y)
		out.append(items.size())
		for item: int in items:
			out.append(item)
			out.append(contents[item])
	return out


## Ricostruisce da `to_packed(with_levels)`; null se incoerente. Senza `with_levels`
## (dati del formato 2) ogni zaino ha livello 0.
static func from_packed(data: PackedInt32Array, with_levels: bool = false) -> BackpackStore:
	if data.size() < 3:
		return null
	var store: BackpackStore = BackpackStore.new()
	store._next_id = data[0]
	store._next_order = data[1]
	var n: int = data[2]
	if store._next_id < 1 or store._next_order < 1 or n < 0:
		return null
	var pos: int = 3
	for _i: int in n:
		pos = store._read_record(data, pos, with_levels)
		if pos < 0:
			return null
	if pos != data.size():
		return null
	return store


## Legge un record da `pos`; restituisce la posizione successiva o -1 se incoerente.
func _read_record(data: PackedInt32Array, start: int, with_levels: bool) -> int:
	var head: int = 6 if with_levels else 5
	if start + head > data.size():
		return -1
	var id: int = data[start]
	var order: int = data[start + 1]
	var level: int = data[start + 2] if with_levels else 0
	var offset: int = start + (3 if with_levels else 2)
	var cell: Vector2i = Vector2i(data[offset], data[offset + 1])
	var rows: int = data[offset + 2]
	var pos: int = start + head
	var last_id: int = 0 if _records.is_empty() else ids().back()
	var bad_ids: bool = id <= last_id or id >= _next_id
	var bad_order: bool = order < 1 or order >= _next_order
	if bad_ids or bad_order or level < 0 or rows < 1 or pos + rows * 2 > data.size():
		return -1
	var contents: Dictionary = {}
	var last_item: int = 0
	for _r: int in rows:
		var item: int = data[pos]
		var qty: int = data[pos + 1]
		pos += 2
		if not ItemDefs.is_valid(item) or item <= last_item or qty <= 0:
			return -1
		last_item = item
		contents[item] = qty
	_records[id] = {"cell": cell, "level": level, "contents": contents, "order": order}
	return pos


## Copia ordinata e senza righe non valide o a quantità non positiva.
static func _clean(contents: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var items: Array = contents.keys()
	items.sort()
	for item: int in items:
		var qty: int = contents[item]
		if qty > 0 and ItemDefs.is_valid(item):
			out[item] = qty
	return out
