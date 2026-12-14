class_name MapMemory
extends RefCounted
## Memoria della mappa: le celle che il giocatore ha VISTO, per livello (TECHNICAL_DESIGN §11).
##
## Quattro categorie a 2 bit per cella (sconosciuto, parete, aperto, speciale = pozzo o
## stazione). `reveal` usa la linea di vista a raggi (Bresenham, solo interi) entro un
## raggio di poche celle e si chiama al cambio di cella del giocatore. Una cella cambiata
## dopo essere stata vista resta com'era nello snapshot finché non la si rivede (P-10);
## i collegamenti verticali e la stazione sono invece sempre accurati, perché la vista li
## disegna dal modello e non da questa memoria.
##
## Una cella = un pixel di `level_image`. L'immagine viene aggiornata in modo incrementale
## (solo le celle cambiate e i loro vicini) la prima volta che la si richiede dopo una
## modifica; la vista confronta `revision(level)` per sapere se ricaricare la texture.

const UNKNOWN: int = 0
const WALL: int = 1
const OPEN: int = 2
const SPECIAL: int = 3

## Raggio predefinito della vista, in celle.
const DEFAULT_RADIUS: int = 9
## Mezza larghezza (Chebyshev) delle zone speciali: pozzo e stazione sono larghi 3 celle.
const SPECIAL_HALF_WIDTH: int = 1
## Oltre questo numero di celle modificate si ricostruisce l'immagine da zero.
const REBUILD_THRESHOLD: int = 2500
const MAX_LEVELS: int = 8

const COLOR_UNKNOWN: Color = Color(0.0, 0.0, 0.0, 0.0)
const COLOR_WALL: Color = Color(0.24, 0.30, 0.42, 1.0)
const COLOR_OPEN: Color = Color(0.58, 0.47, 0.30, 1.0)
const COLOR_SPECIAL: Color = Color(1.0, 0.76, 0.34, 1.0)
## Bordo tratteggiato tra noto e ignoto: celle sconosciute accanto a una cella aperta.
const COLOR_FRONTIER: Color = Color(0.60, 0.70, 0.85, 0.8)

const _NEIGHBORS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const _UNSET: int = 255

var _width: int = WorldParams.SECTION_CELLS.x
var _height: int = WorldParams.SECTION_CELLS.y
## Una categoria per byte e per cella (in RAM); nel salvataggio sono 4 celle per byte.
var _cells: Array[PackedByteArray] = []
var _known: PackedInt32Array = PackedInt32Array()
var _revisions: PackedInt32Array = PackedInt32Array()
var _images: Array[Image] = []
var _image_valid: PackedByteArray = PackedByteArray()
## Indici delle celle cambiate dall'ultimo aggiornamento dell'immagine, per livello.
var _pending: Array[PackedInt32Array] = []
## Cache locale della solidità nella finestra del `reveal` (riusata, nessuna allocazione).
var _solid: PackedByteArray = PackedByteArray()


func _init(level_count: int = 2) -> void:
	var count: int = clampi(level_count, 1, MAX_LEVELS)
	for _z: int in count:
		var cells: PackedByteArray = PackedByteArray()
		cells.resize(_width * _height)
		_cells.append(cells)
		_images.append(null)
		_pending.append(PackedInt32Array())
	_known.resize(count)
	_revisions.resize(count)
	_image_valid.resize(count)


## Numero di livelli della memoria.
func level_count() -> int:
	return _cells.size()


