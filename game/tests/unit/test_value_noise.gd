extends TestCase
## Rumore di valore a interi: intervallo, continuità ed equivalenza di `fill` e `sample`.


func test_values_are_bytes() -> void:
	for i: int in 200:
		var v: int = ValueNoise.sample(7, i * 3 - 100, i * 5 - 60, 11)
		assert_true(v >= 0 and v <= 255, "valore fuori da 0..255: %d" % v)


func test_fill_matches_sample_including_negative_origin() -> void:
	var grid: PackedByteArray = ValueNoise.fill(77, -13, 5, 40, 37, 9)
	var mismatches: int = 0
	for row: int in 37:
		for col: int in 40:
			if grid[row * 40 + col] != ValueNoise.sample(77, -13 + col, 5 + row, 9):
				mismatches += 1
	assert_eq(mismatches, 0, "celle diverse tra fill e sample")


func test_noise_is_continuous() -> void:
	# Celle adiacenti non possono differire di molto (lato del reticolo = 20).
	var biggest: int = 0
	for x: int in range(0, 200):
		var a: int = ValueNoise.sample(3, x, 17, 20)
		var b: int = ValueNoise.sample(3, x + 1, 17, 20)
		biggest = maxi(biggest, absi(a - b))
	assert_true(biggest <= 30, "salto troppo grande tra celle adiacenti: %d" % biggest)


func test_one_dimensional_noise_range_and_determinism() -> void:
	for i: int in 100:
		var v: int = ValueNoise.sample_1d(9, i, 12)
		assert_true(v >= 0 and v <= 255)
		assert_eq(v, ValueNoise.sample_1d(9, i, 12), "stesso input, stesso valore")
