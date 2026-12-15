class_name ChunkGenerator
extends RefCounted
## Generazione deterministica di un chunk (TECHNICAL_DESIGN §6.4).
##
## `generate(layout, key)` è una funzione pura di `(seed, layout, chunk, gen_version)`:
## il risultato non dipende dall'ordine in cui i chunk vengono richiesti.
## Il terreno si calcola su una cornice di 1 cella attorno al chunk, così le
## decorazioni non dipendono dai chunk vicini.
##
## Con un layout di gen_version 4 (e 5: più oggetti interagibili e nascondigli) i moduli
## ambientali (`ModuleStamper`) si applicano sulla stessa finestra PRIMA di gallerie e pozzo,
## che quindi restano sempre aperti, e le decorazioni seguono tema e moduli (`DecorPainter`).
## Per le versioni 2 e 3 nulla cambia.

const HALO: int = 1
const CAVE_THRESHOLD: int = 143
const CAVE_SCALE_LARGE: int = 20
const CAVE_SCALE_SMALL: int = 9
const HARDNESS_SCALE: int = 28
## Soglie del punteggio di durezza (0..255) per H1, H2, H3; oltre è H4.
const HARDNESS_H1_MAX: int = 92
const HARDNESS_H2_MAX: int = 126
const HARDNESS_H3_MAX: int = 165
const CHAMBER_NOISE_SCALE: int = 5
const CRYSTAL_BASE_PERMILLE: int = 15
const CRYSTAL_CHAMBER_PERMILLE: int = 320
const CRYSTAL_CHAMBER_RADIUS: int = 12
## Giacimenti (B-07, provvisorio): regioni, nuclei e raggi (vedi `_place_deposits`).
const DEPOSIT_REGION: int = 16
const DEPOSIT_REGION_PERCENT: int = 65
const DEPOSIT_RADIUS2_MIN: int = 2
const DEPOSIT_RADIUS2_SPREAD: int = 3
const DEPOSIT_MAX_RADIUS: int = 3
## Numero di colpi di estrazione di un giacimento: MIN..MIN+SPREAD-1.
const DEPOSIT_HITS_MIN: int = 3
const DEPOSIT_HITS_SPREAD: int = 4

const SALT_CAVE_LARGE: int = 0x1001
const SALT_CAVE_SMALL: int = 0x1002
const SALT_HARDNESS: int = 0x1003
const SALT_CHAMBER: int = 0x1004
const SALT_CRYSTAL: int = 0x1005
const SALT_DEPOSIT: int = 0x1007
const SALT_DEPOSIT_HITS: int = 0x1009


## Genera il chunk `key` (le coordinate fuori sezione danno solo roccia di confine). Con
## `with_decor = false` salta decorazioni e giacimenti (basta il terreno: validatore).
static func generate(layout: WorldLayout, key: Vector2i, with_decor: bool = true) -> ChunkData:
	var data: ChunkData = ChunkData.new(key)
	var size: int = WorldParams.CHUNK_SIZE
	if not WorldParams.chunk_in_section(key):
		data.terrain.fill(Terrain.BEDROCK)
		return data
	var origin: Vector2i = key * size
	var side: int = size + 2 * HALO
	var stamps: Array[PackedByteArray] = []
	if layout.has_identity() and not (layout.modules.is_empty() and layout.secrets.is_empty()):
		stamps = ModuleStamper.stamp_window(layout, origin, side, HALO)
	var overlay: PackedByteArray = PackedByteArray() if stamps.is_empty() else stamps[0]
	var halo: PackedByteArray = _base_halo(layout, origin, side, overlay)
	_carve_corridors(layout, halo, origin, side)
	if layout.has_shaft():
		_carve_shaft(layout, halo, origin, side)
	if layout.has_objects() and not stamps.is_empty():
		_restore_object_backing(layout, halo, origin, side, overlay, stamps[1])
	for y: int in size:
		for x: int in size:
			data.terrain[y * size + x] = halo[(y + HALO) * side + (x + HALO)]
	if not with_decor:
		return data
	if layout.has_identity():
		var module_decor: PackedByteArray = PackedByteArray() if stamps.is_empty() else stamps[1]
		_decorate_identity(layout, data, halo, overlay, module_decor, origin)
	else:
		for y: int in size:
			for x: int in size:
				var h_index: int = (y + HALO) * side + (x + HALO)
				if halo[h_index] == Terrain.OPEN and Terrain.is_solid(halo[h_index - side]):
					data.decor[y * size + x] = _crystal_at(layout, origin.x + x, origin.y + y)
	_place_deposits(layout, data, origin)
	return data


