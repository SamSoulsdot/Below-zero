extends TestCase
## Apparizione rara non violenta («glimpse», ciclo 4): la creatura a riposo si lascia intravedere
## ai margini della luce a >= 8 celle per ~1,2 s e si ritira; cooldown lungo, mai in base o
## rifugio, mai danni, salvataggio compatibile.

const SEED: int = 20261213
const GEN: int = 3
const DT: float = 0.1
const DIM: float = 0.25

var _model: WorldModel
var _tm: ThreatManager
var _t: float = 0.0
var _hits: int = 0
var _starts: Array[Dictionary] = []
var _ends: Array[float] = []
var _events: int = 0


func after_each() -> void:
	_dispose()


func _dispose() -> void:
	if _tm != null:
		if _tm.get_parent() != null:
			tree.root.remove_child(_tm)
		_tm.free()
		_tm = null
	_model = null


func _boot(seed_value: int = SEED) -> void:
	_dispose()
	_model = WorldModel.new(seed_value, GEN)
	_tm = ThreatManager.new()
	tree.root.add_child(_tm)
	_tm.setup(_model)
	_t = 0.0
	_hits = 0
	_starts = []
	_ends = []
	_events = 0
	_tm.hit_player.connect(func(_damage: int) -> void: _hits += 1)
	_tm.event_raised.connect(func(_event: StringName, _level: int) -> void: _events += 1)
	_tm.glimpse_started.connect(
		func(pos: Vector2) -> void:
			_starts.append(
				{"t": _t, "pos": pos, "state": _tm.primary().state, "active": _tm.glimpse_active()}
			)
	)
	_tm.glimpse_ended.connect(func() -> void: _ends.append(_t))


## Cella aperta lontana dalla tana (oltre 45 celle: nessuna ronda) e dalla base, con spazio
## davanti per l'apparizione.
func _far_spot() -> Vector2i:
	var layout: WorldLayout = _model.layout_of(0)
	var lair: Vector2i = _tm.primary().lair_cell()
	var keep: PackedVector2Array = PackedVector2Array()
	for cell: Vector2i in layout.waypoints:
		if (
			Vector2(cell - lair).length() < 46.0
			or Vector2(cell - layout.spawn_cell).length() < 22.0
		):
			continue
		var player_px: Vector2 = WorldParams.cell_center(cell)
		var found: Vector2 = GlimpsePlanner.find_spot(
			_model, _tm.def, _model.world_seed, 0, player_px, Vector2.ZERO, keep, 104.0
		)
		if found != GlimpsePlanner.NO_SPOT:
			return cell
	return CreatureActor.NO_LAIR


func _run(seconds: float, player_px: Vector2, facing: Vector2 = Vector2.ZERO) -> void:
	for i: int in int(seconds / DT + 0.5):
		_t += DT
		_tm.advance(DT, player_px, 0.0, DIM, facing)


func test_the_planner_waits_between_120_and_300_seconds_deterministically() -> void:
	var def: CreatureDef = CreatureDef.ambusher()
	var seen: Dictionary = {}
	for count: int in 30:
		var wait: float = GlimpsePlanner.wait_for(def, SEED, 0, count)
		assert_true(wait >= def.glimpse_interval_min and wait <= def.glimpse_interval_max)
		assert_eq(wait, GlimpsePlanner.wait_for(def, SEED, 0, count), "deterministico")
		seen[snappedf(wait, 0.01)] = true
	assert_true(seen.size() > 15, "varia: %d valori" % seen.size())
	assert_true(def.glimpse_interval_min >= 90.0, "cooldown minimo >= 90 s")


