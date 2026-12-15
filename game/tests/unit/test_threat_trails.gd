extends TestCase
## Tracce di passaggio (`TrailMarks`, `ThreatManager.trail_point`) e costo delle mappe di
## distanze tra creature sullo stesso livello (scaglionamento): ciclo 4.

const SEED: int = 20261213
const GEN: int = 3
const DT: float = 0.1
const DIM: float = 0.25

var _model: WorldModel
var _tm: ThreatManager
var _marks: TrailMarks


func after_each() -> void:
	if _marks != null:
		if _marks.get_parent() != null:
			tree.root.remove_child(_marks)
		_marks.free()
		_marks = null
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


func _new_marks() -> TrailMarks:
	_marks = TrailMarks.new()
	return _marks


# --- TrailMarks -----------------------------------------------------------------------------


func test_the_pool_has_a_fixed_capacity_and_reuses_the_oldest_marks() -> void:
	var marks: TrailMarks = _new_marks()
	assert_eq(marks.capacity(), TrailMarks.CAPACITY)
	for i: int in TrailMarks.CAPACITY * 3:
		marks.add_mark(Vector2(float(i), 4.0), Vector2.RIGHT, 0)
	assert_eq(marks.alive_count(), TrailMarks.CAPACITY, "mai oltre la capienza")
	assert_eq(marks._positions.size(), TrailMarks.CAPACITY, "array a dimensione fissa")
	assert_eq(marks._ages.size(), TrailMarks.CAPACITY)
	# Il più vecchio è stato sostituito: la posizione 0 è ora quella del segno 2 * CAPACITY.
	assert_eq(marks._positions[0].x, float(TrailMarks.CAPACITY * 2))


func test_marks_fade_in_about_forty_seconds_and_then_free_their_slot() -> void:
	var marks: TrailMarks = _new_marks()
	marks.add_mark(Vector2(10.0, 10.0), Vector2.RIGHT, 0)
	assert_eq(marks.alive_count(), 1)
	assert_eq(marks.alpha_of(0), 0.0, "appena nato è invisibile e compare piano")
	marks.advance(1.0)
	var early: float = marks.alpha_of(0)
	marks.advance(10.0)
	var mid: float = marks.alpha_of(0)
	marks.advance(20.0)
	var late: float = marks.alpha_of(0)
	assert_true(
		early > 0.0 and mid > late and late > 0.0, "svanisce: %f %f %f" % [early, mid, late]
	)
	assert_true(mid <= TrailMarks.MAX_ALPHA and early <= TrailMarks.MAX_ALPHA)
	assert_eq(marks.alive_count(), 1, "a 31 s è ancora lì")
	marks.advance(10.0)
	assert_eq(marks.alive_count(), 0, "dopo 41 s è sparito")
	assert_eq(TrailMarks.LIFETIME, 40.0)


func test_the_reduced_version_has_half_the_marks_dimmer_and_shorter() -> void:
	var normal: TrailMarks = _new_marks()
	for i: int in 10:
		normal.add_mark(Vector2(float(i), 0.0), Vector2.RIGHT, 0)
	var normal_alive: int = normal.alive_count()
	normal.advance(5.0)
	var normal_alpha: float = normal.alpha_of(0)
	normal.free()
	var reduced: TrailMarks = TrailMarks.new()
	_marks = reduced
	reduced.reduced_effects = true
	for i: int in 10:
		reduced.add_mark(Vector2(float(i), 0.0), Vector2.RIGHT, 0)
	assert_eq(normal_alive, 10)
	assert_eq(reduced.alive_count(), 5, "la metà")
	reduced.advance(5.0)
	assert_true(reduced.alpha_of(1) < normal_alpha, "più tenue")
	reduced.advance(TrailMarks.REDUCED_LIFETIME)
	assert_eq(reduced.alive_count(), 0, "più breve")


