extends TestCase
## Salvataggio atomico: round-trip, backup, file corrotti o troncati («kill test»).

const PATH: String = "user://test_saves/world.bzw"

var _model: WorldModel


func before_each() -> void:
	WorldSave.delete(PATH)
	_model = WorldModel.new(WorldParams.DEFAULT_SEED)
	_dig_some(3)


func after_each() -> void:
	WorldSave.delete(PATH)


func test_round_trip_restores_the_modified_world() -> void:
	assert_eq(WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(123.5, 456.0)), OK)
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"], "caricamento riuscito")
	assert_eq(loaded["source"], "main")
	assert_eq(loaded["seed"], _model.world_seed)
	assert_eq(loaded["player"], Vector2(123.5, 456.0))
	var restored: WorldModel = WorldModel.new(loaded["seed"])
	restored.load_deltas(loaded["delta"])
	for key: Vector2i in _touched_chunks():
		assert_eq(
			restored.get_chunk(key).content_hash(),
			_model.get_chunk(key).content_hash(),
			"chunk %s" % key
		)


func test_second_save_keeps_the_previous_one_as_backup() -> void:
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2.ZERO)
	_dig_some(5)
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2.ONE)
	assert_true(FileAccess.file_exists(PATH + ".bak"), "backup presente")
	assert_false(FileAccess.file_exists(PATH + ".tmp"), "nessun temporaneo residuo")


func test_truncated_main_file_falls_back_to_backup() -> void:
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(1, 1))
	var count_before: int = _model.deltas.count()
	_dig_some(5)
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(2, 2))
	_truncate(PATH)
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"], "recupero dal backup")
	assert_eq(loaded["source"], "backup")
	assert_eq(loaded["player"], Vector2(1, 1))
	var store: DeltaStore = loaded["delta"]
	assert_eq(store.count(), count_before, "stato del backup")


func test_interrupted_write_leaves_the_previous_save_usable() -> void:
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(7, 7))
	# Simula un'interruzione durante la scrittura: resta un temporaneo troncato.
	var tmp: FileAccess = FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	tmp.store_buffer(PackedByteArray([1, 2, 3]))
	tmp.close()
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"])
	assert_eq(loaded["source"], "main")
	assert_eq(loaded["player"], Vector2(7, 7))
	assert_eq(
		WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(8, 8)),
		OK,
		"il salvataggio successivo riesce"
	)
	assert_false(FileAccess.file_exists(PATH + ".tmp"))


func test_bit_flip_is_detected_by_the_checksum() -> void:
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2.ZERO)
	var blob: PackedByteArray = FileAccess.get_file_as_bytes(PATH)
	blob[blob.size() - 1] = blob[blob.size() - 1] ^ 0x01
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_buffer(blob)
	file.close()
	assert_false(WorldSave.load_world(PATH)["ok"], "senza backup il file alterato non si carica")


func test_missing_or_garbage_files_do_not_load() -> void:
	assert_false(WorldSave.exists(PATH))
	assert_false(WorldSave.load_world(PATH)["ok"], "nessun file")
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("non un salvataggio")
	file.close()
	assert_false(WorldSave.load_world(PATH)["ok"], "contenuto casuale")


func test_main_missing_but_backup_valid() -> void:
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(3, 3))
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(4, 4))
	DirAccess.remove_absolute(PATH)
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"])
	assert_eq(loaded["source"], "backup")


func _dig_some(count: int) -> void:
	var done: int = 0
	var start: int = _model.deltas.count()
	for y: int in range(20, 120):
		for x: int in range(10, 110):
			if done >= count + start:
				return
			if _model.dig(Vector2i(x, y)):
				done += 1


func _touched_chunks() -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	var packed: PackedInt32Array = _model.deltas.to_packed()
	for i: int in range(0, packed.size(), 4):
		var key: Vector2i = Vector2i(packed[i], packed[i + 1])
		if key not in keys:
			keys.append(key)
	return keys


func _truncate(path: String) -> void:
	var blob: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(blob.slice(0, blob.size() / 2))
	file.close()


func test_corrupt_main_does_not_replace_a_good_backup() -> void:
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(1, 1))
	_dig_some(4)
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(2, 2))
	_truncate(PATH)
	# Recuperato dal backup, il mondo continua e salva di nuovo: il backup buono non va perso.
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_eq(loaded["source"], "backup")
	_dig_some(2)
	assert_eq(WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(3, 3)), OK)
	assert_eq(WorldSave.load_world(PATH)["player"], Vector2(3, 3), "nuovo principale valido")
	var backup: Dictionary = WorldSave._read(PATH + ".bak")
	assert_true(backup["ok"], "il backup buono non è stato sostituito dal principale corrotto")
	assert_eq(backup["player"], Vector2(1, 1))


func test_a_complete_temporary_file_is_used_when_the_main_is_gone() -> void:
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2(5, 5))
	DirAccess.rename_absolute(PATH, PATH + ".tmp")
	var loaded: Dictionary = WorldSave.load_world(PATH)
	assert_true(loaded["ok"], "interruzione dopo la rotazione e prima della rinomina")
	assert_eq(loaded["source"], "temporary")
	assert_eq(loaded["player"], Vector2(5, 5))


func test_load_reports_why_it_failed() -> void:
	assert_eq(WorldSave.load_world(PATH)["reason"], "missing", "nessun file")
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_buffer(PackedByteArray([9, 9, 9]))
	file.close()
	assert_eq(WorldSave.load_world(PATH)["reason"], "corrupt", "file senza checksum valido")
	WorldSave.delete(PATH)
	_write_payload({"magic": WorldSave.MAGIC, "format": 99, "gen_version": 1})
	assert_eq(WorldSave.load_world(PATH)["reason"], "version", "formato di un'altra versione")


func test_quarantine_moves_files_aside_without_deleting_them() -> void:
	WorldSave.save(PATH, _model.world_seed, _model.deltas, Vector2.ZERO)
	_truncate(PATH)
	WorldSave.quarantine(PATH)
	assert_false(FileAccess.file_exists(PATH), "il percorso è libero")
	assert_true(FileAccess.file_exists(PATH + ".unreadable"), "il file originale è conservato")
	DirAccess.remove_absolute(PATH + ".unreadable")


func _write_payload(payload: Dictionary) -> void:
	var body: PackedByteArray = var_to_bytes(payload)
	var blob: PackedByteArray = WorldSave._checksum(body)
	blob.append_array(body)
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_buffer(blob)
	file.close()