func test_a_glimpse_happens_at_the_edge_of_the_light_without_any_harm() -> void:
	_boot()
	var spot: Vector2i = _far_spot()
	assert_true(spot != CreatureActor.NO_LAIR, "punto di prova trovato")
	var player_px: Vector2 = WorldParams.cell_center(spot)
	_run(330.0, player_px)
	assert_true(_starts.size() >= 1, "almeno un'apparizione entro 330 s")
	var first: Dictionary = _starts[0]
	var at: Vector2 = first["pos"]
	var gap: float = at.distance_to(player_px) / 16.0
	assert_true(gap >= 8.0, "a >= 8 celle: %.2f" % gap)
	assert_true(gap <= 11.0, "ai margini della luce: %.2f" % gap)
	assert_true(first["t"] >= _tm.def.glimpse_interval_min - 0.5, "non prima dell'attesa minima")
	assert_false(_model.is_solid(WorldParams.cell_of_point(at)), "su una cella aperta")
	assert_true(GridCollision.line_clear(_model, player_px, at), "in linea di vista")
	assert_true(first["active"], "glimpse_active durante l'apparizione")
	assert_eq(first["state"], CreatureBrain.State.DORMANT, "la creatura non viene simulata")
	assert_eq(_ends.size() + (1 if _tm.glimpse_active() else 0), _starts.size())
	assert_true(_ends[0] - float(first["t"]) >= _tm.def.glimpse_duration - 0.15)
	assert_true(_ends[0] - float(first["t"]) <= _tm.def.glimpse_duration + 0.15, "dura ~1,2 s")
	assert_eq(_hits, 0, "nessun danno")
	assert_eq(_events, 0, "nessun allarme, nessuna ricerca")
	assert_eq(_tm.primary().state, CreatureBrain.State.DORMANT)
	assert_vec2_almost_eq(
		_tm.primary().position, WorldParams.cell_center(_tm.primary().lair_cell()), 0.01, "tana"
	)


func test_glimpses_are_separated_by_a_long_cooldown() -> void:
	_boot()
	var player_px: Vector2 = WorldParams.cell_center(_far_spot())
	_run(900.0, player_px)
	assert_true(_starts.size() >= 2, "più apparizioni in 900 s: %d" % _starts.size())
	for i: int in range(1, _starts.size()):
		var gap: float = float(_starts[i]["t"]) - float(_ends[i - 1])
		assert_true(gap >= 90.0, "tra la fine e l'inizio successivo %.1f s" % gap)
	assert_true(_starts.size() <= 8, "rara: %d in 900 s" % _starts.size())


func test_the_glimpse_retreats_away_from_the_player_in_its_last_part() -> void:
	_boot()
	var player_px: Vector2 = WorldParams.cell_center(_far_spot())
	var actor: CreatureActor = _tm.primary()
	_run(330.0, player_px)
	assert_true(_starts.size() >= 1)
	# Seconda apparizione: la si segue passo per passo.
	_run(330.0, player_px)
	var guard: int = 0
	while not _tm.glimpse_active() and guard < 6000:
		_run(0.1, player_px)
		guard += 1
	assert_true(_tm.glimpse_active(), "nuova apparizione")
	var first_gap: float = actor.position.distance_to(player_px)
	_run(0.6, player_px)
	assert_almost_eq(actor.position.distance_to(player_px), first_gap, 0.5, "ferma mentre osserva")
	_run(0.4, player_px)
	assert_true(actor.position.distance_to(player_px) >= first_gap - 0.5, "mai verso il giocatore")


func test_the_same_run_gives_the_same_glimpses() -> void:
	var first: String = _glimpse_log()
	var second: String = _glimpse_log()
	assert_true(first.length() > 10, first)
	assert_eq(first, second)


func _glimpse_log() -> String:
	_boot()
	var player_px: Vector2 = WorldParams.cell_center(_far_spot())
	_run(700.0, player_px)
	return var_to_str(_starts) + var_to_str(_ends)


func test_no_glimpse_in_the_station_or_in_a_refuge() -> void:
	_boot()
	var station: Vector2 = _model.station_position()
	_run(450.0, station)
	assert_eq(_starts.size(), 0, "mai nella zona sicura della base")
	_boot()
	var spot: Vector2i = _far_spot()
	var player_px: Vector2 = WorldParams.cell_center(spot)
	_tm.set_refuges([spot] as Array[Vector2i])
	_run(450.0, player_px)
	assert_true(_tm.player_in_refuge())
	assert_eq(_starts.size(), 0, "mai in un rifugio")
	_tm.set_refuges([] as Array[Vector2i])
	_run(330.0, player_px)
	assert_true(_starts.size() >= 1, "controllo: fuori dal rifugio compare")


