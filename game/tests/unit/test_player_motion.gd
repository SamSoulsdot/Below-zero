extends TestCase
## Cinematica del protagonista (GDD §5.1): velocità, accelerazione, frenata, viste.


func _run_for(seconds: float, direction: Vector2, running: bool, start: Vector2) -> Vector2:
	var velocity: Vector2 = start
	var step: float = 1.0 / 60.0
	var elapsed: float = 0.0
	while elapsed < seconds - 0.0001:
		velocity = PlayerMotion.step_velocity(velocity, direction, running, step)
		elapsed += step
	return velocity


func test_walk_and_run_speeds_match_the_design() -> void:
	assert_almost_eq(PlayerMotion.WALK_SPEED / 16.0, 3.0, 0.0001, "3,0 celle/s")
	assert_almost_eq(PlayerMotion.RUN_SPEED / 16.0, 5.0, 0.0001, "5,0 celle/s")


func test_reaches_walk_speed_in_about_acceleration_time() -> void:
	var early: Vector2 = _run_for(0.06, Vector2.RIGHT, false, Vector2.ZERO)
	assert_true(early.x > 0.0 and early.x < PlayerMotion.WALK_SPEED, "a metà accelerazione")
	var full: Vector2 = _run_for(0.13, Vector2.RIGHT, false, Vector2.ZERO)
	assert_almost_eq(full.x, PlayerMotion.WALK_SPEED, 0.001, "velocità piena dopo ~0,12 s")


func test_stops_in_about_stop_time() -> void:
	var start: Vector2 = Vector2(PlayerMotion.WALK_SPEED, 0.0)
	assert_true(_run_for(0.05, Vector2.ZERO, false, start).x > 0.0, "ancora in movimento a 0,05 s")
	assert_almost_eq(_run_for(0.11, Vector2.ZERO, false, start).x, 0.0, 0.001, "fermo dopo 0,10 s")


func test_diagonal_is_not_faster() -> void:
	var diagonal: Vector2 = _run_for(1.0, Vector2(1, 1), false, Vector2.ZERO)
	assert_almost_eq(diagonal.length(), PlayerMotion.WALK_SPEED, 0.001)


func test_partial_input_gives_partial_speed() -> void:
	var half: Vector2 = _run_for(1.0, Vector2(0.5, 0.0), false, Vector2.ZERO)
	assert_almost_eq(half.x, PlayerMotion.WALK_SPEED * 0.5, 0.001)


func test_running_is_faster() -> void:
	var run: Vector2 = _run_for(1.0, Vector2.RIGHT, true, Vector2.ZERO)
	assert_almost_eq(run.x, PlayerMotion.RUN_SPEED, 0.001)


func test_long_frame_is_clamped() -> void:
	var velocity: Vector2 = PlayerMotion.step_velocity(Vector2.ZERO, Vector2.RIGHT, false, 5.0)
	assert_true(velocity.x <= PlayerMotion.WALK_SPEED)
	assert_almost_eq(
		velocity.x,
		PlayerMotion.WALK_SPEED / PlayerMotion.ACCEL_TIME * PlayerMotion.MAX_STEP,
		0.001,
		"un frame lungo non salta l'accelerazione"
	)


func test_views_map_facing_to_sprite_rows() -> void:
	assert_eq(PlayerMotion.view_of(Vector2.DOWN)["row"], 0)
	assert_eq(PlayerMotion.view_of(Vector2.UP)["row"], 1)
	assert_eq(PlayerMotion.view_of(Vector2.RIGHT)["row"], 2)
	assert_false(PlayerMotion.view_of(Vector2.RIGHT)["flip"])
	assert_eq(PlayerMotion.view_of(Vector2.LEFT)["row"], 2)
	assert_true(PlayerMotion.view_of(Vector2.LEFT)["flip"], "Ovest è lo specchio dell'Est")
