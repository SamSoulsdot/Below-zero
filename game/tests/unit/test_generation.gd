extends TestCase
## Generazione deterministica del mondo (TECHNICAL_DESIGN §6): hash golden, indipendenza
## dall'ordine di visita, confine, camere raggiungibili. Gli hash dipendono da
## `WorldParams.GEN_VERSION`: se la generazione cambia di proposito, si incrementa la
## versione e si rigenerano i valori.

const SEED: int = 20261213
const GOLDEN_SEED_MAIN: Dictionary[Vector2i, String] = {
	Vector2i(0, 0): "7bcee0c8ed90688f81b6250d0da966c4df48fc48792feba50c48983505ba7a67",
	Vector2i(1, 2): "d229ad7046e771ae8a12ef8d08e656f99cd1620c6c4677d5eee6d77f5142975b",
	Vector2i(3, 5): "394298629426e9f5d9d942123d29fac17738387c4f4bc5e13a80d5c86627ffe9",
	Vector2i(2, 3): "1723406439f3142d625525eb961a00a42ccd21a3648f0fe818dc425db4caf7df",
}
const GOLDEN_SEED_ONE: Dictionary[Vector2i, String] = {
	Vector2i(0, 0): "bed20fff60928fcbbb0cfcad80eed58038a5482239664c8f45221fa5c24c0707",
	Vector2i(1, 2): "857cd7e9b80e338e6e2fae84d116592a002939c8b994ff52f2b836302f8d2b54",
	Vector2i(3, 5): "5cdd1e12082b31b6e3c73b7a53f97ac3e0c26f987f876944b6def6c3ce4d1c78",
	Vector2i(2, 3): "d5f28eae41991db729a0e08bcf64ac5ec7fe9ffabe8a2035a8539f32eda3acad",
}
## Impronte dell'intera sezione (24 chunk) e del piano, per tre seed (gen_version 1).
const GOLDEN_SECTION: Dictionary[int, String] = {
	20261213: "73ac30d7f62773df0c3ad859019c6913f9125d1fccafba8fd2ca8dec7f9aee08",
	1: "557ccb851eba54aa45b66d87792fc48407d2172ea2e95319e7878d1e4d80ff88",
	4000000000: "adfc67dab92b427a3dfa155d229308f140b7ad068c69f61d77dda92a0b2c8a1c",
}
const GOLDEN_LAYOUT: Dictionary[int, String] = {
	20261213: "88b2682c4c644b049bc4da265e3e909af2e6a8c3c03a0d852e83deedea790f2e",
	1: "7adcfdce06f0509c9ca3b1ebd52a6a255f5c344366cc4be91cbf4c544d4f72fb",
	4000000000: "5fe929a4ab54842dde1013ea027da7a2c198608cce70000c0ff55eed19d5d92c",
}
const VALIDATION_SEEDS: Array[int] = [1, 2, 99, 7919, 123456, 20261213]


func test_golden_hashes_gen_version_1() -> void:
	assert_eq(WorldParams.GEN_VERSION, 1, "gli hash golden valgono per gen_version 1")
	_check_golden(1, GOLDEN_SEED_ONE)
	_check_golden(SEED, GOLDEN_SEED_MAIN)


func test_same_seed_same_chunk_and_different_seed_differs() -> void:
	var a: ChunkData = ChunkGenerator.generate(WorldLayout.new(SEED), Vector2i(1, 2))
	var b: ChunkData = ChunkGenerator.generate(WorldLayout.new(SEED), Vector2i(1, 2))
	var c: ChunkData = ChunkGenerator.generate(WorldLayout.new(SEED + 1), Vector2i(1, 2))
	assert_eq(a.content_hash(), b.content_hash(), "stesso seed")
	assert_ne(a.content_hash(), c.content_hash(), "seed diverso")


func test_visit_order_does_not_change_the_world() -> void:
	var keys: Array[Vector2i] = []
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			keys.append(Vector2i(cx, cy))
	var forward: Dictionary[Vector2i, String] = _hashes(keys)
	var reversed_keys: Array[Vector2i] = keys.duplicate()
	reversed_keys.reverse()
	assert_eq(_hashes(reversed_keys), forward, "ordine inverso")
	var shuffled: Array[Vector2i] = keys.duplicate()
	for i: int in range(shuffled.size() - 1, 0, -1):
		var j: int = Rng.hash1(4242, i) % (i + 1)
		var swap: Vector2i = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = swap
	assert_eq(_hashes(shuffled), forward, "ordine mescolato")


