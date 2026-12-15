extends TestCase
## Salvataggio formato 3 (multi-livello, gen 3), compatibilità con il formato 2 / gen 2,
## archiviazione e zaini con livello.

const PATH: String = "user://test_saves/levels.bzw"
const SEED: int = 4242

var _plan: WorldPlan
var _stores: Array[DeltaStore] = []


func before_each() -> void:
	WorldSave.delete(PATH)
	_delete_archive()
	_plan = WorldPlan.generate(SEED)
	_stores = [_make_store(0), _make_store(1)]


func after_each() -> void:
	WorldSave.delete(PATH)
	_delete_archive()


func test_format_3_round_trip_keeps_both_levels_plan_and_active_level() -> void:
	var state: PlayerState = PlayerState.new()
	state.supports = 5
	state.backpacks.drop(Vector2i(30, 40), {ItemDefs.ORE: 4}, 1)
	var creature: Dictionary = {"awake": true}
	var error: Error = WorldSave.save_levels(
		PATH, SEED, 3, _plan, 1, _stores, Vector2(100.5, 200.0), state, creature
	)
	assert_eq(error, OK)
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"], "caricamento riuscito")
	assert_eq(loaded["source"], "main")
	assert_eq(loaded["seed"], SEED)
	assert_eq(loaded["gen_version"], 3)
	assert_eq(loaded["level"], 1)
	assert_eq(loaded["player"], Vector2(100.5, 200.0))
	assert_eq(loaded["creature"], creature)
	var plan: WorldPlan = loaded["plan"]
	assert_ne(plan, null)
	assert_eq(plan.content_hash(), _plan.content_hash(), "plan congelato identico")
	var levels: Array = loaded["levels"]
	assert_eq(levels.size(), 2)
	assert_eq(loaded["delta"], levels[0], "delta è il livello 0")
	for z: int in 2:
		var store: DeltaStore = levels[z]
		assert_eq(store.to_packed(), _stores[z].to_packed(), "delta del livello %d" % z)
		assert_eq(
			store.deposits_to_packed(), _stores[z].deposits_to_packed(), "giacimenti livello %d" % z
		)
	assert_ne(_stores[0].to_packed(), _stores[1].to_packed(), "i livelli sono diversi")
	var restored: PlayerState = loaded["state"]
	assert_eq(restored.supports, 5)
	assert_eq(restored.backpacks.level_of(1), 1)


## Gen 4 (moduli) si salva come la 3 (piano congelato + livelli) e porta la memoria della mappa.
func test_gen_4_round_trip_keeps_the_plan_and_the_map_memory() -> void:
	var map_state: Array = [PackedByteArray([1, 2, 3]), PackedByteArray([4, 5])]
	var error: Error = WorldSave.save_levels(
		PATH, SEED, 4, _plan, 0, _stores, Vector2(64.0, 64.0), null, {}, {"map": map_state}
	)
	assert_eq(error, OK)
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"])
	assert_eq(loaded["gen_version"], 4)
	assert_eq(loaded["plan"].content_hash(), _plan.content_hash())
	assert_eq(loaded["map"], map_state)
	assert_eq(
		WorldSave.save_levels(PATH, SEED, 4, null, 0, _stores, Vector2(64.0, 64.0)),
		ERR_INVALID_PARAMETER,
		"gen 4 richiede il piano"
	)


## Salvataggi senza mappa (ciclo 2) o con mappa di forma errata: il mondo si carica lo stesso.
func test_missing_or_malformed_map_memory_never_discards_the_world() -> void:
	WorldSave.save_levels(PATH, SEED, 3, _plan, 0, _stores, Vector2(64.0, 64.0))
	assert_eq(WorldSave.load_world(PATH)["map"], [], "assente = vuota")
	_write_payload(_payload({"map": [PackedByteArray([1]), 7]}))
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"], "il mondo resta valido")
	assert_eq(loaded["map"], [], "mappa di forma errata ignorata")
	_write_payload(_payload({"map": [PackedByteArray([1])]}))
	assert_eq(WorldSave.load_world(PATH)["map"], [], "numero di livelli errato")
	_write_payload(_payload({"map": "ostile"}))
	assert_true(WorldSave.load_world(PATH)["ok"])


