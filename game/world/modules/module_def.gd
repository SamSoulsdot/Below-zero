class_name ModuleDef
extends RefCounted
## Modulo ambientale autoriale (gen_version >= 4): una piccola mappa di celle che si
## sovrappone alla generazione procedurale attorno a un nodo del piano.
##
## Si definisce come mappa ASCII (vedi `ModuleLibrary`) e si compila una volta sola in
## due `PackedByteArray` (operazioni sul terreno e decorazioni). Nessun nodo, solo dati.
## Dimensioni dispari e ≤ `MAX_SIZE`: il centro del modulo coincide con la cella del nodo.
## Solo specchiatura orizzontale (P-31), mai rotazioni. Solo luoghi fisici e neutri.
##
## Legenda: `#` roccia forzata · `.` aperto forzato · `_` invariato · oggetti di scena su
## cella aperta (`P` palo, `F` telaio, `L` lampada, `C` cassa, `B` barile, `T` carrello,
## `S` stalagmite, `K` rastrelliera, `1` `2` `3` cristalli) · decalcomanie sul pavimento
## (`-` rotaia H, `|` rotaia V, `=` assi, `o` pozzanghera, `~` cavo, `x` fuliggine).
##
## Solo gen_version >= 5 (`OBJECT_GLYPHS`, compilati con `objects_allowed`): oggetti
## interagibili `Q` cassa di rifornimenti, `E` colonnina di carica, `M` armadietto di
## soccorso, `Y` lampada di servizio, `R` reperto, `N` terminale; scenografia `G` grappolo
## di cristalli, `H` colonna di roccia, `W` pila di travi, `V` serbatoio, `A` argano,
## `D` tubature. Come ogni oggetto di scena stanno su una cella con parete SOLIDA a nord.

## Ruoli di assegnazione.
const ROLE_MINOR: int = 0
const ROLE_LANDMARK: int = 1
const ROLE_STATION: int = 2
const ROLE_SHAFT: int = 3
## Tasca di roccia chiusa (nascondiglio, gen_version >= 5): vedi `SecretPlanner`.
const ROLE_SECRET: int = 4
## Tipo di luce distintiva (dei soli landmark).
const LIGHT_NONE: StringName = &""
const LIGHT_AMBER: StringName = &"amber"
const LIGHT_CYAN: StringName = &"cyan"
const LIGHT_MIXED: StringName = &"mixed"
## Operazioni sul terreno (valori di `ops`).
const OP_KEEP: int = 0
const OP_ROCK: int = 1
const OP_OPEN: int = 2
## Lato massimo di un modulo, in celle.
const MAX_SIZE: int = 21
const GLYPH_KEEP: String = "_"
const GLYPH_ROCK: String = "#"
const GLYPH_OPEN: String = "."
## Glifo → codice di decorazione (`ChunkData`); la cella è sempre aperta.
const DECOR_GLYPHS: Dictionary[String, int] = {
	"1": 1,
	"2": 2,
	"3": 3,
	"P": ChunkData.DECOR_TIMBER_POST,
	"F": ChunkData.DECOR_TIMBER_FRAME,
	"L": ChunkData.DECOR_LAMP,
	"C": ChunkData.DECOR_CRATE,
	"B": ChunkData.DECOR_BARREL,
	"T": ChunkData.DECOR_CART,
	"S": ChunkData.DECOR_STALAGMITE,
	"K": ChunkData.DECOR_TOOL_RACK,
	"-": ChunkData.DECOR_RAIL_H,
	"|": ChunkData.DECOR_RAIL_V,
	"=": ChunkData.DECOR_PLANKS,
	"o": ChunkData.DECOR_PUDDLE,
	"~": ChunkData.DECOR_CABLE_H,
	"x": ChunkData.DECOR_SOOT,
}
## Solo gen_version >= 5: glifo → codice di oggetto interagibile o di scenografia.
const OBJECT_GLYPHS: Dictionary[String, int] = {
	"Q": ChunkData.DECOR_SUPPLY_CRATE,
	"E": ChunkData.DECOR_CELL_RACK,
	"M": ChunkData.DECOR_AID_LOCKER,
	"Y": ChunkData.DECOR_SERVICE_LAMP,
	"R": ChunkData.DECOR_FIND,
	"N": ChunkData.DECOR_TERMINAL,
	"G": ChunkData.DECOR_SCENERY_FIRST,
	"H": ChunkData.DECOR_SCENERY_FIRST + 1,
	"W": ChunkData.DECOR_SCENERY_FIRST + 2,
	"V": ChunkData.DECOR_SCENERY_FIRST + 3,
	"A": ChunkData.DECOR_SCENERY_FIRST + 4,
	"D": ChunkData.DECOR_SCENERY_FIRST + 5,
}