func test_outside_the_section_is_bedrock() -> void:
	var model: WorldModel = WorldModel.new(SEED)
	for key: Vector2i in [Vector2i(-1, 0), Vector2i(4, 0), Vector2i(0, 6), Vector2i(-3, -3)]:
		var chunk: ChunkData = ChunkGenerator.generate(model.layout, key)
		assert_eq(chunk.count_terrain(Terrain.BEDROCK), 1024, "chunk fuori sezione %s" % key)
	assert_eq(model.terrain_at(Vector2i(-1, 50)), Terrain.BEDROCK)
	assert_eq(model.terrain_at(Vector2i(500, 50)), Terrain.BEDROCK)


func test_section_border_ring_is_bedrock() -> void:
	var grid: PackedByteArray = WorldValidator.build_grid(WorldLayout.new(SEED))
	var size: Vector2i = WorldParams.SECTION_CELLS
	var ring: int = WorldParams.BEDROCK_RING
	var bad: int = 0
	for y: int in size.y:
		for x: int in size.x:
			var on_ring: bool = x < ring or y < ring or x >= size.x - ring or y >= size.y - ring
			if on_ring and grid[y * size.x + x] != Terrain.BEDROCK:
				bad += 1
	assert_eq(bad, 0, "celle del bordo non di confine")


func test_validator_accepts_several_seeds() -> void:
	for world_seed: int in VALIDATION_SEEDS:
		var result: Dictionary = WorldValidator.validate(world_seed)
		assert_true(result["valid"], "seed %d non valido: %s" % [world_seed, result["errors"]])
		assert_eq(result["reachable_waypoints"], WorldParams.WAYPOINT_COUNT, "camere raggiungibili")


func test_spawn_is_open_and_surrounded_by_open_cells() -> void:
	var model: WorldModel = WorldModel.new(SEED)
	var spawn: Vector2i = model.layout.spawn_cell
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			assert_false(
				model.is_solid(spawn + Vector2i(dx, dy)), "spawn %s +(%d,%d)" % [spawn, dx, dy]
			)


func test_all_rock_hardnesses_appear_in_the_default_section() -> void:
	var result: Dictionary = WorldValidator.validate(SEED)
	var counts: PackedInt32Array = result["hardness_counts"]
	for terrain: int in [Terrain.ROCK_H1, Terrain.ROCK_H2, Terrain.ROCK_H3, Terrain.ROCK_H4]:
		assert_true(
			counts[terrain] > 100, "poca roccia di tipo %d: %d celle" % [terrain, counts[terrain]]
		)


func test_crystals_only_on_open_cells_with_a_wall_to_the_north() -> void:
	var model: WorldModel = WorldModel.new(SEED)
	var crystals: int = 0
	var invalid: int = 0
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			var chunk: ChunkData = model.get_chunk(Vector2i(cx, cy))
			for index: int in chunk.decor.size():
				var decor: int = chunk.decor[index]
				if decor == ChunkData.DECOR_NONE:
					continue
				crystals += 1
				var cell: Vector2i = Vector2i(cx * 32 + index % 32, cy * 32 + index / 32)
				var ok: bool = (
					decor >= ChunkData.DECOR_CRYSTAL_FIRST
					and decor <= ChunkData.DECOR_CRYSTAL_LAST
					and model.terrain_at(cell) == Terrain.OPEN
					and model.is_solid(cell + Vector2i.UP)
				)
				if not ok:
					invalid += 1
	assert_eq(invalid, 0, "decorazioni in posizioni non valide")
	assert_true(crystals >= 20, "troppo pochi cristalli nella sezione: %d" % crystals)


func test_golden_whole_section_and_layout_for_three_seeds() -> void:
	assert_eq(WorldParams.GEN_VERSION, 1, "valori validi per gen_version 1")
	for world_seed: int in GOLDEN_SECTION:
		assert_eq(
			GoldenHelper.layout_hash(WorldLayout.new(world_seed)),
			GOLDEN_LAYOUT[world_seed],
			"piano del mondo, seed %d" % world_seed
		)
		assert_eq(
			GoldenHelper.section_hash(world_seed),
			GOLDEN_SECTION[world_seed],
			"intera sezione, seed %d" % world_seed
		)


func _check_golden(world_seed: int, golden: Dictionary[Vector2i, String]) -> void:
	var layout: WorldLayout = WorldLayout.new(world_seed)
	for key: Vector2i in golden:
		var chunk: ChunkData = ChunkGenerator.generate(layout, key)
		assert_eq(
			chunk.content_hash(), golden[key], "hash golden seed %d chunk %s" % [world_seed, key]
		)


func _hashes(keys: Array[Vector2i]) -> Dictionary[Vector2i, String]:
	var model: WorldModel = WorldModel.new(SEED)
	var out: Dictionary[Vector2i, String] = {}
	for key: Vector2i in keys:
		out[key] = model.get_chunk(key).content_hash()
	return out
