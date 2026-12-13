extends TestCase
## Scala intera del mondo (P-01, formati di S6) e matematica della camera (GDD §5.2).

const FORMATS: Array[Dictionary] = [
	{"size": Vector2i(720, 1600), "k": 3, "logical": Vector2i(240, 533)},
	{"size": Vector2i(1080, 2340), "k": 4, "logical": Vector2i(270, 585)},
	{"size": Vector2i(1080, 2400), "k": 4, "logical": Vector2i(270, 600)},
	{"size": Vector2i(1440, 3200), "k": 5, "logical": Vector2i(288, 640)},
	{"size": Vector2i(1600, 2560), "k": 5, "logical": Vector2i(320, 512)},
	{"size": Vector2i(1200, 1920), "k": 4, "logical": Vector2i(300, 480)},
	{"size": Vector2i(540, 1200), "k": 2, "logical": Vector2i(270, 600)},
]


func test_integer_scale_for_the_reference_formats() -> void:
	for entry: Dictionary in FORMATS:
		var result: Dictionary = ViewScale.compute(entry["size"])
		assert_eq(result["k"], entry["k"], "k per %s" % entry["size"])
		assert_eq(result["logical"], entry["logical"], "risoluzione logica per %s" % entry["size"])
		var width: int = (result["logical"] as Vector2i).x
		assert_true(
			width >= ViewScale.MIN_LOGICAL_WIDTH and width <= ViewScale.MAX_LOGICAL_WIDTH,
			"larghezza logica 240–320 per %s" % entry["size"]
		)


func test_degenerate_sizes_do_not_crash() -> void:
	var result: Dictionary = ViewScale.compute(Vector2i.ZERO)
	assert_true(result["k"] >= 1)


func test_player_sits_at_40_percent_from_the_top() -> void:
	var view_height: float = 600.0
	var player: Vector2 = Vector2(100.0, 200.0)
	var center: Vector2 = CameraMath.target_center(player, Vector2.ZERO, view_height)
	var screen_y: float = view_height * 0.5 + (player.y - center.y)
	assert_almost_eq(screen_y / view_height, CameraMath.PLAYER_SCREEN_FRACTION, 0.0001)


func test_look_ahead_is_bounded_and_directional() -> void:
	assert_vec2_almost_eq(CameraMath.desired_look_ahead(Vector2(1, 0)), Vector2(40.0, 0.0))
	assert_almost_eq(
		CameraMath.desired_look_ahead(Vector2(5, 5)).length(),
		CameraMath.LOOK_AHEAD_PX,
		0.0001,
		"limitato"
	)
	assert_vec2_almost_eq(CameraMath.desired_look_ahead(Vector2.ZERO), Vector2.ZERO)
	assert_true(CameraMath.LOOK_AHEAD_PX >= 32.0 and CameraMath.LOOK_AHEAD_PX <= 48.0, "2–3 celle")


func test_smoothing_converges_without_overshoot() -> void:
	var current: Vector2 = Vector2.ZERO
	var target: Vector2 = Vector2(100.0, 0.0)
	for i: int in 120:
		current = CameraMath.smooth(current, target, 1.0 / 60.0)
		assert_true(current.x <= target.x + 0.0001, "nessun superamento")
	assert_true(current.x > 99.0, "converge in ~2 s")


func test_smoothing_is_frame_rate_independent() -> void:
	var a: Vector2 = Vector2.ZERO
	var b: Vector2 = Vector2.ZERO
	var target: Vector2 = Vector2(50.0, 20.0)
	for i: int in 60:
		a = CameraMath.smooth(a, target, 1.0 / 60.0)
	for i: int in 30:
		b = CameraMath.smooth(b, target, 1.0 / 30.0)
	assert_vec2_almost_eq(a, b, 0.01, "stesso risultato a 60 e 30 fps")


func test_snap_rounds_to_whole_pixels() -> void:
	assert_eq(CameraMath.snap(Vector2(10.4, 20.6)), Vector2(10.0, 21.0))
