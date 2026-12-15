extends TestCase
## Oggetti interagibili e scenografia (codici `decor` 12..23, varianti usate 44..49): fogli di
## sprite, scelta delle tessere, resa della vista, ridisegno dopo `WorldModel.decor_changed`,
## luci delle lampade accese (rifugio) e minaccia in `PropLights`. I chunk sono costruiti a mano.

const KEY: Vector2i = Vector2i(2, 2)
## Riga locale di celle aperte con parete a nord (sede degli oggetti).
const PROP_ROW: int = 11
const FLOOR_ROW: int = 12

var _model: WorldModel
var _entities: Node2D
var _view: ChunkView
var _manager: ChunkManager


func before_each() -> void:
	_model = WorldModel.new(WorldParams.DEFAULT_SEED, WorldParams.PLAN_GEN_VERSION)
	_entities = Node2D.new()
	_view = null
	_manager = null


func after_each() -> void:
	if _view != null:
		_view.release()
	if _manager != null:
		_manager.free()
	_entities.free()


## Prepara il chunk KEY: tutto roccia, due righe aperte; `props` = {colonna: codice}.
func _prepare(props: Dictionary) -> ChunkData:
	var chunk: ChunkData = _model.get_chunk(KEY)
	chunk.terrain.fill(Terrain.ROCK_H1)
	chunk.decor.fill(0)
	chunk.deposit.fill(0)
	var side: int = WorldParams.CHUNK_SIZE
	for y: int in range(PROP_ROW, FLOOR_ROW + 1):
		for x: int in side:
			chunk.terrain[y * side + x] = Terrain.OPEN
	for x: int in props:
		chunk.decor[PROP_ROW * side + x] = props[x]
	return chunk


func _cell(x: int, y: int = PROP_ROW) -> Vector2i:
	return KEY * WorldParams.CHUNK_SIZE + Vector2i(x, y)


func _build() -> void:
	_view = ChunkView.new()
	_view.build(_model, KEY, _entities)


func _build_manager() -> void:
	_manager = ChunkManager.new()
	_manager.setup(_model, _entities)
	_manager.load_around(Vector2(_cell(16) * WorldParams.CELL_PX))


func _image_of(path: String) -> Image:
	var texture: Texture2D = load(path) as Texture2D
	return texture.get_image() if texture != null else null


func _opaque(image: Image, rect: Rect2i) -> int:
	var total: int = 0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if image.get_pixel(x, y).a > 0.5:
				total += 1
	return total


func test_object_sheets_have_the_expected_size_and_tiles() -> void:
	var sheet: Image = _image_of(ChunkView.OBJECTS_TEXTURE)
	var glow: Image = _image_of(ChunkView.OBJECTS_GLOW_TEXTURE)
	assert_true(sheet != null and glow != null, "fogli caricabili")
	if sheet == null or glow == null:
		return
	assert_eq(sheet.get_size(), Vector2i(192, 48))
	assert_eq(glow.get_size(), Vector2i(192, 48))
	var blank: Array[Vector2i] = [Vector2i(4, 1), Vector2i(5, 1)]
	for row: int in 2:
		for column: int in 12:
			var rect: Rect2i = Rect2i(
				Vector2i(column, row) * ChunkView.PROP_SIZE, ChunkView.PROP_SIZE
			)
			var count: int = _opaque(sheet, rect)
			if Vector2i(column, row) in blank:
				assert_eq(
					count, 0, "tessera %d/%d vuota (reperto raccolto, terminale)" % [column, row]
				)
			else:
				assert_true(count > 35, "tessera %d/%d non vuota (%d px)" % [column, row, count])
				assert_true(
					_opaque(sheet, Rect2i(rect.position + Vector2i(0, 20), Vector2i(16, 4))) >= 8,
					"tessera %d/%d con appoggio" % [column, row]
				)


