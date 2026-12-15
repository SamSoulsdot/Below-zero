extends TestCase
## Generazione gen_version 5 (Ciclo 4): oggetti interagibili nei moduli, terminale della
## stazione, nascondigli raggiungibili solo scavando, moduli nuovi, API dei dati del mondo.
## Tutto è fisico e neutro: nessun testo, nessun contenuto narrativo (N-01…N-15 non toccati).
## La gen 2/3/4 resta coperta da `test_generation`, `test_world_levels` e `test_modules`.

const SEED: int = 20261213
const GEN: int = WorldParams.GEN_VERSION
const VALIDATION_SEED_COUNT: int = 60
const ASSIGN_SEED_COUNT: int = 60
const DEEP_SEED_COUNT: int = 16
const NEW_MODULES: Array[StringName] = [
	&"serpentina",
	&"pettine",
	&"pozza_profonda",
	&"grotta_prismi",
	&"sala_travi",
	&"sala_macchine",
	&"cattedrale_colonne",
	&"ponte_fossa",
]
## Impronte golden gen_version 5 (seed 20261213): chunk campione, sezioni e layout (moduli,
## nascondigli e temi) dei due livelli.
const G5_CHUNKS_L0: Dictionary[Vector2i, String] = {
	Vector2i(1, 0): "995a5e8f4f576df56c35509caa087c68a168968c6ffd5c5619b59eb6c27373d3",
	Vector2i(2, 0): "38530222087ae9046dc7cff73ce54ce389ae57e3211c4fc8ada268c211c9fed5",
	Vector2i(1, 2): "2adbb0f96a2171b1fa3776ecf9f4fec9b9cd4cf1fe2f40363206b4fb002376dd",
}
const G5_CHUNKS_L1: Dictionary[Vector2i, String] = {
	Vector2i(0, 2): "678309471db74b80526263cd6b8569848037986fc269ed8bb38a447deaa72d9b",
	Vector2i(1, 3): "167711cf793ac7842e7fcea1e22b668676419537f4b057b0493657bd3d5886a2",
	Vector2i(2, 3): "23bbb5fb3f25f56987f410348282f0c4effc644658ef5f7153d4ab97c27b942c",
}
const G5_SECTION_L0: String = "313ea8ebd44eea0f981d054e8afb76a158314fb592b58238ff1551f4c110d756"
const G5_SECTION_L1: String = "b94e8f383a0f6696acb9deebc1e4fd2db77c37883c8128cc5d21bb84dc06d77d"
const G5_LAYOUT: String = "d45c0f3ce270d2fc844905abb3d36d2515fbff3c622aa1833bd516298c17f100"

var _model: WorldModel


func before_each() -> void:
	_model = WorldModel.new(SEED, GEN)


# --- Libreria ---------------------------------------------------------------------------


func test_gen5_library_is_valid_neutral_and_extends_gen4() -> void:
	var base: Array[ModuleDef] = ModuleLibrary.all(WorldParams.MODULES_GEN_VERSION)
	var extended: Array[ModuleDef] = ModuleLibrary.all(GEN)
	var base_ids: Array[StringName] = ModuleLibrary.ids(WorldParams.MODULES_GEN_VERSION)
	var ids: Array[StringName] = ModuleLibrary.ids(GEN)
	assert_eq(ids.size(), extended.size())
	assert_eq(extended.size(), base.size() + NEW_MODULES.size() + 4, "8 moduli nuovi e 4 tasche")
	for id: StringName in base_ids:
		assert_true(ids.has(id), "gen 5 contiene %s" % id)
	for id: StringName in NEW_MODULES:
		assert_true(ids.has(id) and not base_ids.has(id), "nuovo %s" % id)
	var seen: Dictionary[StringName, bool] = {}
	for def: ModuleDef in extended:
		assert_false(seen.has(def.id), "id duplicato %s" % def.id)
		seen[def.id] = true
		assert_true(def.size.x <= ModuleDef.MAX_SIZE and def.size.y <= ModuleDef.MAX_SIZE, def.id)
		assert_true(def.size.x % 2 == 1 and def.size.y % 2 == 1, "dimensioni dispari %s" % def.id)
		assert_true(ModuleLibrary.get_def(def.id, GEN) == def)
		var center: Vector2i = def.center()
		assert_eq(def.op_at(center.x, center.y, false), ModuleDef.OP_OPEN, "centro %s" % def.id)
		assert_eq(_open_reachable(def), _open_count(def), "celle non connesse in %s" % def.id)
		for y: int in def.size.y:
			for x: int in def.size.x:
				var code: int = def.decor_at(x, y, false)
				if code == ChunkData.DECOR_NONE or code >= ChunkData.DECOR_FLOOR_FIRST:
					continue
				assert_true(code <= ChunkData.DECOR_PROP_LAST, "codice %d in %s" % [code, def.id])
				var rock_north: bool = y > 0 and def.op_at(x, y - 1, false) == ModuleDef.OP_ROCK
				assert_true(
					rock_north, "oggetto senza roccia a nord in %s (%d, %d)" % [def.id, x, y]
				)
	assert_true(ModuleLibrary.get_def(&"serpentina") == null, "la gen 4 non conosce i moduli nuovi")
	assert_true(ModuleLibrary.get_def(&"serpentina", GEN) != null)


