extends TestCase
## Oggetti di scena e decalcomanie della Crosta: atlanti, resa della vista su un chunk
## sintetico (codici 4..11 e 32..37; i codici 12..23 e 44..49 sono in `test_object_props.gd`),
## `nearest_lamps`, aggiornamenti dopo scavo/crollo e `PropLights`.
## I chunk sono costruiti a mano: nessuna dipendenza dalla generazione.

const KEY: Vector2i = Vector2i(2, 2)
## Riga locale di celle aperte con parete a nord (sede degli oggetti di scena).
const PROP_ROW: int = 11
const DECAL_ROW: int = 13

var _model: WorldModel
var _entities: Node2D
var _view: ChunkView


func before_each() -> void:
	_model = WorldModel.new(WorldParams.DEFAULT_SEED, WorldParams.PLAN_GEN_VERSION)
	_entities = Node2D.new()
	_view = null


func after_each() -> void:
	if _view != null:
		_view.release()
	_entities.free()


## Prepara il chunk KEY: tutto roccia, tre righe aperte; `props` = {colonna: codice}.
func _prepare(props: Dictionary, decals: Dictionary = {}) -> ChunkData:
	var chunk: ChunkData = _model.get_chunk(KEY)
	chunk.terrain.fill(Terrain.ROCK_H1)
	chunk.decor.fill(0)
	chunk.deposit.fill(0)
	var side: int = WorldParams.CHUNK_SIZE
	for y: int in range(PROP_ROW, DECAL_ROW + 1):
		for x: int in side:
			chunk.terrain[y * side + x] = Terrain.OPEN
	for x: int in props:
		chunk.decor[PROP_ROW * side + x] = props[x]
	for x: int in decals:
		chunk.decor[DECAL_ROW * side + x] = decals[x]
	return chunk


func _cell(x: int, y: int) -> Vector2i:
	return KEY * WorldParams.CHUNK_SIZE + Vector2i(x, y)


func _build() -> void:
	_view = ChunkView.new()
	_view.build(_model, KEY, _entities)


func _image_of(path: String) -> Image:
	var texture: Texture2D = load(path) as Texture2D
	return texture.get_image() if texture != null else null


func _opaque_pixels(image: Image, rect: Rect2i) -> int:
	var total: int = 0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if image.get_pixel(x, y).a > 0.5:
				total += 1
	return total


func test_prop_atlas_has_a_valid_non_empty_tile_for_every_code() -> void:
	var image: Image = _image_of(ChunkView.PROPS_TEXTURE)
	assert_true(image != null, "atlante degli oggetti di scena caricabile")
	if image == null:
		return
	assert_eq(image.get_size(), Vector2i(128, 48))
	for code: int in range(ChunkData.DECOR_PROP_FIRST, ChunkData.DECOR_TOOL_RACK + 1):
		for variant: int in 2:
			var tile: Vector2i = ChunkTiler.prop_tile(code, variant << 1)
			assert_eq(tile, Vector2i(code - 4, variant))
			var rect: Rect2i = Rect2i(tile * ChunkView.PROP_SIZE, ChunkView.PROP_SIZE)
			assert_true(
				_opaque_pixels(image, rect) > 60, "oggetto %d/%d non vuoto" % [code, variant]
			)
			assert_true(
				(
					image.get_pixel(rect.position.x + 8, rect.position.y + 21).a > 0.5
					or (
						_opaque_pixels(
							image, Rect2i(rect.position + Vector2i(0, 20), Vector2i(16, 4))
						)
						> 8
					)
				),
				"oggetto %d/%d ha un appoggio" % [code, variant]
			)


func test_decal_atlas_has_a_valid_non_empty_tile_for_every_code() -> void:
	var image: Image = _image_of(TilesetFactory.DECALS_PATH)
	assert_true(image != null, "atlante delle decalcomanie caricabile")
	if image == null:
		return
	assert_eq(image.get_size(), Vector2i(96, 16))
	for code: int in range(ChunkData.DECOR_FLOOR_FIRST, ChunkData.DECOR_FLOOR_LAST + 1):
		var tile: Vector2i = ChunkTiler.decal_tile(code)
		assert_eq(tile, Vector2i(code - 32, 0))
		assert_true(
			_opaque_pixels(image, Rect2i(tile * 16, Vector2i(16, 16))) > 25, "decal %d" % code
		)