func test_prop_tile_maps_every_object_and_used_code() -> void:
	for code: int in range(ChunkData.DECOR_OBJECT_FIRST, ChunkData.DECOR_OBJECT_LAST + 1):
		assert_eq(ChunkTiler.prop_sheet(code), ChunkTiler.SHEET_OBJECTS)
		for variant: int in 2:
			assert_eq(
				ChunkTiler.prop_tile(code, variant << 1),
				Vector2i(code - 12, 0),
				"oggetto %d: una sola variante" % code
			)
	for code: int in range(ChunkData.DECOR_SCENERY_FIRST, ChunkData.DECOR_SCENERY_LAST + 1):
		assert_eq(ChunkTiler.prop_sheet(code), ChunkTiler.SHEET_OBJECTS)
		for variant: int in 2:
			assert_eq(ChunkTiler.prop_tile(code, variant << 1), Vector2i(code - 12, variant))
	# varianti usate: riga 1 della colonna dell'oggetto, tranne reperto (nessuno sprite) e terminale
	for code: int in [44, 45, 46, 47]:
		assert_eq(ChunkTiler.prop_tile(code, 0), Vector2i(code - 44, 1), "usato %d" % code)
		assert_eq(ChunkTiler.prop_sheet(code), ChunkTiler.SHEET_OBJECTS)
	assert_eq(ChunkTiler.prop_tile(48, 0), ChunkTiler.NO_TILE, "reperto raccolto: niente")
	assert_eq(ChunkTiler.prop_sheet(48), ChunkTiler.SHEET_NONE)
	assert_eq(ChunkTiler.prop_tile(49, 0), Vector2i(5, 0), "terminale: sempre lo stesso sprite")
	# il codice usato di ogni oggetto coincide con la regola del modello
	for code: int in range(ChunkData.DECOR_OBJECT_FIRST, ChunkData.DECOR_OBJECT_LAST + 1):
		var used: int = ChunkData.used_variant(code)
		assert_true(ChunkData.is_used_object(used))
		if code != ChunkData.DECOR_FIND and code != ChunkData.DECOR_TERMINAL:
			assert_eq(ChunkTiler.prop_tile(used, 0).x, ChunkTiler.prop_tile(code, 0).x)
			assert_eq(ChunkTiler.prop_tile(used, 0).y, 1)


func test_glow_tiles_only_for_emissive_codes() -> void:
	for code: int in [13, 16, 17, 18, 49]:
		assert_eq(ChunkTiler.glow_tile(code, 0), ChunkTiler.prop_tile(code, 0), "glow %d" % code)
	for code: int in [4, 6, 12, 14, 15, 19, 20, 21, 22, 23, 44, 45, 46, 47, 48, 0, 255]:
		assert_eq(ChunkTiler.glow_tile(code, 0), ChunkTiler.NO_TILE, "senza glow %d" % code)
	var glow: Image = _image_of(ChunkView.OBJECTS_GLOW_TEXTURE)
	if glow == null:
		return
	for code: int in [13, 16, 17, 18]:
		var tile: Vector2i = ChunkTiler.glow_tile(code, 0)
		assert_true(
			_opaque(glow, Rect2i(tile * ChunkView.PROP_SIZE, ChunkView.PROP_SIZE)) >= 4,
			"lo strato luminoso del %d ha pixel" % code
		)


func test_lamp_predicates() -> void:
	assert_true(ChunkTiler.is_lit_lamp(ChunkData.DECOR_LAMP))
	assert_true(ChunkTiler.is_lit_lamp(47), "lampada di servizio accesa")
	assert_false(ChunkTiler.is_lit_lamp(ChunkData.DECOR_SERVICE_LAMP), "spenta: nessuna luce")
	assert_true(ChunkTiler.is_refuge_lamp(47))
	assert_false(ChunkTiler.is_refuge_lamp(ChunkData.DECOR_LAMP))


func test_view_builds_every_object_code() -> void:
	var codes: Array[int] = []
	for code: int in range(12, 24):
		codes.append(code)
	for code: int in [44, 45, 46, 47, 48, 49]:
		codes.append(code)
	var props: Dictionary = {}
	for i: int in codes.size():
		props[1 + i] = codes[i]
	_prepare(props)
	_build()
	assert_eq(_view.prop_count(), 17, "48 (reperto raccolto) non ha sprite")
	for i: int in codes.size():
		var code: int = codes[i]
		var sprite: Sprite2D = _view.prop_sprite(_cell(1 + i))
		if code == 48:
			assert_true(sprite == null, "nessuno sprite per il reperto raccolto")
			continue
		assert_true(sprite != null and sprite.visible, "sprite del codice %d" % code)
		if sprite == null:
			continue
		assert_eq(sprite.region_rect.size, Vector2(16.0, 24.0))
		assert_eq(sprite.texture.resource_path, ChunkView.OBJECTS_TEXTURE)
		var tile: Vector2i = ChunkTiler.prop_tile(
			code, ChunkTiler.variant_hash(_model.world_seed, _cell(1 + i))
		)
		assert_eq(
			sprite.region_rect.position, Vector2(tile * ChunkView.PROP_SIZE), "tessera %d" % code
		)
		assert_vec2_almost_eq(
			sprite.position, Vector2(_cell(1 + i) * 16) + Vector2(8.0, ChunkView.PROP_FOOT_Y)
		)


