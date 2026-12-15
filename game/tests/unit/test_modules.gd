extends TestCase
## Moduli ambientali autoriali e generazione gen_version 4 (Ciclo 3): libreria, assegnazione,
## applicazione alla geometria reale, regole delle decorazioni, indipendenza dall'ordine,
## validatore e hash golden. Il codice gen 2 e gen 3 resta coperto da `test_generation` e
## `test_world_levels` (hash invariati). Qui la gen 4 si usa SEMPRE in modo esplicito
## (`MODULES_GEN_VERSION`): la 5 (oggetti, nascondigli) ha i suoi test in `test_secrets`.

const SEED: int = 20261213
const GEN: int = WorldParams.MODULES_GEN_VERSION
const ASSIGN_SEED_COUNT: int = 60
const VALIDATION_SEED_COUNT: int = 60
const DECOR_SEEDS: Array[int] = [SEED, 1, 2, 99, 4000000000]
const COUNT_STRIDE: int = 40
## Impronte golden gen_version 4 (seed 20261213): chunk campione dei due livelli, sezione
## intera di ogni livello e dei moduli collocati.
const G4_CHUNKS_L0: Dictionary[Vector2i, String] = {
	Vector2i(0, 0): "487ba4aaf4df557fbdb452c8b9cf9bbf4516663540c3844bc9dba13376166764",
	Vector2i(1, 2): "b9f64efc5f750201bd2c44e83ea85926ae776feef058f99a205ddfbe42aee251",
	Vector2i(3, 5): "250c6cee55afacb11826685700933023ab97fdf2376f3f886863d279720c349c",
	Vector2i(2, 3): "eaf6615fa4358e0ccfb428d3ba36c1118d9586e295b264df67c36894022c3fbc",
}
const G4_CHUNKS_L1: Dictionary[Vector2i, String] = {
	Vector2i(0, 0): "1d90c891fbefd715b15f4b429414a3f2331433cc49bb2a2e618c619768bc7971",
	Vector2i(1, 2): "c3596f67c86659c99648cfa449d1bc68ef65fc15be2b41c67cb97efcca3196b1",
	Vector2i(3, 5): "11da6d20820bd632a718ce71c4de01cecf5f324eacd70bbd7b74eba03da4ceac",
	Vector2i(2, 3): "110e60d35fbfbb2c1300f9271e4db6d5222e644a5a886d734bfe44236000c002",
}
const G4_SECTION_L0: String = "78cc3df3ae3fdce2c103eefb32f43ef6d768221e5aa0c2e0ab6dc96f39e70067"
const G4_SECTION_L1: String = "56752114d650b7b0e58d3cc2f91a8fa79f4906bf5534e1e6fe3387a9eaf27b78"
const G4_MODULES: String = "3c424161837e5f5f66d47f6775bf46c57b75cf60253ffbaf3c4b27a7bce614a9"

var _model: WorldModel


func before_each() -> void:
	_model = WorldModel.new(SEED, GEN)


func test_library_has_enough_valid_neutral_modules() -> void:
	var all: Array[ModuleDef] = ModuleLibrary.all()
	assert_true(all.size() >= 10, "almeno 10 moduli: %d" % all.size())
	var seen: Dictionary[StringName, bool] = {}
	for def: ModuleDef in all:
		assert_false(seen.has(def.id), "id duplicato %s" % def.id)
		seen[def.id] = true
		assert_true(def.size.x <= ModuleDef.MAX_SIZE and def.size.y <= ModuleDef.MAX_SIZE, def.id)
		assert_true(def.size.x % 2 == 1 and def.size.y % 2 == 1, "dimensioni dispari %s" % def.id)
		assert_eq(def.ops.size(), def.size.x * def.size.y)
		assert_eq(def.decor.size(), def.ops.size())
		assert_true(ModuleLibrary.get_def(def.id) == def)
		var center: Vector2i = def.center()
		assert_eq(
			def.op_at(center.x, center.y, false), ModuleDef.OP_OPEN, "centro aperto %s" % def.id
		)
		for value: int in def.decor:
			var known: bool = value == 0 or (value >= 1 and value <= ChunkData.DECOR_PROP_LAST)
			known = (
				known
				or (value >= ChunkData.DECOR_FLOOR_FIRST and value <= ChunkData.DECOR_FLOOR_LAST)
			)
			assert_true(known, "codice decor %d in %s" % [value, def.id])
	assert_true(ModuleLibrary.get_def(&"inesistente") == null)