## Decorazioni di gen_version 4: i moduli comandano sulle celle che hanno forzato (solo la
## loro decorazione, se valida); altrove vale il tema (`DecorPainter`). Un oggetto di scena
## o un cristallo vale solo con la parete a nord solida; le decalcomanie su ogni cella aperta.
static func _decorate_identity(
	layout: WorldLayout,
	data: ChunkData,
	halo: PackedByteArray,
	overlay: PackedByteArray,
	module_decor: PackedByteArray,
	origin: Vector2i
) -> void:
	var size: int = WorldParams.CHUNK_SIZE
	var side: int = size + 2 * HALO
	for y: int in size:
		for x: int in size:
			var h_index: int = (y + HALO) * side + (x + HALO)
			if halo[h_index] != Terrain.OPEN:
				continue
			var north_solid: bool = Terrain.is_solid(halo[h_index - side])
			var forced: int = 0 if overlay.is_empty() else overlay[h_index] & ModuleStamper.OP_MASK
			var code: int = ChunkData.DECOR_NONE
			if forced != ModuleDef.OP_KEEP:
				code = DecorPainter.valid_code(module_decor[h_index], north_solid)
			else:
				code = DecorPainter.decor_at(layout, origin.x + x, origin.y + y, north_solid)
			data.decor[y * size + x] = code


## Gen_version >= 5: una galleria che passa accanto a un modulo può aprire la parete di roccia
## dietro un oggetto interagibile (che così non avrebbe più la parete a nord). Dopo lo scavo di
## gallerie e pozzo si ripristina la sola cella di roccia a nord di ogni oggetto, se il modulo
## la prevede (mai nella camera di partenza né nel disco del pozzo): una cella di roccia non può
## chiudere una galleria (larghezza >= 5) e il validatore controlla comunque la raggiungibilità.
static func _restore_object_backing(
	layout: WorldLayout,
	halo: PackedByteArray,
	origin: Vector2i,
	side: int,
	overlay: PackedByteArray,
	module_decor: PackedByteArray
) -> void:
	var x0: int = origin.x - HALO
	var y0: int = origin.y - HALO
	for row: int in range(1, side):
		for col: int in side:
			var index: int = row * side + col
			if halo[index] != Terrain.OPEN or not ChunkData.is_object(module_decor[index]):
				continue
			var north: int = index - side
			if halo[north] != Terrain.OPEN:
				continue
			if overlay[north] & ModuleStamper.OP_MASK != ModuleDef.OP_ROCK:
				continue
			var wx: int = x0 + col
			var wy: int = y0 + row - 1
			if _in_start_chamber(layout, wx, wy) or _in_shaft_disc(layout, wx, wy):
				continue
			halo[north] = rock_class_at(layout, wx, wy)


static func _in_shaft_disc(layout: WorldLayout, x: int, y: int) -> bool:
	if not layout.has_shaft():
		return false
	var dx: int = x - layout.shaft_cell.x
	var dy: int = y - layout.shaft_cell.y
	var r: int = WorldLayout.SHAFT_OPEN_RADIUS
	return dx * dx + dy * dy <= r * r


## Giacimenti di materiale (B-07, provvisorio): ogni regione di `DEPOSIT_REGION` celle può
## contenere un nucleo (probabilità `DEPOSIT_REGION_PERCENT`) attorno al quale tutte le celle
## di roccia scavabile entro il raggio formano il giacimento. Il nucleo dipende solo da
## seed e regione, quindi il risultato non dipende dall'ordine dei chunk.
static func _place_deposits(layout: WorldLayout, data: ChunkData, origin: Vector2i) -> void:
	var size: int = WorldParams.CHUNK_SIZE
	var margin: int = DEPOSIT_MAX_RADIUS
	var first: Vector2i = Vector2i(
		_floor_div(origin.x - margin, DEPOSIT_REGION), _floor_div(origin.y - margin, DEPOSIT_REGION)
	)
	var last: Vector2i = Vector2i(
		_floor_div(origin.x + size - 1 + margin, DEPOSIT_REGION),
		_floor_div(origin.y + size - 1 + margin, DEPOSIT_REGION),
	)
	for ry: int in range(first.y, last.y + 1):
		for rx: int in range(first.x, last.x + 1):
			var roll: int = Rng.hash3(layout.world_seed, rx, ry, SALT_DEPOSIT)
			if roll % 100 >= DEPOSIT_REGION_PERCENT:
				continue
			var center: Vector2i = Vector2i(
				rx * DEPOSIT_REGION + (roll >> 8) % DEPOSIT_REGION,
				ry * DEPOSIT_REGION + (roll >> 16) % DEPOSIT_REGION,
			)
			var radius2: int = DEPOSIT_RADIUS2_MIN + (roll >> 24) % DEPOSIT_RADIUS2_SPREAD
			_fill_deposit(layout.world_seed, data, origin, center, radius2)