func test_format_2_save_loads_as_gen_2_with_one_level() -> void:
	var state: PlayerState = PlayerState.new()
	state.backpacks.drop(Vector2i(9, 9), {ItemDefs.ORE: 2})
	assert_eq(WorldSave.save(PATH, SEED, _stores[0], Vector2(5, 6), state), OK)
	var body: Dictionary = _decode(PATH)
	assert_eq(body["format"], 2, "save() scrive il formato 2")
	assert_eq(body["gen_version"], 2, "save() scrive gen 2")
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"])
	assert_eq(loaded["gen_version"], 2)
	assert_eq(loaded["plan"], null)
	assert_eq(loaded["level"], 0)
	var levels: Array = loaded["levels"]
	assert_eq(levels.size(), 1)
	assert_eq(loaded["delta"], levels[0])
	assert_eq((levels[0] as DeltaStore).to_packed(), _stores[0].to_packed())
	var restored: PlayerState = loaded["state"]
	assert_eq(restored.backpacks.level_of(1), 0, "zaino del formato 2 al livello 0")


func test_format_3_with_gen_2_is_a_single_level_world() -> void:
	var single: Array[DeltaStore] = [_stores[0]]
	assert_eq(WorldSave.save_levels(PATH, SEED, 2, null, 0, single, Vector2(5, 6)), OK)
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"])
	assert_eq(loaded["gen_version"], 2)
	assert_eq(loaded["plan"], null)
	assert_eq((loaded["levels"] as Array).size(), 1)
	_write_payload(_payload({"gen_version": 2, "levels": [_level(0), _level(1)], "plan": {}}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "gen 2 con due livelli")
	_write_payload(_payload({"gen_version": 2, "levels": [_level(0)]}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "gen 2 con un plan")


func test_gen_3_without_a_valid_plan_is_corrupt() -> void:
	_write_payload(_payload({"plan": {}}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "plan vuoto")
	var broken: Dictionary = _plan.to_dict()
	broken["nodes"] = []
	_write_payload(_payload({"plan": broken}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "plan non valido")
	_write_payload(_payload({"plan": "niente"}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "plan di tipo errato")


func test_plan_with_another_seed_is_corrupt() -> void:
	_write_payload(_payload({"seed": SEED + 1}))
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_false(loaded["ok"])
	assert_eq(loaded["reason"], "corrupt")


func test_wrong_level_count_is_corrupt() -> void:
	_write_payload(_payload({"levels": [_level(0)]}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "un livello in gen 3")
	_write_payload(_payload({"levels": [_level(0), _level(1), _level(0)]}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "tre livelli")
	_write_payload(_payload({"levels": [_level(0), {"delta": PackedInt32Array([1])}]}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "livello con dati non validi")
	_write_payload(_payload({"levels": [_level(0), 7]}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "voce non valida")


func test_active_level_out_of_range_is_corrupt() -> void:
	for bad: Variant in [2, -1, "1"]:
		_write_payload(_payload({"level": bad}))
		assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "level %s" % [bad])


func test_backpack_on_a_missing_level_is_corrupt() -> void:
	var state: PlayerState = PlayerState.new()
	state.backpacks.drop(Vector2i(3, 3), {ItemDefs.ORE: 1}, 2)
	_write_payload(_payload({"backpacks": state.backpacks.to_packed(true)}))
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_false(loaded["ok"])
	assert_eq(loaded["reason"], "corrupt")
	# Il salvataggio non scrive mai un file che poi non saprebbe rileggere.
	WorldSave.delete(PATH)
	var error: Error = WorldSave.save_levels(PATH, SEED, 3, _plan, 0, _stores, Vector2.ONE, state)
	assert_eq(error, ERR_FILE_CORRUPT)
	assert_false(WorldSave.exists(PATH), "nessun file residuo")


func test_unknown_format_or_generation_is_a_version_error() -> void:
	_write_payload(_payload({"format": 4}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "version", "formato 4")
	_write_payload(_payload({"gen_version": 6}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "version", "gen 6")
	_write_payload(_payload({"gen_version": 1}))
	assert_eq(WorldSave.load_world(PATH)["reason"], "version", "gen 1")
	var legacy: Dictionary = _payload({"format": 2, "gen_version": 3})
	_write_payload(legacy)
	assert_eq(WorldSave.load_world(PATH)["reason"], "version", "formato 2 non può essere gen 3")


## Revisione ciclo 2: file con checksum valido ma campi di tipo inatteso → errore, mai crash.
func test_hostile_header_types_are_rejected_without_script_errors() -> void:
	var cases: Array[Dictionary] = [
		{"magic": 7},
		{"magic": [WorldSave.MAGIC]},
		{"format": {"v": 3}},
		{"format": "3"},
		{"gen_version": 3.0},
		{"seed": "x"},
		{"player": [1, 2]},
		{"level": "0"},
		{"plan": 5},
		{"levels": {"a": 1}},
	]
	for overrides: Dictionary in cases:
		_write_payload(_payload(overrides))
		var loaded: Dictionary = WorldSave.load_world(PATH)
		assert_false(loaded["ok"], "rifiutato: %s" % str(overrides))


func test_save_levels_rejects_inconsistent_arguments() -> void:
	var one: Array[DeltaStore] = [_stores[0]]
	var none: Array[DeltaStore] = []
	var player: Vector2 = Vector2.ONE
	assert_eq(WorldSave.save_levels(PATH, SEED, 3, _plan, 0, one, player), ERR_INVALID_PARAMETER)
	assert_eq(
		WorldSave.save_levels(PATH, SEED, 3, _plan, 2, _stores, player), ERR_INVALID_PARAMETER
	)
	assert_eq(WorldSave.save_levels(PATH, SEED, 3, null, 0, _stores, player), ERR_INVALID_PARAMETER)
	assert_eq(
		WorldSave.save_levels(PATH, SEED, 6, _plan, 0, _stores, player), ERR_INVALID_PARAMETER
	)
	assert_eq(WorldSave.save_levels(PATH, SEED, 2, null, 0, none, player), ERR_INVALID_PARAMETER)
	assert_false(WorldSave.exists(PATH), "nessun file scritto")


func test_bad_checksum_falls_back_to_the_backup() -> void:
	WorldSave.save_levels(PATH, SEED, 3, _plan, 0, _stores, Vector2(1, 1))
	WorldSave.save_levels(PATH, SEED, 3, _plan, 1, _stores, Vector2(2, 2))
	var blob: PackedByteArray = FileAccess.get_file_as_bytes(PATH)
	blob[blob.size() - 1] = blob[blob.size() - 1] ^ 0x01
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_buffer(blob)
	file.close()
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"], "recupero dal backup")
	assert_eq(loaded["source"], "backup")
	assert_eq(loaded["player"], Vector2(1, 1))
	assert_eq(loaded["level"], 0)


func test_formats_can_replace_each_other_with_the_previous_as_backup() -> void:
	WorldSave.save(PATH, SEED, _stores[0], Vector2(1, 1))
	WorldSave.save_levels(PATH, SEED, 3, _plan, 1, _stores, Vector2(2, 2))
	assert_eq(WorldSave.load_world(PATH)["gen_version"], 3)
	DirAccess.remove_absolute(PATH)
	var backup: Dictionary = WorldSave.load_world(PATH)
	assert_eq(backup["source"], "backup")
	assert_eq(backup["gen_version"], 2, "il backup è il vecchio formato 2")


func test_archive_moves_all_files_aside_and_never_overwrites_an_archive() -> void:
	WorldSave.save_levels(PATH, SEED, 3, _plan, 0, _stores, Vector2(1, 1))
	WorldSave.save_levels(PATH, SEED, 3, _plan, 0, _stores, Vector2(2, 2))
	var tmp: FileAccess = FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	tmp.store_buffer(PackedByteArray([1]))
	tmp.close()
	assert_eq(WorldSave.archive(PATH), OK)
	assert_false(WorldSave.exists(PATH), "nessun file al percorso originale")
	for suffix: String in ["", ".bak", ".tmp"]:
		assert_true(FileAccess.file_exists(PATH + ".prev" + suffix), "archivio %s" % suffix)
	assert_eq(WorldSave.load_world(PATH + ".prev")["player"], Vector2(2, 2))
	# Una seconda archiviazione va in un archivio nuovo: il primo resta intatto (revisione
	# ciclo 2: prima la seconda «nuova spedizione» cancellava il mondo archiviato).
	WorldSave.save_levels(PATH, SEED, 3, _plan, 1, _stores, Vector2(9, 9))
	assert_eq(WorldSave.archive(PATH), OK)
	assert_false(WorldSave.exists(PATH))
	assert_eq(WorldSave.load_world(PATH + ".prev")["player"], Vector2(2, 2), "primo archivio")
	assert_eq(WorldSave.load_world(PATH + ".prev2")["player"], Vector2(9, 9), "secondo archivio")
	# Senza nulla da archiviare l'archivio esistente non si tocca.
	assert_eq(WorldSave.archive(PATH), OK)
	assert_true(FileAccess.file_exists(PATH + ".prev"))


func test_backpack_levels_survive_the_format_3_packing() -> void:
	var store: BackpackStore = BackpackStore.new()
	var a: int = store.drop(Vector2i(1, 2), {ItemDefs.ORE: 3})
	var b: int = store.drop(Vector2i(1, 2), {ItemDefs.ORE: 1, ItemDefs.SUPPORT: 2}, 1)
	assert_eq(store.level_of(a), 0)
	assert_eq(store.level_of(b), 1)
	assert_eq(store.level_of(99), 0, "id inesistente")
	assert_eq(store.drop(Vector2i(0, 0), {ItemDefs.ORE: 1}, -1), -1, "livello negativo")
	var packed: PackedInt32Array = store.to_packed(true)
	var copy: BackpackStore = BackpackStore.from_packed(packed, true)
	assert_ne(copy, null)
	assert_eq(copy.level_of(a), 0)
	assert_eq(copy.level_of(b), 1)
	assert_eq(copy.to_packed(true), packed, "forma canonica")
	assert_eq(copy.get_contents(b), store.get_contents(b))
	var wrong: PackedInt32Array = packed.duplicate()
	wrong[5] = -1
	assert_eq(BackpackStore.from_packed(wrong, true), null, "livello negativo nei dati")
	assert_eq(BackpackStore.from_packed(packed, false), null, "forma con livelli letta come 2")


func test_backpack_data_without_levels_reads_as_level_0() -> void:
	var store: BackpackStore = BackpackStore.new()
	store.drop(Vector2i(4, 5), {ItemDefs.ORE: 2}, 1)
	var old_form: PackedInt32Array = store.to_packed()
	assert_eq(old_form, PackedInt32Array([2, 2, 1, 1, 1, 4, 5, 1, ItemDefs.ORE, 2]))
	var copy: BackpackStore = BackpackStore.from_packed(old_form)
	assert_ne(copy, null)
	assert_eq(copy.level_of(1), 0, "senza livello ⇒ livello 0")
	assert_eq(copy.cell_of(1), Vector2i(4, 5))
	assert_eq(copy.max_level(), 0)


func _make_store(level: int) -> DeltaStore:
	var store: DeltaStore = DeltaStore.new()
	for i: int in 5 + level * 3:
		store.record(Vector2i(20 + i * 3 + level * 11, 30 + level * 17), Terrain.OPEN)
	store.record_deposit(Vector2i(50 + level, 60 + level), ChunkData.DEPOSIT_EXHAUSTED)
	if level == 1:
		store.record_deposit(Vector2i(70, 80), 3)
	return store


## Payload formato 3 / gen 3 valido, con eventuali campi sostituiti.
func _payload(overrides: Dictionary = {}) -> Dictionary:
	var state: PlayerState = PlayerState.new()
	var payload: Dictionary = {
		"magic": WorldSave.MAGIC,
		"format": 3,
		"gen_version": 3,
		"seed": SEED,
		"level": 0,
		"plan": _plan.to_dict(),
		"levels": [_level(0), _level(1)],
		"player": Vector2(10, 10),
		"stats": state.stats.to_dict(),
		"inventory": state.inventory.to_packed(),
		"backpacks": state.backpacks.to_packed(true),
		"supports": state.supports,
	}
	for key: String in overrides:
		payload[key] = overrides[key]
	return payload


func _level(index: int) -> Dictionary:
	return {
		"delta": _stores[index].to_packed(),
		"deposits": _stores[index].deposits_to_packed(),
	}


func _write_payload(payload: Dictionary) -> void:
	var body: PackedByteArray = var_to_bytes(payload)
	var blob: PackedByteArray = WorldSave._checksum(body)
	blob.append_array(body)
	DirAccess.make_dir_recursive_absolute(PATH.get_base_dir())
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_buffer(blob)
	file.close()


func _decode(path: String) -> Dictionary:
	var blob: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var decoded: Variant = bytes_to_var(blob.slice(WorldSave.CHECKSUM_BYTES))
	return decoded if decoded is Dictionary else {}


func _delete_archive() -> void:
	for prev: String in [".prev", ".prev2", ".prev3"]:
		for suffix: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(PATH + prev + suffix):
				DirAccess.remove_absolute(PATH + prev + suffix)
