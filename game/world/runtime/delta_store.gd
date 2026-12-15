class_name DeltaStore
extends RefCounted
## Differenze rispetto al mondo generato (TECHNICAL_DESIGN §8): solo ciò che cambia.
##
## Il mondo effettivo è `genera(seed, gen_version, chunk) ⊕ delta(chunk)`.
## Scavare 100 celle produce 100 voci. La serializzazione è canonica (ordinata),
## così lo stesso insieme di modifiche dà sempre gli stessi byte.

## chunk → { indice di cella nel chunk → nuovo terreno }
var _changes: Dictionary[Vector2i, Dictionary] = {}
## chunk → { indice di cella nel chunk → nuovo valore di giacimento }
var _deposit_changes: Dictionary[Vector2i, Dictionary] = {}
## chunk → { indice di cella nel chunk → nuovo codice di decorazione } (oggetti usati)
var _decor_changes: Dictionary[Vector2i, Dictionary] = {}
var _dirty: bool = false


## Registra che la cella `cell` ora ha il terreno `terrain`.
func record(cell: Vector2i, terrain: int) -> void:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not _changes.has(key):
		_changes[key] = {}
	var chunk_changes: Dictionary = _changes[key]
	chunk_changes[WorldParams.local_index(cell)] = terrain
	_dirty = true


## Registra il nuovo codice di decorazione della cella (stato «usato» di un oggetto).
func record_decor(cell: Vector2i, code: int) -> void:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not _decor_changes.has(key):
		_decor_changes[key] = {}
	var chunk_changes: Dictionary = _decor_changes[key]
	chunk_changes[WorldParams.local_index(cell)] = code
	_dirty = true


## Codici di decorazione modificati del chunk: { indice → codice }.
func decor_changes_for(key: Vector2i) -> Dictionary:
	if _decor_changes.has(key):
		return _decor_changes[key]
	return {}


## Chiavi dei chunk con oggetti il cui stato è cambiato.
func decor_chunks() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for key: Vector2i in _decor_changes:
		out.append(key)
	return out


## Numero di oggetti il cui stato è cambiato.
func decor_count() -> int:
	var total: int = 0
	for key: Vector2i in _decor_changes:
		total += _decor_changes[key].size()
	return total


## Forma canonica delle decorazioni modificate: quartine come `to_packed`.
func decor_to_packed() -> PackedInt32Array:
	return _pack(_decor_changes)


## Carica le decorazioni da `decor_to_packed()`. False se i dati sono incoerenti (nulla cambia).
func load_decor(data: PackedInt32Array) -> bool:
	if data.size() % 4 != 0:
		return false
	var cells: int = WorldParams.CHUNK_SIZE * WorldParams.CHUNK_SIZE
	var loaded: Dictionary[Vector2i, Dictionary] = {}
	for i: int in range(0, data.size(), 4):
		var key: Vector2i = Vector2i(data[i], data[i + 1])
		var index: int = data[i + 2]
		var code: int = data[i + 3]
		if index < 0 or index >= cells or not WorldParams.chunk_in_section(key):
			return false
		if not ChunkData.is_used_object(code):
			return false
		if not loaded.has(key):
			loaded[key] = {}
		loaded[key][index] = code
	_decor_changes = loaded
	return true


## Registra il nuovo valore del giacimento della cella (colpi rimasti o esaurito).
func record_deposit(cell: Vector2i, value: int) -> void:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not _deposit_changes.has(key):
		_deposit_changes[key] = {}
	var chunk_changes: Dictionary = _deposit_changes[key]
	chunk_changes[WorldParams.local_index(cell)] = value
	_dirty = true


## Modifiche ai giacimenti di un chunk: `{ indice → valore }`.
func deposit_changes_for(key: Vector2i) -> Dictionary:
	if _deposit_changes.has(key):
		return _deposit_changes[key]
	return {}


## Numero di giacimenti modificati.
func deposit_count() -> int:
	var total: int = 0
	for key: Vector2i in _deposit_changes:
		total += _deposit_changes[key].size()
	return total


## Modifiche di un chunk: `{ indice → terreno }` (vuoto se non ce ne sono).
func changes_for(key: Vector2i) -> Dictionary:
	if _changes.has(key):
		return _changes[key]
	return {}


## Numero totale di celle modificate.
func count() -> int:
	var total: int = 0
	for key: Vector2i in _changes:
		total += _changes[key].size()
	return total


func is_dirty() -> bool:
	return _dirty


func mark_clean() -> void:
	_dirty = false


## Forma serializzabile canonica: quartine `(chunk_x, chunk_y, indice, terreno)` ordinate.
func to_packed() -> PackedInt32Array:
	return _pack(_changes)


static func _pack(changes: Dictionary[Vector2i, Dictionary]) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var keys: Array[Vector2i] = changes.keys()
	keys.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x),
	)
	for key: Vector2i in keys:
		var chunk_changes: Dictionary = changes[key]
		var indices: Array = chunk_changes.keys()
		indices.sort()
		for index: int in indices:
			out.append(key.x)
			out.append(key.y)
			out.append(index)
			out.append(chunk_changes[index])
	return out


## Forma canonica dei giacimenti modificati: quartine come `to_packed`.
func deposits_to_packed() -> PackedInt32Array:
	return _pack(_deposit_changes)


## Carica i giacimenti da `deposits_to_packed()`. False se i dati sono incoerenti.
func load_deposits(data: PackedInt32Array) -> bool:
	if data.size() % 4 != 0:
		return false
	var cells: int = WorldParams.CHUNK_SIZE * WorldParams.CHUNK_SIZE
	var loaded: Dictionary[Vector2i, Dictionary] = {}
	for i: int in range(0, data.size(), 4):
		var key: Vector2i = Vector2i(data[i], data[i + 1])
		var index: int = data[i + 2]
		var value: int = data[i + 3]
		var value_ok: bool = (
			(value >= 0 and value <= ChunkData.DEPOSIT_MAX_HITS)
			or value == ChunkData.DEPOSIT_EXHAUSTED
		)
		if index < 0 or index >= cells or not value_ok or not WorldParams.chunk_in_section(key):
			return false
		if not loaded.has(key):
			loaded[key] = {}
		loaded[key][index] = value
	_deposit_changes = loaded
	return true


## Ricostruisce lo store da `to_packed()`. Restituisce null se i dati sono incoerenti.
static func from_packed(data: PackedInt32Array) -> DeltaStore:
	if data.size() % 4 != 0:
		return null
	var store: DeltaStore = DeltaStore.new()
	var cells: int = WorldParams.CHUNK_SIZE * WorldParams.CHUNK_SIZE
	for i: int in range(0, data.size(), 4):
		var index: int = data[i + 2]
		var terrain: int = data[i + 3]
		var key: Vector2i = Vector2i(data[i], data[i + 1])
		var terrain_valid: bool = terrain >= Terrain.OPEN and terrain <= Terrain.LAST
		# Il bedrock non è mai una modifica valida (si otterrebbe uno spawn sigillato).
		if index < 0 or index >= cells or not terrain_valid or terrain == Terrain.BEDROCK:
			return null
		if not WorldParams.chunk_in_section(key):
			return null
		if not store._changes.has(key):
			store._changes[key] = {}
		var chunk_changes: Dictionary = store._changes[key]
		chunk_changes[index] = terrain
	return store