func test_every_module_is_connected_to_its_center_and_props_lean_on_rock() -> void:
	for def: ModuleDef in ModuleLibrary.all():
		var open_cells: int = 0
		for index: int in def.ops.size():
			if def.ops[index] == ModuleDef.OP_OPEN:
				open_cells += 1
		var reached: int = _reachable_from_center(def)
		assert_eq(reached, open_cells, "celle aperte non connesse al centro in %s" % def.id)
		for y: int in def.size.y:
			for x: int in def.size.x:
				var code: int = def.decor_at(x, y, false)
				if code == ChunkData.DECOR_NONE or code >= ChunkData.DECOR_FLOOR_FIRST:
					continue
				var rock_north: bool = y > 0 and def.op_at(x, y - 1, false) == ModuleDef.OP_ROCK
				assert_true(
					rock_north, "oggetto senza roccia a nord in %s (%d, %d)" % [def.id, x, y]
				)


func test_roles_lights_and_themes_of_the_library() -> void:
	assert_eq(ModuleLibrary.with_role(ModuleDef.ROLE_STATION).size(), 1)
	assert_eq(ModuleLibrary.with_role(ModuleDef.ROLE_SHAFT).size(), 1)
	assert_true(ModuleLibrary.with_role(ModuleDef.ROLE_LANDMARK).size() >= 6)
	for light: StringName in [ModuleDef.LIGHT_AMBER, ModuleDef.LIGHT_CYAN, ModuleDef.LIGHT_MIXED]:
		assert_true(ModuleLibrary.landmarks_with_light(light).size() >= 2, "luce %s" % light)
	for def: ModuleDef in ModuleLibrary.with_role(ModuleDef.ROLE_LANDMARK):
		var lamps: int = def.count_decor(ChunkData.DECOR_LAMP)
		var crystals: int = 0
		for code: int in range(ChunkData.DECOR_CRYSTAL_FIRST, ChunkData.DECOR_CRYSTAL_LAST + 1):
			crystals += def.count_decor(code)
		if def.light == ModuleDef.LIGHT_AMBER:
			assert_true(lamps >= 1 and crystals == 0, "landmark ambra %s" % def.id)
		elif def.light == ModuleDef.LIGHT_CYAN:
			assert_true(lamps == 0 and crystals >= 3, "landmark ciano %s" % def.id)
		else:
			assert_true(lamps >= 1 and crystals >= 1, "landmark misto %s" % def.id)
	for theme: int in [AreaTheme.SERVICE, AreaTheme.NATURAL, AreaTheme.CRYSTAL]:
		assert_true(
			ModuleLibrary.minors_with_theme(theme).size() >= 2, "minori del tema %d" % theme
		)
	var shaft: ModuleDef = ModuleLibrary.with_role(ModuleDef.ROLE_SHAFT)[0]
	assert_true(shaft.count_decor(ChunkData.DECOR_LAMP) >= 2, "anticamera del pozzo con lampade")


func test_mirroring_is_horizontal_only_and_respects_no_mirror() -> void:
	var mirrored_seen: int = 0
	var straight_seen: int = 0
	for def: ModuleDef in ModuleLibrary.all():
		for y: int in def.size.y:
			for x: int in def.size.x:
				assert_eq(
					def.op_at(x, y, true),
					def.op_at(def.size.x - 1 - x, y, false),
					"specchio %s" % def.id
				)
				assert_eq(def.decor_at(x, y, true), def.decor_at(def.size.x - 1 - x, y, false))
	for world_seed: int in ASSIGN_SEED_COUNT:
		var result: ModuleAssigner.Result = ModuleAssigner.assign_plan(
			WorldPlan.generate(world_seed)
		)
		for placement: ModulePlacement in result.placements:
			if placement.def.no_mirror:
				assert_false(placement.mirrored, "%s non si specchia" % placement.module_id)
			if placement.mirrored:
				mirrored_seen += 1
			else:
				straight_seen += 1
	assert_true(mirrored_seen > 50 and straight_seen > 50, "specchiatura mista nel campione")


