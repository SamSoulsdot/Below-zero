extends TestCase
## Modello del mondo: scavo, delta e serializzazione canonica.

var _model: WorldModel
var _signal_count: int = 0


func before_each() -> void:
	_model = WorldModel.new(WorldParams.DEFAULT_SEED)
	_signal_count = 0


func test_dig_turns_rock_into_rubble_and_records_a_delta() -> void:
	var cell: Vector2i = _find_cell(Terrain.ROCK_H2)
	_model.cell_changed.connect(_on_cell_changed)
	assert_true(_model.dig(cell), "scavo riuscito")
	assert_eq(_model.terrain_at(cell), Terrain.RUBBLE)
	assert_false(_model.is_solid(cell), "la cella scavata è aperta")
	assert_eq(_model.deltas.count(), 1)
	assert_eq(_signal_count, 1, "un solo segnale cell_changed")


func test_cannot_dig_bedrock_or_open_cells() -> void:
	_model.cell_changed.connect(_on_cell_changed)
	assert_false(_model.dig(Vector2i(0, 0)), "roccia di confine")
	assert_false(_model.dig(_model.layout.spawn_cell), "cella già aperta")
	assert_false(_model.dig(Vector2i(-5, -5)), "fuori dalla sezione")
	assert_eq(_model.deltas.count(), 0)
	assert_eq(_signal_count, 0)


func test_delta_survives_a_fresh_model_with_the_same_seed() -> void:
	var cells: Array[Vector2i] = [_find_cell(Terrain.ROCK_H1), _find_cell(Terrain.ROCK_H3)]
	for cell: Vector2i in cells:
		_model.dig(cell)
	var restored: WorldModel = WorldModel.new(WorldParams.DEFAULT_SEED)
	restored.load_deltas(DeltaStore.from_packed(_model.deltas.to_packed()))
	for cell: Vector2i in cells:
		assert_eq(restored.terrain_at(cell), Terrain.RUBBLE, "cella %s" % cell)
	for cell: Vector2i in cells:
		var key: Vector2i = WorldParams.chunk_of(cell)
		assert_eq(restored.get_chunk(key).content_hash(), _model.get_chunk(key).content_hash())


func test_serialization_is_canonical() -> void:
	var a: DeltaStore = DeltaStore.new()
	var b: DeltaStore = DeltaStore.new()
	a.record(Vector2i(5, 5), Terrain.RUBBLE)
	a.record(Vector2i(40, 3), Terrain.RUBBLE)
	b.record(Vector2i(40, 3), Terrain.RUBBLE)
	b.record(Vector2i(5, 5), Terrain.RUBBLE)
	assert_eq(a.to_packed(), b.to_packed(), "l'ordine di inserimento non cambia i byte")


func test_from_packed_rejects_inconsistent_data() -> void:
	assert_true(
		DeltaStore.from_packed(PackedInt32Array([1, 2, 3])) == null, "lunghezza non multipla di 4"
	)
	assert_true(
		DeltaStore.from_packed(PackedInt32Array([0, 0, 5000, 6])) == null, "indice fuori chunk"
	)
	assert_true(
		DeltaStore.from_packed(PackedInt32Array([0, 0, 5, 99])) == null, "terreno inesistente"
	)
	assert_true(
		DeltaStore.from_packed(PackedInt32Array([0, 0, 5, Terrain.BEDROCK])) == null,
		"il bedrock non è una modifica valida"
	)
	assert_true(
		(
			DeltaStore.from_packed(PackedInt32Array([2147483647, -2147483648, 5, Terrain.OPEN]))
			== null
		),
		"chunk fuori sezione"
	)
	assert_true(DeltaStore.from_packed(PackedInt32Array()) != null, "vuoto è valido")


func test_chunk_math_for_negative_and_boundary_cells() -> void:
	assert_eq(WorldParams.chunk_of(Vector2i(0, 0)), Vector2i(0, 0))
	assert_eq(WorldParams.chunk_of(Vector2i(31, 32)), Vector2i(0, 1))
	assert_eq(WorldParams.chunk_of(Vector2i(-1, -32)), Vector2i(-1, -1))
	assert_eq(WorldParams.chunk_of(Vector2i(-33, 64)), Vector2i(-2, 2))
	assert_eq(WorldParams.local_index(Vector2i(-1, 0)), 31)
	assert_eq(WorldParams.cell_of_point(Vector2(-0.5, 15.9)), Vector2i(-1, 0))


func _find_cell(terrain: int) -> Vector2i:
	for y: int in range(20, 120):
		for x: int in range(10, 110):
			if _model.terrain_at(Vector2i(x, y)) == terrain:
				return Vector2i(x, y)
	fail("nessuna cella di tipo %d trovata" % terrain)
	return Vector2i.ZERO


func _on_cell_changed(_cell: Vector2i, _terrain: int) -> void:
	_signal_count += 1
