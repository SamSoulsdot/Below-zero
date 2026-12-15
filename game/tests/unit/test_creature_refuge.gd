extends TestCase
## Rifugi (lampade di servizio accese, ciclo 4): la creatura non entra mai nel raggio, non colpisce
## mai dentro, e in ALERT/CHASE/TELEGRAPH perde interesse dopo ~2 s. Mondo reale (gen 3), nessuna
## scena: i nodi `CreatureActor` stanno sotto il manager, attaccato all'albero di test.

const SEED: int = 20261213
const GEN: int = 3
const DT: float = 0.1
const BRAIN_DT: float = 0.05
## Lampada di emergenza (Energia 0): non illumina la creatura, quindi la luce non la scaccia.
const DIM: float = 0.25

var _model: WorldModel
var _tm: ThreatManager
var _hits: int = 0


func after_each() -> void:
	_dispose()


func _dispose() -> void:
	if _tm != null:
		if _tm.get_parent() != null:
			tree.root.remove_child(_tm)
		_tm.free()
		_tm = null
	_model = null


func _boot() -> void:
	_dispose()
	_model = WorldModel.new(SEED, GEN)
	_tm = ThreatManager.new()
	tree.root.add_child(_tm)
	_tm.setup(_model)
	_hits = 0
	_tm.hit_player.connect(func(_damage: int) -> void: _hits += 1)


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


func _keep_out_px() -> float:
	return (ThreatManager.REFUGE_RADIUS_CELLS + ThreatManager.REFUGE_KEEP_OUT_MARGIN_CELLS) * 16.0


## Prepara: creatura 0 in `state` sul suo nascondiglio; giocatore fermo a `low`-`high` celle.
## Restituisce la cella del giocatore.
func _stage(state: int, low: float, high: float) -> Vector2i:
	_boot()
	var actor: CreatureActor = _tm.primary()
	var spot: Vector2i = _open_cell_near(actor.lair_cell(), low, high)
	assert_true(spot != CreatureActor.NO_LAIR, "punto di prova trovato")
	_force_state(actor, state, actor.lair_cell())
	return spot


## Avanza `seconds` con il giocatore fermo; restituisce la distanza minima (celle) dal centro.
func _run(seconds: float, player_px: Vector2, center: Vector2) -> float:
	var closest: float = INF
	var actor: CreatureActor = _tm.primary()
	for i: int in int(seconds / DT + 0.5):
		_tm.advance(DT, player_px, 0.0, DIM, Vector2.ZERO)
		closest = minf(closest, actor.position.distance_to(center) / 16.0)
	return closest


func test_a_chaser_never_enters_the_refuge_and_never_hits_inside() -> void:
	var spot: Vector2i = _stage(CreatureBrain.State.CHASE, 9.0, 10.0)
	var player_px: Vector2 = WorldParams.cell_center(spot)
	_tm.set_refuges([spot] as Array[Vector2i])
	var actor: CreatureActor = _tm.primary()
	var closest: float = INF
	var left_chase_at: float = -1.0
	var elapsed: float = 0.0
	for i: int in 120:
		_tm.advance(DT, player_px, 0.0, DIM, Vector2.ZERO)
		elapsed += DT
		closest = minf(closest, actor.position.distance_to(player_px) / 16.0)
		if left_chase_at < 0.0 and actor.state != CreatureBrain.State.CHASE:
			left_chase_at = elapsed
	assert_true(_tm.player_in_refuge())
	assert_eq(_hits, 0, "mai un colpo dentro il rifugio")
	assert_true(closest >= ThreatManager.REFUGE_RADIUS_CELLS, "mai nel raggio: %.2f" % closest)
	assert_true(closest >= _keep_out_px() / 16.0 - 0.05, "ferma al bordo: %.2f" % closest)
	assert_true(closest < 8.5, "si era davvero avvicinata: %.2f" % closest)
	assert_true(
		left_chase_at >= 1.8 and left_chase_at <= 3.2, "perde interesse: %.1f" % left_chase_at
	)
	assert_true(
		(
			actor.state
			in [
				CreatureBrain.State.SEARCH, CreatureBrain.State.RETREAT, CreatureBrain.State.DORMANT
			]
		),
		"stato dopo il disinteresse: %d" % actor.state
	)


func test_without_a_refuge_the_same_chase_hits_the_player() -> void:
	var spot: Vector2i = _stage(CreatureBrain.State.CHASE, 9.0, 10.0)
	_run(8.0, WorldParams.cell_center(spot), Vector2.ZERO)
	assert_true(_hits >= 1, "controllo: senza rifugio il giocatore fermo viene raggiunto")
	assert_false(_tm.player_in_refuge())


