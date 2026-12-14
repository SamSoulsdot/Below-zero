# gdlint: disable=max-public-methods
extends TestCase
## Minaccia multilivello (`ThreatManager`): una creatura per livello, seguace dal pozzo con
## avvisi, congelamento coerente, ronda (PROWL) e salvataggio. Mondo reale (gen 3), nessuna
## scena: i nodi `CreatureActor` stanno sotto il manager, attaccato all'albero di test.

const SEED: int = 20261213
const GEN: int = 3
const DT: float = 0.1
const LAMP: float = 1.0

var _model: WorldModel
var _tm: ThreatManager
var _t: float = 0.0
var _hits: int = 0
var _events: Array[Dictionary] = []
var _cues: Array[Dictionary] = []


func after_each() -> void:
	_dispose()


func _dispose() -> void:
	if _tm != null:
		if _tm.get_parent() != null:
			tree.root.remove_child(_tm)
		_tm.free()
		_tm = null
	_model = null


## Mondo e manager nuovi; il livello attivo è lo 0.
func _boot(seed_value: int = SEED) -> void:
	_dispose()
	_model = WorldModel.new(seed_value, GEN)
	_tm = _new_manager(_model)
	_t = 0.0
	_hits = 0
	_events = []
	_cues = []
	_tm.hit_player.connect(func(_damage: int) -> void: _hits += 1)
	_tm.event_raised.connect(
		func(event: StringName, level: int) -> void:
			_events.append({"t": _t, "event": event, "level": level})
	)
	_tm.cue_requested.connect(
		func(cue: StringName, pos: Vector2, level: int) -> void:
			_cues.append({"t": _t, "cue": cue, "pos": pos, "level": level})
	)


func _new_manager(model: WorldModel) -> ThreatManager:
	var manager: ThreatManager = ThreatManager.new()
	tree.root.add_child(manager)
	manager.setup(model)
	return manager


## Avanza di `seconds` con il giocatore fermo in `player_px`; si ferma al primo evento
## `until` (se non vuoto). Restituisce il tempo di quell'evento o -1.
func _run(
	seconds: float,
	player_px: Vector2,
	until: StringName = &"",
	noise: float = 0.0,
	facing: Vector2 = Vector2.ZERO
) -> float:
	var steps: int = int(seconds / DT + 0.5)
	for i: int in steps:
		_t += DT
		_tm.advance(DT, player_px, noise, LAMP, facing)
		if until != &"" and _first_event(until) >= 0.0:
			return _first_event(until)
	return -1.0


func _first_event(event: StringName) -> float:
	for entry: Dictionary in _events:
		if entry["event"] == event:
			return float(entry["t"])
	return -1.0


func _count_events(event: StringName) -> int:
	var count: int = 0
	for entry: Dictionary in _events:
		if entry["event"] == event:
			count += 1
	return count


func _cue_times(cue: StringName) -> Array[float]:
	var times: Array[float] = []
	for entry: Dictionary in _cues:
		if entry["cue"] == cue:
			times.append(float(entry["t"]))
	return times


## Prima cella aperta (livello attivo) con distanza euclidea in [low, high] da `origin` e
## linea di vista libera; ordine di scansione fisso.
func _open_cell_near(origin: Vector2i, low: float, high: float) -> Vector2i:
	var reach: int = int(high) + 1
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var cell: Vector2i = origin + Vector2i(dx, dy)
			var distance: float = Vector2(dx, dy).length()
			if distance < low or distance > high or _model.is_solid(cell):
				continue
			if GridCollision.line_clear(
				_model, WorldParams.cell_center(origin), WorldParams.cell_center(cell)
			):
				return cell
	return CreatureActor.NO_LAIR


func _force_state(actor: CreatureActor, state: int, cell: Vector2i) -> void:
	actor.position = WorldParams.cell_center(cell)
	actor.brain._state = state as CreatureBrain.State
	actor.state = state


func _shaft_px(level: int) -> Vector2:
	return WorldParams.cell_center(_model.layout_of(level).shaft_cell)


