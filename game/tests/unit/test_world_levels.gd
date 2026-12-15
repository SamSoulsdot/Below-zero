extends TestCase
## Mondo a due livelli (gen_version 3, Q-19): layout dal WorldPlan, pozzo, validatore sulla
## geometria reale, isolamento dei delta tra livelli, determinismo e gen 2 invariata.
## Solo geometria: nessun contenuto narrativo. Il codice gen 3 è congelato (hash golden):
## il campione di validazione è ridotto a 40 seed (il costo dei test era ~55 s con 200); la
## gen 4 (moduli) ha i suoi test in `test_modules` e `test_region_identity`.

const SEED: int = 20261213
const GEN: int = WorldParams.PLAN_GEN_VERSION
const VALIDATION_SEED_COUNT: int = 40
## Impronte golden (gen_version 3): layout e chunk del livello 1 per il seed principale.
const G1_LAYOUT: String = "1754d4ff0909c448aee47b6151bc0a1ec1ff102c16f1f68bfbef83319dab33a9"
const G1_SECTION: String = "d18220a791b418b0f9dd88604adba65bf02f4cf6c5600e9951b717f4bbd3ad47"
const G0_SECTION: String = "910c82e0df03f73f087666b48167d165d1a2a970723f5208c7313cb6744b6b4e"

var _model: WorldModel


func before_each() -> void:
	_model = WorldModel.new(SEED, GEN)


func test_both_levels_exist_and_differ() -> void:
	assert_eq(_model.gen_version, GEN)
	assert_eq(_model.level_count(), 2)
	assert_true(_model.plan != null, "il piano esiste")
	var l0: WorldLayout = _model.layout_of(0)
	var l1: WorldLayout = _model.layout_of(1)
	assert_true(l0 != null and l1 != null)
	assert_eq(l0.level, 0)
	assert_eq(l1.level, 1)
	assert_ne(l0.world_seed, l1.world_seed, "rumore diverso per livello")
	assert_eq(l0.world_seed, SEED, "il livello 0 usa il seed del mondo")
	assert_eq(l0.world_seed, WorldParams.level_noise_seed(SEED, 0))
	assert_eq(l1.world_seed, WorldParams.level_noise_seed(SEED, 1))
	assert_ne(_section_hash(0), _section_hash(1), "geometria diversa")
	assert_eq(l0.waypoints.size(), _model.plan.nodes_of_level(0).size())
	assert_eq(l1.waypoints.size(), _model.plan.nodes_of_level(1).size())


func test_level_noise_seed_and_supported_gens() -> void:
	assert_eq(WorldParams.level_noise_seed(7, 0), 7)
	assert_eq(WorldParams.level_noise_seed(0x1_0000_0007, 0), 7, "ridotto a 32 bit")
	assert_eq(WorldParams.level_noise_seed(7, 1), WorldParams.level_noise_seed(7, 1))
	assert_ne(WorldParams.level_noise_seed(7, 1), WorldParams.level_noise_seed(8, 1))
	for version: int in [2, 3, 4, 5]:
		assert_true(WorldParams.is_supported_gen(version), "gen %d supportata" % version)
	assert_false(WorldParams.is_supported_gen(1))
	assert_false(WorldParams.is_supported_gen(6))
	assert_eq(WorldParams.GEN_VERSION, 5)
	assert_eq(WorldParams.MODULES_GEN_VERSION, 4)
	assert_eq(WorldParams.PLAN_GEN_VERSION, 3)
	assert_eq(WorldParams.LEGACY_GEN_VERSION, 2)
	assert_false(WorldParams.uses_plan(2))
	assert_true(WorldParams.uses_plan(3) and WorldParams.uses_plan(4) and WorldParams.uses_plan(5))
	assert_false(WorldParams.uses_modules(3))
	assert_true(WorldParams.uses_modules(4) and WorldParams.uses_modules(5))
	assert_false(WorldParams.uses_objects(4))
	assert_true(WorldParams.uses_objects(5))