func test_assignment_rules_over_many_seeds() -> void:
	var minors: int = 0
	var ordinary: int = 0
	var signatures: Dictionary[String, bool] = {}
	for world_seed: int in ASSIGN_SEED_COUNT:
		var plan: WorldPlan = WorldPlan.generate(world_seed)
		var result: ModuleAssigner.Result = ModuleAssigner.assign_plan(plan)
		var again: ModuleAssigner.Result = ModuleAssigner.assign_plan(plan)
		assert_eq(_signature(result), _signature(again), "assegnazione deterministica")
		assert_eq(
			result.unplaced_landmarks.size(), 0, "ogni landmark ha un modulo (seed %d)" % world_seed
		)
		var landmark_ids: Dictionary[StringName, bool] = {}
		var lights: Dictionary[StringName, bool] = {}
		var fixed: int = 0
		for placement: ModulePlacement in result.placements:
			var node: PlanNode = plan.node_at(placement.node_id)
			assert_true(placement.area.get_area() > 0 and placement.rect().encloses(placement.area))
			assert_true(placement.area.has_point(node.pos), "il centro resta nell'ingombro")
			match placement.def.role:
				ModuleDef.ROLE_LANDMARK:
					assert_eq(node.kind, PlanNode.KIND_LANDMARK)
					assert_false(landmark_ids.has(placement.module_id), "landmark distinti")
					landmark_ids[placement.module_id] = true
					lights[placement.def.light] = true
				ModuleDef.ROLE_MINOR:
					minors += 1
					assert_eq(placement.def.theme, result.node_themes[node.id], "minore per tema")
				ModuleDef.ROLE_STATION:
					assert_eq(node.kind, PlanNode.KIND_STATION)
					fixed += 1
				ModuleDef.ROLE_SHAFT:
					assert_eq(node.kind, PlanNode.KIND_SHAFT_HEAD)
					fixed += 1
		assert_eq(landmark_ids.size(), WorldPlan.LANDMARK_COUNT, "3 landmark con moduli diversi")
		assert_eq(lights.size(), 3, "ambra, ciano e misto (seed %d)" % world_seed)
		assert_eq(fixed, 3, "stazione e due teste di pozzo")
		for level: int in WorldPlan.LEVEL_COUNT:
			var on_level: Array[ModulePlacement] = result.of_level(plan, level)
			for i: int in on_level.size():
				assert_true(
					ModuleAssigner.fits(on_level[i].area, [] as Array[ModulePlacement]),
					"dentro la sezione"
				)
				for j: int in range(i + 1, on_level.size()):
					assert_false(
						on_level[i].area.intersects(on_level[j].area), "ingombri sovrapposti"
					)
		for node: PlanNode in plan.nodes:
			if node.kind == PlanNode.KIND_CHAMBER or node.kind == PlanNode.KIND_JUNCTION:
				ordinary += 1
		signatures[_signature(result)] = true
	var share: int = minors * 100 / ordinary
	assert_true(
		share >= 25 and share <= 55, "circa il 40%% delle camere ha un modulo: %d%%" % share
	)
	assert_true(signatures.size() >= ASSIGN_SEED_COUNT - 2, "seed diversi, assegnazioni diverse")


func test_two_seeds_give_different_assignments() -> void:
	var a: ModuleAssigner.Result = ModuleAssigner.assign_plan(WorldPlan.generate(SEED))
	var b: ModuleAssigner.Result = ModuleAssigner.assign_plan(WorldPlan.generate(SEED + 1))
	assert_ne(_signature(a), _signature(b))


func test_modules_are_applied_to_the_real_geometry() -> void:
	var crossing: int = 0
	var cs: int = WorldParams.CHUNK_SIZE
	for z: int in 2:
		_model.set_level(z)
		var layout: WorldLayout = _model.layout_of(z)
		assert_true(layout.modules.size() >= 5, "moduli sul livello %d" % z)
		for placement: ModulePlacement in layout.modules:
			var area: Rect2i = placement.area
			if (
				area.position.x / cs != (area.end.x - 1) / cs
				or area.position.y / cs != (area.end.y - 1) / cs
			):
				crossing += 1
			for y: int in range(area.position.y, area.end.y):
				for x: int in range(area.position.x, area.end.x):
					var cell: Vector2i = Vector2i(x, y)
					var op: int = placement.def.op_at(
						x - placement.origin.x, y - placement.origin.y, placement.mirrored
					)
					if op == ModuleDef.OP_OPEN:
						assert_false(
							_model.is_solid(cell),
							"%s: cella aperta forzata %s" % [placement.module_id, cell]
						)
					elif op == ModuleDef.OP_ROCK and not _model.is_solid(cell):
						assert_true(
							_is_reopened(layout, cell),
							"%s: roccia forzata aperta %s" % [placement.module_id, cell]
						)
	assert_true(crossing >= 1, "almeno un modulo a cavallo di due chunk")