## Rivela le celle in linea di vista entro `radius` celle da `center` sul livello ATTIVO
## di `model`. Restituisce quante celle erano sconosciute e ora sono note. Le celle già
## note vengono riaggiornate (snapshot): una parete scavata e rivista diventa aperta.
func reveal(model: WorldModel, center: Vector2i, radius: int = DEFAULT_RADIUS) -> int:
	var level: int = model.level
	if level < 0 or level >= _cells.size() or radius < 0:
		return 0
	var side: int = radius * 2 + 1
	if _solid.size() != side * side:
		_solid.resize(side * side)
	_solid.fill(_UNSET)
	var shaft: Vector2i = (
		model.layout.shaft_cell if model.layout.has_shaft() else Vector2i(-99, -99)
	)
	var station: Vector2i = model.layout.spawn_cell if level == 0 else Vector2i(-99, -99)
	var limit: int = radius * radius + radius
	var added: int = 0
	for ty: int in range(-radius, radius + 1):
		for tx: int in range(-radius, radius + 1):
			if tx * tx + ty * ty > limit:
				continue
			if not _line_clear(model, center, radius, tx, ty):
				continue
			var cell: Vector2i = center + Vector2i(tx, ty)
			if cell.x < 0 or cell.y < 0 or cell.x >= _width or cell.y >= _height:
				continue
			var category: int = WALL
			if _solid[(ty + radius) * side + tx + radius] == 0:
				category = OPEN
				if _in_zone(cell, shaft) or _in_zone(cell, station):
					category = SPECIAL
			added += _store(level, cell.y * _width + cell.x, category)
	return added


## Categoria registrata per la cella (`UNKNOWN` fuori dalla sezione o dai livelli).
func category_at(level: int, cell: Vector2i) -> int:
	if level < 0 or level >= _cells.size():
		return UNKNOWN
	if cell.x < 0 or cell.y < 0 or cell.x >= _width or cell.y >= _height:
		return UNKNOWN
	return _cells[level][cell.y * _width + cell.x]


## Numero di celle note del livello.
func known_count(level: int) -> int:
	if level < 0 or level >= _known.size():
		return 0
	return _known[level]


## Contatore che cresce a ogni modifica del livello: la vista lo confronta per aggiornare
## la texture solo quando serve.
func revision(level: int) -> int:
	if level < 0 or level >= _revisions.size():
		return 0
	return _revisions[level]


## Immagine RGBA8 del livello, un pixel per cella (sconosciuto trasparente). È sempre la
## stessa istanza, aggiornata in modo incrementale: non modificarla dall'esterno.
func level_image(level: int) -> Image:
	if level < 0 or level >= _cells.size():
		return null
	var pending: PackedInt32Array = _pending[level]
	var image: Image = _images[level]
	if image == null or _image_valid[level] == 0 or pending.size() > REBUILD_THRESHOLD:
		image = _rebuild_image(level)
	elif not pending.is_empty():
		for index: int in pending:
			var x: int = index % _width
			var y: int = index / _width
			image.set_pixel(x, y, _pixel(level, x, y))
			for step: Vector2i in _NEIGHBORS:
				var nx: int = x + step.x
				var ny: int = y + step.y
				if nx >= 0 and ny >= 0 and nx < _width and ny < _height:
					image.set_pixel(nx, ny, _pixel(level, nx, ny))
	_pending[level] = PackedInt32Array()
	return image


## Una voce per livello: 2 bit per cella, 4 celle per byte (la prima cella nei 2 bit bassi).
func to_packed() -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	var total: int = _width * _height
	for level: int in _cells.size():
		var cells: PackedByteArray = _cells[level]
		var packed: PackedByteArray = PackedByteArray()
		packed.resize(_packed_size())
		for i: int in range(0, total, 4):
			packed[i >> 2] = (
				cells[i] | (cells[i + 1] << 2) | (cells[i + 2] << 4) | (cells[i + 3] << 6)
			)
		out.append(packed)
	return out


## Ricostruisce da `to_packed()`. `data` è un valore non fidato (salvataggio): null se non
## è un array di `level_count` PackedByteArray della lunghezza attesa.
static func from_packed(data: Variant, level_count: int) -> MapMemory:
	if level_count < 1 or level_count > MAX_LEVELS or not data is Array:
		return null
	var entries: Array = data
	if entries.size() != level_count:
		return null
	var memory: MapMemory = MapMemory.new(level_count)
	var expected: int = memory._packed_size()
	for level: int in level_count:
		var entry: Variant = entries[level]
		if not entry is PackedByteArray:
			return null
		var bytes: PackedByteArray = entry
		if bytes.size() != expected:
			return null
		memory._unpack_level(level, bytes)
	return memory


## Dimentica tutto.
func clear() -> void:
	for level: int in _cells.size():
		_cells[level].fill(UNKNOWN)
		_known[level] = 0
		_revisions[level] += 1
		_image_valid[level] = 0
		_pending[level] = PackedInt32Array()