func test_an_active_creature_or_a_pending_follower_prevents_a_glimpse() -> void:
	_boot()
	assert_eq(_tm._glimpse_candidate(), 0, "la creatura del livello attivo a riposo è candidata")
	_tm.primary().state = CreatureBrain.State.SEARCH
	assert_eq(_tm._glimpse_candidate(), ThreatManager.NO_ACTOR, "una creatura attiva no")
	_tm.primary().state = CreatureBrain.State.DORMANT
	_tm._cooldowns[0] = 5.0
	assert_eq(_tm._glimpse_candidate(), ThreatManager.NO_ACTOR, "in cooldown no")


func test_leaving_the_level_during_a_glimpse_ends_it() -> void:
	_boot()
	var player_px: Vector2 = WorldParams.cell_center(_far_spot())
	var guard: int = 0
	while not _tm.glimpse_active() and guard < 8000:
		_run(DT, player_px)
		guard += 1
	assert_true(_tm.glimpse_active())
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	assert_false(_tm.glimpse_active())
	assert_eq(_ends.size(), 1)
	assert_eq(_tm.primary().state, CreatureBrain.State.DORMANT)


func test_save_during_a_glimpse_stores_the_creature_at_home_and_round_trips() -> void:
	_boot()
	var player_px: Vector2 = WorldParams.cell_center(_far_spot())
	var guard: int = 0
	while not _tm.glimpse_active() and guard < 8000:
		_run(DT, player_px)
		guard += 1
	assert_true(_tm.glimpse_active())
	var data: Dictionary = _tm.save_state()
	var entry: Dictionary = (data["actors"] as Array)[0]
	assert_true((entry["state"] as Dictionary).is_empty(), "dormiente nella tana, non nel punto")
	assert_eq(data["glimpse"]["count"], 1)
	assert_eq(data["v"], 2, "formato invariato")
	var parsed: Variant = JSON.parse_string(JSON.stringify(data))
	var model2: WorldModel = WorldModel.new(SEED, GEN)
	var other: ThreatManager = ThreatManager.new()
	tree.root.add_child(other)
	other.setup(model2)
	assert_true(other.restore_state(parsed))
	assert_eq(other.save_state()["glimpse"]["count"], 1)
	assert_eq(other.primary().state, CreatureBrain.State.DORMANT)
	tree.root.remove_child(other)
	other.free()


func test_saves_without_the_glimpse_field_still_load_and_hostile_values_are_rejected() -> void:
	_boot()
	var data: Dictionary = _tm.save_state()
	var old: Dictionary = data.duplicate(true)
	old.erase("glimpse")
	assert_true(_tm.restore_state(old), "salvataggio precedente al ciclo 4")
	assert_eq(_tm.save_state()["glimpse"]["count"], 0)
	var before: Dictionary = _tm.save_state()
	var cases: Array[Dictionary] = []
	for hostile: Variant in [
		5,
		"x",
		{"count": -1, "wait": 1.0},
		{"count": 1, "wait": NAN},
		{"count": 1, "wait": -3.0},
		{"count": "a", "wait": 1.0},
		{"wait": 1.0},
	]:
		var bad: Dictionary = data.duplicate(true)
		bad["glimpse"] = hostile
		cases.append(bad)
	for i: int in cases.size():
		assert_false(_tm.restore_state(cases[i]), "caso malformato %d" % i)
		assert_eq(_tm.save_state(), before, "stato invariato, caso %d" % i)
	var big: Dictionary = data.duplicate(true)
	big["glimpse"] = {"count": 5, "wait": 1.0e9}
	assert_true(_tm.restore_state(big), "i valori enormi si limitano")
	assert_eq(_tm.save_state()["glimpse"]["wait"], CreatureBrain.MAX_SAVED_TIMER)