func test_decor_rules_hold_on_gen4_for_both_levels() -> void:
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(2 * COUNT_STRIDE)
	for world_seed: int in DECOR_SEEDS:
		var model: WorldModel = WorldModel.new(world_seed, GEN)
		for z: int in 2:
			model.set_level(z)
			var shaft: Vector2i = model.shaft_cell()
			for cy: int in WorldParams.SECTION_CHUNKS.y:
				for cx: int in WorldParams.SECTION_CHUNKS.x:
					var chunk: ChunkData = model.get_chunk(Vector2i(cx, cy))
					for index: int in chunk.decor.size():
						var code: int = chunk.decor[index]
						if code == ChunkData.DECOR_NONE:
							continue
						var cell: Vector2i = Vector2i(cx * 32 + index % 32, cy * 32 + index / 32)
						var where: String = (
							"seed %d z=%d cella %s codice %d" % [world_seed, z, cell, code]
						)
						assert_eq(
							chunk.terrain[index], Terrain.OPEN, "decor su cella aperta: " + where
						)
						var is_prop: bool = code <= ChunkData.DECOR_PROP_LAST
						var is_decal: bool = (
							code >= ChunkData.DECOR_FLOOR_FIRST
							and code <= ChunkData.DECOR_FLOOR_LAST
						)
						assert_true(is_prop or is_decal, "codice valido: " + where)
						if is_prop:
							assert_true(model.is_solid(cell + Vector2i.UP), "nord solido: " + where)
						var from_shaft: Vector2i = cell - shaft
						assert_true(
							maxi(absi(from_shaft.x), absi(from_shaft.y)) > 2,
							"pozzo libero: " + where
						)
						counts[z * COUNT_STRIDE + code] += 1
	for code: int in [ChunkData.DECOR_TIMBER_FRAME, ChunkData.DECOR_LAMP, ChunkData.DECOR_CRATE]:
		assert_true(counts[code] > 0, "livello 0 con codice %d" % code)
	assert_true(counts[ChunkData.DECOR_RAIL_H] + counts[ChunkData.DECOR_RAIL_V] > 0, "rotaie")
	assert_true(counts[ChunkData.DECOR_CABLE_H] > 0, "cavi")
	var deep: int = COUNT_STRIDE
	assert_true(counts[deep + ChunkData.DECOR_STALAGMITE] > 0, "stalagmiti al livello 1")
	assert_true(counts[deep + ChunkData.DECOR_PUDDLE] > 0, "pozzanghere al livello 1")
	var crystals0: int = counts[1] + counts[2] + counts[3]
	var crystals1: int = counts[deep + 1] + counts[deep + 2] + counts[deep + 3]
	assert_true(
		crystals1 > crystals0,
		"più cristalli al livello più profondo: %d > %d" % [crystals1, crystals0]
	)


func test_shaft_start_and_fragile_guarantees_hold_on_gen4() -> void:
	for world_seed: int in DECOR_SEEDS:
		var model: WorldModel = WorldModel.new(world_seed, GEN)
		for z: int in 2:
			model.set_level(z)
			var shaft: Vector2i = model.shaft_cell()
			var start: Vector2i = model.layout.spawn_cell
			var r: int = model.layout.radius_of(0)
			for dy: int in range(-9, 10):
				for dx: int in range(-9, 10):
					var cell: Vector2i = shaft + Vector2i(dx, dy)
					if (
						dx * dx + dy * dy
						<= WorldLayout.SHAFT_OPEN_RADIUS * WorldLayout.SHAFT_OPEN_RADIUS
					):
						assert_false(model.is_solid(cell), "disco del pozzo aperto")
					if dx * dx + dy * dy <= 36:
						assert_false(model.is_fragile(cell), "nessuna zona fragile vicino al pozzo")
					var s: Vector2i = start + Vector2i(dx, dy)
					if dx * dx + dy * dy <= r * r:
						assert_false(model.is_solid(s), "camera di partenza esatta z=%d" % z)