func test_only_lit_lamps_are_unshaded_and_counted_as_lamps() -> void:
	_prepare({2: ChunkData.DECOR_SERVICE_LAMP, 4: 47, 6: ChunkData.DECOR_LAMP, 8: 12})
	_build()
	assert_true(_view.prop_sprite(_cell(2)).material == null, "lampada spenta illuminata")
	assert_true(_view.prop_sprite(_cell(4)).material != null, "lampada accesa non illuminata")
	assert_true(_view.prop_sprite(_cell(8)).material == null)
	assert_eq(_view.lamp_count(), 2, "47 e 6 contano come lampade")
	assert_eq(_view.lamp_points().size(), 2)
	var flags: Array[int] = []
	for i: int in _view.lamp_count():
		var info: Vector3 = _view.lamp_info(i)
		flags.append(int(info.z))
		assert_true(info.z >= 0.0)
	flags.sort()
	assert_eq(flags, [0, 1] as Array[int], "una lampada da cantiere (0) e un rifugio (1)")


func test_glow_layers_follow_their_sprite() -> void:
	_prepare({1: 12, 2: 13, 3: 14, 4: 16, 5: 17, 6: 18, 7: 19, 8: 45})
	_build()
	for x: int in [2, 4, 5, 6]:
		var sprite: Sprite2D = _view.prop_sprite(_cell(x))
		var glow: Sprite2D = _view.glow_sprite(_cell(x))
		assert_true(glow != null, "strato luminoso in colonna %d" % x)
		if glow == null:
			continue
		assert_true(glow.get_parent() == sprite, "figlio dello sprite")
		assert_true(glow.material != null, "non illuminato")
		assert_eq(glow.region_rect, sprite.region_rect)
		assert_eq(glow.texture.resource_path, ChunkView.OBJECTS_GLOW_TEXTURE)
	for x: int in [1, 3, 7, 8]:
		assert_true(_view.glow_sprite(_cell(x)) == null, "nessuno strato in colonna %d" % x)
	# se la parete a nord viene scavata lo sprite si nasconde: il glow lo segue (è un suo figlio)
	_model.set_terrain(_cell(2) + Vector2i.UP, Terrain.RUBBLE)
	_view.update_cell(_model, _cell(2))
	assert_false(_view.prop_sprite(_cell(2)).visible)


func test_update_decor_redraws_a_single_cell() -> void:
	_prepare({3: 12, 5: ChunkData.DECOR_SERVICE_LAMP, 7: 13})
	_build()
	var before: Sprite2D = _view.prop_sprite(_cell(3))
	var other: Sprite2D = _view.prop_sprite(_cell(7))
	assert_eq(before.region_rect.position, Vector2(0.0, 0.0))
	_model.use_object(_cell(3))
	_view.update_decor(_model, _cell(3))
	var after: Sprite2D = _view.prop_sprite(_cell(3))
	assert_true(after != null and after != before, "sprite ricreato")
	assert_eq(after.region_rect.position, Vector2(0.0, 24.0), "cassa aperta: riga 1")
	assert_true(before.is_queued_for_deletion(), "il vecchio sprite è liberato")
	assert_true(_view.prop_sprite(_cell(7)) == other, "le altre celle non cambiano")
	assert_eq(_view.prop_count(), 3)
	# la colonnina caricata ha il glow, scarica no
	assert_true(_view.glow_sprite(_cell(7)) != null)
	_model.use_object(_cell(7))
	_view.update_decor(_model, _cell(7))
	assert_true(_view.glow_sprite(_cell(7)) == null, "colonnina scarica: spie spente")
	# la lampada si accende: diventa una lampada non illuminata, conta come rifugio
	assert_eq(_view.lamp_count(), 0)
	_model.use_object(_cell(5))
	_view.update_decor(_model, _cell(5))
	assert_eq(_view.lamp_count(), 1)
	assert_eq(int(_view.lamp_info(0).z), 1, "rifugio")
	assert_true(_view.prop_sprite(_cell(5)).material != null)


