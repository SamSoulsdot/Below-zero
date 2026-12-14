extends TestCase
## FSM della creatura d'imboscata (GDD §5.11-5.12, P-41; TECHNICAL_DESIGN §12.3).
## Simulazione su un corridoio rettilineo (y = 0, x = 0..199), passo 0,05 s.

const DT: float = 0.05
const LAIR: Vector2i = Vector2i(10, 0)

var _def: CreatureDef
var _brain: CreatureBrain
var _map: DistanceMap
var _cpos: Vector2
var _t: float
var _log: Array[Dictionary]
var _last: Dictionary


func before_each() -> void:
	_def = CreatureDef.ambusher()
	_brain = CreatureBrain.new()
	_brain.setup(_def, LAIR)
	_map = DistanceMap.new()
	_brain.set_distance_map(_map)
	_cpos = _px(10.0)
	_t = 0.0
	_log = []
	_last = {}


func _solid(cell: Vector2i) -> bool:
	return cell.y != 0 or cell.x < 0 or cell.x > 199


func _px(cell_x: float) -> Vector2:
	return Vector2((cell_x + 0.5) * CreatureBrain.CELL_PX, 8.0)


## Un passo: ricostruisce la mappa, esegue il tick e muove la creatura verso il bersaglio.
func _step(player_pos: Vector2, noise: float, light: float, los: bool) -> Dictionary:
	_map.rebuild(_solid, Vector2i(floori(player_pos.x / 16.0), 0))
	var out: Dictionary = (
		_brain
		. tick(
			DT,
			{
				"creature_pos": _cpos,
				"player_pos": player_pos,
				"noise": noise,
				"light_on_creature": light,
				"player_has_line_of_sight": los,
			}
		)
	)
	_t += DT
	for e: StringName in out["events"]:
		_log.append({"t": _t, "name": e})
	var target: Vector2i = out["move_target_cell"]
	if target != CreatureBrain.NO_CELL:
		var goal: Vector2 = _px(float(target.x))
		var reach: float = float(out["speed_cells_per_s"]) * CreatureBrain.CELL_PX * DT
		_cpos = _cpos.move_toward(goal, reach)
	_last = out
	return out


func _times(event_name: StringName) -> Array[float]:
	var times: Array[float] = []
	for entry: Dictionary in _log:
		if entry["name"] == event_name:
			times.append(float(entry["t"]))
	return times


func _names() -> String:
	var names: PackedStringArray = PackedStringArray()
	for entry: Dictionary in _log:
		names.append("%.2f:%s" % [float(entry["t"]), str(entry["name"])])
	return ",".join(names)


func _cell_x() -> float:
	return _cpos.x / CreatureBrain.CELL_PX


func test_def_respects_the_legibility_contract() -> void:
	assert_eq(_def.id, &"ambusher_prototype")
	assert_true(_def.telegraph_duration >= 0.5, "telegraph >= 0,5 s")
	assert_true(_def.speed_chase < 5.0, "la corsa (5,0) semina la creatura")
	assert_true(_def.speed_chase > 3.0, "la camminata (3,0) non basta")
	assert_eq(_def.weakness, &"light")
	assert_eq(_def.narrative_role, &"", "slot narrativi non assegnati")
	assert_eq(_def.audio_signature_id, &"ambusher.hiss")


func test_dormant_does_not_move_without_stimuli() -> void:
	for i: int in 200:
		_step(_px(40.0), 0.0, 0.0, false)
	assert_eq(_brain.get_state(), CreatureBrain.State.DORMANT)
	assert_vec2_almost_eq(_cpos, _px(10.0), 2.0)
	assert_eq(_log.size(), 0, "nessun evento")
	assert_eq(_last["move_target_cell"], CreatureBrain.NO_CELL)


func test_noise_below_threshold_does_not_wake_but_above_does() -> void:
	# Giocatore a 5 celle: raggio percepito = 10 * rumore.
	for i: int in 20:
		_step(_px(15.0), 0.3, 0.0, false)
	assert_eq(_brain.get_state(), CreatureBrain.State.DORMANT, "camminata: raggio 3 < 5")
	var out: Dictionary = _step(_px(15.0), 1.0, 0.0, false)
	assert_eq(_brain.get_state(), CreatureBrain.State.ALERT, "corsa: raggio 10 > 5")
	assert_true(out["events"].has(&"alerted"))


func test_sight_with_line_of_sight_wakes_but_not_without() -> void:
	_step(_px(14.0), 0.0, 0.0, false)
	assert_eq(_brain.get_state(), CreatureBrain.State.DORMANT, "senza linea di vista")
	_step(_px(14.0), 0.0, 0.0, true)
	assert_eq(_brain.get_state(), CreatureBrain.State.ALERT)


