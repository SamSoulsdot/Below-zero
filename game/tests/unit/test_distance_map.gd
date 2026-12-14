extends TestCase
## Mappa di distanze dal bersaglio (TECHNICAL_DESIGN §12.5).

# Griglia 7x5; '#' solido. Fuori da questa area è solido.
const GRID: Array[String] = [
	".......",
	".###.#.",
	"...#.#.",
	".#.#.#.",
	".#...#.",
]


func _solid_grid(cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= GRID.size() or cell.x < 0 or cell.x >= GRID[0].length():
		return true
	return GRID[cell.y][cell.x] == "#"


func _open(_cell: Vector2i) -> bool:
	return false


func test_known_distances_with_walls() -> void:
	var map: DistanceMap = DistanceMap.new(16)
	map.rebuild(_solid_grid, Vector2i(0, 0))
	assert_eq(map.distance_at(Vector2i(0, 0)), 0)
	assert_eq(map.distance_at(Vector2i(3, 0)), 3)
	assert_eq(map.distance_at(Vector2i(0, 2)), 2)
	assert_eq(map.distance_at(Vector2i(2, 2)), 4, "aggira il muro")
	assert_eq(map.distance_at(Vector2i(2, 4)), 6)
	assert_eq(map.distance_at(Vector2i(4, 4)), 8)
	assert_eq(map.distance_at(Vector2i(4, 2)), 6, "dall'alto è più corto che dal basso")


func test_unreachable_and_outside_are_minus_one() -> void:
	var map: DistanceMap = DistanceMap.new(16)
	map.rebuild(_solid_grid, Vector2i(0, 0))
	assert_eq(map.distance_at(Vector2i(1, 1)), -1, "cella solida")
	assert_eq(map.distance_at(Vector2i(500, 500)), -1, "fuori finestra")
	var walled: Callable = func(c: Vector2i) -> bool: return c.x == 5
	map.rebuild(walled, Vector2i(0, 0))
	assert_eq(map.distance_at(Vector2i(6, 0)), -1, "oltre un muro continuo")
	assert_eq(map.distance_at(Vector2i(4, 0)), 4)


func test_next_step_follows_gradient_to_target() -> void:
	var map: DistanceMap = DistanceMap.new(16)
	map.rebuild(_solid_grid, Vector2i(0, 0))
	var cell: Vector2i = Vector2i(4, 4)
	var steps: int = 0
	while cell != Vector2i(0, 0) and steps < 50:
		var next: Vector2i = map.next_step(cell)
		assert_eq(map.distance_at(next), map.distance_at(cell) - 1, "ogni passo avvicina di 1")
		assert_false(_solid_grid(next), "mai in una cella solida")
		cell = next
		steps += 1
	assert_eq(cell, Vector2i(0, 0))
	assert_eq(steps, 8)
	assert_eq(map.next_step(Vector2i(0, 0)), Vector2i(0, 0), "sul bersaglio resta fermo")
	assert_eq(map.next_step(Vector2i(1, 1)), Vector2i(1, 1), "senza gradiente resta fermo")


func test_tie_break_order_is_right_down_left_up() -> void:
	var map: DistanceMap = DistanceMap.new(16)
	map.rebuild(_open, Vector2i(5, 5))
	# Da (3,3): destra (4,3) e giù (3,4) valgono entrambe 3; vince destra.
	assert_eq(map.next_step(Vector2i(3, 3)), Vector2i(4, 3))
	# Da (7,7): sinistra e su sono pari; vince sinistra.
	assert_eq(map.next_step(Vector2i(7, 7)), Vector2i(6, 7))
	# Da (3,7): destra (4,7) e su (3,6) valgono entrambe 3; vince destra.
	assert_eq(map.next_step(Vector2i(3, 7)), Vector2i(4, 7))


func test_rebuild_is_deterministic() -> void:
	var a: DistanceMap = DistanceMap.new(16)
	var b: DistanceMap = DistanceMap.new(16)
	b.rebuild(_open, Vector2i(40, 40))  # sporca b con un altro bersaglio
	a.rebuild(_solid_grid, Vector2i(2, 2))
	b.rebuild(_solid_grid, Vector2i(2, 2))
	var same: bool = true
	for y: int in range(-8, 12):
		for x: int in range(-8, 12):
			var c: Vector2i = Vector2i(x, y)
			if a.distance_at(c) != b.distance_at(c) or a.next_step(c) != b.next_step(c):
				same = false
	assert_true(same, "stessi input, stessa mappa")


func test_default_window_is_64_and_centered() -> void:
	var map: DistanceMap = DistanceMap.new()
	map.rebuild(_open, Vector2i(100, 200))
	assert_eq(map.window_size(), 64)
	assert_eq(map.window_origin(), Vector2i(68, 168))
	assert_true(map.contains(Vector2i(68, 168)))
	assert_true(map.contains(Vector2i(131, 231)))
	assert_false(map.contains(Vector2i(132, 200)))
	assert_false(map.contains(Vector2i(67, 200)))


func test_target_at_window_edges_of_open_field() -> void:
	var map: DistanceMap = DistanceMap.new()
	map.rebuild(_open, Vector2i(0, 0))
	assert_eq(map.distance_at(Vector2i(-32, -32)), 64, "angolo lontano")
	assert_eq(map.distance_at(Vector2i(31, 31)), 62)
	assert_eq(map.distance_at(Vector2i(32, 0)), -1, "appena fuori")
	assert_eq(map.next_step(Vector2i(-32, -32)), Vector2i(-31, -32))


func test_rebuild_timing_is_printed_only() -> void:
	var map: DistanceMap = DistanceMap.new()
	var start: int = Time.get_ticks_usec()
	for i: int in 10:
		map.rebuild(_open, Vector2i(i, i))
	var per_rebuild: float = float(Time.get_ticks_usec() - start) / 10.0
	print("    [info] DistanceMap.rebuild 64x64 (campo aperto): %.0f us" % per_rebuild)
	assert_eq(map.distance_at(Vector2i(9, 9)), 0)
