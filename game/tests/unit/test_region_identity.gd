extends TestCase
## Identità della Crosta (gen_version 4): `RegionDef`, temi di nodi e gallerie, API di
## integrazione di `WorldModel` (`region_of_level`, `layout_of(z).modules`, `decor_at`).
## Solo ambiente fisico: nessun contenuto narrativo.

const SEED: int = 20261213
const GEN: int = WorldParams.MODULES_GEN_VERSION
const THEME_SEEDS: int = 30

var _model: WorldModel


func before_each() -> void:
	_model = WorldModel.new(SEED, GEN)


func test_region_def_for_each_level() -> void:
	var upper: RegionDef = RegionDef.for_level(0)
	var lower: RegionDef = RegionDef.for_level(1)
	assert_eq(upper.id, &"crosta")
	assert_eq(lower.id, &"crosta", "una sola regione per ora")
	assert_ne(upper.name_key, &"")
	assert_eq(upper.ambient, Color(0.10, 0.10, 0.16))
	assert_eq(lower.ambient, Color(0.07, 0.10, 0.17))
	assert_true(lower.ambient.b > lower.ambient.r, "livello inferiore più freddo")
	assert_true(upper.ambient.r > lower.ambient.r, "livello superiore più caldo")
	for region: RegionDef in [upper, lower]:
		assert_true(region.ambient.get_luminance() < 0.2, "ambiente molto scuro")
		assert_eq(region.theme_weights.size(), 3)
	assert_true(upper.weight_of(AreaTheme.SERVICE) > upper.weight_of(AreaTheme.CRYSTAL))
	assert_true(lower.weight_of(AreaTheme.CRYSTAL) > lower.weight_of(AreaTheme.SERVICE))
	assert_eq(upper.weight_of(AreaTheme.FRACTURE), 0, "la frattura non si assegna per peso")


func test_world_model_exposes_regions_and_modules() -> void:
	for z: int in 2:
		var region: RegionDef = _model.region_of_level(z)
		assert_true(region != null)
		assert_eq(region.level, z)
		assert_eq(region.id, &"crosta")
		assert_true(_model.layout_of(z).modules.size() > 0)
	assert_true(_model.region_of_level(2) == null)
	assert_true(_model.region_of_level(-1) == null)
	var legacy: WorldModel = WorldModel.new(SEED, WorldParams.LEGACY_GEN_VERSION)
	assert_true(legacy.region_of_level(0) != null)
	assert_true(legacy.region_of_level(1) == null)
	assert_true(legacy.layout_of(0).modules.is_empty())


func test_decor_at_reads_the_active_level() -> void:
	for z: int in 2:
		_model.set_level(z)
		var seen: int = 0
		for placement: ModulePlacement in _model.layout_of(z).modules:
			var area: Rect2i = placement.area
			for y: int in range(area.position.y, area.end.y):
				for x: int in range(area.position.x, area.end.x):
					var cell: Vector2i = Vector2i(x, y)
					var key: Vector2i = WorldParams.chunk_of(cell)
					var chunk: ChunkData = _model.get_chunk(key)
					assert_eq(_model.decor_at(cell), chunk.decor[WorldParams.local_index(cell)])
					if _model.decor_at(cell) != ChunkData.DECOR_NONE:
						seen += 1
		assert_true(seen > 20, "decor dei moduli visibile al livello %d: %d" % [z, seen])
	assert_eq(_model.decor_at(Vector2i(-5, 3)), ChunkData.DECOR_NONE, "fuori sezione")


func test_themes_follow_the_level_and_galleries_differ() -> void:
	var service_galleries: PackedInt32Array = PackedInt32Array([0, 0])
	var galleries: PackedInt32Array = PackedInt32Array([0, 0])
	var mixed_levels: int = 0
	for world_seed: int in THEME_SEEDS:
		var model: WorldModel = WorldModel.new(world_seed + 100, GEN)
		for z: int in 2:
			var layout: WorldLayout = model.layout_of(z)
			assert_eq(layout.node_themes.size(), layout.waypoints.size())
			assert_eq(layout.gallery_themes.size(), layout.gallery_nodes.size() / 2)
			var service: int = 0
			for theme: int in layout.gallery_themes:
				assert_true(
					theme == AreaTheme.SERVICE or theme == AreaTheme.NATURAL,
					"gallerie lavorate o naturali"
				)
				if theme == AreaTheme.SERVICE:
					service += 1
			if service > 0 and service < layout.gallery_themes.size():
				mixed_levels += 1
			service_galleries[z] += service
			galleries[z] += layout.gallery_themes.size()
			for theme: int in layout.node_themes:
				assert_true(theme >= AreaTheme.NATURAL and theme <= AreaTheme.CRYSTAL, "tema nodo")
			# Le stazione e la testa di pozzo sono sempre lavorate.
			assert_eq(layout.node_themes[0], AreaTheme.SERVICE, "partenza lavorata")
	assert_true(
		service_galleries[0] * 100 / galleries[0] > 55, "livello 0 prevalentemente lavorato"
	)
	assert_true(
		service_galleries[1] * 100 / galleries[1] < 45, "livello 1 prevalentemente naturale"
	)
	assert_true(
		mixed_levels >= THEME_SEEDS,
		"le gallerie non sembrano tutte uguali (%d livelli misti)" % mixed_levels
	)