func test_picking_up_a_find_removes_its_sprite_and_glow() -> void:
	_prepare({4: ChunkData.DECOR_FIND})
	_build()
	assert_true(_view.prop_sprite(_cell(4)) != null and _view.glow_sprite(_cell(4)) != null)
	_model.use_object(_cell(4))
	_view.update_decor(_model, _cell(4))
	assert_true(_view.prop_sprite(_cell(4)) == null, "reperto raccolto: niente sprite")
	assert_true(_view.glow_sprite(_cell(4)) == null)
	assert_eq(_view.prop_count(), 0)


func test_terminal_is_never_used() -> void:
	_prepare({4: ChunkData.DECOR_TERMINAL})
	_build()
	assert_false(_model.use_object(_cell(4)), "il terminale non si «usa»")
	assert_true(_view.prop_sprite(_cell(4)) != null)


func test_manager_redraws_on_decor_changed_signal() -> void:
	_prepare({3: 12, 9: ChunkData.DECOR_SERVICE_LAMP})
	_build_manager()
	var view_sprites_before: int = _entities.get_child_count()
	assert_eq(_manager.nearest_lamps(Vector2(_cell(9) * 16), 5, 5000.0).size(), 0)
	_model.use_object(_cell(3))
	_model.use_object(_cell(9))
	assert_eq(
		_entities.get_child_count(),
		view_sprites_before + 2,
		"i vecchi sprite sono in coda di rimozione"
	)
	var found: PackedVector2Array = _manager.nearest_lamps(Vector2(_cell(9) * 16), 5, 5000.0)
	assert_eq(found.size(), 1, "la lampada accesa conta per le luci")
	assert_almost_eq(found[0].x, float(_cell(9).x * 16 + 8), 0.01)
	# un cambio di decor fuori dalle viste caricate è ignorato senza errori
	_model.decor_changed.emit(Vector2i(100000, 100000), 47)


func test_fill_nearest_lamps_is_sorted_capped_and_flags_refuges() -> void:
	_prepare({2: ChunkData.DECOR_LAMP, 6: 47, 12: ChunkData.DECOR_LAMP, 20: 47, 28: 47})
	_build_manager()
	var points: PackedVector2Array = PackedVector2Array()
	var flags: PackedByteArray = PackedByteArray()
	points.resize(3)
	flags.resize(3)
	var from: Vector2 = Vector2(_cell(7) * WorldParams.CELL_PX)
	var count: int = _manager.fill_nearest_lamps(from, 10000.0, points, flags)
	assert_eq(count, 3, "capienza del vettore")
	for i: int in range(1, count):
		assert_true(points[i - 1].distance_to(from) <= points[i].distance_to(from), "ordinate")
	assert_almost_eq(points[0].x, float(_cell(6).x * 16 + 8), 0.01, "la più vicina è il rifugio")
	assert_eq(flags[0], 1)
	assert_eq(flags[1], 0, "seconda: la lampada da cantiere in colonna 2 o 12")
	assert_eq(_manager.fill_nearest_lamps(from, 40.0, points, flags), 1, "il raggio filtra")
	assert_eq(_manager.fill_nearest_lamps(from, 10000.0, PackedVector2Array(), flags), 0)


func test_refuge_lights_have_a_larger_warmer_halo() -> void:
	_prepare({4: ChunkData.DECOR_LAMP, 12: 47})
	_build_manager()
	var lights: PropLights = PropLights.new()
	lights.setup(_manager)
	lights.refresh(Vector2(_cell(8) * WorldParams.CELL_PX))
	assert_eq(lights.active_count(), 2)
	var refuge_index: int = -1
	var plain_index: int = -1
	for i: int in 2:
		if lights.is_refuge_light(i):
			refuge_index = i
		else:
			plain_index = i
	assert_true(refuge_index >= 0 and plain_index >= 0, "una luce di rifugio e una normale")
	if refuge_index >= 0 and plain_index >= 0:
		assert_true(
			lights.scale_of(refuge_index) > lights.scale_of(plain_index) * 1.2, "alone più ampio"
		)
		var warm: Color = lights.refuge_light_color()
		var plain: Color = lights.light_color()
		assert_true(warm.g < plain.g, "più calda: meno verde")
		assert_true(warm.r >= plain.r - 0.001)
		lights._process(0.1)
		assert_true(lights.energy_of(refuge_index) > lights.energy_of(plain_index), "più piena")
	lights.free()


