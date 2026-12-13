extends TestCase
## RNG e hash a interi: valori fissi (calcolati anche con un'implementazione Python
## indipendente) e proprietà di base. Se questi valori cambiano, cambia ogni mondo.


func test_mix32_golden_values() -> void:
	assert_eq(Rng.mix32(0), 0)
	assert_eq(Rng.mix32(1), 1753845952)
	assert_eq(Rng.mix32(123456789), 2834422664)


func test_hash_golden_values() -> void:
	assert_eq(Rng.hash1(42, 7), 3509126509)
	assert_eq(Rng.hash1(42, -7), 3086099841, "argomenti negativi")
	assert_eq(Rng.hash2(20261213, 5, -9), 770970044)
	assert_eq(Rng.hash3(1, 2, 3, 4), 2026589382)


func test_hashes_stay_in_32_bits() -> void:
	for i: int in range(-50, 50):
		var value: int = Rng.hash3(99, i, i * 7, i * 13)
		assert_true(value >= 0 and value <= Rng.MASK32, "fuori da 32 bit per i=%d" % i)


func test_arguments_are_not_interchangeable() -> void:
	assert_ne(Rng.hash2(5, 1, 2), Rng.hash2(5, 2, 1), "l'ordine degli argomenti conta")
	assert_ne(Rng.hash2(5, 1, 2), Rng.hash2(6, 1, 2), "il seed conta")