func test_a_telegraph_in_progress_is_cancelled_when_the_player_is_in_a_refuge() -> void:
	var spot: Vector2i = _stage(CreatureBrain.State.TELEGRAPH, 0.5, 1.2)
	var actor: CreatureActor = _tm.primary()
	_tm.set_refuges([spot] as Array[Vector2i])
	_run(3.0, WorldParams.cell_center(spot), Vector2.ZERO)
	assert_eq(_hits, 0, "nessun colpo")
	assert_true(
		actor.state != CreatureBrain.State.TELEGRAPH and actor.state != CreatureBrain.State.ATTACK
	)
	# Controllo senza rifugio: il colpo arriva.
	_stage(CreatureBrain.State.TELEGRAPH, 0.5, 1.2)
	_run(3.0, WorldParams.cell_center(spot), Vector2.ZERO)
	assert_true(_hits >= 1, "controllo: senza rifugio il colpo arriva")


func test_a_creature_inside_a_new_refuge_leaves_on_foot_and_never_comes_closer() -> void:
	_boot()
	var actor: CreatureActor = _tm.primary()
	var lamp: Vector2i = _open_cell_near(actor.lair_cell(), 2.0, 3.0)
	assert_true(lamp != CreatureActor.NO_LAIR)
	_force_state(actor, CreatureBrain.State.CHASE, actor.lair_cell())
	var center: Vector2 = WorldParams.cell_center(lamp)
	var start: float = actor.position.distance_to(center)
	var far_player: Vector2 = WorldParams.cell_center(lamp) + Vector2(0.0, 0.0)
	_tm.set_refuges([lamp] as Array[Vector2i])
	assert_eq(actor.state, CreatureBrain.State.RETREAT, "si ritira (a piedi)")
	var worst: float = INF
	for i: int in 80:
		_tm.advance(DT, far_player, 0.0, DIM, Vector2.ZERO)
		worst = minf(worst, actor.position.distance_to(center))
	assert_true(worst >= start - 0.01, "mai più vicina di prima: %.2f < %.2f" % [worst, start])
	assert_eq(_hits, 0)


func test_a_dormant_creature_is_not_woken_by_a_player_in_a_refuge() -> void:
	var spot: Vector2i = _stage(CreatureBrain.State.DORMANT, 7.2, 7.8)
	var player_px: Vector2 = WorldParams.cell_center(spot)
	_tm.set_refuges([spot] as Array[Vector2i])
	var actor: CreatureActor = _tm.primary()
	for i: int in 50:
		_tm.advance(DT, player_px, 1.0, DIM, Vector2.ZERO)
	assert_eq(actor.state, CreatureBrain.State.DORMANT, "né rumore né vista lo svegliano")
	_tm.set_refuges([] as Array[Vector2i])
	for i: int in 20:
		_tm.advance(DT, player_px, 1.0, DIM, Vector2.ZERO)
	assert_true(actor.state != CreatureBrain.State.DORMANT, "controllo: fuori dal rifugio sì")


func test_the_player_is_in_a_refuge_inside_five_cells_and_not_beyond() -> void:
	_boot()
	var lamp: Vector2i = _model.layout_of(0).spawn_cell + Vector2i(3, 0)
	var center: Vector2 = WorldParams.cell_center(lamp)
	assert_false(_tm.player_in_refuge(), "nessun rifugio")
	_tm.set_refuges([lamp] as Array[Vector2i])
	_tm.advance(0.0, center + Vector2(4.9 * 16.0, 0.0), 0.0, DIM, Vector2.ZERO)
	assert_true(_tm.player_in_refuge(), "a 4,9 celle")
	_tm.advance(0.0, center + Vector2(5.0 * 16.0, 0.0), 0.0, DIM, Vector2.ZERO)
	assert_true(_tm.player_in_refuge(), "il bordo (5,0) è dentro")
	_tm.advance(0.0, center + Vector2(5.2 * 16.0, 0.0), 0.0, DIM, Vector2.ZERO)
	assert_false(_tm.player_in_refuge(), "a 5,2 celle")
	assert_eq(ThreatManager.REFUGE_RADIUS_CELLS, 5.0)
	_tm.advance(0.0, center, 0.0, DIM, Vector2.ZERO)
	assert_true(_tm.player_in_refuge())
	_tm.set_refuges([] as Array[Vector2i])
	assert_false(_tm.player_in_refuge(), "rifugi tolti")