func test_only_the_marks_of_the_shown_level_are_visible() -> void:
	var marks: TrailMarks = _new_marks()
	marks.add_mark(Vector2(1.0, 1.0), Vector2.RIGHT, 0)
	marks.add_mark(Vector2(2.0, 1.0), Vector2.RIGHT, 1)
	marks.add_mark(Vector2(3.0, 1.0), Vector2.RIGHT, 1)
	assert_eq(marks.visible_count(), 1)
	marks.set_level(1)
	assert_eq(marks.visible_count(), 2)
	assert_eq(marks.alive_count(), 3)
	marks.clear()
	assert_eq(marks.alive_count(), 0)


func test_marks_draw_without_errors_and_redraw_at_a_low_rate() -> void:
	var marks: TrailMarks = _new_marks()
	tree.root.add_child(marks)
	for i: int in 40:
		marks.add_mark(Vector2(float(i) * 12.0, 20.0), Vector2(1.0, 0.3), 0)
	await tree.process_frame
	await tree.process_frame
	assert_true(marks.is_processing(), "attivo finché ci sono segni")
	assert_eq(marks.alive_count(), 40)
	# Un secondo di fotogrammi simulati: ridisegno al più 4 Hz.
	var redraws: int = 0
	var clock: float = 0.0
	for i: int in 60:
		var before: float = marks._redraw_clock
		marks.advance(1.0 / 60.0)
		clock += 1.0 / 60.0
		if marks._redraw_clock < before:
			redraws += 1
	assert_true(redraws <= 5, "ridisegni in 1 s: %d" % redraws)
	await tree.process_frame
	marks.clear()
	assert_false(marks.is_processing(), "inattivo senza segni")


func test_the_manager_emits_a_trail_point_every_twelve_pixels_of_movement() -> void:
	_boot()
	var points: Array[Dictionary] = []
	_tm.trail_point.connect(
		func(pos: Vector2, direction: Vector2, level: int) -> void:
			points.append({"pos": pos, "dir": direction, "level": level})
	)
	var actor: CreatureActor = _tm.primary()
	var spot: Vector2i = actor.lair_cell()
	var player: Vector2 = WorldParams.cell_center(spot) + Vector2(11.0 * 16.0, 0.0)
	# Creatura in CHASE verso un giocatore a ~11 celle (possibilmente in roccia: conta il moto).
	actor.brain._state = CreatureBrain.State.CHASE
	actor.state = CreatureBrain.State.CHASE
	var travelled: float = 0.0
	var last: Vector2 = actor.position
	for i: int in 25:
		_tm.advance(DT, player, 0.0, DIM, Vector2.ZERO)
		travelled += actor.position.distance_to(last)
		last = actor.position
	assert_true(travelled > 30.0, "si è mossa: %.1f px" % travelled)
	assert_true(points.size() >= int(travelled / 16.0) - 1, "punti emessi: %d" % points.size())
	for i: int in range(1, points.size()):
		var gap: float = (points[i]["pos"] as Vector2).distance_to(points[i - 1]["pos"])
		assert_true(gap >= _tm.def.trail_step_px - 0.01, "passo %.2f" % gap)
		assert_true(gap <= _tm.def.trail_step_px + 8.0, "passo %.2f" % gap)
	for entry: Dictionary in points:
		assert_almost_eq((entry["dir"] as Vector2).length(), 1.0, 0.01, "direzione unitaria")
		assert_eq(entry["level"], 0)


func test_a_dormant_or_distant_level_creature_leaves_no_trail() -> void:
	_boot()
	var count: int = 0
	_tm.trail_point.connect(func(_p: Vector2, _d: Vector2, _l: int) -> void: count += 1)
	for i: int in 60:
		_tm.advance(DT, _model.station_position(), 0.0, DIM, Vector2.ZERO)
	assert_eq(count, 0, "dormienti: nessuna traccia")


