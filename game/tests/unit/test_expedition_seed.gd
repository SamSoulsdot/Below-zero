extends TestCase
## Seed delle nuove spedizioni (ciclo 3): ogni spedizione ha un seed e quindi un mondo
## diverso, il seed è riproducibile e il salvataggio lo conserva.

const SAVE_PATH: String = "user://test_saves/expedition_seed.bzw"

var _first: WorldRoot
var _second: WorldRoot


func after_each() -> void:
	for node: WorldRoot in [_first, _second]:
		if node != null:
			tree.root.remove_child(node)
			node.free()
	_first = null
	_second = null
	WorldSave.delete(SAVE_PATH)
	for suffix: String in [".prev", ".prev2"]:
		for tail: String in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(SAVE_PATH + suffix + tail)


func test_fresh_seeds_are_distinct_valid_and_avoid_the_given_ones() -> void:
	var seen: Dictionary[int, bool] = {}
	var avoid: Array[int] = []
	for i: int in 200:
		var value: int = ExpeditionSeed.fresh(avoid)
		assert_true(value > 0 and value <= Rng.MASK32, "32 bit, mai 0")
		assert_false(seen.has(value), "mai ripetuto")
		seen[value] = true
		avoid.append(value)


func test_new_seeds_build_visibly_different_worlds() -> void:
	var hashes: Dictionary[int, bool] = {}
	var spawns: Dictionary[Vector2i, bool] = {}
	var avoid: Array[int] = [WorldParams.DEFAULT_SEED]
	for i: int in 12:
		var value: int = ExpeditionSeed.fresh(avoid)
		avoid.append(value)
		var plan: WorldPlan = WorldPlan.generate(value)
		hashes[plan.geometry_hash()] = true
		var model: WorldModel = WorldModel.new(value)
		spawns[Vector2i(model.layout_of(1).shaft_cell)] = true
	assert_eq(hashes.size(), 12, "12 geometrie di piano diverse")
	assert_true(spawns.size() >= 6, "anche la posizione del pozzo cambia")


func test_same_seed_is_reproducible() -> void:
	var value: int = ExpeditionSeed.fresh()
	assert_eq(WorldPlan.generate(value).content_hash(), WorldPlan.generate(value).content_hash())
	var a: WorldModel = WorldModel.new(value)
	var b: WorldModel = WorldModel.new(value)
	assert_eq(
		a.get_chunk(Vector2i(1, 1)).content_hash(), b.get_chunk(Vector2i(1, 1)).content_hash()
	)


func test_format_and_parse_round_trip() -> void:
	assert_eq(ExpeditionSeed.format(0xA3F291C4), "A3F2-91C4")
	assert_eq(ExpeditionSeed.format(5), "0000-0005")
	assert_eq(ExpeditionSeed.parse("A3F2-91C4"), 0xA3F291C4)
	assert_eq(ExpeditionSeed.parse(" a3f291c4 "), 0xA3F291C4)
	assert_eq(ExpeditionSeed.parse("#20261213"), 20261213)
	for bad: String in ["", "xyz", "12345678901", "#", "#-5", "A3F2-91C4-00"]:
		assert_eq(ExpeditionSeed.parse(bad), ExpeditionSeed.AUTO, "rifiutato: %s" % bad)
	for value: int in [1, 20261213, 0xFFFFFFFF, 0x80000000]:
		assert_eq(ExpeditionSeed.parse(ExpeditionSeed.format(value)), value)


func test_pending_avoid_is_consumed_once() -> void:
	ExpeditionSeed.request_new_after(1234)
	assert_eq(ExpeditionSeed.take_pending_avoid(), 1234)
	assert_eq(ExpeditionSeed.take_pending_avoid(), ExpeditionSeed.AUTO)


func test_auto_seed_is_created_saved_and_then_reloaded_from_the_save() -> void:
	_first = WorldRoot.new()
	_first.configure(ExpeditionSeed.AUTO, SAVE_PATH)
	tree.root.add_child(_first)
	await tree.process_frame
	_first.set_process(false)
	var chosen: int = _first.world_seed
	assert_true(chosen != ExpeditionSeed.AUTO and chosen != 0, "seed scelto")
	assert_true(WorldSave.exists(SAVE_PATH), "il mondo nuovo è già scritto")
	_second = WorldRoot.new()
	_second.configure(ExpeditionSeed.AUTO, SAVE_PATH)
	tree.root.add_child(_second)
	await tree.process_frame
	_second.set_process(false)
	assert_eq(_second.world_seed, chosen, "con un salvataggio si riprende la stessa spedizione")
	assert_true(_second.model.plan.content_hash() == _first.model.plan.content_hash())


func test_a_new_expedition_after_an_archive_never_repeats_the_archived_seed() -> void:
	_first = WorldRoot.new()
	_first.configure(ExpeditionSeed.AUTO, SAVE_PATH)
	tree.root.add_child(_first)
	await tree.process_frame
	_first.set_process(false)
	var old_seed: int = _first.world_seed
	assert_true(WorldSave.exists(SAVE_PATH), "il mondo nuovo è già scritto")
	assert_eq(WorldSave.archive(SAVE_PATH), OK, "archiviazione")
	assert_false(WorldSave.exists(SAVE_PATH), "nessun salvataggio attivo")
	_second = WorldRoot.new()
	var avoid: Array[int] = [old_seed]
	_second.configure(ExpeditionSeed.AUTO, SAVE_PATH, avoid)
	tree.root.add_child(_second)
	await tree.process_frame
	_second.set_process(false)
	assert_ne(_second.world_seed, old_seed, "seed diverso")
	assert_ne(
		_second.model.plan.geometry_hash(), _first.model.plan.geometry_hash(), "mondo diverso"
	)
	assert_true(FileAccess.file_exists(SAVE_PATH + ".prev"), "l'archivio resta")
