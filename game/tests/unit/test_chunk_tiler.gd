extends TestCase
## Scelta delle tessere: maschere, righe dell'atlante, coerenza tra costruzione di
## chunk e aggiornamento per cella.

var _model: WorldModel


func before_each() -> void:
	_model = WorldModel.new(WorldParams.DEFAULT_SEED)


func test_mask4_bits() -> void:
	assert_eq(ChunkTiler.mask4(true, false, false, false), 1)
	assert_eq(ChunkTiler.mask4(false, true, false, false), 2)
	assert_eq(ChunkTiler.mask4(false, false, true, false), 4)
	assert_eq(ChunkTiler.mask4(false, false, false, true), 8)
	assert_eq(ChunkTiler.mask4(true, true, true, true), 15)


func test_materials_follow_hardness() -> void:
	assert_eq(ChunkTiler.material_of(Terrain.ROCK_H1), 0)
	assert_eq(ChunkTiler.material_of(Terrain.ROCK_H2), 1)
	assert_eq(ChunkTiler.material_of(Terrain.ROCK_H3), 2)
	assert_eq(ChunkTiler.material_of(Terrain.ROCK_H4), 3)
	assert_eq(ChunkTiler.material_of(Terrain.BEDROCK), 3)


func test_wall_tile_row_and_column() -> void:
	assert_eq(ChunkTiler.wall_tile(Terrain.ROCK_H2, 5, 0), Vector2i(5, 2))
	assert_eq(ChunkTiler.wall_tile(Terrain.ROCK_H2, 5, 1), Vector2i(5, 3))
	assert_eq(ChunkTiler.wall_tile(Terrain.ROCK_H4, 0, 2), Vector2i(0, 6))


func test_floor_tile_selection() -> void:
	assert_eq(ChunkTiler.floor_tile(Terrain.OPEN, 0, 3), Vector2i(3, ChunkTiler.ROW_FLOOR))
	assert_eq(ChunkTiler.floor_tile(Terrain.OPEN, 6, 3), Vector2i(6, ChunkTiler.ROW_FLOOR_AO))
	assert_eq(ChunkTiler.floor_tile(Terrain.RUBBLE, 6, 19), Vector2i(3, ChunkTiler.ROW_RUBBLE))


func test_all_tiles_stay_inside_the_atlas() -> void:
	var chunk: Vector2i = WorldParams.chunk_of(_model.layout.spawn_cell)
	var floors: PackedVector2Array = PackedVector2Array()
	var walls: PackedVector2Array = PackedVector2Array()
	floors.resize(1024)
	walls.resize(1024)
	ChunkTiler.build_chunk(
		_model.world_seed, chunk, ChunkTiler.padded_terrain(_model, chunk), floors, walls
	)
	var solid_cells: int = 0
	var open_cells: int = 0
	for index: int in 1024:
		var floor_tile: Vector2i = Vector2i(floors[index])
		var wall_tile: Vector2i = Vector2i(walls[index])
		assert_true(
			(floor_tile == ChunkTiler.NO_TILE) != (wall_tile == ChunkTiler.NO_TILE),
			"ogni cella ha pavimento oppure parete"
		)
		var tile: Vector2i = wall_tile if floor_tile == ChunkTiler.NO_TILE else floor_tile
		assert_true(
			tile.x >= 0 and tile.x < 16 and tile.y >= 0 and tile.y < 11, "tessera %s" % tile
		)
		if floor_tile == ChunkTiler.NO_TILE:
			solid_cells += 1
		else:
			open_cells += 1
	assert_true(
		solid_cells > 0 and open_cells > 0, "il chunk contiene sia roccia sia spazio aperto"
	)


func test_bulk_build_matches_per_cell_update() -> void:
	var chunk: Vector2i = Vector2i(1, 2)
	var floors: PackedVector2Array = PackedVector2Array()
	var walls: PackedVector2Array = PackedVector2Array()
	floors.resize(1024)
	walls.resize(1024)
	ChunkTiler.build_chunk(
		_model.world_seed, chunk, ChunkTiler.padded_terrain(_model, chunk), floors, walls
	)
	var mismatches: int = 0
	for index: int in 1024:
		var cell: Vector2i = chunk * 32 + Vector2i(index % 32, index / 32)
		var tiles: Dictionary = ChunkTiler.tiles_for_cell(_model, cell)
		if Vector2i(floors[index]) != tiles["floor"] or Vector2i(walls[index]) != tiles["wall"]:
			mismatches += 1
	assert_eq(mismatches, 0, "costruzione di massa e aggiornamento per cella coincidono")


func test_padded_border_is_bedrock_outside_the_section() -> void:
	var padded: PackedByteArray = ChunkTiler.padded_terrain(_model, Vector2i(0, 0))
	for x: int in 34:
		assert_eq(padded[x], Terrain.BEDROCK, "bordo nord fuori sezione")
	for y: int in 34:
		assert_eq(padded[y * 34], Terrain.BEDROCK, "bordo ovest fuori sezione")


func test_digging_changes_the_tiles_of_the_cell_and_its_neighbours() -> void:
	var spawn: Vector2i = _model.layout.spawn_cell
	var wall: Vector2i = spawn + Vector2i(30, 0)
	_model.set_terrain(wall, Terrain.ROCK_H2)
	_model.set_terrain(wall + Vector2i.LEFT, Terrain.OPEN)
	var before: Dictionary = ChunkTiler.tiles_for_cell(_model, wall)
	assert_ne(before["wall"], ChunkTiler.NO_TILE, "è una parete")
	assert_true((before["wall"] as Vector2i).x & 8 != 0, "il lato ovest risulta aperto")
	_model.dig(wall)
	var after: Dictionary = ChunkTiler.tiles_for_cell(_model, wall)
	assert_eq(after["wall"], ChunkTiler.NO_TILE, "non più parete")
	assert_eq((after["floor"] as Vector2i).y, ChunkTiler.ROW_RUBBLE, "ora è un detrito")
