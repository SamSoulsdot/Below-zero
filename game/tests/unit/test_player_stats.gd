extends TestCase
## Salute ed Energia (GDD §5.8, §5.9; B-04, B-05, P-14, P-15).

var _stats: PlayerStats
var _deaths: Array[StringName] = []
var _hits: Array[int] = []
var _states: Array[int] = []


func before_each() -> void:
	_stats = PlayerStats.new()
	_deaths.clear()
	_hits.clear()
	_states.clear()
	_stats.died.connect(func(source: StringName) -> void: _deaths.append(source))
	_stats.damaged.connect(func(amount: int, _source: StringName) -> void: _hits.append(amount))
	_stats.energy_state_changed.connect(func(state: int) -> void: _states.append(state))


func _run(seconds: float, lamp_on: bool, in_danger: bool) -> void:
	var steps: int = int(round(seconds * 10.0))
	for _i: int in steps:
		_stats.update(0.1, lamp_on, in_danger)


func test_initial_values() -> void:
	assert_eq(_stats.health, 100.0)
	assert_eq(_stats.energy, 600.0)
	assert_eq(_stats.lamp_factor(), 1.0)
	assert_false(_stats.is_dead())


func test_invulnerability_window_of_0_8_seconds() -> void:
	assert_true(_stats.damage(10.0, &"creature"))
	assert_false(_stats.damage(10.0, &"creature"), "durante l'invulnerabilità")
	assert_eq(_stats.health, 90.0)
	_run(0.7, false, true)
	assert_false(_stats.damage(10.0, &"creature"), "ancora protetto a 0,7 s")
	_run(0.2, false, true)
	assert_true(_stats.damage(10.0, &"creature"), "scaduta a 0,9 s")
	assert_eq(_stats.health, 80.0)
	assert_eq(_hits.size(), 2)


func test_death_at_zero_with_signal_and_health_floor() -> void:
	_stats.damage(60.0, &"a")
	_run(1.0, false, true)
	assert_true(_stats.damage(500.0, &"fall"))
	assert_eq(_stats.health, 0.0, "salute minima 0")
	assert_true(_stats.is_dead())
	assert_eq(_deaths, [&"fall"] as Array[StringName])
	_run(1.0, false, true)
	assert_false(_stats.damage(5.0, &"b"), "nessun danno da morto")
	assert_eq(_deaths.size(), 1, "un solo segnale di morte")


func test_non_positive_damage_is_ignored() -> void:
	assert_false(_stats.damage(0.0, &"x"))
	assert_false(_stats.damage(-5.0, &"x"))
	assert_eq(_stats.health, 100.0)


func test_no_regeneration_at_full_health() -> void:
	_run(60.0, false, false)
	assert_eq(_stats.health, 100.0)


func test_regeneration_starts_only_after_20_calm_seconds_and_stops_at_40_percent() -> void:
	_stats.damage(90.0, &"x")
	assert_eq(_stats.health, 10.0)
	_run(19.0, false, false)
	assert_eq(_stats.health, 10.0, "nessun recupero prima dei 20 s")
	_run(2.0, false, false)
	assert_true(_stats.health > 10.0, "recupero iniziato")
	_run(120.0, false, false)
	assert_almost_eq(_stats.health, 40.0, 0.001, "tetto al 40%")


func test_danger_and_damage_reset_the_calm_timer() -> void:
	_stats.damage(90.0, &"x")
	_run(19.0, false, false)
	_stats.note_danger()
	_run(5.0, false, false)
	assert_eq(_stats.health, 10.0, "note_danger azzera")
	_run(19.0, false, true)
	_run(5.0, false, false)
	assert_eq(_stats.health, 10.0, "in_danger azzera")
	_run(16.0, false, false)
	assert_true(_stats.health > 10.0, "dopo 20 s calmi")
	var before: float = _stats.health
	_run(1.0, false, true)
	_run(1.0, false, false)
	_stats.damage(1.0, &"y")
	_run(10.0, false, false)
	assert_true(_stats.health < before, "un danno azzera il conto")


func test_heal_can_exceed_the_regen_cap_but_not_the_maximum() -> void:
	_stats.damage(90.0, &"x")
	_stats.heal(60.0)
	assert_eq(_stats.health, 70.0)
	_stats.heal(500.0)
	assert_eq(_stats.health, 100.0)