func test_trail_marks_follow_the_manager_through_bind() -> void:
	_boot()
	var marks: TrailMarks = _new_marks()
	marks.bind_threats(_tm)
	marks.bind_threats(_tm)  # idempotente
	var actor: CreatureActor = _tm.primary()
	actor.brain._state = CreatureBrain.State.CHASE
	actor.state = CreatureBrain.State.CHASE
	var player: Vector2 = actor.position + Vector2(10.0 * 16.0, 0.0)
	for i: int in 30:
		_tm.advance(DT, player, 0.0, DIM, Vector2.ZERO)
	assert_true(marks.alive_count() >= 3, "segni creati: %d" % marks.alive_count())
	assert_true(marks.alive_count() <= TrailMarks.CAPACITY)
	assert_eq(_tm.trail_point.get_connections().size(), 1, "un solo collegamento")


# --- Scaglionamento delle mappe di distanze ---------------------------------------------------


## Due creature attive sullo stesso livello (come dopo un seguace): la creatura 1 viene portata
## sul livello 0 nella sua tana ospite.
func _two_on_one_level() -> Array[CreatureActor]:
	_boot()
	var first: CreatureActor = _tm.primary()
	var second: CreatureActor = _tm.actor_for_level(1)
	var guest: Vector2i = CreatureActor.lair_for_level(_model.layout_of(0), first.lair_cell())
	second.rehome(0, guest)
	var list: Array[CreatureActor] = [first, second]
	return list


func _chase_near(actor: CreatureActor, player: Vector2) -> void:
	actor.position = player + Vector2(10.0 * 16.0, 0.0)
	actor.brain._state = CreatureBrain.State.CHASE
	actor.state = CreatureBrain.State.CHASE
	actor._map_clock = 0.0


func test_two_creatures_on_the_same_level_never_rebuild_their_maps_in_the_same_frame() -> void:
	var pair: Array[CreatureActor] = _two_on_one_level()
	var player: Vector2 = _model.station_position() + Vector2(0.0, 40.0 * 16.0)
	_chase_near(pair[0], player)
	_chase_near(pair[1], player)
	var worst: int = 0
	var rebuilt: Array[int] = [0, 0]
	for i: int in 300:
		_tm.advance(DT * 0.5, player, 0.0, DIM, Vector2.ZERO)
		worst = maxi(worst, _tm.map_rebuilds_last_frame())
		for k: int in 2:
			if pair[k].rebuilt_this_frame:
				rebuilt[k] += 1
	assert_true(worst <= ThreatManager.MAX_MAP_REBUILDS_PER_FRAME, "al più una per fotogramma")
	assert_true(rebuilt[0] >= 10 and rebuilt[1] >= 10, "entrambe aggiornano: %s" % str(rebuilt))


func test_without_the_budget_the_same_two_creatures_do_coincide() -> void:
	# Controllo: senza scaglionamento le due mappe cadono nello stesso fotogramma.
	var pair: Array[CreatureActor] = _two_on_one_level()
	var player: Vector2 = _model.station_position() + Vector2(0.0, 40.0 * 16.0)
	_chase_near(pair[0], player)
	_chase_near(pair[1], player)
	var coincidences: int = 0
	for i: int in 300:
		var both: int = 0
		for actor: CreatureActor in pair:
			actor.rebuild_allowed = true
			actor.advance(DT * 0.5, player, 0.0, DIM, Vector2.ZERO)
			if actor.rebuilt_this_frame:
				both += 1
		if both == 2:
			coincidences += 1
	assert_true(coincidences >= 5, "coincidenze senza budget: %d" % coincidences)


func test_a_deferred_rebuild_happens_in_the_next_frame_not_never() -> void:
	var pair: Array[CreatureActor] = _two_on_one_level()
	var player: Vector2 = _model.station_position() + Vector2(0.0, 40.0 * 16.0)
	_chase_near(pair[0], player)
	_chase_near(pair[1], player)
	var first_frame: Array[int] = [-1, -1]
	for i: int in 20:
		_tm.advance(0.3, player, 0.0, DIM, Vector2.ZERO)
		for k: int in 2:
			if first_frame[k] < 0 and pair[k].rebuilt_this_frame:
				first_frame[k] = i
	assert_eq(first_frame[0], 0, "la prima ricostruisce subito")
	assert_eq(first_frame[1], 1, "la seconda al fotogramma dopo")