func test_shaft_same_xy_and_open_on_both_levels() -> void:
	var shaft: Vector2i = _model.layout_of(0).shaft_cell
	assert_true(_model.layout_of(0).has_shaft())
	assert_eq(_model.layout_of(1).shaft_cell, shaft, "stessa (x, y) sui due livelli")
	assert_eq(_model.layout_of(1).spawn_cell, shaft, "il livello 1 parte dalla testa del pozzo")
	assert_ne(_model.layout_of(0).spawn_cell, shaft, "il livello 0 parte dalla stazione")
	for z: int in 2:
		_model.set_level(z)
		assert_eq(_model.shaft_cell(), shaft)
		assert_eq(_model.shaft_position(), WorldParams.cell_center(shaft))
		assert_eq(_model.other_level(), 1 - z)
		for dy: int in range(-2, 3):
			for dx: int in range(-2, 3):
				if dx * dx + dy * dy <= 4:
					assert_false(_model.is_solid(shaft + Vector2i(dx, dy)), "pozzo aperto z=%d" % z)
	assert_true(_model.is_shaft_zone(shaft))
	assert_true(_model.is_shaft_zone(shaft + Vector2i(1, -1)))
	assert_false(_model.is_shaft_zone(shaft + Vector2i(2, 0)))


func test_real_validator_green_on_consecutive_seeds() -> void:
	var failures: Array[String] = []
	var emergency: int = 0
	for i: int in VALIDATION_SEED_COUNT:
		var world_seed: int = 1000 + i
		var plan: WorldPlan = WorldPlan.generate(world_seed)
		if plan.emergency:
			emergency += 1
		var result: Dictionary = WorldValidator.validate_world(world_seed, GEN, plan)
		if not bool(result["valid"]):
			failures.append("seed %d: %s" % [world_seed, result["errors"]])
	assert_eq(failures.size(), 0, "seed non validi: %s" % str(failures.slice(0, 3)))
	assert_eq(emergency, 0, "nessun plan di emergenza nel campione")


func test_validator_reports_levels_and_rejects_a_blocked_connection() -> void:
	var result: Dictionary = WorldValidator.validate_world(SEED, GEN)
	assert_true(bool(result["valid"]), str(result["errors"]))
	var levels: Array[Dictionary] = []
	levels.assign(result["levels"])
	assert_eq(levels.size(), 2)
	for level_result: Dictionary in levels:
		assert_eq(level_result["reachable_waypoints"], level_result["waypoint_count"])
		assert_true(bool(level_result["shaft_reachable"]))
	# Sigillo il pozzo del livello 0 con roccia: il validatore deve accorgersene.
	var layout: WorldLayout = _model.layout_of(0)
	var grid: PackedByteArray = WorldValidator.build_grid(layout)
	var width: int = WorldParams.SECTION_CELLS.x
	for dy: int in range(-4, 5):
		for dx: int in range(-4, 5):
			var cell: Vector2i = layout.shaft_cell + Vector2i(dx, dy)
			if maxi(absi(dx), absi(dy)) >= 2:
				grid[cell.y * width + cell.x] = Terrain.ROCK_H4
	var broken: Dictionary = WorldValidator.validate_grid(layout, grid)
	assert_false(bool(broken["valid"]), "pozzo isolato: deve fallire")
	assert_false(bool(broken["shaft_reachable"]))
	var legacy: Dictionary = WorldValidator.validate_world(SEED, 2)
	assert_true(bool(legacy["valid"]), "gen 2 ancora validabile")
	assert_eq(legacy["levels"].size(), 1)


func test_deltas_are_isolated_between_levels_and_survive_the_return() -> void:
	var cell0: Vector2i = _find_rock(0)
	assert_true(_model.dig(cell0), "scavo a z=0")
	assert_eq(_model.deltas.count(), 1)
	var cell1: Vector2i = _find_rock(1)
	_model.set_level(1)
	assert_eq(_model.deltas.count(), 0, "z=1 non vede il delta di z=0")
	assert_true(_model.dig(cell1), "scavo a z=1")
	assert_eq(_model.deltas_of(0).count(), 1)
	assert_eq(_model.deltas_of(1).count(), 1)
	assert_eq(_model.terrain_at(cell1), Terrain.RUBBLE)
	_model.set_level(0)
	assert_eq(_model.terrain_at(cell0), Terrain.RUBBLE, "il ritorno ritrova lo scavo di z=0")
	assert_eq(_model.deltas.count(), 1)
	assert_eq(_model.deltas_of(1).count(), 1)
	_model.set_level(1)
	assert_eq(_model.terrain_at(cell1), Terrain.RUBBLE, "e quello di z=1")


