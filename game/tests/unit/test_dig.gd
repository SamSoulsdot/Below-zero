extends TestCase
## Scelta del bersaglio e avanzamento dello scavo (GDD §5.4, B-06, P-35).

var _model: WorldModel
var _origin: Vector2i


func before_each() -> void:
	_model = WorldModel.new(WorldParams.DEFAULT_SEED)
	_origin = _model.layout.spawn_cell
	for dy: int in range(-3, 4):
		for dx: int in range(-3, 4):
			_model.set_terrain(_origin + Vector2i(dx, dy), Terrain.OPEN)


func test_picks_the_cell_in_front_when_solid() -> void:
	_model.set_terrain(_origin + Vector2i(1, 0), Terrain.ROCK_H2)
	assert_eq(DigTargeting.pick(_model, _origin, Vector2(1, 0)), _origin + Vector2i(1, 0))


func test_falls_back_to_the_nearest_cardinal_neighbours() -> void:
	_model.set_terrain(_origin + Vector2i(0, 1), Terrain.ROCK_H1)
	assert_eq(
		DigTargeting.pick(_model, _origin, Vector2(1.0, 0.3)),
		_origin + Vector2i(0, 1),
		"sguardo a destra inclinato verso il basso",
	)


func test_returns_none_when_nothing_is_diggable() -> void:
	assert_eq(DigTargeting.pick(_model, _origin, Vector2(1, 0)), DigTargeting.NONE, "tutto aperto")
	assert_eq(
		DigTargeting.pick(_model, _origin, Vector2.ZERO), DigTargeting.NONE, "nessuna direzione"
	)


func test_bedrock_is_never_targeted() -> void:
	var edge: Vector2i = Vector2i(WorldParams.BEDROCK_RING - 1, 40)
	_model.set_terrain(edge + Vector2i(1, 0), Terrain.OPEN)
	assert_eq(_model.terrain_at(edge), Terrain.BEDROCK)
	assert_eq(DigTargeting.pick(_model, edge + Vector2i(1, 0), Vector2(-1, 0)), DigTargeting.NONE)


func test_dig_times_follow_the_hardness_table() -> void:
	var expected: Dictionary[int, float] = {
		Terrain.ROCK_H1: 0.35, Terrain.ROCK_H2: 0.8, Terrain.ROCK_H3: 1.6
	}
	for terrain: int in expected:
		_model.set_terrain(_origin + Vector2i(1, 0), terrain)
		var system: DigSystem = DigSystem.new()
		var target: Vector2i = _origin + Vector2i(1, 0)
		var elapsed: float = 0.0
		var finished: bool = false
		while elapsed < 5.0 and not finished:
			finished = system.step(_model, 0.05, true, target) != DigTargeting.NONE
			elapsed += 0.05
		assert_true(finished, "scavo di tipo %d completato" % terrain)
		assert_true(
			absf(elapsed - expected[terrain]) <= 0.06,
			"tipo %d: %.2f s (atteso %.2f)" % [terrain, elapsed, expected[terrain]]
		)
		assert_eq(_model.terrain_at(target), Terrain.RUBBLE)


func test_hard_rock_is_too_hard_for_the_basic_pick() -> void:
	var target: Vector2i = _origin + Vector2i(1, 0)
	_model.set_terrain(target, Terrain.ROCK_H4)
	var system: DigSystem = DigSystem.new()
	var done: Vector2i = DigTargeting.NONE
	for i: int in 200:
		done = system.step(_model, 0.1, true, target)
	assert_eq(done, DigTargeting.NONE, "H4 non si scava con il piccone base")
	assert_true(system.too_hard, "segnala «troppo duro»")
	assert_eq(_model.terrain_at(target), Terrain.ROCK_H4, "la roccia resta intatta")
	assert_almost_eq(system.fraction(_model), 0.0, 0.0001, "nessun avanzamento")


func test_progress_decays_after_release_and_resets_on_target_change() -> void:
	var target: Vector2i = _origin + Vector2i(1, 0)
	_model.set_terrain(target, Terrain.ROCK_H3)
	var system: DigSystem = DigSystem.new()
	for i: int in 8:
		system.step(_model, 0.1, true, target)
	assert_almost_eq(system.progress, 0.8, 0.001, "avanzamento dopo 0,8 s")
	assert_eq(system.crack_stage(_model), 2, "mezza cella: secondo stadio di crepe")
	system.step(_model, 0.3, false, target)
	assert_almost_eq(system.progress, 0.32, 0.001, "decade di tutto il tempo di scavo in 1 s")
	system.step(_model, 1.0, false, target)
	assert_almost_eq(system.progress, 0.0, 0.001, "azzerato entro circa 1 s")
	_model.set_terrain(_origin + Vector2i(0, 1), Terrain.ROCK_H3)
	system.step(_model, 0.1, true, _origin + Vector2i(0, 1))
	assert_almost_eq(system.progress, 0.1, 0.001, "nuovo bersaglio: si riparte da zero")