func test_gen4_library_has_no_objects_and_compile_drops_object_glyphs() -> void:
	for def: ModuleDef in ModuleLibrary.all(WorldParams.MODULES_GEN_VERSION):
		for code: int in def.decor:
			var known: bool = code == 0 or (code >= 1 and code <= ChunkData.DECOR_TOOL_RACK)
			known = known or code >= ChunkData.DECOR_FLOOR_FIRST
			assert_true(
				known, "gen 4: nessun oggetto interagibile in %s (codice %d)" % [def.id, code]
			)
	var rows: Array[String] = ["###", "#Q#", "#.#"]
	var plain: ModuleDef = ModuleDef.compile(&"t", 0, 0, &"", false, rows)
	assert_true(plain != null and plain.decor[4] == 0, "senza permesso il glifo diventa vuoto")
	assert_eq(plain.op_at(1, 1, false), ModuleDef.OP_OPEN)
	var with_objects: ModuleDef = ModuleDef.compile(&"t", 0, 0, &"", false, rows, true)
	assert_eq(with_objects.decor[4], ChunkData.DECOR_SUPPLY_CRATE)
	assert_eq(with_objects.objects().size(), 1)
	assert_eq(ModuleDef.OBJECT_GLYPHS["N"], ChunkData.DECOR_TERMINAL)


func test_gen5_roles_lights_and_object_counts() -> void:
	assert_eq(ModuleLibrary.with_role(ModuleDef.ROLE_STATION, GEN).size(), 1)
	assert_eq(ModuleLibrary.with_role(ModuleDef.ROLE_SHAFT, GEN).size(), 1)
	assert_eq(ModuleLibrary.with_role(ModuleDef.ROLE_SECRET, GEN).size(), 4)
	assert_eq(ModuleLibrary.with_role(ModuleDef.ROLE_SECRET).size(), 0, "nessuna tasca in gen 4")
	assert_true(ModuleLibrary.with_role(ModuleDef.ROLE_LANDMARK, GEN).size() >= 10)
	for light: StringName in [ModuleDef.LIGHT_AMBER, ModuleDef.LIGHT_CYAN, ModuleDef.LIGHT_MIXED]:
		assert_true(ModuleLibrary.landmarks_with_light(light, GEN).size() >= 3, "luce %s" % light)
	for theme: int in [AreaTheme.SERVICE, AreaTheme.NATURAL, AreaTheme.CRYSTAL]:
		assert_true(
			ModuleLibrary.minors_with_theme(theme, GEN).size() >= 3, "minori tema %d" % theme
		)
	for def: ModuleDef in ModuleLibrary.with_role(ModuleDef.ROLE_LANDMARK, GEN):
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
		var objects: int = def.objects().size()
		assert_true(objects >= 2 and objects <= 4, "%s: 2-4 oggetti utili (%d)" % [def.id, objects])
	var lockers: int = 0
	var service_lamps: int = 0
	var finds: int = 0
	for def: ModuleDef in ModuleLibrary.with_role(ModuleDef.ROLE_LANDMARK, GEN):
		lockers += def.count_decor(ChunkData.DECOR_AID_LOCKER)
		service_lamps += def.count_decor(ChunkData.DECOR_SERVICE_LAMP)
		assert_true(def.count_decor(ChunkData.DECOR_FIND) >= 1, "%s ha un reperto" % def.id)
		finds += def.count_decor(ChunkData.DECOR_FIND)
	assert_eq(lockers, 1, "un armadietto in un solo landmark")
	assert_true(
		service_lamps >= 1 and service_lamps <= 3, "lampade di servizio: %d" % service_lamps
	)
	assert_true(finds >= 10)
	var minors: Dictionary[StringName, int] = {
		&"sosta_lampada": ChunkData.DECOR_SERVICE_LAMP,
		&"scaffale_casse": ChunkData.DECOR_SUPPLY_CRATE,
		&"nicchia_cristalli": ChunkData.DECOR_FIND,
	}
	for id: StringName in minors:
		assert_eq(ModuleLibrary.get_def(id, GEN).count_decor(minors[id]), 1, "oggetto di %s" % id)
	assert_eq(
		ModuleLibrary.get_def(&"sosta_lampada", GEN).count_decor(ChunkData.DECOR_AID_LOCKER), 1
	)


func test_secret_pockets_are_closed_with_chest_and_find() -> void:
	var with_rack: int = 0
	for def: ModuleDef in ModuleLibrary.with_role(ModuleDef.ROLE_SECRET, GEN):
		assert_true(
			def.size.x >= 5 and def.size.x <= 9 and def.size.y >= 5 and def.size.y <= 7, def.id
		)
		assert_true(def.no_mirror)
		assert_eq(def.count_decor(ChunkData.DECOR_SUPPLY_CRATE), 1, "una cassa in %s" % def.id)
		assert_eq(def.count_decor(ChunkData.DECOR_FIND), 1, "un reperto in %s" % def.id)
		with_rack += def.count_decor(ChunkData.DECOR_CELL_RACK)
		for y: int in def.size.y:
			for x: int in def.size.x:
				var border: bool = x == 0 or y == 0 or x == def.size.x - 1 or y == def.size.y - 1
				if border:
					assert_eq(
						def.op_at(x, y, false), ModuleDef.OP_ROCK, "anello chiuso in %s" % def.id
					)
				else:
					assert_ne(
						def.op_at(x, y, false), ModuleDef.OP_KEEP, "tutto definito in %s" % def.id
					)
	assert_true(with_rack >= 1, "a volte una colonnina")


