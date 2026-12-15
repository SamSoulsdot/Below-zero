extends TestCase
## Ricerca e indagine del rumore (ciclo 4): a ultima posizione nota o sorgente del rumore, attesa
## con giri di testa deterministici, poi ritorno alla tana. Mai un attacco da SEARCH: un indizio
## porta sempre a ALERT. Corridoio rettilineo (y = 0, x = 0..199), passo 0,05 s.

const DT: float = 0.05
const LAIR: Vector2i = Vector2i(10, 0)

var _def: CreatureDef
var _brain: CreatureBrain
var _map: DistanceMap
var _search_map: DistanceMap
var _cpos: Vector2
var _t: float
var _log: Array[Dictionary]
var _last: Dictionary
var _looks: Array[Vector2]


func before_each() -> void:
	_boot(7)


func _boot(seed_value: int) -> void:
	_def = CreatureDef.ambusher()
	_brain = CreatureBrain.new()
	_brain.setup(_def, LAIR)
	_brain.configure_prowl(seed_value)
	_map = DistanceMap.new()
	_search_map = DistanceMap.new()
	_brain.set_distance_map(_map)
	_brain.set_search_map(_search_map)
	_cpos = _px(10.0)
	_t = 0.0
	_log = []
	_last = {}
	_looks = []


func _solid(cell: Vector2i) -> bool:
	return cell.y != 0 or cell.x < 0 or cell.x > 199


func _px(cell_x: float) -> Vector2:
	return Vector2((cell_x + 0.5) * CreatureBrain.CELL_PX, 8.0)


## Un passo come lo fa l'attore: la mappa della ricerca si ricostruisce solo se la meta cambia.
func _step(player_pos: Vector2, noise: float, los: bool, refuge: bool = false) -> Dictionary:
	if _brain.wants_search_map():
		if _search_map.distance_at(_brain.search_target()) != 0:
			_search_map.rebuild(_solid, _brain.search_target())
	_map.rebuild(_solid, Vector2i(floori(player_pos.x / 16.0), 0))
	var input: Dictionary = {
		"creature_pos": _cpos,
		"player_pos": player_pos,
		"noise": noise,
		"light_on_creature": 0.0,
		"player_has_line_of_sight": los,
		"refuge": refuge,
	}
	var out: Dictionary = _brain.tick(DT, input)
	_t += DT
	for e: StringName in out["events"]:
		_log.append({"t": _t, "name": e})
	var target: Vector2i = out["move_target_cell"]
	if target != CreatureBrain.NO_CELL:
		var goal: Vector2 = _px(float(target.x))
		var reach: float = float(out["speed_cells_per_s"]) * CreatureBrain.CELL_PX * DT
		_cpos = _cpos.move_toward(goal, reach)
	var look: Vector2 = out["look_dir"]
	if look != Vector2.ZERO:
		_looks.append(look)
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


## Il giocatore a 10 celle (rumore 1,0) desta la creatura, che lo insegue per 1,5 s; poi sparisce
## lontano e in silenzio: la creatura perde interesse (ultima posizione nota: cella 20).
func _lose_the_player() -> void:
	for i: int in 30:
		_step(_px(20.0), 1.0, true)
	assert_eq(_brain.get_state(), CreatureBrain.State.CHASE, "inseguimento in corso")


func test_a_lost_player_is_searched_at_the_last_known_position_then_the_creature_goes_home(
) -> void:
	_lose_the_player()
	var far: Vector2 = _px(80.0)
	var reached: float = -1.0
	for i: int in 800:  # 40 s
		_step(far, 0.0, false)
		if reached < 0.0 and _brain.get_state() == CreatureBrain.State.SEARCH:
			if _cell_x() >= 19.0:
				reached = _t
	assert_eq(_times(&"lost_player").size(), 1)
	assert_true(reached > 0.0, "è andata all'ultima posizione nota (cella 20)")
	assert_true(_looks.size() > 20, "si è guardata intorno")
	var distinct: Dictionary = {}
	for look: Vector2 in _looks:
		distinct[snappedf(look.angle(), 0.01)] = true
	assert_true(distinct.size() >= 3, "più direzioni di sguardo: %d" % distinct.size())
	assert_eq(_times(&"retreat_started").size(), 1, "poi torna alla tana")
	assert_eq(_times(&"returned_to_lair").size(), 1)
	assert_eq(_brain.get_state(), CreatureBrain.State.DORMANT)
	assert_vec2_almost_eq(_cpos, _px(10.0), 2.0)
	assert_eq(_times(&"attack_hit").size(), 0)
	assert_eq(_times(&"telegraph_started").size(), 0, "la ricerca non attacca")