func test_set_menace_dims_and_jitters_slowly() -> void:
	_prepare({4: ChunkData.DECOR_LAMP, 12: ChunkData.DECOR_LAMP})
	_build_manager()
	var lights: PropLights = PropLights.new()
	lights.setup(_manager)
	lights.refresh(Vector2(_cell(8) * WorldParams.CELL_PX))
	assert_almost_eq(lights.menace(), 0.0, 0.0001)
	lights.set_menace(2.0)
	assert_almost_eq(lights.menace(), 1.0, 0.0001, "limitata a 1")
	lights.set_menace(-1.0)
	assert_almost_eq(lights.menace(), 0.0, 0.0001, "limitata a 0")
	# energia media per diversi livelli di minaccia: monotona decrescente
	var previous: float = 10.0
	for level: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		lights.set_menace(level)
		var total: float = 0.0
		for i: int in 400:
			lights._process(0.025)
			total += lights.energy_of(0)
		var mean: float = total / 400.0
		assert_true(mean < previous, "minaccia %.2f: energia %.3f < %.3f" % [level, mean, previous])
		previous = mean
	assert_true(
		previous < PropLights.BASE_ENERGY * 0.65, "a minaccia 1 le luci sono molto più basse"
	)
	# tremolio: a minaccia 1 l'energia varia davvero, ma con ≤ 2 Hz equivalenti
	lights.set_menace(1.0)
	var samples: Array[float] = []
	for i: int in 1000:  # 10 s a 100 Hz
		lights._process(0.01)
		samples.append(lights.energy_of(0))
	var mean_energy: float = 0.0
	for value: float in samples:
		mean_energy += value
	mean_energy /= float(samples.size())
	var low: float = 10.0
	var high: float = 0.0
	var crossings: int = 0
	for i: int in samples.size():
		low = minf(low, samples[i])
		high = maxf(high, samples[i])
		if i > 0 and (samples[i - 1] - mean_energy) * (samples[i] - mean_energy) < 0.0:
			crossings += 1
	assert_true(high - low > 0.08, "il tremolio si vede (%.3f)" % (high - low))
	assert_true(crossings <= 40, "al più 2 Hz equivalenti: %d attraversamenti in 10 s" % crossings)
	assert_true(PropLights.JITTER_HZ_A <= 2.0 and PropLights.JITTER_HZ_B <= 2.0)
	lights.free()


func test_menace_with_reduced_effects_is_static() -> void:
	_prepare({4: ChunkData.DECOR_LAMP})
	_build_manager()
	var lights: PropLights = PropLights.new()
	lights.reduced_effects = true
	lights.setup(_manager)
	lights.refresh(Vector2(_cell(8) * WorldParams.CELL_PX))
	lights.set_menace(0.0)
	var calm: float = lights.energy_of(0)
	assert_almost_eq(calm, PropLights.BASE_ENERGY, 0.0001)
	lights.set_menace(1.0)
	var dim: float = lights.energy_of(0)
	assert_true(dim < calm * 0.6, "cala comunque l'intensità")
	for i: int in 50:
		lights.refresh(Vector2(_cell(8) * WorldParams.CELL_PX))
		assert_almost_eq(lights.energy_of(0), dim, 0.0001, "nessun tremolio in versione ridotta")
	lights.free()


func test_refuge_lights_are_less_affected_by_menace() -> void:
	_prepare({4: ChunkData.DECOR_LAMP, 12: 47})
	_build_manager()
	var lights: PropLights = PropLights.new()
	lights.reduced_effects = true
	lights.setup(_manager)
	lights.refresh(Vector2(_cell(8) * WorldParams.CELL_PX))
	lights.set_menace(1.0)
	var refuge_ratio: float = 0.0
	var plain_ratio: float = 0.0
	for i: int in 2:
		if lights.is_refuge_light(i):
			refuge_ratio = (
				lights.energy_of(i) / (PropLights.BASE_ENERGY * PropLights.REFUGE_ENERGY_MUL)
			)
		else:
			plain_ratio = lights.energy_of(i) / PropLights.BASE_ENERGY
	assert_true(refuge_ratio > plain_ratio + 0.3, "il rifugio resta il punto fermo")
	lights.free()


func test_release_frees_glow_and_lamp_bookkeeping() -> void:
	_prepare({4: 17, 6: 47})
	_build()
	var sprite: Sprite2D = _view.prop_sprite(_cell(4))
	assert_eq(_view.lamp_count(), 1)
	_view.release()
	_view = null
	assert_true(sprite.is_queued_for_deletion())