## Il giocatore scende dal pozzo del livello 0 con la creatura 0 all'inseguimento a 8 celle.
func _descend_with_chaser() -> CreatureActor:
	var actor: CreatureActor = _tm.primary()
	var spot: Vector2i = _open_cell_near(_model.layout_of(0).shaft_cell, 7.0, 9.0)
	_force_state(actor, CreatureBrain.State.CHASE, spot)
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	return actor


# --- Tane -----------------------------------------------------------------------------------


func test_lairs_are_far_from_the_shaft_and_the_start_on_every_level() -> void:
	for k: int in 40:
		var model: WorldModel = WorldModel.new(SEED + k * 7919, GEN)
		var home: Array[Vector2i] = []
		for z: int in 2:
			var layout: WorldLayout = model.layout_of(z)
			var lair: Vector2i = CreatureActor.lair_for_level(layout)
			home.append(lair)
			assert_true(lair != layout.spawn_cell, "seed %d z%d: non la partenza" % [k, z])
			assert_true(Vector2(lair - layout.shaft_cell).length() >= 24.0, "seed %d z%d" % [k, z])
			assert_true(Vector2(lair - layout.spawn_cell).length() >= 24.0)
			assert_false(
				model.layout_of(z) == null or CreatureActor.lair_for_level(layout, lair) == lair,
				"la tana dell'ospite differisce"
			)
			var guest: Vector2i = CreatureActor.lair_for_level(layout, lair)
			assert_true(Vector2(guest - lair).length() >= 12.0, "seed %d z%d ospite" % [k, z])
			assert_true(Vector2(guest - layout.shaft_cell).length() >= 24.0)
		var level0: WorldLayout = model.layout_of(0)
		assert_true(Vector2(home[0] - level0.spawn_cell).length() >= 36.0, "livello 0 oltre 36")


func test_one_creature_per_level_sleeps_in_its_own_lair() -> void:
	_boot()
	assert_eq(_model.level_count(), 2)
	for z: int in 2:
		var actor: CreatureActor = _tm.actor_for_level(z)
		assert_true(actor != null)
		assert_eq(actor.level, z)
		assert_eq(actor.state, CreatureBrain.State.DORMANT)
		assert_vec2_almost_eq(actor.position, WorldParams.cell_center(actor.lair_cell()), 0.01)
	assert_true(_tm.primary() == _tm.actor_for_level(0))
	assert_eq(_tm.actor_for_level(5), null)
	assert_true(_tm.actor_for_level(0).visible, "livello attivo visibile")
	assert_false(_tm.actor_for_level(1).visible, "altro livello nascosto")
	assert_eq(_tm.strongest_state(), CreatureBrain.State.DORMANT)
	_tm.advance(DT, _model.station_position(), 0.0, LAMP, Vector2.ZERO)
	var expected: float = _tm.primary().position.distance_to(_model.station_position())
	assert_almost_eq(_tm.nearest_distance_px(), expected, 0.01)


func test_only_the_creatures_of_the_active_level_are_simulated() -> void:
	_boot()
	var far: CreatureActor = _tm.actor_for_level(1)
	_force_state(far, CreatureBrain.State.ALERT, far.lair_cell())
	var before: Vector2 = far.position
	_run(5.0, _model.station_position(), &"", 1.0)
	assert_vec2_almost_eq(far.position, before, 0.001, "ferma sul livello non attivo")
	assert_eq(far.state, CreatureBrain.State.ALERT, "stato congelato")


# --- Seguace dal pozzo ----------------------------------------------------------------------