func test_visit_order_does_not_change_gen4_levels() -> void:
	var keys: Array[Vector2i] = []
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			keys.append(Vector2i(cx, cy))
	var shuffled: Array[Vector2i] = keys.duplicate()
	for i: int in range(shuffled.size() - 1, 0, -1):
		var j: int = Rng.hash1(4242, i) % (i + 1)
		var swap: Vector2i = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = swap
	var reversed_keys: Array[Vector2i] = keys.duplicate()
	reversed_keys.reverse()
	for z: int in 2:
		var forward: Dictionary[Vector2i, String] = _hashes(keys, z)
		assert_eq(_hashes(reversed_keys, z), forward, "ordine inverso z=%d" % z)
		assert_eq(_hashes(shuffled, z), forward, "ordine mescolato z=%d" % z)
	var mixed: WorldModel = WorldModel.new(SEED, GEN)
	var expected: Dictionary[Vector2i, String] = _hashes(keys, 1)
	for key: Vector2i in shuffled:
		mixed.set_level(0)
		mixed.get_chunk(key)
		mixed.set_level(1)
		assert_eq(mixed.get_chunk(key).content_hash(), expected[key], "alternando i livelli")


func test_golden_gen4_hashes_for_the_main_seed() -> void:
	assert_eq(_model.gen_version, 4)
	for key: Vector2i in G4_CHUNKS_L0:
		_model.set_level(0)
		assert_eq(_model.get_chunk(key).content_hash(), G4_CHUNKS_L0[key], "z=0 chunk %s" % key)
	for key: Vector2i in G4_CHUNKS_L1:
		_model.set_level(1)
		assert_eq(_model.get_chunk(key).content_hash(), G4_CHUNKS_L1[key], "z=1 chunk %s" % key)
	assert_eq(section_hash(_model, 0), G4_SECTION_L0, "intera sezione z=0")
	assert_eq(section_hash(_model, 1), G4_SECTION_L1, "intera sezione z=1")
	assert_eq(modules_hash(_model), G4_MODULES, "moduli collocati")


func test_gen3_layouts_carry_no_modules_or_props() -> void:
	var old: WorldModel = WorldModel.new(SEED, WorldParams.PLAN_GEN_VERSION)
	for z: int in 2:
		assert_true(old.layout_of(z).modules.is_empty())
		assert_false(old.layout_of(z).has_identity())
		old.set_level(z)
		for cy: int in WorldParams.SECTION_CHUNKS.y:
			for cx: int in WorldParams.SECTION_CHUNKS.x:
				for code: int in old.get_chunk(Vector2i(cx, cy)).decor:
					assert_true(code <= ChunkData.DECOR_CRYSTAL_LAST, "gen 3 solo cristalli")


func test_validator_green_on_gen4_seeds_and_reports_modules() -> void:
	var failures: Array[String] = []
	var modules: int = 0
	var start: int = Time.get_ticks_msec()
	for i: int in VALIDATION_SEED_COUNT:
		var world_seed: int = 3000 + i
		var result: Dictionary = WorldValidator.validate_world(world_seed, GEN)
		if not bool(result["valid"]):
			failures.append("seed %d: %s" % [world_seed, result["errors"]])
		for level_result: Dictionary in result["levels"]:
			modules += int(level_result["module_count"])
	print(
		(
			"[misura] validazione gen 4: %d seed in %d ms"
			% [VALIDATION_SEED_COUNT, Time.get_ticks_msec() - start]
		)
	)
	assert_eq(failures.size(), 0, "seed non validi: %s" % str(failures.slice(0, 3)))
	assert_true(modules > VALIDATION_SEED_COUNT * 8, "moduli collocati: %d" % modules)


func test_validator_catches_a_module_that_closes_a_node_or_overlaps() -> void:
	var layout: WorldLayout = _model.layout_of(0)
	var grid: PackedByteArray = WorldValidator.build_grid(layout)
	assert_true(bool(WorldValidator.validate_grid(layout, grid)["valid"]), "base valida")
	var width: int = WorldParams.SECTION_CELLS.x
	var target: ModulePlacement = layout.modules[2]
	var center: Vector2i = target.center_cell()
	var sealed: PackedByteArray = grid.duplicate()
	sealed[center.y * width + center.x] = Terrain.ROCK_H4
	var closed: Dictionary = WorldValidator.validate_grid(layout, sealed)
	assert_false(bool(closed["valid"]), "modulo che chiude un nodo")
	assert_true(str(closed["errors"]).contains(str(target.module_id)), str(closed["errors"]))
	layout.modules.append(target)
	var overlapping: Dictionary = WorldValidator.validate_grid(layout, grid)
	assert_false(bool(overlapping["valid"]), "moduli sovrapposti")
	layout.modules.pop_back()