func test_without_a_search_map_the_creature_looks_around_where_it_stands() -> void:
	_brain.set_search_map(null)
	_lose_the_player()
	var x_at_loss: float = _cell_x()
	for i: int in 60:
		_step(_px(80.0), 0.0, false)
	assert_almost_eq(_cell_x(), x_at_loss, 0.2, "ferma: nessuna mappa verso la meta")
	assert_eq(_brain.get_state(), CreatureBrain.State.SEARCH)


func test_a_loud_noise_far_away_draws_the_creature_without_waking_it() -> void:
	# Scavo (0,8) a 16 celle: oltre il raggio di risveglio (8), entro quello dell'indagine (17,6).
	var player: Vector2 = _px(26.0)
	var out: Dictionary = _step(player, 0.8, false)
	assert_true(out["events"].has(&"investigate_started"))
	assert_eq(_brain.get_state(), CreatureBrain.State.SEARCH)
	assert_eq(_times(&"alerted").size(), 0)
	for i: int in 100:  # il giocatore smette di far rumore e resta nascosto
		_step(player, 0.0, false)
	assert_true(_cell_x() > 20.0, "si avvicina alla sorgente: %.1f" % _cell_x())
	assert_eq(_times(&"alerted").size(), 0, "senza vista né rumore non lo scopre")
	assert_eq(_times(&"attack_hit").size(), 0)
	for i: int in 800:
		_step(player, 0.0, false)
	assert_eq(_brain.get_state(), CreatureBrain.State.DORMANT, "poi torna a dormire")
	assert_vec2_almost_eq(_cpos, _px(10.0), 2.0)


func test_footsteps_and_too_distant_noise_do_not_attract_it() -> void:
	for i: int in 40:
		_step(_px(16.0), 0.3, false)  # passi: sotto la soglia di indagine
		_step(_px(40.0), 1.0, false)  # corsa a 30 celle: oltre 22
	assert_eq(_brain.get_state(), CreatureBrain.State.DORMANT)
	assert_eq(_times(&"investigate_started").size(), 0)


func test_noise_does_not_attract_it_from_a_safe_place() -> void:
	var player: Vector2 = _px(26.0)
	for i: int in 40:
		_step(player, 0.8, false, true)
	assert_eq(_brain.get_state(), CreatureBrain.State.DORMANT, "in un rifugio non si è percepiti")
	assert_eq(_times(&"investigate_started").size(), 0)


func test_a_new_noise_moves_the_goal_but_not_more_often_than_the_retarget_interval() -> void:
	_step(_px(26.0), 0.8, false)
	assert_eq(_brain.search_target(), Vector2i(26, 0))
	# Nuova sorgente a 3+ celle dalla meta: si sposta solo dopo l'intervallo.
	for i: int in 20:  # 1 s
		_step(_px(31.0), 1.0, false)
	assert_eq(_brain.search_target(), Vector2i(26, 0), "troppo presto")
	for i: int in 40:
		_step(_px(31.0), 1.0, false)
	assert_eq(_brain.search_target(), Vector2i(31, 0), "meta aggiornata")
	assert_eq(_times(&"investigate_started").size(), 2)