# --- Stazione e oggetti nel mondo reale --------------------------------------------------


func test_station_has_terminal_lamps_and_crate() -> void:
	var station: ModuleDef = ModuleLibrary.with_role(ModuleDef.ROLE_STATION, GEN)[0]
	assert_eq(station.count_decor(ChunkData.DECOR_TERMINAL), 1, "un solo terminale")
	assert_true(station.count_decor(ChunkData.DECOR_LAMP) >= 2, "due lampade accese")
	assert_true(station.count_decor(ChunkData.DECOR_CRATE) >= 1, "una cassa-deposito decorativa")
	var terminal: Vector3i = station.objects()[0]
	assert_ne(Vector2i(terminal.x, terminal.y), station.center(), "non sul punto di partenza")
	var d: Vector2i = Vector2i(terminal.x, terminal.y) - station.center()
	assert_true(d.x * d.x + d.y * d.y <= 49, "vicino al centro")
	var old: ModuleDef = ModuleLibrary.with_role(ModuleDef.ROLE_STATION)[0]
	assert_eq(old.count_decor(ChunkData.DECOR_TERMINAL), 0, "gen 4 senza terminale")


func test_objects_exist_in_the_real_chunks_and_the_station_is_safe() -> void:
	var objects_seen: Dictionary[int, int] = {}
	for i: int in DEEP_SEED_COUNT:
		var model: WorldModel = WorldModel.new(500 + i, GEN)
		var terminals: int = 0
		for z: int in 2:
			model.set_level(z)
			var layout: WorldLayout = model.layout_of(z)
			assert_true(layout.has_objects())
			for entry: Vector3i in layout.module_objects():
				var cell: Vector2i = Vector2i(entry.x, entry.y)
				var where: String = "seed %d z=%d codice %d in %s" % [500 + i, z, entry.z, cell]
				assert_eq(model.decor_at(cell), entry.z, "oggetto previsto presente: " + where)
				assert_eq(model.terrain_at(cell), Terrain.OPEN, "su cella aperta: " + where)
				assert_true(model.is_solid(cell + Vector2i.UP), "parete a nord: " + where)
				objects_seen[entry.z] = objects_seen.get(entry.z, 0) + 1
				if entry.z == ChunkData.DECOR_TERMINAL:
					terminals += 1
			if z == 1:
				assert_eq(
					layout.terminal_cell(), WorldLayout.NO_SHAFT, "terminale solo in stazione"
				)
			else:
				var terminal: Vector2i = layout.terminal_cell()
				assert_ne(
					terminal, WorldLayout.NO_SHAFT, "terminale presente (seed %d)" % (500 + i)
				)
				assert_ne(terminal, layout.spawn_cell, "non sulla partenza")
				var d: Vector2i = terminal - layout.spawn_cell
				assert_true(d.x * d.x + d.y * d.y <= 144, "terminale vicino alla partenza")
				# La zona intorno alla partenza resta libera da oggetti.
				for dy: int in range(-2, 3):
					for dx: int in range(-2, 3):
						var near: Vector2i = layout.spawn_cell + Vector2i(dx, dy)
						assert_false(ChunkData.is_object(model.decor_at(near)), "partenza libera")
				var lamps: int = 0
				for dy: int in range(-9, 10):
					for dx: int in range(-9, 10):
						if (
							model.decor_at(layout.spawn_cell + Vector2i(dx, dy))
							== ChunkData.DECOR_LAMP
						):
							lamps += 1
				assert_true(lamps >= 2, "lampade accese in stazione: %d" % lamps)
		assert_eq(terminals, 1, "un solo terminale per mondo")
	for code: int in range(ChunkData.DECOR_OBJECT_FIRST, ChunkData.DECOR_OBJECT_LAST + 1):
		assert_true(objects_seen.get(code, 0) > 0, "codice oggetto %d presente nel campione" % code)


func test_scenery_appears_only_in_gen5() -> void:
	var scenery: int = 0
	for world_seed: int in [SEED, 1, 2]:
		var model: WorldModel = WorldModel.new(world_seed, GEN)
		for z: int in 2:
			model.set_level(z)
			for cy: int in WorldParams.SECTION_CHUNKS.y:
				for cx: int in WorldParams.SECTION_CHUNKS.x:
					for code: int in model.get_chunk(Vector2i(cx, cy)).decor:
						if (
							code >= ChunkData.DECOR_SCENERY_FIRST
							and code <= ChunkData.DECOR_SCENERY_LAST
						):
							scenery += 1
	assert_true(scenery > 40, "scenografia in gen 5: %d" % scenery)
	var old: WorldModel = WorldModel.new(SEED, WorldParams.MODULES_GEN_VERSION)
	for z: int in 2:
		old.set_level(z)
		for cy: int in WorldParams.SECTION_CHUNKS.y:
			for cx: int in WorldParams.SECTION_CHUNKS.x:
				for code: int in old.get_chunk(Vector2i(cx, cy)).decor:
					assert_true(
						code <= ChunkData.DECOR_TOOL_RACK or code >= ChunkData.DECOR_FLOOR_FIRST
					)
		assert_true(old.layout_of(z).secrets.is_empty(), "gen 4 senza nascondigli")
		assert_false(old.layout_of(z).has_objects())


