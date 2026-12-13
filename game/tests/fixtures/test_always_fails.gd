extends TestCase
## Fixture per verificare che il runner segnali i fallimenti (NON fa parte di tests/unit).


func test_failing_assertion() -> void:
	assert_eq(1, 2, "fallimento voluto")