func test_search_view_is_a_cone_in_front_of_the_creature() -> void:
	_brain._state = CreatureBrain.State.SEARCH
	_brain._search_kind = CreatureBrain.KIND_LOST
	_brain._search_phase = CreatureBrain.PHASE_LOOK
	_brain._search_count = 3
	var look: Vector2 = _brain._look_dir()
	var center: Vector2 = Vector2(800.0, 8.0)
	var base: Dictionary = {
		"creature_pos": center,
		"noise": 0.0,
		"light_on_creature": 0.0,
		"player_has_line_of_sight": true,
	}
	var behind: Dictionary = base.duplicate()
	behind["player_pos"] = center - look * 6.0 * CreatureBrain.CELL_PX
	_brain.tick(DT, behind)
	assert_eq(_brain.get_state(), CreatureBrain.State.SEARCH, "alle spalle a 6 celle: non visto")
	var close: Dictionary = base.duplicate()
	close["player_pos"] = center - look * 2.0 * CreatureBrain.CELL_PX
	_brain.tick(DT, close)
	assert_eq(_brain.get_state(), CreatureBrain.State.ALERT, "a 2 celle lo coglie comunque")
	_brain._enter(CreatureBrain.State.SEARCH)
	_brain._search_kind = CreatureBrain.KIND_LOST
	var front: Dictionary = base.duplicate()
	front["player_pos"] = center + look * 6.0 * CreatureBrain.CELL_PX
	_brain.tick(DT, front)
	assert_eq(_brain.get_state(), CreatureBrain.State.ALERT, "davanti a 6 celle: visto")


func test_hearing_ignores_the_view_cone() -> void:
	_brain._state = CreatureBrain.State.SEARCH
	_brain._search_kind = CreatureBrain.KIND_LOST
	_brain._search_phase = CreatureBrain.PHASE_LOOK
	_brain._search_count = 3
	var look: Vector2 = _brain._look_dir()
	var center: Vector2 = Vector2(800.0, 8.0)
	var input: Dictionary = {
		"creature_pos": center,
		"player_pos": center - look * 6.0 * CreatureBrain.CELL_PX,
		"noise": 1.0,
		"light_on_creature": 0.0,
		"player_has_line_of_sight": true,
	}
	_brain.tick(DT, input)
	assert_eq(_brain.get_state(), CreatureBrain.State.ALERT, "la corsa si sente anche alle spalle")


func test_the_look_direction_turns_at_fixed_intervals_and_is_deterministic() -> void:
	_brain._state = CreatureBrain.State.SEARCH
	_brain._search_kind = CreatureBrain.KIND_LOST
	_brain._search_count = 5
	_brain._look_time = 0.0
	var first: Vector2 = _brain._look_dir()
	_brain._look_time = _def.search_turn_interval * 0.9
	assert_eq(_brain._look_dir(), first, "stesso sguardo entro l'intervallo")
	_brain._look_time = _def.search_turn_interval * 1.1
	var second: Vector2 = _brain._look_dir()
	assert_ne(second, first, "dopo un intervallo si gira")
	var turned: float = rad_to_deg(absf(first.angle_to(second)))
	assert_true(turned >= 69.0 and turned <= 121.0, "giro di 70-119 gradi: %.1f" % turned)
	var again: CreatureBrain = CreatureBrain.new()
	again.setup(_def, LAIR)
	again.configure_prowl(7)
	again._state = CreatureBrain.State.SEARCH
	again._search_count = 5
	again._look_time = _def.search_turn_interval * 1.1
	assert_eq(again._look_dir(), second, "stesso seme, stesso sguardo")
	again.configure_prowl(8)
	var differs: bool = false
	for k: int in 6:
		again._search_count = k + 1
		_brain._search_count = k + 1
		differs = differs or again._look_dir() != _brain._look_dir()
	assert_true(differs, "un altro seme dà sguardi diversi")


func test_the_wait_varies_deterministically_but_the_calm_wait_is_fixed() -> void:
	var seen: Dictionary = {}
	for count: int in range(1, 21):
		_brain._search_count = count
		_brain._search_kind = CreatureBrain.KIND_LOST
		var duration: float = _brain._look_duration()
		assert_true(duration >= _def.search_time * _def.search_time_var_min - 0.001)
		assert_true(duration <= _def.search_time * _def.search_time_var_max + 0.001)
		seen[snappedf(duration, 0.001)] = true
	assert_true(seen.size() >= 10, "durate diverse: %d" % seen.size())
	_brain._search_kind = CreatureBrain.KIND_PLAIN
	assert_eq(_brain._look_duration(), _def.search_time, "attesa calma storica: invariata")