# --- Assegnazione -----------------------------------------------------------------------


func test_gen5_assignment_rules_and_variety() -> void:
	var seen_modules: Dictionary[StringName, int] = {}
	var minors: int = 0
	var ordinary: int = 0
	var signatures: Dictionary[String, bool] = {}
	for world_seed: int in ASSIGN_SEED_COUNT:
		var plan: WorldPlan = WorldPlan.generate(world_seed)
		var result: ModuleAssigner.Result = ModuleAssigner.assign_plan(plan, GEN)
		assert_eq(_signature(result), _signature(ModuleAssigner.assign_plan(plan, GEN)))
		assert_eq(result.unplaced_landmarks.size(), 0, "ogni landmark ha un modulo")
		var landmark_ids: Dictionary[StringName, bool] = {}
		var lights: Dictionary[StringName, bool] = {}
		for placement: ModulePlacement in result.placements:
			var node: PlanNode = plan.node_at(placement.node_id)
			seen_modules[placement.module_id] = seen_modules.get(placement.module_id, 0) + 1
			assert_true(placement.def == ModuleLibrary.get_def(placement.module_id, GEN))
			assert_true(placement.area.has_point(node.pos), "il centro resta nell'ingombro")
			if placement.def.role == ModuleDef.ROLE_LANDMARK:
				assert_false(landmark_ids.has(placement.module_id), "landmark distinti")
				landmark_ids[placement.module_id] = true
				lights[placement.def.light] = true
			elif placement.def.role == ModuleDef.ROLE_MINOR:
				minors += 1
				assert_eq(placement.def.theme, result.node_themes[node.id], "minore per tema")
		assert_eq(landmark_ids.size(), WorldPlan.LANDMARK_COUNT)
		assert_eq(lights.size(), 3, "ambra, ciano e misto")
		for level: int in WorldPlan.LEVEL_COUNT:
			var free: int = 0
			var on_level: Array[ModulePlacement] = result.of_level(plan, level)
			var occupied: Dictionary[int, bool] = {}
			for placement: ModulePlacement in on_level:
				occupied[placement.node_id] = true
			for node: PlanNode in plan.nodes_of_level(level):
				if node.kind == PlanNode.KIND_CHAMBER or node.kind == PlanNode.KIND_JUNCTION:
					ordinary += 1
					if not occupied.has(node.id):
						free += 1
			assert_true(free >= 3 or free == ordinary, "camere libere per i nascondigli: %d" % free)
			for i: int in on_level.size():
				for j: int in range(i + 1, on_level.size()):
					assert_false(
						on_level[i].area.intersects(on_level[j].area), "ingombri sovrapposti"
					)
		signatures[_signature(result)] = true
	var share: int = minors * 100 / ordinary
	assert_true(share >= 25 and share <= 55, "quota di moduli minori: %d%%" % share)
	assert_true(signatures.size() >= ASSIGN_SEED_COUNT - 2, "seed diversi, assegnazioni diverse")
	for id: StringName in NEW_MODULES:
		assert_true(seen_modules.get(id, 0) > 0, "il modulo nuovo %s compare nel campione" % id)
	var landmarks_seen: int = 0
	for def: ModuleDef in ModuleLibrary.with_role(ModuleDef.ROLE_LANDMARK, GEN):
		if seen_modules.get(def.id, 0) > 0:
			landmarks_seen += 1
	assert_true(landmarks_seen >= 8, "varietà di landmark nel campione: %d" % landmarks_seen)


func test_gen4_assignment_ignores_the_gen5_library() -> void:
	var plan: WorldPlan = WorldPlan.generate(SEED)
	var default: ModuleAssigner.Result = ModuleAssigner.assign_plan(plan)
	var explicit: ModuleAssigner.Result = ModuleAssigner.assign_plan(
		plan, WorldParams.MODULES_GEN_VERSION
	)
	assert_eq(_signature(default), _signature(explicit))
	for placement: ModulePlacement in default.placements:
		assert_false(NEW_MODULES.has(placement.module_id), "nessun modulo nuovo in gen 4")
		assert_eq(placement.def.objects().size(), 0, "nessun oggetto in gen 4")


# --- Nascondigli ------------------------------------------------------------------------