var id: StringName = &""
var role: int = ROLE_MINOR
## Tema d'area (`AreaTheme`) della zona in cui il modulo si inserisce.
var theme: int = AreaTheme.NATURAL
var light: StringName = LIGHT_NONE
## Se true il modulo non si specchia mai (disposizione intenzionalmente asimmetrica).
var no_mirror: bool = false
var size: Vector2i = Vector2i.ZERO
## Un valore `OP_*` per cella, riga per riga (non specchiato).
var ops: PackedByteArray = PackedByteArray()
## Un codice di decorazione per cella, riga per riga (non specchiato).
var decor: PackedByteArray = PackedByteArray()


## Compila una mappa ASCII. Restituisce `null` (con errore) se la forma non è valida:
## righe di lunghezza diversa, dimensioni pari o oltre `MAX_SIZE`, glifi sconosciuti. I glifi
## di `OBJECT_GLYPHS` valgono solo con `objects_allowed` (gen >= 5): altrimenti la cella resta
## aperta e vuota (la compilazione per gen 4 non può mai produrre oggetti).
static func compile(
	module_id: StringName,
	module_role: int,
	module_theme: int,
	module_light: StringName,
	mirror_forbidden: bool,
	rows: Array[String],
	objects_allowed: bool = false
) -> ModuleDef:
	var height: int = rows.size()
	var width: int = rows[0].length() if height > 0 else 0
	var valid: bool = width > 0 and width % 2 == 1 and height % 2 == 1
	valid = valid and width <= MAX_SIZE and height <= MAX_SIZE
	if not valid:
		push_error("ModuleDef %s: dimensioni non valide %dx%d" % [module_id, width, height])
		return null
	var def: ModuleDef = ModuleDef.new()
	def.id = module_id
	def.role = module_role
	def.theme = module_theme
	def.light = module_light
	def.no_mirror = mirror_forbidden
	def.size = Vector2i(width, height)
	def.ops.resize(width * height)
	def.decor.resize(width * height)
	for y: int in height:
		if rows[y].length() != width:
			push_error("ModuleDef %s: la riga %d ha lunghezza diversa" % [module_id, y])
			return null
		for x: int in width:
			if not def._set_glyph(y * width + x, rows[y][x], objects_allowed):
				push_error("ModuleDef %s: glifo '%s' sconosciuto" % [module_id, rows[y][x]])
				return null
	return def


## Cella centrale (coincide con la cella del nodo).
func center() -> Vector2i:
	return size / 2


## Operazione sul terreno alla cella locale `(x, y)` (con specchiatura opzionale).
func op_at(x: int, y: int, mirrored: bool) -> int:
	var lx: int = size.x - 1 - x if mirrored else x
	return ops[y * size.x + lx]


## Decorazione alla cella locale `(x, y)` (con specchiatura opzionale).
func decor_at(x: int, y: int, mirrored: bool) -> int:
	var lx: int = size.x - 1 - x if mirrored else x
	return decor[y * size.x + lx]


## Modulo vuoto (tutto invariato) di dimensioni qualsiasi: serve a comporre a codice i moduli
## dei nascondigli (`SecretPlanner`); si riempie con `set_cell`. Nessun vincolo di forma.
static func blank(
	module_id: StringName, module_role: int, module_theme: int, dims: Vector2i
) -> ModuleDef:
	var def: ModuleDef = ModuleDef.new()
	def.id = module_id
	def.role = module_role
	def.theme = module_theme
	def.no_mirror = true
	def.size = dims
	def.ops.resize(dims.x * dims.y)
	def.decor.resize(dims.x * dims.y)
	return def


## Imposta operazione e decorazione della cella locale `(x, y)` (non specchiata).
func set_cell(x: int, y: int, op: int, code: int = ChunkData.DECOR_NONE) -> void:
	ops[y * size.x + x] = op
	decor[y * size.x + x] = code


## Oggetti interagibili del modulo (codici `DECOR_OBJECT_FIRST..LAST`) come terne locali
## `(x, y, codice)`, non specchiate, riga per riga.
func objects() -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for index: int in decor.size():
		var code: int = decor[index]
		if ChunkData.is_object(code):
			result.append(Vector3i(index % size.x, index / size.x, code))
	return result


## Numero di celle con la decorazione `code` (per i test).
func count_decor(code: int) -> int:
	var total: int = 0
	for value: int in decor:
		if value == code:
			total += 1
	return total


func _set_glyph(index: int, glyph: String, objects_allowed: bool) -> bool:
	if glyph == GLYPH_KEEP:
		return true
	if glyph == GLYPH_ROCK:
		ops[index] = OP_ROCK
		return true
	ops[index] = OP_OPEN
	if glyph == GLYPH_OPEN:
		return true
	if DECOR_GLYPHS.has(glyph):
		decor[index] = DECOR_GLYPHS[glyph]
		return true
	if OBJECT_GLYPHS.has(glyph):
		if objects_allowed:
			decor[index] = OBJECT_GLYPHS[glyph]
		return true
	return false