func test_changing_level_forgets_the_refuges_until_they_are_set_again() -> void:
	_boot()
	var lamp: Vector2i = _model.layout_of(0).spawn_cell
	_tm.set_refuges([lamp] as Array[Vector2i])
	_tm.advance(0.0, WorldParams.cell_center(lamp), 0.0, DIM, Vector2.ZERO)
	assert_true(_tm.player_in_refuge())
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	assert_false(_tm.player_in_refuge(), "le lampade del livello lasciato non valgono")
	assert_eq(_tm.actor_for_level(1).refuge_centers.size(), 0)


# --- Cervello: regole di rifugio ------------------------------------------------------------


func _brain_at(state: int) -> CreatureBrain:
	var def: CreatureDef = CreatureDef.ambusher()
	var brain: CreatureBrain = CreatureBrain.new()
	brain.setup(def, Vector2i(10, 0))
	brain.configure_prowl(3)
	brain._state = state as CreatureBrain.State
	brain._cooldown = 0.0
	return brain


func _tick(brain: CreatureBrain, dist_cells: float, refuge: bool, noise: float = 0.0) -> Dictionary:
	var input: Dictionary = {
		"creature_pos": Vector2(800.0, 8.0),
		"player_pos": Vector2(800.0 + dist_cells * 16.0, 8.0),
		"noise": noise,
		"light_on_creature": 0.0,
		"player_has_line_of_sight": true,
		"refuge": refuge,
	}
	return brain.tick(BRAIN_DT, input)


func test_brain_loses_interest_after_two_seconds_in_a_refuge() -> void:
	for state: int in [CreatureBrain.State.ALERT, CreatureBrain.State.CHASE]:
		var brain: CreatureBrain = _brain_at(state)
		var lost_at: float = -1.0
		var t: float = 0.0
		for i: int in 80:
			var out: Dictionary = _tick(brain, 1.0, true)
			t += BRAIN_DT
			assert_false(out["events"].has(&"telegraph_started"), "nessun telegraph in rifugio")
			assert_false(out["events"].has(&"attack_hit"))
			if out["events"].has(&"refuge_lost_interest"):
				lost_at = t
		assert_true(lost_at >= 1.9 and lost_at <= 2.2, "stato %d: %.2f" % [state, lost_at])
		assert_eq(brain.get_state(), CreatureBrain.State.SEARCH)


func test_brain_without_a_refuge_still_attacks_from_the_same_position() -> void:
	var brain: CreatureBrain = _brain_at(CreatureBrain.State.CHASE)
	var hits: int = 0
	for i: int in 80:
		if (_tick(brain, 1.0, false)["events"] as Array).has(&"attack_hit"):
			hits += 1
	assert_true(hits >= 1, "controllo: senza rifugio colpisce")


func test_brain_cancels_a_telegraph_at_once_in_a_refuge() -> void:
	var brain: CreatureBrain = _brain_at(CreatureBrain.State.TELEGRAPH)
	brain._state_time = 0.65
	var out: Dictionary = _tick(brain, 1.0, true)
	assert_eq(brain.get_state(), CreatureBrain.State.CHASE)
	assert_false(out["events"].has(&"attack_hit"))
	assert_false(out["events"].has(&"attack_missed"))


func test_brain_prowler_stays_prowling_near_a_refuge_without_escalating() -> void:
	var brain: CreatureBrain = _brain_at(CreatureBrain.State.PROWL)
	for i: int in 40:
		_tick(brain, 5.0, true, 1.0)
	assert_eq(brain.get_state(), CreatureBrain.State.PROWL, "in rifugio la ronda non si inasprisce")
	var other: CreatureBrain = _brain_at(CreatureBrain.State.PROWL)
	_tick(other, 5.0, false)
	assert_eq(other.get_state(), CreatureBrain.State.ALERT, "controllo: fuori sì")


func test_a_creature_that_lost_interest_in_a_refuge_notices_the_player_who_steps_out() -> void:
	var brain: CreatureBrain = _brain_at(CreatureBrain.State.CHASE)
	for i: int in 60:
		_tick(brain, 6.0, true)
	assert_eq(brain.get_state(), CreatureBrain.State.SEARCH)
	var out: Dictionary = _tick(brain, 3.0, false, 1.0)
	assert_eq(brain.get_state(), CreatureBrain.State.ALERT, "uscito dal rifugio: preavviso")
	assert_true(out["events"].has(&"alerted"))
	assert_false(out["events"].has(&"attack_hit"))