## Divisione intera per difetto (anche per negativi), senza float.
static func _floor_div(value: int, divisor: int) -> int:
	return (value - posmod(value, divisor)) / divisor


static func _fill_deposit(
	world_seed: int, data: ChunkData, origin: Vector2i, center: Vector2i, radius2: int
) -> void:
	var size: int = WorldParams.CHUNK_SIZE
	for dy: int in range(-DEPOSIT_MAX_RADIUS, DEPOSIT_MAX_RADIUS + 1):
		for dx: int in range(-DEPOSIT_MAX_RADIUS, DEPOSIT_MAX_RADIUS + 1):
			if dx * dx + dy * dy > radius2:
				continue
			var cell: Vector2i = center + Vector2i(dx, dy)
			var lx: int = cell.x - origin.x
			var ly: int = cell.y - origin.y
			if lx < 0 or ly < 0 or lx >= size or ly >= size:
				continue
			var index: int = ly * size + lx
			if not Terrain.is_diggable(data.terrain[index]):
				continue
			var hits: int = Rng.hash3(world_seed, cell.x, cell.y, SALT_DEPOSIT_HITS)
			data.deposit[index] = DEPOSIT_HITS_MIN + hits % DEPOSIT_HITS_SPREAD


## Terreno della finestra (chunk + cornice) prima delle gallerie: roccia, caverne, camere, confine.
## Con `overlay` non vuoto (moduli, una cella per cella della finestra) le celle forzate a
## roccia o ad aperto prevalgono sul rumore; la camera di partenza resta sempre aperta.
static func _base_halo(
	layout: WorldLayout, origin: Vector2i, side: int, overlay: PackedByteArray
) -> PackedByteArray:
	var seed_value: int = layout.world_seed
	var x0: int = origin.x - HALO
	var y0: int = origin.y - HALO
	var large: PackedByteArray = ValueNoise.fill(
		seed_value + SALT_CAVE_LARGE, x0, y0, side, side, CAVE_SCALE_LARGE
	)
	var small: PackedByteArray = ValueNoise.fill(
		seed_value + SALT_CAVE_SMALL, x0, y0, side, side, CAVE_SCALE_SMALL
	)
	var hard: PackedByteArray = ValueNoise.fill(
		seed_value + SALT_HARDNESS, x0, y0, side, side, HARDNESS_SCALE
	)
	var chamber_noise: PackedByteArray = ValueNoise.fill(
		seed_value + SALT_CHAMBER, x0, y0, side, side, CHAMBER_NOISE_SCALE
	)
	var section: Vector2i = WorldParams.SECTION_CELLS
	var ring: int = WorldParams.BEDROCK_RING
	var near: PackedInt32Array = _chambers_near(layout, x0, y0, side)
	var halo: PackedByteArray = PackedByteArray()
	halo.resize(side * side)
	for row: int in side:
		var y: int = y0 + row
		for col: int in side:
			var x: int = x0 + col
			var index: int = row * side + col
			if x < ring or y < ring or x >= section.x - ring or y >= section.y - ring:
				halo[index] = Terrain.BEDROCK
				continue
			var score: int = (hard[index] * 3 + y * 255 / section.y) / 4
			var forced: int = 0 if overlay.is_empty() else overlay[index] & ModuleStamper.OP_MASK
			if forced == ModuleDef.OP_OPEN:
				halo[index] = Terrain.OPEN
			elif forced == ModuleDef.OP_ROCK and not _in_start_chamber(layout, x, y):
				halo[index] = _rock_for_score(score)
			elif _in_chamber(layout, near, x, y, chamber_noise[index]):
				halo[index] = Terrain.OPEN
			elif (large[index] * 5 + small[index] * 3) / 8 > CAVE_THRESHOLD:
				halo[index] = Terrain.OPEN
			else:
				halo[index] = _rock_for_score(score)
	return halo


## True se la cella sta nel disco esatto della camera di partenza (waypoint 0).
static func _in_start_chamber(layout: WorldLayout, x: int, y: int) -> bool:
	var dx: int = x - layout.waypoints[0].x
	var dy: int = y - layout.waypoints[0].y
	var radius: int = layout.chamber_radius[0]
	return dx * dx + dy * dy <= radius * radius


## Roccia (`Terrain.ROCK_H1..H4`) che il rumore assegna alla cella `(x, y)` quando la cella è
## roccia: stessa formula di `_base_halo`, usata per scegliere dove scavare i nascondigli.
static func rock_class_at(layout: WorldLayout, x: int, y: int) -> int:
	var hard: int = ValueNoise.sample(layout.world_seed + SALT_HARDNESS, x, y, HARDNESS_SCALE)
	return _rock_for_score((hard * 3 + y * 255 / WorldParams.SECTION_CELLS.y) / 4)


