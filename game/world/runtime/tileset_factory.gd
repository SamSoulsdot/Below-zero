class_name TilesetFactory
extends RefCounted
## Costruisce il TileSet delle tessere (16×16) dall'atlante procedurale del progetto.
##
## Le pareti hanno un occlusore a cella intera (ombre della lampada); pavimenti e
## detriti non occludono. Il TileSet è creato a runtime perché l'atlante è generato
## da codice (P-40) e la sua struttura è definita da `ChunkTiler`.

const ATLAS_PATH: String = "res://assets/art/cave_tiles.png"
const COLUMNS: int = 16
const ROWS: int = 12
const WALL_ROWS: int = 8
## Rientro dell'occlusore sui lati aperti (px): la fascia esterna della parete resta
## illuminabile; sul lato Sud coincide con il fronte di 6 px della vista 3/4.
const INSET_SIDE: float = 4.0
const INSET_SOUTH: float = 6.0

static var _cached: TileSet = null


## TileSet condiviso (creato alla prima richiesta).
static func get_tileset() -> TileSet:
	if _cached == null:
		_cached = _build()
	return _cached


static func _build() -> TileSet:
	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(WorldParams.CELL_PX, WorldParams.CELL_PX)
	tile_set.add_occlusion_layer()
	tile_set.set_occlusion_layer_light_mask(0, 1)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = load(ATLAS_PATH) as Texture2D
	source.texture_region_size = Vector2i(WorldParams.CELL_PX, WorldParams.CELL_PX)
	tile_set.add_source(source, 0)
	var occluders: Array[OccluderPolygon2D] = []
	for mask: int in COLUMNS:
		occluders.append(_occluder_for(mask))
	for row: int in ROWS - 1:
		for column: int in COLUMNS:
			var coords: Vector2i = Vector2i(column, row)
			source.create_tile(coords)
			if row < WALL_ROWS:
				var data: TileData = source.get_tile_data(coords, 0)
				data.set_occluder(0, occluders[column])
	return tile_set


## Occlusore di una parete con `open_mask` (N=1, E=2, S=4, O=8): rettangolo rientrato
## sui lati aperti, a filo sui lati chiusi (le masse di roccia proiettano ombra continua).
static func _occluder_for(open_mask: int) -> OccluderPolygon2D:
	var half: float = WorldParams.CELL_PX * 0.5
	var top: float = -half + (INSET_SIDE if open_mask & 1 else 0.0)
	var right: float = half - (INSET_SIDE if open_mask & 2 else 0.0)
	var bottom: float = half - (INSET_SOUTH if open_mask & 4 else 0.0)
	var left: float = -half + (INSET_SIDE if open_mask & 8 else 0.0)
	var occluder: OccluderPolygon2D = OccluderPolygon2D.new()
	occluder.polygon = PackedVector2Array(
		[Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom)]
	)
	occluder.cull_mode = OccluderPolygon2D.CULL_DISABLED
	return occluder