func test_set_level_keeps_chunks_in_cache_and_emits_only_for_the_active_level() -> void:
	var key: Vector2i = Vector2i(1, 1)
	var first: ChunkData = _model.get_chunk(key)
	var levels_seen: Array[int] = []
	_model.level_changed.connect(func(z: int) -> void: levels_seen.append(z))
	var changes: Array[Vector2i] = []
	_model.cell_changed.connect(func(cell: Vector2i, _t: int) -> void: changes.append(cell))
	_model.set_level(1)
	_model.set_level(1)
	assert_eq(levels_seen, [1] as Array[int], "un solo segnale, nessuno se il livello non cambia")
	var other: ChunkData = _model.get_chunk(key)
	assert_true(other != first, "chunk distinti per livello")
	_model.set_level(0)
	assert_true(_model.get_chunk(key) == first, "nessuna rigenerazione: stessa istanza in cache")
	_model.set_level(1)
	assert_true(_model.get_chunk(key) == other)
	_model.set_level(2)
	_model.set_level(-1)
	assert_eq(_model.level, 1, "livello inesistente ignorato")
	assert_true(_model.dig(_find_rock(1)))
	assert_eq(changes.size(), 1, "cell_changed solo per il livello attivo")


func test_load_level_deltas_validates_the_store_count_and_clears_caches() -> void:
	var cell: Vector2i = _find_rock(0)
	_model.dig(cell)
	var a: DeltaStore = _model.deltas_of(0)
	var wrong: Array[DeltaStore] = [DeltaStore.new()]
	assert_false(_model.load_level_deltas(wrong), "uno store per due livelli: rifiutato")
	assert_eq(_model.terrain_at(cell), Terrain.RUBBLE, "nulla è cambiato")
	var stores: Array[DeltaStore] = [DeltaStore.new(), DeltaStore.new()]
	stores[1].record(_find_rock(1), Terrain.RUBBLE)
	assert_true(_model.load_level_deltas(stores))
	assert_ne(_model.terrain_at(cell), Terrain.RUBBLE, "cache svuotata: il vecchio scavo è sparito")
	assert_true(_model.deltas == stores[0])
	assert_eq(_model.deltas_of(1).count(), 1)
	_model.set_level(1)
	assert_eq(_model.terrain_at(_find_rock(1)), Terrain.RUBBLE, "delta caricato su z=1")
	assert_true(a != _model.deltas)
	var legacy: WorldModel = WorldModel.new(SEED, 2)
	var two: Array[DeltaStore] = [DeltaStore.new(), DeltaStore.new()]
	assert_false(legacy.load_level_deltas(two), "gen 2 ha un solo livello")


func test_dirty_flags_cover_all_levels_and_station_position_is_level_zero() -> void:
	assert_false(_model.is_dirty())
	_model.set_level(1)
	_model.dig(_find_rock(1))
	assert_true(_model.is_dirty())
	_model.set_level(0)
	assert_true(_model.is_dirty(), "sporco anche con z=1 non attivo")
	_model.mark_clean()
	assert_false(_model.is_dirty())
	assert_false(_model.deltas_of(1).is_dirty())
	var station: Vector2 = WorldParams.cell_center(_model.layout_of(0).spawn_cell)
	assert_eq(_model.station_position(), station)
	_model.set_level(1)
	assert_eq(_model.station_position(), station, "invariata a livello 1")
	assert_eq(_model.spawn_position(), WorldParams.cell_center(_model.layout_of(1).spawn_cell))
	_model.set_level(0)
	assert_eq(_model.spawn_position(), station)