func test_alert_gives_a_warning_before_the_chase() -> void:
	for i: int in 9:
		_step(_px(16.0), 1.0, 0.0, true)
	assert_eq(_cpos, _px(10.0), "ferma durante il preavviso")
	for i: int in 31:
		_step(_px(16.0), 1.0, 0.0, true)
	var alerted: Array[float] = _times(&"alerted")
	var chase: Array[float] = _times(&"chase_started")
	assert_eq(alerted.size(), 1)
	assert_eq(chase.size(), 1)
	assert_true(chase[0] - alerted[0] >= _def.alert_duration - 0.001, "preavviso >= 0,5 s")


func test_telegraph_always_precedes_the_attack_by_at_least_half_a_second() -> void:
	var player: Vector2 = _px(13.0)
	for i: int in 300:
		_step(player, 0.0, 0.0, true)
	var starts: Array[float] = _times(&"telegraph_started")
	var hits: Array[float] = _times(&"attack_hit")
	assert_true(hits.size() >= 2, "il giocatore fermo viene colpito più volte")
	assert_true(starts.size() - hits.size() in [0, 1], "nessun attacco senza telegraph")
	for i: int in hits.size():
		assert_true(hits[i] - starts[i] >= 0.5, "telegraph >= 0,5 s")
		assert_true(hits[i] - starts[i] >= _def.telegraph_duration - 0.001)
	var first_hit: Dictionary = {}
	for entry: Dictionary in _log:
		if entry["name"] == &"attack_hit":
			first_hit = entry
			break
	assert_true(first_hit.has("name"))


func test_hit_event_carries_the_damage_and_nothing_else_touches_health() -> void:
	var player: Vector2 = _px(11.0)
	var damage: int = -1
	for i: int in 100:
		var out: Dictionary = _step(player, 0.0, 0.0, true)
		if out["events"].has(&"attack_hit"):
			damage = int(out["damage"])
			assert_eq(out["state"], int(CreatureBrain.State.ATTACK))
	assert_eq(damage, _def.attack_damage)


func test_continuous_light_forces_retreat_and_cancels_the_attack() -> void:
	var player: Vector2 = _px(13.0)
	for i: int in 300:
		_step(player, 0.0, 0.0, true)
		if _brain.get_state() == CreatureBrain.State.TELEGRAPH:
			break
	assert_eq(_brain.get_state(), CreatureBrain.State.TELEGRAPH, "telegraph avviato")
	var progress: float = float(_last["telegraph_progress"])
	assert_true(progress >= 0.0 and progress < 1.0)
	var lit_steps: int = 0
	while lit_steps < 40 and _brain.get_state() == CreatureBrain.State.TELEGRAPH:
		_step(player, 0.0, 1.0, true)
		lit_steps += 1
	assert_eq(_brain.get_state(), CreatureBrain.State.RETREAT)
	assert_true(float(lit_steps) * DT >= _def.light_retreat_time - 0.001, "non prima di 0,4 s")
	assert_true(float(lit_steps) * DT <= _def.light_retreat_time + 2.0 * DT, "entro 0,4 s + 1 tick")
	for i: int in 30:
		_step(player, 0.0, 1.0, true)
	assert_eq(_times(&"attack_hit").size(), 0, "attacco annullato")
	assert_eq(_times(&"retreat_started").size(), 1)


func test_brief_light_does_not_force_retreat() -> void:
	var player: Vector2 = _px(13.0)
	for i: int in 300:
		_step(player, 0.0, 0.0, true)
		if _brain.get_state() == CreatureBrain.State.TELEGRAPH:
			break
	for i: int in 6:  # 0,3 s di luce
		_step(player, 0.0, 1.0, true)
	for i: int in 30:
		_step(player, 0.0, 0.0, true)
	assert_eq(_times(&"retreat_started").size(), 0, "0,3 s < 0,4 s")
	assert_true(_times(&"attack_hit").size() >= 1)


func test_telegraph_is_cancelled_when_the_player_steps_away() -> void:
	var near: Vector2 = _px(12.0)
	for i: int in 300:
		_step(near, 0.0, 0.0, true)
		if _brain.get_state() == CreatureBrain.State.TELEGRAPH:
			break
	assert_eq(_brain.get_state(), CreatureBrain.State.TELEGRAPH)
	_step(_px(_cell_x() + 2.0), 0.0, 0.0, true)  # oltre 1,5 x raggio
	assert_eq(_brain.get_state(), CreatureBrain.State.CHASE)
	assert_eq(_times(&"attack_hit").size(), 0)
	assert_eq(_times(&"attack_missed").size(), 0)


func test_running_player_escapes_but_a_walking_one_is_caught() -> void:
	# Corsa 5,0 celle/s contro chase 4,0: il vantaggio cresce, nessun attacco.
	var player_x: float = 16.0
	var min_gap: float = 99.0
	for i: int in 100:  # 5 s
		player_x += 5.0 * DT
		_step(_px(player_x), 1.0, 0.0, true)
		min_gap = minf(min_gap, player_x - _cell_x())
	assert_true(float(_times(&"chase_started").size()) >= 1.0, "inseguimento iniziato")
	assert_eq(_times(&"telegraph_started").size(), 0, "mai a portata d'attacco")
	assert_true(min_gap > 1.5, "distanza minima %.2f" % min_gap)
	assert_true(player_x - _cell_x() > 6.0, "la distanza iniziale è cresciuta")
	# Camminata 3,0 celle/s: raggiunto.
	before_each()
	player_x = 14.0
	for i: int in 200:  # 10 s
		player_x += 3.0 * DT
		_step(_px(player_x), 1.0, 0.0, true)
	assert_true(_times(&"telegraph_started").size() >= 1, "chi cammina viene raggiunto")


