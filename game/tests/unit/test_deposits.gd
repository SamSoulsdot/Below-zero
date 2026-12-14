extends TestCase
## Giacimenti (GDD §5.5, B-07, P-35): generazione, estrazione a colpi, esaurimento persistente.

const SEED: int = 20261213


## Prima cella con giacimento intatto e una cella aperta adiacente (cardinale).
func _find_deposit_with_access(model: WorldModel) -> Dictionary:
	for y: int in range(4, 188):
		for x: int in range(4, 124):
			var cell: Vector2i = Vector2i(x, y)
			if not model.has_intact_deposit(cell):
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not model.is_solid(cell + d):
					return {"cell": cell, "from": cell + d}
	return {}


func test_deposits_are_only_in_diggable_rock_with_valid_hits() -> void:
	for world_seed: int in [SEED, 1, 4000000000]:
		var model: WorldModel = WorldModel.new(world_seed)
		var count: int = 0
		for key_y: int in WorldParams.SECTION_CHUNKS.y:
			for key_x: int in WorldParams.SECTION_CHUNKS.x:
				var chunk: ChunkData = model.get_chunk(Vector2i(key_x, key_y))
				for i: int in chunk.deposit.size():
					var value: int = chunk.deposit[i]
					if value == ChunkData.DEPOSIT_NONE:
						continue
					count += 1
					assert_true(Terrain.is_diggable(chunk.terrain[i]), "giacimento solo in roccia")
					assert_true(
						(
							value >= ChunkGenerator.DEPOSIT_HITS_MIN
							and (
								value
								< (
									ChunkGenerator.DEPOSIT_HITS_MIN
									+ ChunkGenerator.DEPOSIT_HITS_SPREAD
								)
							)
						),
						"colpi in %d..%d" % [3, 6]
					)
		assert_true(count >= 150 and count <= 700, "numero plausibile di celle: %d" % count)


func test_deposit_clusters_are_mostly_within_the_b07_size_range() -> void:
	# B-07: «4–20 celle»; i nuclei tagliati da una caverna possono dare grappoli più piccoli.
	var model: WorldModel = WorldModel.new(SEED)
	var seen: Dictionary[Vector2i, bool] = {}
	var in_range: int = 0
	var total: int = 0
	var largest: int = 0
	for y: int in WorldParams.SECTION_CELLS.y:
		for x: int in WorldParams.SECTION_CELLS.x:
			var start: Vector2i = Vector2i(x, y)
			if model.deposit_at(start) == 0 or seen.has(start):
				continue
			var size: int = _flood(model, start, seen)
			total += 1
			largest = maxi(largest, size)
			if size >= 4 and size <= 20:
				in_range += 1
	assert_true(largest <= 20, "nessun grappolo oltre 20 celle: %d" % largest)
	assert_true(
		in_range * 100 >= total * 60,
		"almeno il 60%% dei grappoli in 4–20 (%d/%d)" % [in_range, total]
	)


func _flood(model: WorldModel, start: Vector2i, seen: Dictionary[Vector2i, bool]) -> int:
	var queue: Array[Vector2i] = [start]
	seen[start] = true
	var size: int = 0
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		size += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + d
			if next.x < 0 or next.y < 0 or next.x >= 128 or next.y >= 192:
				continue
			if model.deposit_at(next) != 0 and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return size


## Riferimento indipendente: le regioni si valutano per l'intera sezione, non per chunk.
func _reference_deposits(world_seed: int) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	var region: int = ChunkGenerator.DEPOSIT_REGION
	var size: Vector2i = WorldParams.SECTION_CELLS
	for ry: int in range(-1, size.y / region + 2):
		for rx: int in range(-1, size.x / region + 2):
			var roll: int = Rng.hash3(world_seed, rx, ry, ChunkGenerator.SALT_DEPOSIT)
			if roll % 100 >= ChunkGenerator.DEPOSIT_REGION_PERCENT:
				continue
			var center: Vector2i = Vector2i(
				rx * region + (roll >> 8) % region, ry * region + (roll >> 16) % region
			)
			var radius2: int = (
				ChunkGenerator.DEPOSIT_RADIUS2_MIN
				+ (roll >> 24) % ChunkGenerator.DEPOSIT_RADIUS2_SPREAD
			)
			for dy: int in range(-3, 4):
				for dx: int in range(-3, 4):
					if dx * dx + dy * dy <= radius2:
						var cell: Vector2i = center + Vector2i(dx, dy)
						var hits: int = Rng.hash3(
							world_seed, cell.x, cell.y, ChunkGenerator.SALT_DEPOSIT_HITS
						)
						out[cell] = (
							ChunkGenerator.DEPOSIT_HITS_MIN
							+ hits % ChunkGenerator.DEPOSIT_HITS_SPREAD
						)
	return out


func test_deposits_match_an_independent_whole_section_reference_at_chunk_borders() -> void:
	for world_seed: int in [SEED, 7919]:
		var model: WorldModel = WorldModel.new(world_seed)
		var reference: Dictionary[Vector2i, int] = _reference_deposits(world_seed)
		var mismatches: int = 0
		var checked: int = 0
		for y: int in WorldParams.SECTION_CELLS.y:
			for x: int in WorldParams.SECTION_CELLS.x:
				var cell: Vector2i = Vector2i(x, y)
				var expected: int = 0
				if reference.has(cell) and Terrain.is_diggable(model.terrain_at(cell)):
					expected = reference[cell]
				if model.deposit_at(cell) != expected:
					mismatches += 1
				if x % 32 == 0 or x % 32 == 31 or y % 32 == 0 or y % 32 == 31:
					checked += 1
		assert_eq(mismatches, 0, "seed %d: nessuna differenza dal riferimento" % world_seed)
		assert_true(checked > 500, "include le celle sui bordi dei chunk")