func _packed_size() -> int:
	return (_width * _height + 3) / 4


func _unpack_level(level: int, bytes: PackedByteArray) -> void:
	var cells: PackedByteArray = _cells[level]
	var known: int = 0
	for i: int in bytes.size():
		var packed: int = bytes[i]
		for k: int in 4:
			var category: int = (packed >> (k * 2)) & 3
			cells[i * 4 + k] = category
			if category != UNKNOWN:
				known += 1
	_known[level] = known
	_revisions[level] += 1
	_image_valid[level] = 0


## True se la cella è nella zona 3×3 attorno a `anchor`.
func _in_zone(cell: Vector2i, anchor: Vector2i) -> bool:
	var d: Vector2i = cell - anchor
	return maxi(absi(d.x), absi(d.y)) <= SPECIAL_HALF_WIDTH


## Registra la categoria. Restituisce 1 se la cella era sconosciuta.
func _store(level: int, index: int, category: int) -> int:
	var cells: PackedByteArray = _cells[level]
	var old: int = cells[index]
	if old == category:
		return 0
	cells[index] = category
	_revisions[level] += 1
	if _pending[level].size() <= REBUILD_THRESHOLD:
		_pending[level].append(index)
	if old == UNKNOWN:
		_known[level] += 1
		return 1
	return 0


## Linea di vista da (0,0) a (tx,ty) relativi al centro: libera se nessuna cella
## intermedia è solida. L'ultima cella (anche se parete) è visibile.
func _line_clear(model: WorldModel, center: Vector2i, radius: int, tx: int, ty: int) -> bool:
	var side: int = radius * 2 + 1
	var dx: int = absi(tx)
	var dy: int = absi(ty)
	var sx: int = signi(tx)
	var sy: int = signi(ty)
	var err: int = dx - dy
	var x: int = 0
	var y: int = 0
	while x != tx or y != ty:
		var e2: int = err * 2
		if e2 > -dy:
			err -= dy
			x += sx
		if e2 < dx:
			err += dx
			y += sy
		if x == tx and y == ty:
			break
		if _is_solid(model, center, radius, side, x, y):
			return false
	# Registra la solidità del bersaglio per la categoria (calcolata una sola volta).
	_is_solid(model, center, radius, side, tx, ty)
	return true


func _is_solid(model: WorldModel, center: Vector2i, radius: int, side: int, x: int, y: int) -> bool:
	var index: int = (y + radius) * side + x + radius
	var cached: int = _solid[index]
	if cached != _UNSET:
		return cached == 1
	var cell: Vector2i = center + Vector2i(x, y)
	var solid: bool = true
	if cell.x >= 0 and cell.y >= 0 and cell.x < _width and cell.y < _height:
		solid = model.is_solid(cell)
	_solid[index] = 1 if solid else 0
	return solid


func _rebuild_image(level: int) -> Image:
	var image: Image = Image.create_empty(_width, _height, false, Image.FORMAT_RGBA8)
	for y: int in _height:
		for x: int in _width:
			var color: Color = _pixel(level, x, y)
			if color.a > 0.0:
				image.set_pixel(x, y, color)
	_images[level] = image
	_image_valid[level] = 1
	return image


## Colore di una cella: categoria, oppure bordo tratteggiato se è ignota ma accanto a una
## cella aperta (un pixel sì e uno no).
func _pixel(level: int, x: int, y: int) -> Color:
	var cells: PackedByteArray = _cells[level]
	match cells[y * _width + x]:
		WALL:
			return COLOR_WALL
		OPEN:
			return COLOR_OPEN
		SPECIAL:
			return COLOR_SPECIAL
	if (x + y) % 2 != 0:
		return COLOR_UNKNOWN
	for step: Vector2i in _NEIGHBORS:
		var nx: int = x + step.x
		var ny: int = y + step.y
		if nx < 0 or ny < 0 or nx >= _width or ny >= _height:
			continue
		var neighbor: int = cells[ny * _width + nx]
		if neighbor == OPEN or neighbor == SPECIAL:
			return COLOR_FRONTIER
	return COLOR_UNKNOWN