func test_a_chaser_follows_through_the_shaft_after_a_warning_and_never_before() -> void:
	_boot()
	var actor: CreatureActor = _descend_with_chaser()
	assert_true(_tm.follower_pending(), "in arrivo")
	var eta: float = _tm.follower_eta()
	assert_true(eta >= 3.5 and eta <= 6.5, "ritardo 3,5-6,5 s: %.2f" % eta)
	assert_eq(_tm.follower_proximity(), 0.0)
	var arrival_cell: Vector2i = _model.layout_of(1).shaft_cell
	var player: Vector2i = _open_cell_near(arrival_cell, 10.0, 14.0)
	var player_px: Vector2 = WorldParams.cell_center(player)
	var frozen_at: Vector2 = actor.position
	var arrived: float = _run(12.0, player_px, &"follower_arrived")
	assert_true(arrived >= eta - 0.15, "non prima del ritardo: %.2f < %.2f" % [arrived, eta])
	assert_true(arrived <= eta + 0.25, "entro il ritardo: %.2f" % arrived)
	assert_false(_tm.follower_pending())
	# Avviso: segnali dal pozzo del livello di arrivo, il primo almeno 2 s prima.
	var scrapes: Array[float] = _cue_times(&"shaft_scrape")
	assert_true(scrapes.size() >= 3, "più segnali: %d" % scrapes.size())
	assert_true(arrived - scrapes[0] >= 2.0, "primo avviso %.2f s prima" % (arrived - scrapes[0]))
	assert_true(scrapes[scrapes.size() - 1] <= arrived + 0.01)
	var first_gap: float = scrapes[1] - scrapes[0]
	var last_gap: float = scrapes[scrapes.size() - 1] - scrapes[scrapes.size() - 2]
	assert_true(last_gap < first_gap, "i segnali si fanno più frequenti")
	for entry: Dictionary in _cues:
		assert_eq(entry["level"], 1)
		assert_vec2_almost_eq(entry["pos"], _shaft_px(1), 0.01, "alla posizione del pozzo")
	# Arrivo: sul livello del giocatore, in ALERT, dal pozzo; resta lì.
	assert_eq(actor.level, 1)
	assert_eq(actor.home_level, 0)
	assert_eq(actor.state, CreatureBrain.State.ALERT)
	assert_vec2_almost_eq(actor.position, _shaft_px(1), 0.5)
	assert_true(actor.visible)
	assert_true(frozen_at.distance_to(_shaft_px(1)) > 16.0, "era altrove sul livello 0")
	assert_eq(_hits, 0, "nessun colpo all'arrivo")
	assert_true(_tm.actors_on_level(1).size() == 2, "due creature sul livello 1")
	assert_true(_tm.actors_on_level(0).is_empty())
	# La tana nativa del livello 1 non è il pozzo.
	var native: CreatureActor = _tm.actor_for_level(1)
	assert_true(native.position.distance_to(_shaft_px(1)) >= 24.0 * 16.0)
	assert_eq(native.state, CreatureBrain.State.DORMANT)


func test_the_arrival_alert_gives_the_player_room_to_move_or_use_the_light() -> void:
	_boot()
	var actor: CreatureActor = _descend_with_chaser()
	var player_px: Vector2 = WorldParams.cell_center(
		_open_cell_near(_model.layout_of(1).shaft_cell, 10.0, 12.0)
	)
	var arrived: float = _run(12.0, player_px, &"follower_arrived")
	assert_true(arrived > 0.0)
	# Dall'arrivo passano alert_duration + grace prima di CHASE, poi il telegraph completo.
	_run(0.9, player_px)
	assert_eq(actor.state, CreatureBrain.State.ALERT, "ancora in preavviso dopo 0,9 s")
	var floor_s: float = actor.def.alert_duration + actor.def.follower_arrival_grace
	_run(floor_s + 0.4 - 0.9, player_px)
	assert_true(actor.state != CreatureBrain.State.ALERT, "poi riprende la logica normale")
	assert_eq(_hits, 0, "nessun colpo prima di un telegraph completo")


func test_cooldown_blocks_a_second_follow_and_expires_after_20_seconds() -> void:
	_boot()
	var actor: CreatureActor = _descend_with_chaser()
	var player_px: Vector2 = WorldParams.cell_center(
		_open_cell_near(_model.layout_of(1).shaft_cell, 10.0, 14.0)
	)
	_run(12.0, player_px, &"follower_arrived")
	var shaft1: Vector2i = _model.layout_of(1).shaft_cell
	# Subito dopo l'arrivo il giocatore risale con la creatura in CHASE accanto al pozzo.
	_force_state(actor, CreatureBrain.State.CHASE, _open_cell_near(shaft1, 3.0, 5.0))
	_model.set_level(0)
	_tm.on_level_changed(1, 0, _model.layout_of(0).shaft_cell)
	assert_false(_tm.follower_pending(), "cooldown di 20 s")
	# Ridiscende subito: la creatura (vicina all'arrivo) torna dormiente nella sua tana.
	_model.set_level(1)
	_tm.on_level_changed(0, 1, shaft1)
	assert_eq(actor.state, CreatureBrain.State.DORMANT)
	assert_true(actor.position.distance_to(_shaft_px(1)) >= 12.0 * 16.0, "mai vicino all'arrivo")
	# Dopo il cooldown può seguire di nuovo.
	_run(21.0, _shaft_px(1) + Vector2(160.0, 0.0))
	_force_state(actor, CreatureBrain.State.CHASE, _open_cell_near(shaft1, 6.0, 8.0))
	_model.set_level(0)
	_tm.on_level_changed(1, 0, _model.layout_of(0).shaft_cell)
	assert_true(_tm.follower_pending(), "cooldown scaduto")


