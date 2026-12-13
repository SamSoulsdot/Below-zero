class_name ChunkData
extends RefCounted
## Dati puri di un chunk 32×32 (TECHNICAL_DESIGN §7.2): nessun nodo, thread-safe.

## Decorazioni (valore di `decor`): 0 nessuna, 1..3 grappoli di cristalli.
const DECOR_NONE: int = 0
const DECOR_CRYSTAL_FIRST: int = 1
const DECOR_CRYSTAL_LAST: int = 3

var key: Vector2i
var terrain: PackedByteArray = PackedByteArray()
var decor: PackedByteArray = PackedByteArray()


func _init(chunk_key: Vector2i = Vector2i.ZERO) -> void:
	key = chunk_key
	var cells: int = WorldParams.CHUNK_SIZE * WorldParams.CHUNK_SIZE
	terrain.resize(cells)
	decor.resize(cells)


## Hash SHA-256 (esadecimale) del contenuto: usato dai test golden e di round-trip.
func content_hash() -> String:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(terrain)
	ctx.update(decor)
	return ctx.finish().hex_encode()


## Numero di celle con il terreno indicato.
func count_terrain(terrain_id: int) -> int:
	var total: int = 0
	for value: int in terrain:
		if value == terrain_id:
			total += 1
	return total