func test_units_per_hit_are_1_to_3_and_deterministic() -> void:
	var seen: Dictionary[int, bool] = {}
	for x: int in 60:
		var units: int = ExtractSystem.units_for_hit(SEED, Vector2i(x, 7), 3)
		assert_true(units >= 1 and units <= 3, "1–3 per colpo")
		assert_eq(units, ExtractSystem.units_for_hit(SEED, Vector2i(x, 7), 3), "deterministico")
		seen[units] = true
	assert_eq(seen.size(), 3, "escono tutti e tre i valori")


func test_extraction_takes_hits_then_exhausts_and_persists_in_the_delta() -> void:
	var model: WorldModel = WorldModel.new(SEED)
	var found: Dictionary = _find_deposit_with_access(model)
	assert_false(found.is_empty(), "esiste un giacimento raggiungibile")
	var cell: Vector2i = found["cell"]
	var hits: int = model.deposit_at(cell)
	var extract: ExtractSystem = ExtractSystem.new()
	var inventory: Inventory = Inventory.new()
	var total: int = 0
	var exhausted: Array[Vector2i] = []
	extract.exhausted.connect(func(c: Vector2i) -> void: exhausted.append(c))
	var guard: int = 0
	while model.has_intact_deposit(cell) and guard < 2000:
		total += extract.step(model, inventory, 3, 0.05, true, cell)
		guard += 1
	if Terrain.hardness(model.terrain_at(cell)) > 3:
		assert_eq(total, 0, "durezza H4: il piccone base non estrae")
		return
	assert_eq(model.deposit_at(cell), ChunkData.DEPOSIT_EXHAUSTED, "esaurito = roccia sterile")
	assert_eq(exhausted, [cell], "segnale di esaurimento")
	assert_true(
		total >= hits and total <= hits * 3, "da 1 a 3 unità per colpo: %d/%d" % [total, hits]
	)
	assert_eq(inventory.count(ItemDefs.ORE), total, "le unità sono nello zaino")
	assert_true(Terrain.is_solid(model.terrain_at(cell)), "la roccia sterile resta da scavare")
	# Il delta sopravvive a un nuovo modello con lo stesso seed.
	var fresh: WorldModel = WorldModel.new(SEED)
	var reloaded: DeltaStore = DeltaStore.new()
	assert_true(reloaded.load_deposits(model.deltas.deposits_to_packed()))
	fresh.load_deltas(reloaded)
	assert_eq(fresh.deposit_at(cell), ChunkData.DEPOSIT_EXHAUSTED, "esaurimento persistente")
	assert_false(fresh.has_intact_deposit(cell))


func test_extraction_refuses_when_the_backpack_cannot_take_more() -> void:
	var model: WorldModel = WorldModel.new(SEED)
	var found: Dictionary = _find_deposit_with_access(model)
	var cell: Vector2i = found["cell"]
	var inventory: Inventory = Inventory.new()
	inventory.add(ItemDefs.ORE, 1000)
	assert_false(inventory.can_pick(ItemDefs.ORE), "zaino oltre il 125%")
	var before: int = model.deposit_at(cell)
	var extract: ExtractSystem = ExtractSystem.new()
	var units: int = 0
	for i: int in 200:
		units += extract.step(model, inventory, 4, 0.05, true, cell)
	assert_eq(units, 0, "nessuna unità")
	assert_eq(model.deposit_at(cell), before, "il giacimento non perde colpi")
	assert_true(extract.blocked, "feedback: bloccato")


func test_extraction_progress_decays_when_released() -> void:
	var model: WorldModel = WorldModel.new(SEED)
	var cell: Vector2i = _find_deposit_with_access(model)["cell"]
	var extract: ExtractSystem = ExtractSystem.new()
	var inventory: Inventory = Inventory.new()
	extract.step(model, inventory, 4, 0.2, true, cell)
	assert_true(extract.progress > 0.0)
	for i: int in 30:
		extract.step(model, inventory, 4, 0.05, false, cell)
	assert_almost_eq(extract.progress, 0.0, 0.001, "il progresso decade in ≈1 s")


func test_digging_an_intact_deposit_yields_25_percent() -> void:
	var expected_full: int = 0
	for hit: int in range(1, 5):
		expected_full += ExtractSystem.units_for_hit(SEED, Vector2i(3, 3), hit)
	assert_eq(
		ExtractSystem.dig_yield(SEED, Vector2i(3, 3), 4), expected_full / 4, "25% delle unità"
	)
	assert_eq(ExtractSystem.dig_yield(SEED, Vector2i(3, 3), 0), 0)


func test_deposit_delta_rejects_invalid_data() -> void:
	var store: DeltaStore = DeltaStore.new()
	assert_false(store.load_deposits(PackedInt32Array([0, 0, 5])), "lunghezza non multipla di 4")
	assert_false(store.load_deposits(PackedInt32Array([0, 0, 5, 7])), "valore non ammesso")
	assert_false(store.load_deposits(PackedInt32Array([9, 9, 5, 3])), "chunk fuori sezione")
	assert_false(store.load_deposits(PackedInt32Array([0, 0, 99999, 3])), "indice fuori chunk")
	assert_true(store.load_deposits(PackedInt32Array([0, 0, 5, 100])), "esaurito è valido")