func test_going_back_before_the_arrival_cancels_the_follower() -> void:
	_boot()
	var actor: CreatureActor = _descend_with_chaser()
	assert_true(_tm.follower_pending())
	var player_px: Vector2 = WorldParams.cell_center(
		_open_cell_near(_model.layout_of(1).shaft_cell, 10.0, 14.0)
	)
	_run(1.5, player_px)
	_model.set_level(0)
	_tm.on_level_changed(1, 0, _model.layout_of(0).shaft_cell)
	assert_false(_tm.follower_pending(), "nessuna doppia presenza")
	assert_eq(actor.level, 0)
	assert_eq(actor.state, CreatureBrain.State.DORMANT, "tornata alla tana")
	assert_vec2_almost_eq(actor.position, WorldParams.cell_center(actor.lair_cell()), 0.01)
	var cues_before: int = _cues.size()
	_run(10.0, _shaft_px(0) + Vector2(200.0, 0.0))
	assert_eq(_count_events(&"follower_arrived"), 0)
	assert_eq(_cues.size(), cues_before, "niente più avvisi")
	assert_eq(_tm.actors_on_level(1).size(), 1, "solo la creatura nativa del livello 1")


func test_an_alert_creature_far_from_the_shaft_does_not_follow() -> void:
	_boot()
	var actor: CreatureActor = _tm.primary()
	var shaft0: Vector2i = _model.layout_of(0).shaft_cell
	# CHASE ma oltre 24 celle: non segue. ALERT a 16 celle (oltre 14): non segue.
	_force_state(actor, CreatureBrain.State.CHASE, _open_cell_near(shaft0, 25.0, 27.0))
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	assert_false(_tm.follower_pending())
	_model.set_level(0)
	_tm.on_level_changed(1, 0, shaft0)
	_force_state(actor, CreatureBrain.State.ALERT, _open_cell_near(shaft0, 16.0, 18.0))
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	assert_false(_tm.follower_pending())
	_model.set_level(0)
	_tm.on_level_changed(1, 0, shaft0)
	_force_state(actor, CreatureBrain.State.SEARCH, _open_cell_near(shaft0, 10.0, 12.0))
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	assert_true(_tm.follower_pending(), "SEARCH entro 14 celle segue")


func test_the_arrival_waits_while_the_player_stands_on_the_shaft_but_not_forever() -> void:
	_boot()
	_descend_with_chaser()
	var eta: float = _tm.follower_eta()
	var arrived: float = _run(15.0, _shaft_px(1), &"follower_arrived")
	var hold: float = _tm.def.follower_hold_max
	assert_true(arrived >= eta + hold - 0.3, "attende il giocatore sul pozzo: %.2f" % arrived)
	assert_true(arrived <= eta + hold + 0.5, "ma non per sempre: %.2f" % arrived)


# --- Congelamento ---------------------------------------------------------------------------


