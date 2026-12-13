extends TestCase
## Lettura dell'input del giocatore (GDD §5.1): zona morta, diagonale normalizzata, touch.

var _input: PlayerInput


func before_each() -> void:
	_input = PlayerInput.new()
	_release_all()


func after_each() -> void:
	_release_all()


func test_idle_returns_zero() -> void:
	assert_vec2_almost_eq(_input.get_move_vector(), Vector2.ZERO)
	assert_false(_input.is_running(), "non sta correndo")


func test_cardinal_directions() -> void:
	Input.action_press(&"move_right")
	assert_vec2_almost_eq(_input.get_move_vector(), Vector2.RIGHT, 0.0001, "destra")
	Input.action_release(&"move_right")
	Input.action_press(&"move_up")
	assert_vec2_almost_eq(_input.get_move_vector(), Vector2.UP, 0.0001, "su")


func test_diagonal_is_normalized() -> void:
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	var v: Vector2 = _input.get_move_vector()
	assert_almost_eq(v.length(), 1.0, 0.001, "lunghezza diagonale")
	assert_true(v.x > 0.0 and v.y > 0.0, "verso basso-destra")


func test_deadzone_ignores_small_tilt() -> void:
	Input.action_press(&"move_left", PlayerInput.DEADZONE * 0.5)
	assert_vec2_almost_eq(_input.get_move_vector(), Vector2.ZERO, 0.0001, "dentro la zona morta")


func test_touch_vector_overrides_keyboard() -> void:
	Input.action_press(&"move_left")
	_input.touch_vector = Vector2(0.0, 0.5)
	assert_vec2_almost_eq(
		_input.get_move_vector(), Vector2(0.0, 0.5), 0.0001, "il touch ha la precedenza"
	)


func test_touch_vector_is_limited_and_deadzoned() -> void:
	_input.touch_vector = Vector2(3.0, 4.0)
	assert_almost_eq(_input.get_move_vector().length(), 1.0, 0.0001, "lunghezza limitata a 1")
	_input.touch_vector = Vector2(0.05, 0.0)
	assert_vec2_almost_eq(
		_input.get_move_vector(), Vector2.ZERO, 0.0001, "touch dentro la zona morta"
	)


func test_run_button() -> void:
	Input.action_press(&"run")
	assert_true(_input.is_running(), "corsa premuta")


func _release_all() -> void:
	for action: StringName in [
		&"move_left", &"move_right", &"move_up", &"move_down", &"action", &"run"
	]:
		Input.action_release(action)
