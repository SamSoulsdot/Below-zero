class_name ChunkTiler
extends RefCounted
## Scelta delle tessere dell'atlante per una cella (funzioni pure, senza nodi).
##
## Layout di `cave_tiles.png` (16×12 tessere): righe 0–7 pareti (riga = materiale×2 +
## variante, colonna = maschera dei vicini aperti N=1, E=2, S=4, O=8), riga 8 pavimento
## (16 varianti), riga 9 detriti (16 varianti), riga 10 pavimento con occlusione
## ambientale (colonna = maschera dei vicini solidi, stesso ordine).

const ROW_FLOOR: int = 8
const ROW_RUBBLE: int = 9
const ROW_FLOOR_AO: int = 10
## Riga convenzionale (fuori dall'atlante) delle macerie di crollo: tessere di `debris.png`.
const ROW_DEBRIS: int = 100
const DEBRIS_VARIANTS: int = 4
const NO_TILE: Vector2i = Vector2i(-1, -1)
const SALT_VARIANT: int = 0x2001
## Fogli degli sprite verticali 16×24 (props).
const SHEET_NONE: int = -1
const SHEET_CROSTA: int = 0
const SHEET_OBJECTS: int = 1


## Materiale (0 terra … 3 roccia dura) di un tipo di terreno solido.
static func material_of(terrain: int) -> int:
	match terrain:
		Terrain.ROCK_H1:
			return 0
		Terrain.ROCK_H2:
			return 1
		Terrain.ROCK_H3:
			return 2
	return 3


## Maschera 4 bit (N=1, E=2, S=4, O=8) dalle quattro condizioni.
static func mask4(north: bool, east: bool, south: bool, west: bool) -> int:
	return (1 if north else 0) | (2 if east else 0) | (4 if south else 0) | (8 if west else 0)


## Tessera di parete per una cella solida; `open_mask` = vicini aperti.
static func wall_tile(terrain: int, open_mask: int, variant_hash: int) -> Vector2i:
	if terrain == Terrain.DEBRIS:
		return Vector2i(variant_hash % DEBRIS_VARIANTS, ROW_DEBRIS)
	return Vector2i(open_mask, material_of(terrain) * 2 + (variant_hash & 1))


## Tessera di pavimento per una cella aperta; `solid_mask` = vicini solidi.
static func floor_tile(terrain: int, solid_mask: int, variant_hash: int) -> Vector2i:
	if terrain == Terrain.RUBBLE:
		return Vector2i(variant_hash & 15, ROW_RUBBLE)
	if solid_mask == 0:
		return Vector2i(variant_hash & 15, ROW_FLOOR)
	return Vector2i(solid_mask, ROW_FLOOR_AO)


## Hash di variante deterministico per una cella (solo estetica).
static func variant_hash(world_seed: int, cell: Vector2i) -> int:
	return Rng.hash2(world_seed, cell.x, cell.y) >> 8


## Riempie `floor_tiles`/`wall_tiles` (1024 voci, `NO_TILE` se assente) per un chunk.
## `padded` è il terreno con un bordo di 1 cella (34×34), vedi `padded_terrain`.
static func build_chunk(
	world_seed: int,
	key: Vector2i,
	padded: PackedByteArray,
	floor_tiles: PackedVector2Array,
	wall_tiles: PackedVector2Array,
) -> void:
	var side: int = WorldParams.CHUNK_SIZE
	var stride: int = side + 2
	var origin: Vector2i = key * side
	for y: int in side:
		for x: int in side:
			var p: int = (y + 1) * stride + x + 1
			var terrain: int = padded[p]
			var north: bool = Terrain.is_solid(padded[p - stride])
			var east: bool = Terrain.is_solid(padded[p + 1])
			var south: bool = Terrain.is_solid(padded[p + stride])
			var west: bool = Terrain.is_solid(padded[p - 1])
			var hash_value: int = variant_hash(world_seed, origin + Vector2i(x, y))
			var index: int = y * side + x
			if Terrain.is_solid(terrain):
				wall_tiles[index] = Vector2(
					wall_tile(terrain, mask4(not north, not east, not south, not west), hash_value)
				)
				floor_tiles[index] = Vector2(NO_TILE)
			else:
				floor_tiles[index] = Vector2(
					floor_tile(terrain, mask4(north, east, south, west), hash_value)
				)
				wall_tiles[index] = Vector2(NO_TILE)


## Terreno del chunk con bordo di 1 cella dai chunk vicini (34×34, bedrock fuori sezione).
static func padded_terrain(world: WorldModel, key: Vector2i) -> PackedByteArray:
	var side: int = WorldParams.CHUNK_SIZE
	var stride: int = side + 2
	var out: PackedByteArray = PackedByteArray()
	out.resize(stride * stride)
	out.fill(Terrain.BEDROCK)
	var origin: Vector2i = key * side
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var neighbour: Vector2i = key + Vector2i(dx, dy)
			if not WorldParams.chunk_in_section(neighbour):
				continue
			var terrain: PackedByteArray = world.get_chunk(neighbour).terrain
			var from_origin: Vector2i = neighbour * side
			for ly: int in side:
				var gy: int = from_origin.y + ly - origin.y + 1
				if gy < 0 or gy >= stride:
					continue
				for lx: int in side:
					var gx: int = from_origin.x + lx - origin.x + 1
					if gx < 0 or gx >= stride:
						continue
					out[gy * stride + gx] = terrain[ly * side + lx]
	return out


