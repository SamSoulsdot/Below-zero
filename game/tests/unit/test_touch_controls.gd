extends TestCase
## Controlli touch: joystick fluttuante, pulsanti, più dita contemporanee (GDD §5.1).

var _controls: TouchControls
var _input: PlayerInput


func before_each() -> void:
	_controls = TouchControls.new()
	tree.root.add_child(_controls)
	_controls.size = Vector2(1080.0, 2400.0)
	_input = PlayerInput.new()
	_controls.bind(_input)


func after_each() -> void:
	tree.root.remove_child(_controls)
	_controls.free()


func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	_controls._input(event)


func _drag(index: int, point: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = point
	_controls._input(event)


func test_floating_stick_is_relative_to_the_first_touch() -> void:
	_touch(0, Vector2(300.0, 1500.0), true)
	assert_vec2_almost_eq(_input.touch_vector, Vector2.ZERO, 0.001, "nessun movimento al tocco")
	_drag(0, Vector2(300.0 + _controls.stick_radius(), 1500.0))
	assert_vec2_almost_eq(_input.touch_vector, Vector2.RIGHT, 0.001, "pieno a destra")
	_drag(0, Vector2(300.0, 1500.0 - _controls.stick_radius() * 0.5))
	assert_vec2_almost_eq(_input.touch_vector, Vector2(0.0, -0.5), 0.001, "metà verso l'alto")
	_drag(0, Vector2(300.0 + _controls.stick_radius() * 5.0, 1500.0))
	assert_almost_eq(_input.touch_vector.length(), 1.0, 0.001, "lunghezza limitata a 1")
	_touch(0, Vector2(300.0, 1500.0), false)
	assert_vec2_almost_eq(_input.touch_vector, Vector2.ZERO, 0.001, "rilascio")


func test_action_and_run_buttons_follow_their_own_fingers() -> void:
	_touch(1, _controls.action_center(), true)
	assert_true(_input.touch_action)
	assert_false(_input.touch_run)
	_touch(2, _controls.run_center(), true)
	assert_true(_input.touch_run)
	_touch(1, _controls.action_center(), false)
	assert_false(_input.touch_action)
	assert_true(_input.touch_run, "il rilascio dello scavo non tocca la corsa")
	_touch(2, _controls.run_center(), false)
	assert_false(_input.touch_run)


func test_stick_and_buttons_work_at_the_same_time() -> void:
	_touch(0, Vector2(250.0, 1600.0), true)
	_touch(1, _controls.action_center(), true)
	_drag(0, Vector2(250.0 + _controls.stick_radius(), 1600.0))
	assert_true(_input.touch_action)
	assert_vec2_almost_eq(_input.touch_vector, Vector2.RIGHT, 0.001)
	_touch(1, _controls.action_center(), false)
	assert_vec2_almost_eq(_input.touch_vector, Vector2.RIGHT, 0.001, "il joystick resta attivo")
	_touch(0, Vector2(250.0, 1600.0), false)


func test_a_touch_in_the_right_area_without_a_button_does_nothing() -> void:
	_touch(0, Vector2(950.0, 300.0), true)
	assert_vec2_almost_eq(_input.touch_vector, Vector2.ZERO, 0.001)
	assert_false(_input.touch_action)
	_touch(0, Vector2(950.0, 300.0), false)


func test_buttons_meet_the_minimum_touch_target() -> void:
	assert_true(_controls.button_diameter() >= 1080.0 * 0.19 - 0.01, "≥19% della larghezza")
	assert_true(_controls.button_diameter() >= 48.0 * 96.0 / 160.0, "≥ 48 dp con DPI minimo 96")
