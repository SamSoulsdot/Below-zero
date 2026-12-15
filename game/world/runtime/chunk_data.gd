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
## Oggetti interagibili (gen_version >= 5): stessi vincoli degli oggetti di scena (addossati a
## una parete solida a nord) ma con funzione di gioco. Lo stato «usato» è un delta persistente
## che sostituisce il codice con la variante `code + OBJECT_USED_OFFSET`.
const DECOR_SUPPLY_CRATE: int = 12
const DECOR_CELL_RACK: int = 13
const DECOR_AID_LOCKER: int = 14
const DECOR_SERVICE_LAMP: int = 15
const DECOR_FIND: int = 16
const DECOR_TERMINAL: int = 17
const DECOR_OBJECT_FIRST: int = 12
const DECOR_OBJECT_LAST: int = 17
const OBJECT_USED_OFFSET: int = 32
## Varianti «usate» (44..49): cassa aperta, colonnina scarica, armadietto vuoto, lampada accesa
## (rifugio), reperto raccolto (nessuno sprite), terminale (sempre uguale, mai usato).
const DECOR_USED_FIRST: int = 44
const DECOR_USED_LAST: int = 49
## Scenografia aggiuntiva (gen_version >= 5): solo visiva, stessa regola della parete a nord.
const DECOR_SCENERY_FIRST: int = 18
const DECOR_SCENERY_LAST: int = 23
const DECOR_PROP_FIRST: int = 4
const DECOR_PROP_LAST: int = 23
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


## True se il codice è un oggetto interagibile non ancora usato.
static func is_object(code: int) -> bool:
	return code >= DECOR_OBJECT_FIRST and code <= DECOR_OBJECT_LAST


## True se il codice è la variante «usata» di un oggetto.
static func is_used_object(code: int) -> bool:
	return code >= DECOR_USED_FIRST and code <= DECOR_USED_LAST


## Codice «usato» di un oggetto (0 se `code` non è un oggetto).
static func used_variant(code: int) -> int:
	return code + OBJECT_USED_OFFSET if is_object(code) else DECOR_NONE