func test_crack_stages_span_zero_to_three() -> void:
	var target: Vector2i = _origin + Vector2i(1, 0)
	_model.set_terrain(target, Terrain.ROCK_H3)
	var system: DigSystem = DigSystem.new()
	assert_eq(system.crack_stage(_model), 0)
	system.step(_model, 0.1, true, target)
	assert_eq(system.crack_stage(_model), 1)
	system.step(_model, 1.2, true, target)
	assert_eq(system.crack_stage(_model), 3)


func test_digging_100_cells_leaves_exactly_100_deltas() -> void:
	var dug: int = 0
	var deltas_before: int = _model.deltas.count()
	for y: int in range(20, 120):
		for x: int in range(10, 110):
			if dug >= 100:
				break
			if _model.dig(Vector2i(x, y)):
				dug += 1
	assert_eq(dug, 100)
	assert_eq(_model.deltas.count(), deltas_before + 100, "esattamente 100 modifiche in più")


func test_facing_a_cardinal_never_targets_a_side_or_rear_cell() -> void:
	for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var cells: Array[Vector2i] = DigTargeting.candidates(_origin, dir)
		assert_eq(cells.size(), 1, "una sola cella davanti per %s" % dir)
		assert_eq(cells[0], _origin + Vector2i(dir))


func test_slanted_facing_adds_only_the_cardinal_in_front() -> void:
	var cells: Array[Vector2i] = DigTargeting.candidates(_origin, Vector2(1.0, 0.3))
	assert_eq(cells, [_origin + Vector2i.RIGHT, _origin + Vector2i.DOWN] as Array[Vector2i])
	assert_false(cells.has(_origin + Vector2i.UP), "mai la cella dal lato opposto")
	assert_false(cells.has(_origin + Vector2i.LEFT), "mai la cella alle spalle")


func test_a_diagonal_cell_is_never_a_candidate() -> void:
	for step: int in 72:
		var facing: Vector2 = Vector2.RIGHT.rotated(TAU * step / 72.0)
		for axis: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			for cell: Vector2i in DigTargeting.candidates(_origin, facing, axis):
				var offset: Vector2i = cell - _origin
				assert_eq(absi(offset.x) + absi(offset.y), 1, "sempre un cardinale adiacente")


func test_diagonal_facing_tie_goes_to_the_axis_of_the_last_movement() -> void:
	var facing: Vector2 = Vector2(1.0, 1.0)
	var horizontal: Array[Vector2i] = DigTargeting.candidates(_origin, facing, Vector2i.RIGHT)
	var vertical: Array[Vector2i] = DigTargeting.candidates(_origin, facing, Vector2i.DOWN)
	assert_eq(horizontal[0], _origin + Vector2i.RIGHT, "ultimo movimento orizzontale")
	assert_eq(horizontal[1], _origin + Vector2i.DOWN)
	assert_eq(vertical[0], _origin + Vector2i.DOWN, "ultimo movimento verticale")
	assert_eq(vertical[1], _origin + Vector2i.RIGHT)
	for corner: Vector2 in [Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var h: Array[Vector2i] = DigTargeting.candidates(_origin, corner, Vector2i.RIGHT)
		var v: Array[Vector2i] = DigTargeting.candidates(_origin, corner, Vector2i.DOWN)
		assert_eq((h[0] - _origin).y, 0, "orizzontale prima: %s" % corner)
		assert_eq((v[0] - _origin).x, 0, "verticale prima: %s" % corner)


func test_pick_skips_to_the_second_cardinal_when_the_first_is_open() -> void:
	_model.set_terrain(_origin + Vector2i.DOWN, Terrain.ROCK_H2)
	assert_eq(
		DigTargeting.pick(_model, _origin, Vector2(1.0, 1.0), Vector2i.RIGHT),
		_origin + Vector2i.DOWN,
		"a destra è aperto: si scava sotto"
	)


func test_open_cell_ahead_does_not_pick_a_side_wall() -> void:
	_model.set_terrain(_origin + Vector2i(0, 1), Terrain.ROCK_H2)
	_model.set_terrain(_origin + Vector2i(0, -1), Terrain.ROCK_H2)
	assert_eq(DigTargeting.pick(_model, _origin, Vector2.RIGHT), DigTargeting.NONE)


func test_every_picked_cell_can_be_entered_after_digging_it() -> void:
	## Nessuna tasca irraggiungibile: ogni cella scelta, una volta scavata, è percorribile.
	for step: int in 72:
		var facing: Vector2 = Vector2.RIGHT.rotated(TAU * step / 72.0)
		for y: int in range(-3, 4):
			for x: int in range(-3, 4):
				_model.set_terrain(_origin + Vector2i(x, y), Terrain.ROCK_H2)
		_model.set_terrain(_origin, Terrain.OPEN)
		var target: Vector2i = DigTargeting.pick(_model, _origin, facing, Vector2i.RIGHT)
		assert_ne(target, DigTargeting.NONE, "in roccia piena c'è sempre un bersaglio")
		_model.dig(target)
		var position: Vector2 = WorldParams.cell_center(_origin)
		var direction: Vector2 = Vector2(target - _origin)
		for i: int in 60:
			position = GridCollision.move(
				_model, position, Vector2(5.0, 3.0), direction.normalized() * 2.0
			)
		assert_eq(WorldParams.cell_of_point(position), target, "raggiunta (angolo %d)" % step)