func test_frozen_creatures_do_not_move_and_go_home_after_a_while() -> void:
	_boot()
	# Livello 1: la creatura nativa è in CHASE lontano dal pozzo; il giocatore risale.
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	var actor: CreatureActor = _tm.actor_for_level(1)
	var shaft1: Vector2i = _model.layout_of(1).shaft_cell
	var spot: Vector2i = _open_cell_near(actor.lair_cell(), 4.0, 6.0)
	_force_state(actor, CreatureBrain.State.CHASE, spot)
	var frozen: Vector2 = actor.position
	_model.set_level(0)
	_tm.on_level_changed(1, 0, _model.layout_of(0).shaft_cell)
	assert_false(_tm.follower_pending(), "troppo lontana dal pozzo per seguire")
	_run(10.0, _model.station_position(), &"", 1.0)
	assert_vec2_almost_eq(actor.position, frozen, 0.001, "congelata")
	assert_eq(actor.state, CreatureBrain.State.CHASE)
	# Ritorno dopo 10 s: dormiente nella tana, mai vicino all'arrivo.
	_model.set_level(1)
	_tm.on_level_changed(0, 1, shaft1)
	assert_eq(actor.state, CreatureBrain.State.DORMANT)
	assert_vec2_almost_eq(actor.position, WorldParams.cell_center(actor.lair_cell()), 0.01)
	assert_true(actor.position.distance_to(WorldParams.cell_center(shaft1)) >= 24.0 * 16.0)


func test_a_short_absence_keeps_a_distant_creature_as_it_was_but_never_with_a_hit_pending() -> void:
	_boot()
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	var actor: CreatureActor = _tm.actor_for_level(1)
	_force_state(actor, CreatureBrain.State.TELEGRAPH, actor.lair_cell())
	_model.set_level(0)
	_tm.on_level_changed(1, 0, _model.layout_of(0).shaft_cell)
	_run(1.0, _model.station_position())
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	assert_eq(actor.state, CreatureBrain.State.ALERT, "TELEGRAPH non riprende: preavviso")
	assert_true(actor.position.distance_to(_shaft_px(1)) >= 12.0 * 16.0)


# --- Ronda ----------------------------------------------------------------------------------


## Cella raggiungibile a piedi dalla tana, a 22-28 celle in linea d'aria, fuori dalla base.
func _spot_for_still_player(lair: Vector2i) -> Vector2i:
	var map: DistanceMap = DistanceMap.new()
	map.rebuild(func(cell: Vector2i) -> bool: return _model.is_solid(cell), lair)
	var station: Vector2i = _model.layout_of(0).spawn_cell
	for radius: int in range(26, 21, -1):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				var cell: Vector2i = lair + Vector2i(dx, dy)
				var distance: float = Vector2(dx, dy).length()
				var path: int = map.distance_at(cell)
				if distance < 22.0 or distance > 28.0 or path < 0 or path > 45:
					continue
				if Vector2(cell - station).length() > 20.0:
					return cell
	return CreatureActor.NO_LAIR


func test_a_still_and_silent_player_is_never_hit_during_prowls() -> void:
	_boot()
	var actor: CreatureActor = _tm.primary()
	var spot: Vector2i = _spot_for_still_player(actor.lair_cell())
	assert_true(spot != CreatureActor.NO_LAIR, "posizione di prova trovata")
	var player_px: Vector2 = WorldParams.cell_center(spot)
	var closest: float = INF
	var prowl_steps: int = 0
	var worst_state: int = CreatureBrain.State.DORMANT
	for i: int in int(420.0 / DT):
		_t += DT
		# Il giocatore guarda verso la creatura con la lampada piena: la luce non la raggiunge.
		var facing: Vector2 = (actor.position - player_px).normalized()
		_tm.advance(DT, player_px, 0.0, LAMP, facing)
		if actor.state == CreatureBrain.State.PROWL:
			prowl_steps += 1
			closest = minf(closest, actor.position.distance_to(player_px) / 16.0)
		if ThreatManager.state_rank(actor.state) > ThreatManager.state_rank(worst_state):
			worst_state = actor.state
	assert_true(prowl_steps > 100, "almeno una ronda: %d passi" % prowl_steps)
	assert_true(_count_events(&"prowl_started") >= 1)
	assert_true(closest >= 13.0, "resta a distanza: %.1f celle" % closest)
	assert_eq(_hits, 0, "mai colpito da fermo")
	assert_eq(_count_events(&"alerted"), 0)
	assert_eq(_count_events(&"telegraph_started"), 0)
	assert_eq(worst_state, CreatureBrain.State.PROWL, "mai oltre la ronda")
	var scrape: int = _cue_times(&"creature_scrape").size()
	var breath: int = _cue_times(&"creature_breath").size()
	assert_true(scrape + breath >= 2, "segnali direzionali: %d" % (scrape + breath))
	for entry: Dictionary in _cues:
		var from_creature: bool = entry["cue"] != &"shaft_scrape"
		assert_true(not from_creature or entry["level"] == 0)


