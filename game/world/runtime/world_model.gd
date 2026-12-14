class_name WorldModel
extends RefCounted
## Il mondo come dato puro: seed, disposizione, chunk generati e modifiche.
##
## Nessun nodo: si può usare e testare headless. Le viste (`ChunkManager`) leggono
## da qui. Il terreno di una cella è `generato ⊕ delta`; i chunk si generano alla
## prima richiesta e restano in cache (la sezione di M1 è piccola).

signal cell_changed(cell: Vector2i, terrain: int)

var world_seed: int
var layout: WorldLayout
var deltas: DeltaStore = DeltaStore.new()

var _chunks: Dictionary[Vector2i, ChunkData] = {}


func _init(seed_value: int = WorldParams.DEFAULT_SEED) -> void:
	world_seed = seed_value & Rng.MASK32
	layout = WorldLayout.new(world_seed)


## Chunk `key` con le modifiche applicate (generato e messo in cache se serve).
func get_chunk(key: Vector2i) -> ChunkData:
	if _chunks.has(key):
		return _chunks[key]
	var data: ChunkData = ChunkGenerator.generate(layout, key)
	var changes: Dictionary = deltas.changes_for(key)
	for index: int in changes:
		data.terrain[index] = changes[index]
	var deposit_changes: Dictionary = deltas.deposit_changes_for(key)
	for index: int in deposit_changes:
		data.deposit[index] = deposit_changes[index]
	_chunks[key] = data
	return data


## Terreno della cella (roccia di confine fuori dalla sezione).
func terrain_at(cell: Vector2i) -> int:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return Terrain.BEDROCK
	return get_chunk(key).terrain[WorldParams.local_index(cell)]


func is_solid(cell: Vector2i) -> bool:
	return Terrain.is_solid(terrain_at(cell))


## Decorazione della cella (0 se nessuna).
func decor_at(cell: Vector2i) -> int:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return ChunkData.DECOR_NONE
	return get_chunk(key).decor[WorldParams.local_index(cell)]


## Giacimento della cella: 0 nessuno, colpi rimasti, o `ChunkData.DEPOSIT_EXHAUSTED`.
func deposit_at(cell: Vector2i) -> int:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return ChunkData.DEPOSIT_NONE
	return get_chunk(key).deposit[WorldParams.local_index(cell)]


## True se la cella contiene un giacimento ancora sfruttabile (non esaurito).
func has_intact_deposit(cell: Vector2i) -> bool:
	var value: int = deposit_at(cell)
	return value > ChunkData.DEPOSIT_NONE and value <= ChunkData.DEPOSIT_MAX_HITS


## Imposta lo stato del giacimento (colpi rimasti o esaurito) e lo registra nel delta.
func set_deposit(cell: Vector2i, value: int) -> void:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return
	get_chunk(key).deposit[WorldParams.local_index(cell)] = value
	deltas.record_deposit(cell, value)
	cell_changed.emit(cell, terrain_at(cell))


## True se la cella è in geologia fragile (rischio di crollo).
func is_fragile(cell: Vector2i) -> bool:
	return FragileZones.is_fragile(layout, cell)


## Scava una cella di roccia diggabile: diventa detriti, registra il delta. False se non scavabile.
func dig(cell: Vector2i) -> bool:
	if not Terrain.is_diggable(terrain_at(cell)):
		return false
	set_terrain(cell, Terrain.RUBBLE)
	return true


## Imposta il terreno di una cella e registra la differenza (per salvataggi e viste).
func set_terrain(cell: Vector2i, terrain: int) -> void:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return
	get_chunk(key).terrain[WorldParams.local_index(cell)] = terrain
	deltas.record(cell, terrain)
	cell_changed.emit(cell, terrain)


## Sostituisce lo store delle modifiche (caricamento) e scarta i chunk in cache.
func load_deltas(store: DeltaStore) -> void:
	deltas = store
	_chunks.clear()


## Posizione di partenza del giocatore (piedi), in pixel.
func spawn_position() -> Vector2:
	return WorldParams.cell_center(layout.spawn_cell)
