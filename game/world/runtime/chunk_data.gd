class_name ChunkData
extends RefCounted
## Dati puri di un chunk 32×32 (TECHNICAL_DESIGN §7.2): nessun nodo, thread-safe.

## Decorazioni (valore di `decor`): 0 nessuna, 1..3 grappoli di cristalli.
const DECOR_NONE: int = 0
const DECOR_CRYSTAL_FIRST: int = 1
const DECOR_CRYSTAL_LAST: int = 3
## Oggetti di scena (gen_version >= 4): sprite addossati alla parete a nord di una cella
## aperta, come i cristalli. Solo visivi (nessuna collisione). Identità della Crosta (ART §8.1).
const DECOR_TIMBER_POST: int = 4
const DECOR_TIMBER_FRAME: int = 5
## Lampada da cantiere: sprite + luce ambra.
const DECOR_LAMP: int = 6
const DECOR_CRATE: int = 7
const DECOR_BARREL: int = 8
const DECOR_CART: int = 9
const DECOR_STALAGMITE: int = 10
const DECOR_TOOL_RACK: int = 11
const DECOR_PROP_FIRST: int = 4
const DECOR_PROP_LAST: int = 11
## Decalcomanie sul pavimento (gen_version >= 4): tessere 16×16 sovrapposte al pavimento.
const DECOR_RAIL_H: int = 32
const DECOR_RAIL_V: int = 33
const DECOR_PLANKS: int = 34
const DECOR_PUDDLE: int = 35
const DECOR_CABLE_H: int = 36
const DECOR_SOOT: int = 37
const DECOR_FLOOR_FIRST: int = 32
const DECOR_FLOOR_LAST: int = 37

## Giacimenti (valore di `deposit`, solo su celle solide): 0 nessuno, 1..MAX_HITS colpi
## di estrazione rimasti, `DEPOSIT_EXHAUSTED` = roccia sterile (giacimento esaurito).
const DEPOSIT_NONE: int = 0
const DEPOSIT_MAX_HITS: int = 6
const DEPOSIT_EXHAUSTED: int = 100

var key: Vector2i
var terrain: PackedByteArray = PackedByteArray()
var decor: PackedByteArray = PackedByteArray()
var deposit: PackedByteArray = PackedByteArray()


func _init(chunk_key: Vector2i = Vector2i.ZERO) -> void:
	key = chunk_key
	var cells: int = WorldParams.CHUNK_SIZE * WorldParams.CHUNK_SIZE
	terrain.resize(cells)
	decor.resize(cells)
	deposit.resize(cells)


## Hash SHA-256 (esadecimale) del contenuto: usato dai test golden e di round-trip.
func content_hash() -> String:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(terrain)
	ctx.update(decor)
	ctx.update(deposit)
	return ctx.finish().hex_encode()


## Numero di celle con il terreno indicato.
func count_terrain(terrain_id: int) -> int:
	var total: int = 0
	for value: int in terrain:
		if value == terrain_id:
			total += 1
	return total


## Numero di celle con un giacimento (intatto o esaurito).
func count_deposits() -> int:
	var total: int = 0
	for value: int in deposit:
		if value != DEPOSIT_NONE:
			total += 1
	return total