func test_frozen_plan_is_used_and_a_mismatching_seed_is_regenerated() -> void:
	var frozen: WorldPlan = WorldPlan.generate(SEED)
	var same: WorldModel = WorldModel.new(SEED, GEN, frozen)
	assert_true(same.plan == frozen, "il piano congelato viene usato")
	assert_eq(_section_hash_of(same, 1), _section_hash(1), "stessa geometria")
	# Il percorso «seed diverso» emette push_error (e check_game segnala ogni ERROR): si
	# verifica il predicato usato dal costruttore, non il messaggio.
	var foreign: WorldPlan = WorldPlan.generate(SEED + 1)
	assert_true(WorldModel.plan_matches_seed(frozen, SEED))
	assert_true(WorldModel.plan_matches_seed(frozen, SEED + 0x1_0000_0000), "confronto a 32 bit")
	assert_false(WorldModel.plan_matches_seed(foreign, SEED))
	assert_false(WorldModel.plan_matches_seed(null, SEED))
	var legacy: WorldModel = WorldModel.new(SEED, 2, frozen)
	assert_true(legacy.plan == null, "gen 2 non ha piano")
	assert_eq(legacy.other_level(), -1)
	assert_false(legacy.has_shaft())
	assert_eq(legacy.shaft_cell(), WorldLayout.NO_SHAFT)


func test_no_fragile_cell_near_the_shaft_on_either_level() -> void:
	var checked: int = 0
	for world_seed: int in [SEED, 1, 2, 3, 99, 4000000000]:
		var model: WorldModel = WorldModel.new(world_seed, GEN)
		for z: int in 2:
			model.set_level(z)
			var shaft: Vector2i = model.shaft_cell()
			for dy: int in range(-6, 7):
				for dx: int in range(-6, 7):
					if dx * dx + dy * dy <= 36:
						checked += 1
						assert_false(model.is_fragile(shaft + Vector2i(dx, dy)), "cella fragile")
	assert_true(checked > 1000)


func test_galleries_are_wide_and_the_start_chamber_is_exact() -> void:
	for z: int in 2:
		var layout: WorldLayout = _model.layout_of(z)
		assert_true(layout.corridor_discs.size() > 0 and layout.corridor_discs.size() % 3 == 0)
		for i: int in range(2, layout.corridor_discs.size(), 3):
			assert_true(layout.corridor_discs[i] >= 2, "raggio di scavo >= 2")
		var start_node: PlanNode = _model.plan.nodes_of_level(z)[0]
		for node: PlanNode in _model.plan.nodes_of_level(z):
			var is_start: bool = node.kind == PlanNode.KIND_STATION
			is_start = is_start or (z == 1 and node.kind == PlanNode.KIND_SHAFT_HEAD)
			if is_start:
				start_node = node
		assert_eq(layout.waypoints[0], start_node.pos, "indice 0 = partenza")
		assert_eq(layout.radius_of(0), start_node.radius)
		# Camera di partenza aperta con raggio esatto (nessuna ondulazione del rumore).
		_model.set_level(z)
		var r: int = layout.radius_of(0)
		for d: Vector2i in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
			assert_false(_model.is_solid(layout.spawn_cell + d), "bordo della partenza z=%d" % z)
	var crystals: int = 0
	for flag: int in _model.layout_of(0).crystal_chamber:
		crystals += flag
	assert_true(crystals >= 1, "almeno una camera con cristalli")


func test_golden_level_hashes_for_the_main_seed() -> void:
	assert_eq(GoldenHelper.layout_hash(_model.layout_of(1)), G1_LAYOUT, "layout z=1")
	assert_eq(_section_hash(1), G1_SECTION, "intera sezione z=1")
	assert_eq(_section_hash(0), G0_SECTION, "intera sezione z=0")


func test_visit_order_does_not_change_a_level() -> void:
	var keys: Array[Vector2i] = []
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			keys.append(Vector2i(cx, cy))
	var forward: Dictionary[Vector2i, String] = _hashes(keys, 1)
	var reversed_keys: Array[Vector2i] = keys.duplicate()
	reversed_keys.reverse()
	assert_eq(_hashes(reversed_keys, 1), forward, "ordine inverso")
	var shuffled: Array[Vector2i] = keys.duplicate()
	for i: int in range(shuffled.size() - 1, 0, -1):
		var j: int = Rng.hash1(4242, i) % (i + 1)
		var swap: Vector2i = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = swap
	assert_eq(_hashes(shuffled, 1), forward, "ordine mescolato")
	# Visitare l'altro livello in mezzo non altera nulla.
	var model: WorldModel = WorldModel.new(SEED, GEN)
	var mixed: Dictionary[Vector2i, String] = {}
	for key: Vector2i in shuffled:
		model.set_level(0)
		model.get_chunk(key)
		model.set_level(1)
		mixed[key] = model.get_chunk(key).content_hash()
	assert_eq(mixed, forward, "alternando i livelli")