func test_secrets_are_closed_pockets_reachable_only_by_digging() -> void:
	var levels: int = 0
	var levels_with_secret: int = 0
	var sites: int = 0
	var visible_lengths: Dictionary[int, int] = {}
	var plugs: Dictionary[int, int] = {}
	var with_rack: int = 0
	for i: int in DEEP_SEED_COUNT:
		var world_seed: int = 700 + i
		var model: WorldModel = WorldModel.new(world_seed, GEN)
		for z: int in 2:
			model.set_level(z)
			var layout: WorldLayout = model.layout_of(z)
			var grid: PackedByteArray = WorldValidator.build_grid(layout)
			assert_true(bool(WorldValidator.validate_grid(layout, grid)["valid"]), "livello valido")
			levels += 1
			assert_true(layout.secrets.size() <= SecretPlanner.MAX_PER_LEVEL)
			if not layout.secrets.is_empty():
				levels_with_secret += 1
			var reached: PackedByteArray = _flood(grid, layout.spawn_cell)
			for site: SecretSite in layout.secrets:
				sites += 1
				_check_site(model, z, layout, site, grid, reached, "seed %d z=%d" % [world_seed, z])
				visible_lengths[site.tunnel_cells.size() - site.outer_from] = 1
				plugs[site.dig_cells.size()] = 1
				if site.object_cells.size() >= 3:
					with_rack += 1
	assert_true(
		levels_with_secret * 100 / levels >= 85,
		"livelli con nascondigli: %d/%d" % [levels_with_secret, levels]
	)
	assert_true(sites >= levels, "nascondigli totali: %d" % sites)
	for length: int in visible_lengths:
		assert_true(length >= 3 and length <= 6, "cunicolo visibile di 3-6 celle: %d" % length)
	for plug: int in plugs:
		assert_true(plug >= 2 and plug <= 3, "2-3 celle di roccia da scavare: %d" % plug)
	assert_true(visible_lengths.size() >= 2, "lunghezze diverse dei cunicoli")
	assert_true(with_rack >= 1, "almeno una tasca con la colonnina")


func test_secret_digging_opens_exactly_the_pocket() -> void:
	var tested: int = 0
	for i: int in 12:
		var model: WorldModel = WorldModel.new(900 + i, GEN)
		for z: int in 2:
			var layout: WorldLayout = model.layout_of(z)
			var grid: PackedByteArray = WorldValidator.build_grid(layout)
			for site: SecretSite in layout.secrets:
				var width: int = WorldParams.SECTION_CELLS.x
				var dug: PackedByteArray = grid.duplicate()
				for cell: Vector2i in site.dig_cells:
					dug[cell.y * width + cell.x] = Terrain.OPEN
				var reached: PackedByteArray = _flood(dug, layout.spawn_cell)
				for cell: Vector2i in site.interior_cells:
					assert_eq(reached[cell.y * width + cell.x], 1, "scavando si apre %s" % cell)
				# Con meno celle scavate (ne resta una chiusa) l'interno resta inaccessibile.
				var partial: PackedByteArray = grid.duplicate()
				for k: int in site.dig_cells.size() - 1:
					var cell: Vector2i = site.dig_cells[k]
					partial[cell.y * width + cell.x] = Terrain.OPEN
				var blocked: PackedByteArray = _flood(partial, layout.spawn_cell)
				assert_eq(blocked[site.entry_cell.y * width + site.entry_cell.x], 0)
				tested += 1
	assert_true(tested >= 12, "nascondigli provati: %d" % tested)


func test_secret_plan_is_pure_and_independent_of_order() -> void:
	var a: WorldModel = WorldModel.new(SEED, GEN)
	var b: WorldModel = WorldModel.new(SEED, GEN)
	assert_eq(_layout_signature(a), _layout_signature(b), "stesso seed, stessi nascondigli")
	assert_ne(
		_layout_signature(a),
		_layout_signature(WorldModel.new(SEED + 1, GEN)),
		"seed diversi, layout diversi"
	)
	var plan: WorldPlan = WorldPlan.generate(SEED)
	for z: int in 2:
		var again: WorldLayout = WorldLayout.from_plan(plan, z, GEN)
		var first: Array[SecretSite] = a.layout_of(z).secrets
		assert_eq(again.secrets.size(), first.size())
		for k: int in first.size():
			assert_eq(again.secrets[k].dig_cells, first[k].dig_cells)
			assert_eq(again.secrets[k].placement.area, first[k].placement.area)
	var keys: Array[Vector2i] = []
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			keys.append(Vector2i(cx, cy))
	var shuffled: Array[Vector2i] = keys.duplicate()
	for i: int in range(shuffled.size() - 1, 0, -1):
		var j: int = Rng.hash1(777, i) % (i + 1)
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