func test_gen4_world_model_api_and_costs() -> void:
	for z: int in 2:
		var layout: WorldLayout = _model.layout_of(z)
		assert_eq(layout.gen_version, 4)
		assert_true(layout.has_identity())
		for placement: ModulePlacement in layout.modules:
			assert_true(ModuleLibrary.get_def(placement.module_id) == placement.def)
			assert_eq(placement.origin + placement.def.center(), placement.center_cell())
	var t0: int = Time.get_ticks_usec()
	var plan: WorldPlan = WorldPlan.generate(SEED + 17)
	var t1: int = Time.get_ticks_usec()
	var l0: WorldLayout = WorldLayout.from_plan(plan, 0, GEN)
	var l1: WorldLayout = WorldLayout.from_plan(plan, 1, GEN)
	var t2: int = Time.get_ticks_usec()
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			ChunkGenerator.generate(l1, Vector2i(cx, cy))
	var t3: int = Time.get_ticks_usec()
	print(
		(
			(
				"[misura desktop/container] gen 4: plan=%d us, 2 layout con identità=%d us,"
				+ " 24 chunk z=1 con decor=%d us"
			)
			% [t1 - t0, t2 - t1, t3 - t2]
		)
	)
	assert_true(l0.modules.size() > 0 and l1.modules.size() > 0)


## Impronta (SHA-256) di tutti i chunk del livello `z` del modello.
static func section_hash(model: WorldModel, z: int) -> String:
	var layout: WorldLayout = model.layout_of(z)
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			var chunk: ChunkData = ChunkGenerator.generate(layout, Vector2i(cx, cy))
			ctx.update(chunk.content_hash().to_utf8_buffer())
	return ctx.finish().hex_encode()


## Impronta dei moduli collocati (id, ingombro, specchiatura) e dei temi dei due livelli.
static func modules_hash(model: WorldModel) -> String:
	var parts: PackedInt32Array = PackedInt32Array()
	for z: int in model.level_count():
		var layout: WorldLayout = model.layout_of(z)
		for placement: ModulePlacement in layout.modules:
			parts.append(str(placement.module_id).hash())
			parts.append(placement.area.position.x)
			parts.append(placement.area.position.y)
			parts.append(placement.area.size.x)
			parts.append(placement.area.size.y)
			parts.append(1 if placement.mirrored else 0)
		for theme: int in layout.node_themes:
			parts.append(theme)
		for theme: int in layout.gallery_themes:
			parts.append(theme)
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(parts.to_byte_array())
	return ctx.finish().hex_encode()


func _reachable_from_center(def: ModuleDef) -> int:
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(def.ops.size())
	var width: int = def.size.x
	var center: Vector2i = def.center()
	var queue: Array[Vector2i] = [center]
	seen[center.y * width + center.x] = 1
	var head: int = 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var next: Vector2i = at + step
			if next.x < 0 or next.y < 0 or next.x >= width or next.y >= def.size.y:
				continue
			var index: int = next.y * width + next.x
			if seen[index] == 0 and def.ops[index] == ModuleDef.OP_OPEN:
				seen[index] = 1
				queue.append(next)
	return queue.size()


## True se la cella può essere stata riaperta da gallerie, pozzo o camera di partenza.
func _is_reopened(layout: WorldLayout, cell: Vector2i) -> bool:
	if layout.has_shaft():
		var from_shaft: Vector2i = cell - layout.shaft_cell
		var r: int = WorldLayout.SHAFT_OPEN_RADIUS
		if from_shaft.x * from_shaft.x + from_shaft.y * from_shaft.y <= r * r:
			return true
	var from_start: Vector2i = cell - layout.waypoints[0]
	if (
		from_start.x * from_start.x + from_start.y * from_start.y
		<= layout.radius_of(0) * layout.radius_of(0)
	):
		return true
	var discs: PackedInt32Array = layout.corridor_discs
	for i: int in range(0, discs.size(), 3):
		var dx: int = cell.x - discs[i]
		var dy: int = cell.y - discs[i + 1]
		if dx * dx + dy * dy <= discs[i + 2] * discs[i + 2]:
			return true
	return false


func _signature(result: ModuleAssigner.Result) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for placement: ModulePlacement in result.placements:
		parts.append(
			"%s@%s%s" % [placement.module_id, placement.area, "m" if placement.mirrored else ""]
		)
	return ",".join(parts)


func _hashes(keys: Array[Vector2i], z: int) -> Dictionary[Vector2i, String]:
	var model: WorldModel = WorldModel.new(SEED, GEN)
	model.set_level(z)
	var out: Dictionary[Vector2i, String] = {}
	for key: Vector2i in keys:
		out[key] = model.get_chunk(key).content_hash()
	return out