func test_a_player_who_shines_the_lamp_on_a_prowler_makes_it_retreat() -> void:
	_boot()
	var actor: CreatureActor = _tm.primary()
	var spot: Vector2i = _open_cell_near(actor.lair_cell(), 8.4, 8.9)
	assert_true(spot != CreatureActor.NO_LAIR)
	var player_px: Vector2 = WorldParams.cell_center(spot)
	_force_state(actor, CreatureBrain.State.PROWL, actor.lair_cell())
	actor.brain._prowl_reached = true
	var facing: Vector2 = (actor.position - player_px).normalized()
	_tm.advance(0.0, player_px, 0.0, LAMP, facing)
	_run(1.5, player_px, &"retreat_started", 0.0, facing)
	assert_true(_first_event(&"retreat_started") > 0.0, "si ritira alla luce")
	assert_true(
		actor.state == CreatureBrain.State.RETREAT or actor.state == CreatureBrain.State.SEARCH,
		"in ritirata o già calmata alla tana"
	)
	assert_eq(_hits, 0)


func test_prowls_never_start_inside_the_base_safe_zone() -> void:
	_boot()
	var actor: CreatureActor = _tm.primary()
	var station: Vector2i = _model.layout_of(0).spawn_cell
	# Una creatura a 20-25 celle dalla base, con la base come unico giocatore vicino.
	var lair: Vector2i = _open_cell_near(station, 20.0, 25.0)
	assert_true(lair != CreatureActor.NO_LAIR)
	actor.rehome(0, lair)
	_run(250.0, _model.station_position())
	assert_eq(_count_events(&"prowl_started"), 0, "nessuna ronda attorno alla base")
	assert_eq(actor.state, CreatureBrain.State.DORMANT)
	# Stessa geometria senza zona sicura: la ronda parte (il test prova il collegamento).
	_tm.def.station_safe_radius_cells = 0.0
	_run(250.0, _model.station_position())
	assert_true(_count_events(&"prowl_started") >= 1, "senza zona sicura ronda")
	assert_eq(_hits, 0)


func test_a_single_level_world_has_one_creature_and_no_followers() -> void:
	_dispose()
	_model = WorldModel.new(SEED, WorldParams.LEGACY_GEN_VERSION)
	_tm = _new_manager(_model)
	assert_eq(_model.level_count(), 1)
	assert_true(_tm.primary() != null)
	assert_true(_tm.actor_for_level(1) == null)
	_tm.on_level_changed(0, 0, Vector2i.ZERO)
	_force_state(_tm.primary(), CreatureBrain.State.CHASE, _tm.primary().lair_cell())
	_tm.on_level_changed(0, 1, Vector2i.ZERO)
	assert_false(_tm.follower_pending())
	var data: Dictionary = _tm.save_state()
	assert_true(_tm.restore_state(JSON.parse_string(JSON.stringify(data))))


# --- Stato, ripristino, salvataggio ---------------------------------------------------------


func test_strongest_state_ranks_by_danger_not_by_enum_value() -> void:
	_boot()
	var actor: CreatureActor = _tm.primary()
	assert_false(_tm.is_in_action())
	actor.state = CreatureBrain.State.SEARCH
	assert_eq(_tm.strongest_state(), CreatureBrain.State.SEARCH)
	assert_true(_tm.is_in_action())
	actor.state = CreatureBrain.State.PROWL
	assert_eq(_tm.strongest_state(), CreatureBrain.State.PROWL)
	assert_false(_tm.is_in_action(), "la ronda è presenza, non azione")
	actor.state = CreatureBrain.State.TELEGRAPH
	assert_eq(_tm.strongest_state(), CreatureBrain.State.TELEGRAPH)
	assert_true(
		(
			ThreatManager.state_rank(CreatureBrain.State.CHASE)
			> ThreatManager.state_rank(CreatureBrain.State.SEARCH)
		)
	)
	# Una creatura sul livello non attivo non conta.
	actor.state = CreatureBrain.State.DORMANT
	_tm.actor_for_level(1).state = CreatureBrain.State.CHASE
	assert_eq(_tm.strongest_state(), CreatureBrain.State.DORMANT)