func test_validator_catches_broken_secrets() -> void:
	var model: WorldModel = null
	var layout: WorldLayout = null
	for world_seed: int in range(40):
		model = WorldModel.new(SEED + world_seed, GEN)
		layout = model.layout_of(1)
		if not layout.secrets.is_empty():
			break
	assert_false(layout.secrets.is_empty(), "serve un nascondiglio per la prova")
	var site: SecretSite = layout.secrets[0]
	var width: int = WorldParams.SECTION_CELLS.x
	var grid: PackedByteArray = WorldValidator.build_grid(layout)
	assert_true(bool(WorldValidator.validate_grid(layout, grid)["valid"]), "base valida")
	# Il tappo già aperto: l'interno diventa raggiungibile senza scavare.
	var open_plug: PackedByteArray = grid.duplicate()
	for cell: Vector2i in site.dig_cells:
		open_plug[cell.y * width + cell.x] = Terrain.OPEN
	assert_false(bool(WorldValidator.validate_grid(layout, open_plug)["valid"]), "tappo aperto")
	# Roccia indistruttibile o troppo dura nel tappo.
	for terrain: int in [Terrain.BEDROCK, Terrain.ROCK_H4]:
		var hard: PackedByteArray = grid.duplicate()
		var cell: Vector2i = site.dig_cells[0]
		hard[cell.y * width + cell.x] = terrain
		var verdict: Dictionary = WorldValidator.validate_grid(layout, hard)
		assert_false(bool(verdict["valid"]), "roccia non scavabile %d" % terrain)
		assert_true(str(verdict["errors"]).contains("non scavabile"), str(verdict["errors"]))
	# Una cella dell'anello aperta: l'interno non è più un insieme chiuso.
	var leaky: PackedByteArray = grid.duplicate()
	var wall: Vector2i = site.interior_cells[0]
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var candidate: Vector2i = wall + step
		if Terrain.is_solid(grid[candidate.y * width + candidate.x]):
			leaky[candidate.y * width + candidate.x] = Terrain.OPEN
			break
	var leak: Dictionary = WorldValidator.validate_grid(layout, leaky)
	assert_false(bool(leak["valid"]), "anello rotto")
	assert_true(str(leak["errors"]).contains("insieme chiuso"), str(leak["errors"]))
	# Il fondo del cunicolo chiuso: nessun accesso.
	var sealed: PackedByteArray = grid.duplicate()
	for cell: Vector2i in site.tunnel_cells.slice(site.outer_from):
		sealed[cell.y * width + cell.x] = Terrain.ROCK_H2
	var cut: Dictionary = WorldValidator.validate_grid(layout, sealed)
	assert_false(bool(cut["valid"]), "cunicolo chiuso")
	assert_true(str(cut["errors"]).contains("cunicolo"), str(cut["errors"]))


func test_validator_green_on_gen5_seeds() -> void:
	var failures: Array[String] = []
	var secrets: int = 0
	var modules: int = 0
	var start: int = Time.get_ticks_msec()
	for i: int in VALIDATION_SEED_COUNT:
		var world_seed: int = 3000 + i
		var result: Dictionary = WorldValidator.validate_world(world_seed, GEN)
		if not bool(result["valid"]):
			failures.append("seed %d: %s" % [world_seed, result["errors"]])
		for level_result: Dictionary in result["levels"]:
			secrets += int(level_result["secret_count"])
			modules += int(level_result["module_count"])
	print(
		(
			"[misura] validazione gen 5: %d seed in %d ms, %d nascondigli, %d moduli"
			% [VALIDATION_SEED_COUNT, Time.get_ticks_msec() - start, secrets, modules]
		)
	)
	assert_eq(failures.size(), 0, "seed non validi: %s" % str(failures.slice(0, 3)))
	assert_true(secrets >= VALIDATION_SEED_COUNT * 2 - 12, "nascondigli assegnati: %d" % secrets)
	assert_true(modules > VALIDATION_SEED_COUNT * 10, "moduli collocati: %d" % modules)
	var seeds_with_error: Dictionary = WorldValidator.validate_world(
		1, WorldParams.MODULES_GEN_VERSION
	)
	assert_true(bool(seeds_with_error["valid"]), "la validazione gen 4 resta valida")
	for level_result: Dictionary in seeds_with_error["levels"]:
		assert_eq(int(level_result["secret_count"]), 0, "gen 4 senza nascondigli")


# --- API per il coordinatore -------------------------------------------------------------


func test_world_data_api() -> void:
	for z: int in 2:
		var layout: WorldLayout = _model.layout_of(z)
		var landmarks: Array[ModulePlacement] = layout.landmarks()
		assert_true(landmarks.size() >= 1 and landmarks.size() <= 2, "landmark del livello %d" % z)
		for placement: ModulePlacement in landmarks:
			assert_eq(placement.def.role, ModuleDef.ROLE_LANDMARK)
			assert_true(ModuleLibrary.ids(GEN).has(placement.module_id))
			assert_true(ModuleLibrary.get_def(placement.module_id, GEN) == placement.def)
			assert_true(placement.area.has_point(placement.center_cell()))
		var head: ModulePlacement = layout.placement_with_role(ModuleDef.ROLE_SHAFT)
		assert_true(head != null and head.center_cell() == layout.shaft_cell)
		var objects: Array[Vector3i] = layout.module_objects()
		assert_true(objects.size() >= 3, "oggetti previsti: %d" % objects.size())
		var counted: int = 0
		for code: int in range(ChunkData.DECOR_OBJECT_FIRST, ChunkData.DECOR_OBJECT_LAST + 1):
			counted += layout.object_cells_of(code).size()
		assert_eq(counted, objects.size())
		for site: SecretSite in layout.secrets:
			assert_true(site.pocket_rect.has_point(site.center()))
			assert_true(site.has_interior_cell(site.entry_cell))
			for entry: Vector3i in site.object_cells:
				assert_true(objects.has(entry), "gli oggetti dei nascondigli sono elencati")
	assert_true(_model.layout_of(0).placement_with_role(ModuleDef.ROLE_STATION) != null)
	assert_true(_model.layout_of(1).placement_with_role(ModuleDef.ROLE_STATION) == null)
	assert_ne(_model.layout_of(0).terminal_cell(), WorldLayout.NO_SHAFT)
	var old: WorldModel = WorldModel.new(SEED, WorldParams.MODULES_GEN_VERSION)
	assert_eq(old.layout_of(0).terminal_cell(), WorldLayout.NO_SHAFT)
	assert_true(old.layout_of(0).module_objects().is_empty())
	assert_eq(
		WorldModel.new(SEED).gen_version, WorldParams.GEN_VERSION, "il predefinito è la gen 5"
	)