func test_theme_map_and_tracks_cover_the_section() -> void:
	var cells: int = WorldParams.SECTION_CELLS.x * WorldParams.SECTION_CELLS.y
	for z: int in 2:
		var layout: WorldLayout = _model.layout_of(z)
		assert_eq(layout.theme_map.size(), cells)
		assert_eq(layout.track_map.size(), cells)
		var counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
		for value: int in layout.theme_map:
			assert_true(value < AreaTheme.COUNT, "tema valido")
			counts[value] += 1
		assert_true(counts[AreaTheme.SERVICE] > 0 or z == 1)
		assert_true(counts[AreaTheme.FRACTURE] > 0, "zone fragili con tema frattura")
		for index: int in cells:
			var code: int = layout.track_map[index]
			assert_true(
				(
					code == 0
					or code == ChunkData.DECOR_RAIL_H
					or code == ChunkData.DECOR_RAIL_V
					or code == ChunkData.DECOR_PLANKS
				)
			)
		# Il tema FRATTURA coincide con le zone fragili (e quindi mai vicino a pozzo e partenza).
		var checked: int = 0
		for y: int in range(0, WorldParams.SECTION_CELLS.y, 7):
			for x: int in range(0, WorldParams.SECTION_CELLS.x, 7):
				var cell: Vector2i = Vector2i(x, y)
				assert_eq(
					layout.theme_at(cell) == AreaTheme.FRACTURE,
					FragileZones.is_fragile(layout, cell)
				)
				checked += 1
		assert_true(checked > 300)
	assert_eq(_model.layout_of(0).theme_at(Vector2i(-1, 0)), AreaTheme.NATURAL)


func test_service_areas_have_frames_every_six_to_eight_cells_and_lamps() -> void:
	# Su una parete a nord lavorata i telai distano 6..8 celle e le lampade ~14 (sul tema).
	var layout: WorldLayout = _model.layout_of(0)
	var gaps: Array[int] = []
	var lamps: int = 0
	for y: int in range(20, 180):
		var last_frame: int = -100
		for x: int in range(4, 124):
			var cell: Vector2i = Vector2i(x, y)
			if layout.theme_at(cell) != AreaTheme.SERVICE:
				last_frame = -100
				continue
			var code: int = DecorPainter.decor_at(layout, x, y, true)
			if code == ChunkData.DECOR_TIMBER_FRAME or code == ChunkData.DECOR_TIMBER_POST:
				if last_frame >= 0:
					gaps.append(x - last_frame)
				last_frame = x
			elif code == ChunkData.DECOR_LAMP:
				lamps += 1
	assert_true(gaps.size() > 20, "campione di telai: %d" % gaps.size())
	for gap: int in gaps:
		assert_true(gap >= 6 and gap <= 8, "distanza tra telai %d" % gap)
	assert_true(lamps > 5, "lampade nelle zone lavorate: %d" % lamps)


func test_gen3_layouts_have_no_identity_fields() -> void:
	var old: WorldModel = WorldModel.new(SEED, WorldParams.PLAN_GEN_VERSION)
	for z: int in 2:
		var layout: WorldLayout = old.layout_of(z)
		assert_true(layout.theme_map.is_empty() and layout.track_map.is_empty())
		assert_true(layout.node_themes.is_empty() and layout.modules.is_empty())
		assert_eq(layout.theme_at(Vector2i(10, 10)), AreaTheme.NATURAL)
	assert_eq(AreaTheme.id_of(AreaTheme.SERVICE), &"service")
	assert_eq(AreaTheme.id_of(AreaTheme.CRYSTAL), &"crystal")
	assert_eq(AreaTheme.id_of(AreaTheme.FRACTURE), &"fracture")
	assert_eq(AreaTheme.id_of(AreaTheme.NATURAL), &"natural")