func test_tile_lookups_reject_foreign_codes() -> void:
	# 12..23 sono oggetti (foglio props_objects), 44..47/49 le varianti usate; 48 = nessuno sprite.
	for code: int in [0, 1, 3, 24, 31, 38, 43, 48, 50, 255]:
		assert_eq(ChunkTiler.prop_tile(code, 0), ChunkTiler.NO_TILE, "prop %d" % code)
		assert_eq(ChunkTiler.prop_sheet(code), ChunkTiler.SHEET_NONE)
	for code: int in [0, 1, 3, 4, 11, 12, 23, 24, 31, 38, 44, 48, 255]:
		assert_eq(ChunkTiler.decal_tile(code), ChunkTiler.NO_TILE, "decal %d" % code)
	assert_eq(ChunkTiler.prop_tile(ChunkData.DECOR_LAMP, 0).x, 2)
	assert_eq(ChunkTiler.prop_sheet(ChunkData.DECOR_LAMP), ChunkTiler.SHEET_CROSTA)


func test_view_builds_every_code_without_errors() -> void:
	var props: Dictionary = {}
	for i: int in 8:
		props[2 + i * 3] = ChunkData.DECOR_PROP_FIRST + i
	var decals: Dictionary = {}
	for i: int in 6:
		decals[2 + i * 3] = ChunkData.DECOR_FLOOR_FIRST + i
	_prepare(props, decals)
	_build()
	assert_eq(_view.prop_count(), 8)
	assert_eq(_entities.get_child_count(), 8, "sprite nel nodo entities")
	for i: int in 8:
		var sprite: Sprite2D = _view.prop_sprite(_cell(2 + i * 3, PROP_ROW))
		assert_true(sprite != null and sprite.visible, "sprite del codice %d" % (i + 4))
		assert_eq(sprite.region_rect.size, Vector2(16.0, 24.0))
		assert_eq(int(sprite.region_rect.position.x), i * 16)
		assert_vec2_almost_eq(
			sprite.position,
			Vector2(_cell(2 + i * 3, PROP_ROW) * 16) + Vector2(8.0, ChunkView.PROP_FOOT_Y)
		)
	for i: int in 6:
		assert_true(_view.has_decal(_cell(2 + i * 3, DECAL_ROW)), "decalcomania %d" % (i + 32))
	assert_false(_view.has_decal(_cell(0, DECAL_ROW)), "nessuna decalcomania dove non c'è")


func test_lamp_is_unshaded_and_other_props_are_lit() -> void:
	_prepare({2: ChunkData.DECOR_LAMP, 5: ChunkData.DECOR_CRATE})
	_build()
	var lamp: Sprite2D = _view.prop_sprite(_cell(2, PROP_ROW))
	var crate: Sprite2D = _view.prop_sprite(_cell(5, PROP_ROW))
	assert_true(lamp.material != null, "la lampada ha un materiale non illuminato")
	assert_true(
		crate.material == null, "gli altri oggetti sono illuminati dalla luce del giocatore"
	)


func test_props_vanish_when_the_north_wall_is_dug() -> void:
	_prepare({4: ChunkData.DECOR_CRATE, 8: ChunkData.DECOR_TIMBER_POST})
	_build()
	var cell: Vector2i = _cell(4, PROP_ROW)
	assert_true(_view.prop_sprite(cell).visible)
	_model.set_terrain(cell + Vector2i.UP, Terrain.RUBBLE)
	_view.update_cell(_model, cell + Vector2i.UP)
	_view.update_cell(_model, cell)
	assert_false(_view.prop_sprite(cell).visible, "senza parete a nord lo sprite sparisce")
	assert_true(_view.prop_sprite(_cell(8, PROP_ROW)).visible, "gli altri restano")
	# Una cella aperta a nord che poi crolla (macerie solide) fa riapparire l'oggetto.
	_model.set_terrain(cell + Vector2i.UP, Terrain.DEBRIS)
	_view.update_cell(_model, cell)
	assert_true(_view.prop_sprite(cell).visible)


func test_decal_vanishes_when_floor_is_buried_or_rubble() -> void:
	_prepare({}, {3: ChunkData.DECOR_PLANKS, 6: ChunkData.DECOR_PUDDLE, 9: ChunkData.DECOR_SOOT})
	_build()
	for x: int in [3, 6, 9]:
		assert_true(_view.has_decal(_cell(x, DECAL_ROW)))
	_model.set_terrain(_cell(3, DECAL_ROW), Terrain.DEBRIS)
	_view.update_cell(_model, _cell(3, DECAL_ROW))
	assert_false(
		_view.has_decal(_cell(3, DECAL_ROW)), "macerie di crollo: la decalcomania sparisce"
	)
	_model.set_terrain(_cell(6, DECAL_ROW), Terrain.RUBBLE)
	_view.update_cell(_model, _cell(6, DECAL_ROW))
	assert_false(_view.has_decal(_cell(6, DECAL_ROW)), "pavimento di pietrisco: sparisce")
	assert_true(_view.has_decal(_cell(9, DECAL_ROW)), "le altre restano")


