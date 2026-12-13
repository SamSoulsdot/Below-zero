extends TestCase
## Verifica che le asserzioni del runner distinguano davvero passaggi e fallimenti.


func test_passing_assertions_leave_no_failures() -> void:
	var probe: TestCase = TestCase.new()
	probe.assert_true(true)
	probe.assert_false(false)
	probe.assert_eq(3, 3)
	probe.assert_ne(3, 4)
	probe.assert_almost_eq(0.1 + 0.2, 0.3)
	probe.assert_vec2_almost_eq(Vector2(1.0, 2.0), Vector2(1.0, 2.0))
	assert_eq(probe.get_failures().size(), 0, "nessun fallimento atteso")
	assert_eq(probe.get_assertion_count(), 6, "conteggio asserzioni")


func test_failing_assertions_are_recorded() -> void:
	var probe: TestCase = TestCase.new()
	probe.assert_true(false)
	probe.assert_false(true)
	probe.assert_eq(1, 2)
	probe.assert_ne(5, 5)
	probe.assert_almost_eq(1.0, 2.0)
	probe.assert_vec2_almost_eq(Vector2.ZERO, Vector2.ONE)
	probe.fail("esplicito")
	assert_eq(probe.get_failures().size(), 7, "ogni asserzione fallita viene registrata")


func test_eq_is_type_strict() -> void:
	var probe: TestCase = TestCase.new()
	probe.assert_eq(1, 1.0)
	assert_eq(probe.get_failures().size(), 1, "int e float non sono uguali")


func test_reset_clears_state() -> void:
	var probe: TestCase = TestCase.new()
	probe.assert_true(false)
	probe.reset_results()
	assert_eq(probe.get_failures().size(), 0)
	assert_eq(probe.get_assertion_count(), 0)