func test_cooldown_separates_consecutive_attacks() -> void:
	var player: Vector2 = _px(11.0)
	for i: int in 300:
		_step(player, 0.0, 0.0, true)
	var hits: Array[float] = _times(&"attack_hit")
	assert_true(hits.size() >= 3, "attacchi ripetuti sul giocatore fermo")
	for i: int in range(1, hits.size()):
		var gap: float = hits[i] - hits[i - 1]
		assert_true(
			gap >= _def.attack_cooldown + _def.telegraph_duration - 0.06,
			"intervallo %.2f s" % gap,
		)


func test_attack_misses_when_the_player_left_the_range_during_the_telegraph() -> void:
	var player: Vector2 = _px(12.0)
	for i: int in 300:
		_step(player, 0.0, 0.0, true)
		if _brain.get_state() == CreatureBrain.State.TELEGRAPH:
			break
	# Esce dal raggio (1,0) ma non oltre 1,5: l'attacco parte e manca.
	var away: Vector2 = _cpos + Vector2(CreatureBrain.CELL_PX * 1.3, 0.0)
	for i: int in 20:
		_step(away, 0.0, 0.0, true)
	assert_eq(_times(&"attack_missed").size(), 1)
	assert_eq(_times(&"attack_hit").size(), 0)


func test_losing_the_player_leads_to_search_then_retreat_then_dormant() -> void:
	for i: int in 30:
		_step(_px(19.0), 1.0, 0.0, true)
	assert_eq(_brain.get_state(), CreatureBrain.State.CHASE)
	var far: Vector2 = _px(60.0)
	for i: int in 400:  # 20 s
		_step(far, 0.0, 0.0, false)
	assert_eq(_times(&"lost_player").size(), 1)
	assert_eq(_times(&"retreat_started").size(), 1)
	assert_eq(_times(&"returned_to_lair").size(), 1)
	assert_eq(_brain.get_state(), CreatureBrain.State.DORMANT)
	assert_vec2_almost_eq(_cpos, _px(10.0), 2.0, "tornata alla tana")


func test_light_retreat_returns_to_lair_then_search_then_dormant() -> void:
	var near: Vector2 = _px(16.0)
	for i: int in 25:
		_step(near, 1.0, 0.0, true)
	assert_eq(_brain.get_state(), CreatureBrain.State.CHASE)
	var guard: int = 0
	while _times(&"retreat_started").is_empty() and guard < 40:
		_step(near, 1.0, 1.0, true)
		guard += 1
	assert_eq(_brain.get_state(), CreatureBrain.State.RETREAT)
	assert_true(_cell_x() > 10.5, "si era allontanata dalla tana")
	var far: Vector2 = _px(80.0)
	for i: int in 400:
		_step(far, 0.0, 0.0, false)
	assert_eq(_times(&"returned_to_lair").size(), 1)
	assert_eq(_brain.get_state(), CreatureBrain.State.DORMANT)
	assert_vec2_almost_eq(_cpos, _px(10.0), 2.0)


func test_retreat_waits_for_the_cooldown_before_alerting_again() -> void:
	var near: Vector2 = _px(11.0)  # giocatore vicinissimo alla tana
	for i: int in 12:
		_step(near, 1.0, 0.0, true)
	var guard: int = 0
	while _times(&"retreat_started").is_empty() and guard < 60:
		_step(near, 1.0, 1.0, true)
		guard += 1
	var retreat_t: float = _times(&"retreat_started")[0]
	for i: int in 100:
		_step(near, 1.0, 0.0, true)
	var alerts: Array[float] = _times(&"alerted")
	assert_true(alerts.size() >= 2, "riprende ALERT dopo il cooldown")
	assert_true(alerts[alerts.size() - 1] - retreat_t >= _def.attack_cooldown - 0.001)


func test_two_identical_runs_produce_the_same_event_sequence() -> void:
	var first: String = _scenario()
	before_each()
	var second: String = _scenario()
	assert_true(first.length() > 20, "scenario non vuoto: " + first)
	assert_eq(first, second)


func _scenario() -> String:
	var x: float = 16.0
	for i: int in 160:
		var lit: float = 1.0 if i >= 70 and i < 85 else 0.0
		if i < 60:
			x += 3.0 * DT
		_step(_px(x), 1.0 if i % 40 < 20 else 0.3, lit, i % 3 != 0)
	for i: int in 200:
		_step(_px(70.0), 0.0, 0.0, false)
	return _names()
