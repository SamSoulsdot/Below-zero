extends TestCase
## Registro della spedizione e effetti degli oggetti (ciclo 4): solo dati, nessun nodo.


func test_new_journal_is_empty_and_round_trips() -> void:
	var journal: Journal = Journal.new()
	assert_eq(journal.expedition_no, 1)
	assert_false(journal.expedition_active)
	journal.expedition_active = true
	journal.bank_ore(7)
	journal.returns = 2
	journal.note_level(1)
	assert_true(journal.visit(Journal.place_id(Journal.KIND_LANDMARK, 0, 3)))
	assert_false(journal.visit(Journal.place_id(Journal.KIND_LANDMARK, 0, 3)), "una volta sola")
	assert_true(journal.visit(Journal.place_id(Journal.KIND_SECRET, 1, 0)))
	assert_true(journal.add_find(1, Vector2i(10, 20)))
	assert_false(journal.add_find(1, Vector2i(10, 20)), "reperto già registrato")
	var copy: Journal = Journal.from_dict(journal.to_dict())
	assert_eq(copy.stash_ore, 7)
	assert_eq(copy.returns, 2)
	assert_eq(copy.deepest_level, 1)
	assert_true(copy.expedition_active)
	assert_eq(copy.visited_count(Journal.KIND_LANDMARK), 1)
	assert_eq(copy.visited_count(Journal.KIND_SECRET), 1)
	assert_eq(copy.find_count(), 1)
	assert_true(copy.has_visited(Journal.place_id(Journal.KIND_SECRET, 1, 0)))


func test_malformed_journal_data_never_throws() -> void:
	assert_eq(Journal.from_dict({}).stash_ore, 0)
	assert_eq(Journal.from_dict({"v": 99, "stash": 5}).stash_ore, 0, "versione ignota")
	var bad: Journal = Journal.from_dict(
		{"v": 1, "stash": "x", "no": -3, "visited": "nope", "finds": PackedInt32Array([1, 2])}
	)
	assert_eq(bad.stash_ore, 0)
	assert_eq(bad.expedition_no, 1)
	assert_eq(bad.find_count(), 0, "terne incomplete scartate")


func test_spending_ore_needs_a_stash() -> void:
	var journal: Journal = Journal.new()
	assert_false(journal.spend_ore(2))
	journal.bank_ore(3)
	assert_true(journal.spend_ore(2))
	assert_eq(journal.stash_ore, 1)


func test_object_effects_change_the_three_parameters_only() -> void:
	var player: Player = Player.new()
	player.supports = 3
	assert_eq(ObjectEffects.apply(ChunkData.DECOR_SUPPLY_CRATE, player), ObjectEffects.Result.OK)
	assert_eq(player.supports, 3 + ObjectEffects.SUPPLY_SUPPORTS)
	player.supports = PlayerState.MAX_SUPPORTS
	assert_eq(
		ObjectEffects.apply(ChunkData.DECOR_SUPPLY_CRATE, player),
		ObjectEffects.Result.NOT_NEEDED,
		"puntelli al massimo: la cassa non si consuma"
	)
	player.stats.energy = 10.0
	assert_eq(ObjectEffects.apply(ChunkData.DECOR_CELL_RACK, player), ObjectEffects.Result.OK)
	assert_true(player.stats.energy > 40.0)
	player.stats.energy = PlayerStats.MAX_ENERGY
	assert_eq(
		ObjectEffects.apply(ChunkData.DECOR_CELL_RACK, player), ObjectEffects.Result.NOT_NEEDED
	)
	player.stats.health = 30.0
	assert_eq(ObjectEffects.apply(ChunkData.DECOR_AID_LOCKER, player), ObjectEffects.Result.OK)
	assert_almost_eq(player.stats.health, 30.0 + ObjectEffects.AID_HEALTH, 0.01)
	assert_eq(ObjectEffects.apply(ChunkData.DECOR_SERVICE_LAMP, player), ObjectEffects.Result.OK)
	player.free()


func test_every_object_has_a_message_and_a_sound() -> void:
	for code: int in range(ChunkData.DECOR_OBJECT_FIRST, ChunkData.DECOR_OBJECT_LAST + 1):
		assert_ne(ObjectEffects.sound_for(code, ObjectEffects.Result.OK), &"", "suono %d" % code)
		if code != ChunkData.DECOR_TERMINAL:
			assert_ne(
				ObjectEffects.message_key(code, ObjectEffects.Result.OK), &"", "testo %d" % code
			)
			assert_true(
				UiStrings.ITALIAN.has(ObjectEffects.message_key(code, ObjectEffects.Result.OK)),
				"chiave definita %d" % code
			)


func test_return_banks_the_ore_and_restores_the_station_stats() -> void:
	var player: Player = Player.new()
	var journal: Journal = Journal.new()
	journal.expedition_active = true
	player.inventory.add(ItemDefs.ORE, 5)
	player.stats.health = 20.0
	player.stats.energy = 15.0
	var ore: int = ObjectEffects.bank_return(player, journal)
	assert_eq(ore, 5)
	assert_eq(journal.stash_ore, 5)
	assert_eq(player.inventory.count(ItemDefs.ORE), 0)
	assert_eq(journal.expedition_no, 2)
	assert_false(journal.expedition_active)
	assert_eq(player.stats.health, PlayerStats.MAX_HEALTH)
	assert_true(ObjectEffects.craft_support(player, journal))
	assert_eq(journal.stash_ore, 5 - ObjectEffects.ORE_PER_SUPPORT)
	player.free()