func test_two_runs_with_the_same_seed_produce_the_same_search() -> void:
	var first: String = _search_scenario(7)
	var second: String = _search_scenario(7)
	assert_true(first.length() > 60, first)
	assert_eq(first, second)
	assert_ne(_search_scenario(8), first, "seme diverso, tempi diversi")


func _search_scenario(seed_value: int) -> String:
	_boot(seed_value)
	_lose_the_player()
	for i: int in 800:
		_step(_px(80.0), 0.0, false)
	return _names()


func test_search_never_goes_to_an_attack_without_an_alert() -> void:
	# Percorso casuale di rumore e vista: dopo SEARCH si passa sempre da ALERT prima di TELEGRAPH.
	var previous: int = int(CreatureBrain.State.DORMANT)
	for i: int in 2400:
		var x: float = 14.0 + float((i * 7) % 40)
		var noise: float = 0.9 if i % 97 < 6 else 0.0
		var out: Dictionary = _step(_px(x), noise, i % 5 == 0)
		var state: int = int(out["state"])
		if previous == int(CreatureBrain.State.SEARCH):
			assert_true(state != int(CreatureBrain.State.TELEGRAPH), "SEARCH -> TELEGRAPH")
			assert_true(state != int(CreatureBrain.State.ATTACK), "SEARCH -> ATTACK")
		previous = state


# --- Mondo reale: indagine del rumore con `ThreatManager` ------------------------------------


## Cella raggiungibile a piedi dalla tana (25-30 passi), a 12,5-16 celle in linea d'aria, fuori
## dalla vista della tana e dalla base.
func _noise_spot(model: WorldModel, lair: Vector2i) -> Vector2i:
	var map: DistanceMap = DistanceMap.new()
	map.rebuild(func(cell: Vector2i) -> bool: return model.is_solid(cell), lair)
	var origin: Vector2 = WorldParams.cell_center(lair)
	var station: Vector2i = model.layout_of(0).spawn_cell
	for dy: int in range(-16, 17):
		for dx: int in range(-16, 17):
			var cell: Vector2i = lair + Vector2i(dx, dy)
			var distance: float = Vector2(dx, dy).length()
			var path: int = map.distance_at(cell)
			var good: bool = distance >= 12.5 and distance <= 16.0 and path >= 14 and path <= 30
			if not good or Vector2(cell - station).length() < 22.0:
				continue
			if not GridCollision.line_clear(model, origin, WorldParams.cell_center(cell)):
				return cell
	return CreatureActor.NO_LAIR


func test_a_digging_noise_draws_a_dormant_creature_through_the_real_world() -> void:
	var model: WorldModel = WorldModel.new(20261213, 3)
	var manager: ThreatManager = ThreatManager.new()
	tree.root.add_child(manager)
	manager.setup(model)
	var actor: CreatureActor = manager.primary()
	var spot: Vector2i = _noise_spot(model, actor.lair_cell())
	assert_true(spot != CreatureActor.NO_LAIR, "punto di prova trovato")
	var player: Vector2 = WorldParams.cell_center(spot)
	var events: Array[StringName] = []
	manager.event_raised.connect(func(event: StringName, _level: int) -> void: events.append(event))
	var hits: int = 0
	manager.hit_player.connect(func(_damage: int) -> void: hits += 1)
	var start_gap: float = actor.position.distance_to(player) / 16.0
	for i: int in 5:  # mezzo secondo di scavo
		manager.advance(0.1, player, 0.8, 0.25, Vector2.ZERO)
	assert_true(events.has(&"investigate_started"), "l'indagine parte: %s" % str(events))
	assert_eq(actor.state, CreatureBrain.State.SEARCH)
	for i: int in 40:  # poi silenzio
		manager.advance(0.1, player, 0.0, 0.25, Vector2.ZERO)
	var gap: float = actor.position.distance_to(player) / 16.0
	assert_true(gap < start_gap - 3.0, "si è avvicinata: %.1f -> %.1f celle" % [start_gap, gap])
	assert_true(actor.rebuild_count >= 1, "ha costruito la mappa verso la sorgente")
	assert_false(events.has(&"telegraph_started"))
	assert_eq(hits, 0)
	tree.root.remove_child(manager)
	manager.free()