func test_reset_sends_everything_home_and_drops_the_pending_follower() -> void:
	_boot()
	var actor: CreatureActor = _descend_with_chaser()
	_tm.actor_for_level(1).state = CreatureBrain.State.ALERT
	_run(1.0, _shaft_px(1) + Vector2(160.0, 0.0))
	_tm.reset()
	assert_false(_tm.follower_pending())
	for z: int in 2:
		var each: CreatureActor = _tm.actor_for_level(z)
		assert_eq(each.state, CreatureBrain.State.DORMANT)
		assert_eq(each.level, z)
		assert_vec2_almost_eq(each.position, WorldParams.cell_center(each.lair_cell()), 0.01)
	assert_eq(actor.level, 0)
	_run(10.0, _shaft_px(1) + Vector2(160.0, 0.0))
	assert_eq(_count_events(&"follower_arrived"), 0)


func test_save_with_a_pending_follower_and_a_migrated_creature_round_trips() -> void:
	_boot()
	var actor: CreatureActor = _descend_with_chaser()
	var player_px: Vector2 = WorldParams.cell_center(
		_open_cell_near(_model.layout_of(1).shaft_cell, 10.0, 14.0)
	)
	_run(1.0, player_px)
	var data: Dictionary = _tm.save_state()
	assert_true(_is_json_safe(data), "solo tipi serializzabili")
	assert_eq(data["v"], ThreatManager.SAVE_VERSION)
	var parsed: Variant = JSON.parse_string(JSON.stringify(data))
	assert_true(parsed is Dictionary)
	# Nuovo mondo: stesso seed, giocatore sul livello 1, poi caricamento.
	var model2: WorldModel = WorldModel.new(SEED, GEN)
	model2.set_level(1)
	var other: ThreatManager = _new_manager(model2)
	assert_true(other.restore_state(parsed), "salvataggio accettato")
	assert_true(other.follower_pending())
	assert_true(other.follower_eta() >= ThreatManager.LOAD_WARNING_S - 0.01, "preavviso >= 2 s")
	assert_eq(other.actor_for_level(0).level, 0, "ancora al livello d'origine")
	assert_eq(other.actor_for_level(0).state, CreatureBrain.State.DORMANT, "ripartita dormiente")
	assert_eq(other.actor_for_level(0).lair_cell(), actor.lair_cell())
	tree.root.remove_child(other)
	other.free()
	# Dopo l'arrivo la creatura migrata si salva con il suo livello e la sua tana ospite.
	var player2: Vector2 = player_px
	_run(12.0, player2, &"follower_arrived")
	var saved: Dictionary = _tm.save_state()
	var entry: Dictionary = (saved["actors"] as Array)[0]
	assert_eq(entry["level"], 1)
	assert_true(_is_json_safe(saved))
	var model3: WorldModel = WorldModel.new(SEED, GEN)
	model3.set_level(1)
	var third: ThreatManager = _new_manager(model3)
	assert_true(third.restore_state(JSON.parse_string(JSON.stringify(saved))))
	assert_eq(third.actor_for_level(0).level, 1, "resta sul nuovo livello")
	assert_eq(third.actor_for_level(0).lair_cell(), _tm.actor_for_level(0).lair_cell())
	assert_eq(third.actor_for_level(0).state, _tm.actor_for_level(0).state)
	assert_vec2_almost_eq(third.actor_for_level(0).position, _tm.actor_for_level(0).position, 0.01)
	assert_eq(JSON.stringify(third.save_state()), JSON.stringify(saved), "salvataggio stabile")
	tree.root.remove_child(third)
	third.free()