static func _rock_for_score(score: int) -> int:
	if score < HARDNESS_H1_MAX:
		return Terrain.ROCK_H1
	if score < HARDNESS_H2_MAX:
		return Terrain.ROCK_H2
	if score < HARDNESS_H3_MAX:
		return Terrain.ROCK_H3
	return Terrain.ROCK_H4


## Indici delle camere che possono toccare la finestra (angolo `x0, y0`, lato `side`): le
## altre non cambiano mai `_in_chamber` (la loro distanza supera sempre la portata).
static func _chambers_near(layout: WorldLayout, x0: int, y0: int, side: int) -> PackedInt32Array:
	var near: PackedInt32Array = PackedInt32Array()
	for k: int in layout.waypoints.size():
		var reach: int = layout.chamber_radius[k] + 3
		var w: Vector2i = layout.waypoints[k]
		if w.x + reach < x0 or w.x - reach >= x0 + side:
			continue
		if w.y + reach < y0 or w.y - reach >= y0 + side:
			continue
		near.append(k)
	return near


static func _in_chamber(
	layout: WorldLayout, near: PackedInt32Array, x: int, y: int, noise: int
) -> bool:
	for k: int in near:
		var dx: int = x - layout.waypoints[k].x
		var dy: int = y - layout.waypoints[k].y
		var dist2: int = dx * dx + dy * dy
		var radius: int = layout.chamber_radius[k]
		if k == 0:
			if dist2 <= radius * radius:
				return true
			continue
		var reach: int = radius + 3
		if dist2 > reach * reach:
			continue
		radius += (noise - 128) * 3 / 128
		if dist2 <= radius * radius:
			return true
	return false


static func _carve_corridors(
	layout: WorldLayout,
	halo: PackedByteArray,
	origin: Vector2i,
	side: int,
) -> void:
	var discs: PackedInt32Array = layout.corridor_discs
	var low: Vector2i = origin - Vector2i(HALO, HALO)
	for i: int in range(0, discs.size(), 3):
		var cx: int = discs[i]
		var cy: int = discs[i + 1]
		var r: int = discs[i + 2]
		if cx + r < low.x or cx - r >= low.x + side or cy + r < low.y or cy - r >= low.y + side:
			continue
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if dx * dx + dy * dy > r * r:
					continue
				_open_cell(halo, low, side, cx + dx, cy + dy)


## Disco aperto garantito attorno al pozzo (stessa area su ogni livello).
static func _carve_shaft(
	layout: WorldLayout, halo: PackedByteArray, origin: Vector2i, side: int
) -> void:
	var low: Vector2i = origin - Vector2i(HALO, HALO)
	var r: int = WorldLayout.SHAFT_OPEN_RADIUS
	var center: Vector2i = layout.shaft_cell
	if center.x + r < low.x or center.x - r >= low.x + side:
		return
	if center.y + r < low.y or center.y - r >= low.y + side:
		return
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				_open_cell(halo, low, side, center.x + dx, center.y + dy)


static func _open_cell(halo: PackedByteArray, low: Vector2i, side: int, x: int, y: int) -> void:
	var lx: int = x - low.x
	var ly: int = y - low.y
	if lx < 0 or ly < 0 or lx >= side or ly >= side:
		return
	var ring: int = WorldParams.BEDROCK_RING
	var size: Vector2i = WorldParams.SECTION_CELLS
	if x < ring or y < ring or x >= size.x - ring or y >= size.y - ring:
		return
	halo[ly * side + lx] = Terrain.OPEN


## Decorazione di una cella aperta addossata a una parete a nord (0 = nessuna).
static func _crystal_at(layout: WorldLayout, x: int, y: int) -> int:
	return crystal_at(layout, x, y, CRYSTAL_BASE_PERMILLE)


## Come `_crystal_at` con probabilità di base `base_permille` (per mille) fuori dalle
## camere a cristalli: i temi di gen_version 4 la cambiano (`DecorPainter`).
static func crystal_at(layout: WorldLayout, x: int, y: int, base_permille: int) -> int:
	var permille: int = base_permille
	for k: int in layout.waypoints.size():
		if layout.crystal_chamber[k] == 0:
			continue
		var dx: int = x - layout.waypoints[k].x
		var dy: int = y - layout.waypoints[k].y
		if dx * dx + dy * dy <= CRYSTAL_CHAMBER_RADIUS * CRYSTAL_CHAMBER_RADIUS:
			permille = CRYSTAL_CHAMBER_PERMILLE
			break
	var roll: int = Rng.hash3(layout.world_seed, x, y, SALT_CRYSTAL)
	if roll % 1000 >= permille:
		return ChunkData.DECOR_NONE
	return ChunkData.DECOR_CRYSTAL_FIRST + (roll >> 12) % 3