func test_gen2_behaviour_is_unchanged() -> void:
	var model: WorldModel = WorldModel.new(SEED, 2)
	assert_eq(model.gen_version, 2)
	assert_eq(model.level_count(), 1)
	assert_true(model.plan == null)
	assert_false(model.has_shaft())
	assert_eq(model.shaft_position(), Vector2.ZERO)
	assert_eq(model.other_level(), -1)
	assert_false(model.is_shaft_zone(model.layout.spawn_cell))
	assert_eq(model.layout.waypoints.size(), WorldParams.WAYPOINT_COUNT)
	assert_eq(model.station_position(), model.spawn_position())
	var reference: WorldLayout = WorldLayout.new(SEED)
	assert_eq(GoldenHelper.layout_hash(model.layout), GoldenHelper.layout_hash(reference))
	assert_eq(
		_section_hash_of(model, 0), GoldenHelper.section_hash(SEED), "come il generatore legacy"
	)
	model.set_level(1)
	assert_eq(model.level, 0, "gen 2: nessun livello 1")


func test_measure_generation_times() -> void:
	var t0: int = Time.get_ticks_usec()
	var plan: WorldPlan = WorldPlan.generate(SEED + 17)
	var t1: int = Time.get_ticks_usec()
	var l0: WorldLayout = WorldLayout.from_plan(plan, 0)
	var l1: WorldLayout = WorldLayout.from_plan(plan, 1)
	var t2: int = Time.get_ticks_usec()
	var chunks: int = 0
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			ChunkGenerator.generate(l1, Vector2i(cx, cy))
			chunks += 1
	var t3: int = Time.get_ticks_usec()
	var validated: Dictionary = WorldValidator.validate_layout(l0)
	var t4: int = Time.get_ticks_usec()
	print(
		(
			(
				"[misura desktop/container] plan=%d us, 2 layout=%d us, %d chunk z=1=%d us,"
				+ " validazione livello (genera+flood)=%d us"
			)
			% [t1 - t0, t2 - t1, chunks, t3 - t2, t4 - t3]
		)
	)
	assert_true(bool(validated["valid"]))
	assert_eq(chunks, 24)


func _section_hash(z: int) -> String:
	return _section_hash_of(_model, z)


## Impronta (SHA-256) di terreno, decorazioni e giacimenti di tutti i chunk del livello `z`.
func _section_hash_of(model: WorldModel, z: int) -> String:
	var layout: WorldLayout = model.layout_of(z)
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			var chunk: ChunkData = ChunkGenerator.generate(layout, Vector2i(cx, cy))
			ctx.update(chunk.content_hash().to_utf8_buffer())
	return ctx.finish().hex_encode()


func _hashes(keys: Array[Vector2i], z: int) -> Dictionary[Vector2i, String]:
	var model: WorldModel = WorldModel.new(SEED, GEN)
	model.set_level(z)
	var out: Dictionary[Vector2i, String] = {}
	for key: Vector2i in keys:
		out[key] = model.get_chunk(key).content_hash()
	return out


## Prima cella di roccia scavabile (H1..H3) del livello `z`, in ordine di scansione.
func _find_rock(z: int) -> Vector2i:
	var layout: WorldLayout = _model.layout_of(z)
	var layout_cell: Vector2i = layout.spawn_cell
	var chunk: ChunkData = ChunkGenerator.generate(layout, WorldParams.chunk_of(layout_cell))
	var origin: Vector2i = WorldParams.chunk_of(layout_cell) * WorldParams.CHUNK_SIZE
	for index: int in chunk.terrain.size():
		if Terrain.is_diggable(chunk.terrain[index]):
			var size: int = WorldParams.CHUNK_SIZE
			return origin + Vector2i(index % size, index / size)
	return layout_cell