func test_golden_gen5_hashes_for_the_main_seed() -> void:
	assert_eq(_model.gen_version, 5)
	for key: Vector2i in G5_CHUNKS_L0:
		_model.set_level(0)
		assert_eq(_model.get_chunk(key).content_hash(), G5_CHUNKS_L0[key], "z=0 chunk %s" % key)
	for key: Vector2i in G5_CHUNKS_L1:
		_model.set_level(1)
		assert_eq(_model.get_chunk(key).content_hash(), G5_CHUNKS_L1[key], "z=1 chunk %s" % key)
	var modules_test: Script = preload("res://tests/unit/test_modules.gd")
	assert_eq(modules_test.section_hash(_model, 0), G5_SECTION_L0, "intera sezione z=0")
	assert_eq(modules_test.section_hash(_model, 1), G5_SECTION_L1, "intera sezione z=1")
	assert_eq(_layout_signature(_model), G5_LAYOUT, "layout (moduli, nascondigli, temi)")


func test_gen5_costs() -> void:
	var t0: int = Time.get_ticks_usec()
	var plan: WorldPlan = WorldPlan.generate(SEED + 31)
	var t1: int = Time.get_ticks_usec()
	var l0: WorldLayout = WorldLayout.from_plan(plan, 0, GEN)
	var l1: WorldLayout = WorldLayout.from_plan(plan, 1, GEN)
	var t2: int = Time.get_ticks_usec()
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			ChunkGenerator.generate(l1, Vector2i(cx, cy))
	var t3: int = Time.get_ticks_usec()
	var old_plan: WorldPlan = plan
	var o0: WorldLayout = WorldLayout.from_plan(old_plan, 0, WorldParams.MODULES_GEN_VERSION)
	var o1: WorldLayout = WorldLayout.from_plan(old_plan, 1, WorldParams.MODULES_GEN_VERSION)
	var t4: int = Time.get_ticks_usec()
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			ChunkGenerator.generate(o1, Vector2i(cx, cy))
	var t5: int = Time.get_ticks_usec()
	print(
		(
			(
				"[misura desktop/container] gen 5: 2 layout con nascondigli=%d us (gen 4: %d us),"
				+ " 24 chunk z=1=%d us (gen 4: %d us)"
			)
			% [t2 - t1, t4 - t3, t3 - t2, t5 - t4]
		)
	)
	assert_true(l0.modules.size() > 0 and l1.modules.size() > 0 and o0 != null and o1 != null)
	assert_true((t3 - t2) / 24 < 60000, "meno di 60 ms per chunk (misurato nel container)")
	assert_true(t2 - t1 < 600000, "layout con nascondigli sotto 0,6 s")
	assert_true(t1 > t0)


# --- Funzioni di appoggio -----------------------------------------------------------------