func test_lamp_drain_is_0_4_per_second() -> void:
	_run(10.0, true, false)
	assert_almost_eq(_stats.energy, 596.0, 0.01)
	_run(10.0, false, false)
	assert_almost_eq(_stats.energy, 596.0, 0.01, "lampada spenta: nessun consumo")


func test_a_full_battery_lasts_25_minutes() -> void:
	for _i: int in 1498:
		_stats.update(1.0, true, false)
	assert_true(_stats.energy > 0.0, "ancora luce dopo 24 min 58 s")
	for _i: int in 4:
		_stats.update(1.0, true, false)
	assert_eq(_stats.energy, 0.0, "esaurita dopo 25 min")


func test_energy_thresholds_and_emergency_light() -> void:
	assert_eq(_stats.energy_state(), 0)
	_stats.energy = 150.0
	_stats.update(0.1, true, false)
	assert_eq(_stats.energy_state(), 1, "sotto il 25%")
	assert_almost_eq(_stats.lamp_factor(), 0.7)
	_stats.energy = 60.0
	_stats.update(0.1, true, false)
	assert_eq(_stats.energy_state(), 2, "sotto il 10%")
	assert_almost_eq(_stats.lamp_factor(), 0.45)
	_stats.energy = 0.01
	_run(1.0, true, false)
	assert_eq(_stats.energy, 0.0)
	assert_eq(_stats.energy_state(), 3)
	assert_almost_eq(_stats.lamp_factor(), 0.25)
	assert_true(_stats.lamp_factor() > 0.0, "la luce non è mai 0")
	assert_eq(_states, [1, 2, 3] as Array[int])


func test_energy_never_negative_and_recharge_restores_state() -> void:
	_stats.energy = 0.1
	_stats.update(10.0, true, false)
	assert_eq(_stats.energy, 0.0)
	_stats.add_energy(1000.0)
	assert_eq(_stats.energy, 600.0, "tetto 600")
	assert_eq(_stats.lamp_factor(), 1.0)
	assert_eq(_states.back(), 0)


func test_use_energy_insufficient_does_not_consume() -> void:
	_stats.energy = 5.0
	assert_false(_stats.use_energy(6.0))
	assert_eq(_stats.energy, 5.0)
	assert_true(_stats.use_energy(5.0))
	assert_eq(_stats.energy, 0.0)
	assert_false(_stats.use_energy(0.5))


func test_restore_at_base() -> void:
	_stats.damage(80.0, &"x")
	_stats.energy = 3.0
	_stats.restore_at_base()
	assert_eq(_stats.health, 100.0)
	assert_eq(_stats.energy, 600.0)
	assert_false(_stats.is_invulnerable())
	assert_true(_stats.damage(1.0, &"y"), "invulnerabilità azzerata")


func test_dict_round_trip() -> void:
	_stats.damage(33.0, &"x")
	_run(3.0, true, false)
	var copy: PlayerStats = PlayerStats.from_dict(_stats.to_dict())
	assert_ne(copy, null)
	assert_eq(copy.health, _stats.health)
	assert_almost_eq(copy.energy, _stats.energy, 0.0001)
	assert_eq(copy.to_dict(), _stats.to_dict())


func test_from_dict_rejects_invalid_data() -> void:
	var good: Dictionary = PlayerStats.new().to_dict()
	assert_ne(PlayerStats.from_dict(good), null)
	assert_eq(PlayerStats.from_dict({}), null, "vuoto")
	var bad_range: Dictionary = good.duplicate()
	bad_range["health"] = 101.0
	assert_eq(PlayerStats.from_dict(bad_range), null, "salute > 100")
	bad_range["health"] = -1.0
	assert_eq(PlayerStats.from_dict(bad_range), null, "salute negativa")
	var bad_energy: Dictionary = good.duplicate()
	bad_energy["energy"] = 601.0
	assert_eq(PlayerStats.from_dict(bad_energy), null, "energia > 600")
	var bad_type: Dictionary = good.duplicate()
	bad_type["energy"] = "piena"
	assert_eq(PlayerStats.from_dict(bad_type), null, "tipo sbagliato")
	var bad_nan: Dictionary = good.duplicate()
	bad_nan["health"] = NAN
	assert_eq(PlayerStats.from_dict(bad_nan), null, "NaN")
	var missing: Dictionary = good.duplicate()
	missing.erase("calm")
	assert_eq(PlayerStats.from_dict(missing), null, "chiave mancante")
