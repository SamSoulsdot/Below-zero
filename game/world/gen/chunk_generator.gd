class_name ChunkGenerator
extends RefCounted
## Generazione deterministica di un chunk (TECHNICAL_DESIGN §6.4).
##
## `generate(layout, key)` è una funzione pura di `(seed, layout, chunk, gen_version)`:
## il risultato non dipende dall'ordine in cui i chunk vengono richiesti.
## Il terreno si calcola su una cornice di 1 cella attorno al chunk, così le
## decorazioni non dipendono dai chunk vicini.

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


## Genera il chunk `key` (le coordinate fuori sezione danno solo roccia di confine).
static func generate(layout: WorldLayout, key: Vector2i) -> ChunkData:
	var data: ChunkData = ChunkData.new(key)
	var size: int = WorldParams.CHUNK_SIZE
	if not WorldParams.chunk_in_section(key):
		data.terrain.fill(Terrain.BEDROCK)
		return data
	var origin: Vector2i = key * size
	var side: int = size + 2 * HALO
	var halo: PackedByteArray = _base_halo(layout, origin, side)
	_carve_corridors(layout, halo, origin, side)
	if layout.has_shaft():
		_carve_shaft(layout, halo, origin, side)
	for y: int in size:
		for x: int in size:
			var index: int = y * size + x
			var h_index: int = (y + HALO) * side + (x + HALO)
			data.terrain[index] = halo[h_index]
			if halo[h_index] == Terrain.OPEN and Terrain.is_solid(halo[h_index - side]):
				data.decor[index] = _crystal_at(layout, origin.x + x, origin.y + y)
	_place_deposits(layout, data, origin)
	return data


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
static func _base_halo(layout: WorldLayout, origin: Vector2i, side: int) -> PackedByteArray:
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
			if _in_chamber(layout, x, y, chamber_noise[index]):
				halo[index] = Terrain.OPEN
			elif (large[index] * 5 + small[index] * 3) / 8 > CAVE_THRESHOLD:
				halo[index] = Terrain.OPEN
			else:
				var score: int = (hard[index] * 3 + y * 255 / section.y) / 4
				halo[index] = _rock_for_score(score)
	return halo


static func _rock_for_score(score: int) -> int:
	if score < HARDNESS_H1_MAX:
		return Terrain.ROCK_H1
	if score < HARDNESS_H2_MAX:
		return Terrain.ROCK_H2
	if score < HARDNESS_H3_MAX:
		return Terrain.ROCK_H3
	return Terrain.ROCK_H4


static func _in_chamber(layout: WorldLayout, x: int, y: int, noise: int) -> bool:
	for k: int in layout.waypoints.size():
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
	var permille: int = CRYSTAL_BASE_PERMILLE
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