func _check_site(
	model: WorldModel,
	z: int,
	layout: WorldLayout,
	site: SecretSite,
	grid: PackedByteArray,
	reached: PackedByteArray,
	where: String
) -> void:
	var width: int = WorldParams.SECTION_CELLS.x
	var allowed: Dictionary[int, bool] = {}
	for cell: Vector2i in site.interior_cells:
		allowed[cell.y * width + cell.x] = true
		assert_eq(grid[cell.y * width + cell.x], Terrain.OPEN, "interno aperto: " + where)
		assert_eq(
			reached[cell.y * width + cell.x], 0, "interno non raggiungibile a piedi: " + where
		)
	for cell: Vector2i in site.tunnel_cells:
		allowed[cell.y * width + cell.x] = true
	# Nessuna cella aperta attorno alla tasca (e al fondo del cunicolo) se non sua: la tasca non
	# tocca gallerie o camere per caso.
	var around: Rect2i = site.pocket_rect.grow(1)
	for y: int in range(around.position.y, around.end.y):
		for x: int in range(around.position.x, around.end.x):
			if not allowed.has(y * width + x):
				assert_true(
					Terrain.is_solid(grid[y * width + x]),
					"attorno alla tasca solo roccia: " + where
				)
	assert_eq(
		reached[site.tunnel_end.y * width + site.tunnel_end.x],
		1,
		"cunicolo raggiungibile: " + where
	)
	var end_neighbours: Array[Vector2i] = [site.direction]
	end_neighbours.append(Vector2i(-site.direction.y, site.direction.x))
	end_neighbours.append(Vector2i(site.direction.y, -site.direction.x))
	for step: Vector2i in end_neighbours:
		var cell: Vector2i = site.tunnel_end + step
		assert_true(Terrain.is_solid(grid[cell.y * width + cell.x]), "cunicolo cieco: " + where)
	assert_true(site.dig_cells.size() >= 2 and site.dig_cells.size() <= SecretSite.MAX_DIG_CELLS)
	for cell: Vector2i in site.dig_cells:
		var terrain: int = grid[cell.y * width + cell.x]
		assert_true(Terrain.is_diggable(terrain), "roccia scavabile: " + where)
		assert_true(
			Terrain.hardness(terrain) <= SecretSite.MAX_DIG_HARDNESS, "non più dura di H3: " + where
		)
		assert_false(FragileZones.is_fragile(layout, cell), "tappo non fragile: " + where)
	# Distanze (aritmetica intera) da gallerie, camere, moduli e pozzo.
	var discs: PackedInt32Array = layout.corridor_discs
	var checked: Array[Vector2i] = site.interior_cells.duplicate()
	checked.append_array(site.dig_cells)
	for cell: Vector2i in checked:
		for i: int in range(0, discs.size(), 3):
			var d: Vector2i = cell - Vector2i(discs[i], discs[i + 1])
			var limit: int = discs[i + 2] + SecretPlanner.CLEARANCE_RELAXED
			assert_true(d.x * d.x + d.y * d.y > limit * limit, "lontano dalle gallerie: " + where)
		for k: int in layout.waypoints.size():
			if layout.node_ids[k] == site.node_id:
				continue
			var dw: Vector2i = cell - layout.waypoints[k]
			var reach: int = layout.chamber_radius[k] + 3 + SecretPlanner.CLEARANCE_RELAXED
			assert_true(
				dw.x * dw.x + dw.y * dw.y > reach * reach, "lontano dalle altre camere: " + where
			)
		for placement: ModulePlacement in layout.modules:
			assert_false(placement.area.has_point(cell), "fuori dai moduli: " + where)
	# Contenuto: una cassa e un reperto presenti nella geometria reale.
	var crates: int = 0
	var finds: int = 0
	for entry: Vector3i in site.object_cells:
		var cell: Vector2i = Vector2i(entry.x, entry.y)
		assert_eq(model.decor_at(cell), entry.z, "oggetto della tasca presente: " + where)
		if entry.z == ChunkData.DECOR_SUPPLY_CRATE:
			crates += 1
		elif entry.z == ChunkData.DECOR_FIND:
			finds += 1
	assert_eq(crates, 1, "una cassa: " + where)
	assert_eq(finds, 1, "un reperto: " + where)


## Flood fill a 4 vicini dalle celle non solide (stessa regola del validatore).
func _flood(grid: PackedByteArray, start: Vector2i) -> PackedByteArray:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(grid.size())
	var queue: PackedInt32Array = PackedInt32Array([start.y * size.x + start.x])
	seen[queue[0]] = 1
	var head: int = 0
	while head < queue.size():
		var index: int = queue[head]
		head += 1
		var x: int = index % size.x
		var y: int = index / size.x
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + step.x
			var ny: int = y + step.y
			if nx < 0 or ny < 0 or nx >= size.x or ny >= size.y:
				continue
			var n_index: int = ny * size.x + nx
			if seen[n_index] == 0 and not Terrain.is_solid(grid[n_index]):
				seen[n_index] = 1
				queue.append(n_index)
	return seen


func _open_count(def: ModuleDef) -> int:
	var total: int = 0
	for op: int in def.ops:
		if op == ModuleDef.OP_OPEN:
			total += 1
	return total


func _open_reachable(def: ModuleDef) -> int:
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


func _signature(result: ModuleAssigner.Result) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for placement: ModulePlacement in result.placements:
		parts.append(
			"%s@%s%s" % [placement.module_id, placement.area, "m" if placement.mirrored else ""]
		)
	return ",".join(parts)


## Impronta dei moduli, dei nascondigli e dei temi di entrambi i livelli.
func _layout_signature(model: WorldModel) -> String:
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
		for site: SecretSite in layout.secrets:
			parts.append(str(site.pocket_id).hash())
			parts.append(site.node_id)
			parts.append(site.direction.x)
			parts.append(site.direction.y)
			parts.append(site.tunnel_end.x)
			parts.append(site.tunnel_end.y)
			parts.append(site.dig_cells.size())
			parts.append(site.entry_cell.x)
			parts.append(site.entry_cell.y)
			parts.append(site.placement.area.position.x)
			parts.append(site.placement.area.position.y)
			parts.append(site.placement.area.size.x)
			parts.append(site.placement.area.size.y)
		parts.append(layout.secrets.size())
		for theme: int in layout.node_themes:
			parts.append(theme)
		for theme: int in layout.gallery_themes:
			parts.append(theme)
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(parts.to_byte_array())
	return ctx.finish().hex_encode()


func _hashes(keys: Array[Vector2i], z: int) -> Dictionary[Vector2i, String]:
	var model: WorldModel = WorldModel.new(SEED, GEN)
	model.set_level(z)
	var out: Dictionary[Vector2i, String] = {}
	for key: Vector2i in keys:
		out[key] = model.get_chunk(key).content_hash()
	return out
