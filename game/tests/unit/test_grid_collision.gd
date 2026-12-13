extends TestCase
## Collisioni su griglia (P-07): arresto contro le pareti, scivolamento sugli spigoli.

const HALF: Vector2 = Vector2(5.0, 3.0)

var _model: WorldModel
var _spawn: Vector2i


func before_each() -> void:
	_model = WorldModel.new(WorldParams.DEFAULT_SEED)
	_spawn = _model.layout.spawn_cell
	# Area di prova: camera di partenza aperta; si costruiscono pareti a mano.
	for dy: int in range(-3, 4):
		for dx: int in range(-3, 6):
			_model.set_terrain(_spawn + Vector2i(dx, dy), Terrain.OPEN)


func test_free_movement_is_exact() -> void:
	var start: Vector2 = WorldParams.cell_center(_spawn)
	var moved: Vector2 = GridCollision.move(_model, start, HALF, Vector2(3.0, -2.0))
	assert_vec2_almost_eq(moved, start + Vector2(3.0, -2.0))


func test_stops_flush_against_a_wall() -> void:
	var wall: Vector2i = _spawn + Vector2i(3, 0)
	_model.set_terrain(wall, Terrain.ROCK_H2)
	var position: Vector2 = WorldParams.cell_center(_spawn)
	for i: int in 60:
		position = GridCollision.move(_model, position, HALF, Vector2(2.0, 0.0))
	var wall_left: float = wall.x * 16.0
	assert_almost_eq(position.x + HALF.x, wall_left, 0.01, "bordo destro a filo con la parete")
	assert_false(GridCollision.overlaps_solid(_model, position, HALF), "mai dentro la roccia")


func test_slides_along_a_wall_when_moving_diagonally() -> void:
	_model.set_terrain(_spawn + Vector2i(3, 0), Terrain.ROCK_H2)
	_model.set_terrain(_spawn + Vector2i(3, 1), Terrain.ROCK_H2)
	_model.set_terrain(_spawn + Vector2i(3, -1), Terrain.ROCK_H2)
	var start: Vector2 = WorldParams.cell_center(_spawn)
	var position: Vector2 = start
	for i: int in 30:
		position = GridCollision.move(_model, position, HALF, Vector2(2.0, 1.0))
	assert_true(position.y > start.y + 10.0, "scivola lungo la parete (y avanza)")
	assert_false(GridCollision.overlaps_solid(_model, position, HALF))


func test_corner_assist_lets_the_player_clear_a_protruding_corner() -> void:
	var wall: Vector2i = _spawn + Vector2i(3, 0)
	_model.set_terrain(wall, Terrain.ROCK_H2)
	# Il rettangolo sporge di 2 px sotto il bordo inferiore della cella: si deve poter passare.
	var position: Vector2 = Vector2(
		WorldParams.cell_center(_spawn).x, (wall.y + 1) * 16.0 + HALF.y - 2.0
	)
	for i: int in 40:
		position = GridCollision.move(_model, position, HALF, Vector2(2.0, 0.0))
	assert_true(position.x > (wall.x + 1) * 16.0 + HALF.x, "ha superato la cella dello spigolo")


func test_cannot_cross_a_deep_overlap() -> void:
	var wall: Vector2i = _spawn + Vector2i(3, 0)
	_model.set_terrain(wall, Terrain.ROCK_H2)
	var position: Vector2 = WorldParams.cell_center(_spawn)
	position.y = wall.y * 16.0 + 4.0  # sovrapposizione di ≥ 5 px: nessuna assistenza
	for i: int in 40:
		position = GridCollision.move(_model, position, HALF, Vector2(2.0, 0.0))
	assert_true(position.x + HALF.x <= wall.x * 16.0 + 0.01, "bloccato dalla parete")


func test_vertical_blocking_up_and_down() -> void:
	_model.set_terrain(_spawn + Vector2i(0, -2), Terrain.ROCK_H1)
	_model.set_terrain(_spawn + Vector2i(0, 2), Terrain.ROCK_H1)
	var position: Vector2 = WorldParams.cell_center(_spawn)
	for i: int in 60:
		position = GridCollision.move(_model, position, HALF, Vector2(0.0, -2.0))
	assert_almost_eq(position.y - HALF.y, (_spawn.y - 1) * 16.0, 0.01, "contro la parete a nord")
	position = WorldParams.cell_center(_spawn)
	for i: int in 60:
		position = GridCollision.move(_model, position, HALF, Vector2(0.0, 2.0))
	assert_almost_eq(position.y + HALF.y, (_spawn.y + 2) * 16.0, 0.01, "contro la parete a sud")


func test_the_boundary_rock_cannot_be_crossed() -> void:
	var position: Vector2 = Vector2(3.0 * 16.0, 40.0 * 16.0 + 8.0)
	if GridCollision.overlaps_solid(_model, position, HALF):
		position = WorldParams.cell_center(_spawn)
	for i: int in 400:
		position = GridCollision.move(_model, position, HALF, Vector2(-2.0, 0.0))
	assert_true(position.x - HALF.x >= 2.0 * 16.0 - 0.01, "non entra nella roccia di confine")