func test_decal_survives_a_dig_next_to_it() -> void:
	_prepare({}, {3: ChunkData.DECOR_RAIL_H})
	_build()
	_model.set_terrain(_cell(3, DECAL_ROW + 1), Terrain.RUBBLE)
	_view.update_cell(_model, _cell(3, DECAL_ROW))
	assert_true(_view.has_decal(_cell(3, DECAL_ROW)))


func test_release_frees_prop_sprites() -> void:
	_prepare({4: ChunkData.DECOR_BARREL})
	_build()
	var sprite: Sprite2D = _view.prop_sprite(_cell(4, PROP_ROW))
	_view.release()
	_view = null
	assert_true(sprite.is_queued_for_deletion())


func _manager_with_lamps(columns: Array[int]) -> ChunkManager:
	var props: Dictionary = {}
	for x: int in columns:
		props[x] = ChunkData.DECOR_LAMP
	_prepare(props)
	var manager: ChunkManager = ChunkManager.new()
	manager.setup(_model, _entities)
	manager.load_around(Vector2(_cell(16, PROP_ROW) * WorldParams.CELL_PX))
	return manager


func test_nearest_lamps_orders_by_distance_and_limits() -> void:
	var manager: ChunkManager = _manager_with_lamps([2, 10, 20, 28])
	var from: Vector2 = Vector2(_cell(11, PROP_ROW) * WorldParams.CELL_PX)
	var found: PackedVector2Array = manager.nearest_lamps(from, 3, 10000.0)
	assert_eq(found.size(), 3, "al massimo `count`")
	for i: int in range(1, found.size()):
		assert_true(
			found[i - 1].distance_to(from) <= found[i].distance_to(from), "ordinate per distanza"
		)
	assert_almost_eq(found[0].x, float(_cell(10, PROP_ROW).x * 16 + 8), 0.01, "la più vicina")
	assert_eq(manager.nearest_lamps(from, 10, 10000.0).size(), 4)
	assert_eq(manager.nearest_lamps(from, 10, 40.0).size(), 1, "il raggio filtra")
	assert_eq(manager.nearest_lamps(from, 0, 10000.0).size(), 0)
	manager.free()


func test_nearest_lamps_skips_lamps_without_wall() -> void:
	var manager: ChunkManager = _manager_with_lamps([4, 12])
	var cell: Vector2i = _cell(4, PROP_ROW)
	_model.set_terrain(cell + Vector2i.UP, Terrain.RUBBLE)
	var from: Vector2 = Vector2(cell * WorldParams.CELL_PX)
	assert_eq(
		manager.nearest_lamps(from, 5, 10000.0).size(), 1, "la lampada senza parete non conta"
	)
	manager.free()


func test_prop_lights_follow_lamps_and_pulse_slowly() -> void:
	var manager: ChunkManager = _manager_with_lamps([4, 12, 20])
	var lights: PropLights = PropLights.new()
	lights.setup(manager)
	lights.refresh(Vector2(_cell(12, PROP_ROW) * WorldParams.CELL_PX))
	assert_eq(lights.active_count(), 3)
	assert_true(PropLights.PULSE_HZ <= 0.5 and PropLights.PULSE_AMPLITUDE <= 0.08 + 0.0001)
	var low: float = 10.0
	var high: float = 0.0
	for i: int in 120:
		lights._process(0.05)
		low = minf(low, lights.energy_of(0))
		high = maxf(high, lights.energy_of(0))
	assert_true(low >= PropLights.BASE_ENERGY * 0.919, "ampiezza ≥ -8%")
	assert_true(high <= PropLights.BASE_ENERGY * 1.081, "ampiezza ≤ +8%")
	assert_true(high - low > 0.05, "palpita davvero")
	lights.reduced_effects = true
	assert_almost_eq(lights.energy_of(0), PropLights.BASE_ENERGY, 0.0001, "ridotto: luce ferma")
	lights.set_level_color(Color(0.07, 0.10, 0.17))
	assert_true(lights.light_color().b > PropLights.BASE_COLOR.b, "tinta più fredda al livello 1")
	assert_true(lights.light_color().r > lights.light_color().b, "resta ambra")
	lights.free()
	manager.free()