## Tessere di una singola cella (per gli aggiornamenti dopo uno scavo).
## Restituisce `{floor: Vector2i, wall: Vector2i}` con `NO_TILE` dove assente.
static func tiles_for_cell(world: WorldModel, cell: Vector2i) -> Dictionary:
	var terrain: int = world.terrain_at(cell)
	var north: bool = world.is_solid(cell + Vector2i.UP)
	var east: bool = world.is_solid(cell + Vector2i.RIGHT)
	var south: bool = world.is_solid(cell + Vector2i.DOWN)
	var west: bool = world.is_solid(cell + Vector2i.LEFT)
	var hash_value: int = variant_hash(world.world_seed, cell)
	if Terrain.is_solid(terrain):
		return {
			"floor": NO_TILE,
			"wall": wall_tile(terrain, mask4(not north, not east, not south, not west), hash_value),
		}
	return {
		"floor": floor_tile(terrain, mask4(north, east, south, west), hash_value),
		"wall": NO_TILE,
	}


## Tessera del giacimento in `deposits.png` (4 colonne × 2 righe): riga 0 intatto, riga 1
## esaurito (roccia sterile). `NO_TILE` se la cella non ha giacimento.
static func deposit_tile(deposit_value: int, variant_hash: int) -> Vector2i:
	if deposit_value == ChunkData.DEPOSIT_NONE:
		return NO_TILE
	var row: int = 1 if deposit_value == ChunkData.DEPOSIT_EXHAUSTED else 0
	return Vector2i(variant_hash % 4, row)


## Foglio di sprite di un codice `decor`: `SHEET_CROSTA` (`props_crosta.png`, codici 4..11),
## `SHEET_OBJECTS` (`props_objects.png`, codici 12..23 e varianti usate 44..47, 49) o `SHEET_NONE`
## (nessuno sprite: anche il reperto raccolto, 48).
static func prop_sheet(code: int) -> int:
	if code >= ChunkData.DECOR_PROP_FIRST and code <= ChunkData.DECOR_TOOL_RACK:
		return SHEET_CROSTA
	if code >= ChunkData.DECOR_OBJECT_FIRST and code <= ChunkData.DECOR_PROP_LAST:
		return SHEET_OBJECTS
	if code == ChunkData.used_variant(ChunkData.DECOR_FIND):
		return SHEET_NONE
	if ChunkData.is_used_object(code):
		return SHEET_OBJECTS
	return SHEET_NONE


## Tessera dello sprite (colonna, riga) nel foglio di `prop_sheet(code)`; `NO_TILE` se il codice
## non ha sprite. Crosta: colonna = codice - 4, riga = variante A/B. Oggetti: colonna = codice - 12;
## riga 0 = intatto (scenografia 18..23: variante A), riga 1 = «usato» (scenografia: variante B).
static func prop_tile(code: int, variant_hash: int) -> Vector2i:
	var sheet: int = prop_sheet(code)
	if sheet == SHEET_CROSTA:
		return Vector2i(code - ChunkData.DECOR_PROP_FIRST, (variant_hash >> 1) & 1)
	if sheet != SHEET_OBJECTS:
		return NO_TILE
	if ChunkData.is_used_object(code):
		var base: int = code - ChunkData.OBJECT_USED_OFFSET
		return Vector2i(
			base - ChunkData.DECOR_OBJECT_FIRST, 0 if base == ChunkData.DECOR_TERMINAL else 1
		)
	var column: int = code - ChunkData.DECOR_OBJECT_FIRST
	if code <= ChunkData.DECOR_OBJECT_LAST:
		return Vector2i(column, 0)
	return Vector2i(column, (variant_hash >> 1) & 1)


## Tessera dello strato luminoso (`props_objects_glow.png`, stessa geometria del foglio oggetti):
## spie, schermo, brillio, cristalli. `NO_TILE` se il codice non ha parti emissive.
static func glow_tile(code: int, variant_hash: int) -> Vector2i:
	var base: int = code - ChunkData.OBJECT_USED_OFFSET if ChunkData.is_used_object(code) else code
	var terminal_always_lit: bool = base == ChunkData.DECOR_TERMINAL
	var lit_object: bool = code == ChunkData.DECOR_CELL_RACK or code == ChunkData.DECOR_FIND
	var scenery_crystals: bool = code == ChunkData.DECOR_SCENERY_FIRST
	if terminal_always_lit or lit_object or scenery_crystals:
		return prop_tile(code, variant_hash)
	return NO_TILE


## Vero se lo sprite è una lampada accesa (disegnata non illuminata e con luce ambra):
## lampada da cantiere (6) o lampada di servizio accesa (47).
static func is_lit_lamp(code: int) -> bool:
	return code == ChunkData.DECOR_LAMP or is_refuge_lamp(code)


## Vero per la lampada di servizio accesa (rifugio).
static func is_refuge_lamp(code: int) -> bool:
	return code == ChunkData.used_variant(ChunkData.DECOR_SERVICE_LAMP)


## Tessera della decalcomania (`floor_decals.png`, 6×1) per un codice `decor` 32..37.
static func decal_tile(code: int) -> Vector2i:
	if code < ChunkData.DECOR_FLOOR_FIRST or code > ChunkData.DECOR_FLOOR_LAST:
		return NO_TILE
	return Vector2i(code - ChunkData.DECOR_FLOOR_FIRST, 0)