func test_the_old_single_creature_format_restores_into_level_0() -> void:
	_boot()
	var legacy_model: WorldModel = WorldModel.new(SEED, GEN)
	var single: CreatureActor = CreatureActor.new()
	single.setup(legacy_model)
	single.brain._state = CreatureBrain.State.SEARCH
	single.brain._state_time = 2.0
	var old_data: Dictionary = single.save_state()
	single.free()
	# Il vecchio formato non ha né `actors` né i campi di ronda.
	assert_false(old_data.has("actors"))
	var lair_matches: bool = (
		CreatureActor.lair_for_level(_model.layout_of(0))
		== CreatureActor.lair_cell_for(_model.layout_of(0))
	)
	if lair_matches:
		assert_true(_tm.restore_state(JSON.parse_string(JSON.stringify(old_data))))
		assert_eq(_tm.primary().state, CreatureBrain.State.SEARCH)
		assert_eq(_tm.actor_for_level(1).state, CreatureBrain.State.DORMANT)
	else:
		assert_false(_tm.restore_state(old_data), "tana cambiata dalla regola del pozzo")
	# Dati del vecchio formato malformati.
	assert_false(_tm.restore_state({"v": 1, "pos": [0.0, 0.0], "brain": 5}))
	assert_false(_tm.restore_state({}))


func test_hostile_manager_data_is_rejected_without_changes() -> void:
	_boot()
	var good: Dictionary = _tm.save_state()
	var before: Dictionary = good.duplicate(true)
	var cases: Array[Dictionary] = []
	var bad: Dictionary = good.duplicate(true)
	bad["v"] = 3
	cases.append(bad)
	bad = good.duplicate(true)
	bad["actors"] = []
	cases.append(bad)
	bad = good.duplicate(true)
	bad["actors"] = "x"
	cases.append(bad)
	bad = good.duplicate(true)
	bad["trips"] = -1
	cases.append(bad)
	bad = good.duplicate(true)
	bad["pending"] = 5
	cases.append(bad)
	bad = good.duplicate(true)
	(bad["actors"] as Array)[0]["level"] = 9
	cases.append(bad)
	bad = good.duplicate(true)
	(bad["actors"] as Array)[1]["lair"] = [1, 2]
	cases.append(bad)
	bad = good.duplicate(true)
	(bad["actors"] as Array)[0]["cooldown"] = NAN
	cases.append(bad)
	bad = good.duplicate(true)
	(bad["actors"] as Array)[1] = 7
	cases.append(bad)
	bad = good.duplicate(true)
	(bad["actors"] as Array)[0]["home"] = 1
	cases.append(bad)
	for i: int in cases.size():
		assert_false(_tm.restore_state(cases[i]), "caso malformato %d" % i)
		assert_eq(_tm.save_state(), before, "stato invariato, caso %d" % i)
	# Seguace salvato malformato: ignorato, nessun errore.
	var odd: Dictionary = good.duplicate(true)
	odd["pending"] = {"actor": 0, "origin": 0, "target": 0, "delay": 4.0, "elapsed": 1.0}
	assert_true(_tm.restore_state(odd))
	assert_false(_tm.follower_pending())
	odd["pending"] = {"actor": "a", "origin": 0, "target": 1, "delay": -4.0, "elapsed": 1.0}
	assert_true(_tm.restore_state(odd))
	assert_false(_tm.follower_pending())


func test_same_inputs_give_the_same_threat_state() -> void:
	var first: String = _scenario()
	var second: String = _scenario()
	assert_true(first.length() > 200, first)
	assert_eq(first, second)


func _scenario() -> String:
	_boot()
	_descend_with_chaser()
	var player_px: Vector2 = WorldParams.cell_center(
		_open_cell_near(_model.layout_of(1).shaft_cell, 10.0, 14.0)
	)
	_run(30.0, player_px, &"", 0.3)
	_model.set_level(0)
	_tm.on_level_changed(1, 0, _model.layout_of(0).shaft_cell)
	_run(60.0, _model.station_position())
	return JSON.stringify(_tm.save_state()) + var_to_str(_events) + var_to_str(_cues)


func _is_json_safe(value: Variant) -> bool:
	match typeof(value):
		TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_BOOL:
			return true
		TYPE_ARRAY:
			for item: Variant in value:
				if not _is_json_safe(item):
					return false
			return true
		TYPE_DICTIONARY:
			var dict: Dictionary = value
			for key: Variant in dict:
				if typeof(key) != TYPE_STRING or not _is_json_safe(dict[key]):
					return false
			return true
	return false
