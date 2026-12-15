extends TestCase
## Minaccia percepita (`ThreatManager.menace()` e `ThreatMenace`, ciclo 4): liscia, monotona con
## la distanza, dipendente da stato, linea di vista e rifugio; 0 senza creature attive.

const SEED: int = 20261213
const GEN: int = 3
const DT: float = 0.1
const STATES: Array[int] = [
	CreatureBrain.State.ALERT,
	CreatureBrain.State.CHASE,
	CreatureBrain.State.TELEGRAPH,
	CreatureBrain.State.ATTACK,
	CreatureBrain.State.RETREAT,
	CreatureBrain.State.SEARCH,
	CreatureBrain.State.PROWL,
]

var _def: CreatureDef
var _model: WorldModel
var _tm: ThreatManager


func before_each() -> void:
	_def = CreatureDef.ambusher()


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


## La creatura 0 in `state` a `cells` celle dal giocatore (a destra), con linea di vista.
func _place(state: int, cells: float, player: Vector2, los: bool = true) -> void:
	var actor: CreatureActor = _tm.primary()
	actor.position = player + Vector2(cells * 16.0, 0.0)
	actor.brain._state = state as CreatureBrain.State
	actor.state = state
	actor.los_player = los


## Menace subito a regime: salita velocissima, passo minuscolo (l'IA non gira).
func _settled(player: Vector2) -> float:
	_tm.def.menace_rise_rate = 1000.0
	_tm.def.menace_fall_rate = 1000.0
	_tm.advance(0.001, player, 0.0, 0.25, Vector2.ZERO)
	return _tm.menace()


func test_the_pure_function_is_monotone_in_distance_for_every_state() -> void:
	for state: int in STATES:
		var previous: float = 2.0
		var d: float = 0.0
		while d <= 40.0:
			var value: float = ThreatMenace.of_creature(_def, d, state, true, false)
			assert_true(value >= 0.0 and value <= 1.0, "intervallo, stato %d, %.1f" % [state, d])
			assert_true(
				value <= previous + 0.00001, "non cresce con la distanza (stato %d)" % state
			)
			previous = value
			d += 0.5
		assert_true(
			(
				ThreatMenace.of_creature(_def, 1.0, state, true, false)
				> ThreatMenace.of_creature(_def, 30.0, state, true, false)
			),
			"vicino > lontano (stato %d)" % state
		)
		assert_eq(ThreatMenace.of_creature(_def, 40.0, state, true, false), 0.0, "oltre il limite")


func test_the_pure_function_is_smooth() -> void:
	# Nessun salto: tra due distanze a 0,1 celle la differenza resta piccola.
	for state: int in STATES:
		var d: float = 0.0
		var previous: float = ThreatMenace.of_creature(_def, 0.0, state, true, false)
		while d < 40.0:
			d += 0.1
			var value: float = ThreatMenace.of_creature(_def, d, state, true, false)
			assert_true(absf(value - previous) < 0.05, "salto a %.1f (stato %d)" % [d, state])
			previous = value


func test_state_sight_and_refuge_scale_the_menace() -> void:
	var near: float = 4.0
	var chase: float = ThreatMenace.of_creature(_def, near, CreatureBrain.State.CHASE, true, false)
	var alert: float = ThreatMenace.of_creature(_def, near, CreatureBrain.State.ALERT, true, false)
	var prowl: float = ThreatMenace.of_creature(_def, near, CreatureBrain.State.PROWL, true, false)
	var retreat: float = ThreatMenace.of_creature(
		_def, near, CreatureBrain.State.RETREAT, true, false
	)
	assert_true(chase > alert and alert > prowl and prowl > retreat, "ordine di pericolo")
	assert_eq(ThreatMenace.of_creature(_def, near, CreatureBrain.State.DORMANT, true, false), 0.0)
	var blind: float = ThreatMenace.of_creature(_def, near, CreatureBrain.State.CHASE, false, false)
	assert_true(blind < chase and blind > 0.0, "senza vista meno minaccia, non zero")
	var hidden: float = ThreatMenace.of_creature(_def, near, CreatureBrain.State.CHASE, true, true)
	assert_true(hidden < blind, "in un rifugio la minaccia è molto attenuata")
	assert_eq(ThreatMenace.of_creature(_def, near, 99, true, false), 0.0, "stato sconosciuto")
	assert_eq(ThreatMenace.of_creature(_def, near, -1, true, false), 0.0)


func test_no_active_creature_means_zero() -> void:
	_boot()
	assert_eq(_tm.menace(), 0.0, "tutte dormienti")
	_tm.advance(DT, _model.station_position(), 0.0, 1.0, Vector2.ZERO)
	assert_eq(_tm.menace(), 0.0)
	# Una creatura attiva su un altro livello non conta.
	var other: CreatureActor = _tm.actor_for_level(1)
	other.brain._state = CreatureBrain.State.CHASE
	other.state = CreatureBrain.State.CHASE
	assert_eq(_settled(_model.station_position()), 0.0)


func test_menace_grows_as_the_creature_gets_closer() -> void:
	_boot()
	var player: Vector2 = Vector2(100.0, 100.0)
	var values: Array[float] = []
	for cells: float in [30.0, 20.0, 14.0, 9.0, 6.0, 3.0, 1.0]:
		_place(CreatureBrain.State.PROWL, cells, player)
		values.append(_settled(player))
	for i: int in range(1, values.size()):
		assert_true(values[i] >= values[i - 1], "monotona: %s" % str(values))
	assert_true(values[0] < values[values.size() - 1])
	assert_true(values[values.size() - 1] > 0.5)
	for state: int in STATES:
		_place(state, 5.0, player)
		var expected: float = ThreatMenace.of_creature(_tm.def, 5.0, state, true, false)
		assert_almost_eq(_settled(player), expected, 0.0001, "stato %d" % state)


func test_line_of_sight_and_refuge_lower_the_menace() -> void:
	_boot()
	var player: Vector2 = WorldParams.cell_center(_model.layout_of(0).spawn_cell)
	_place(CreatureBrain.State.CHASE, 8.0, player, true)
	var seen: float = _settled(player)
	_place(CreatureBrain.State.CHASE, 8.0, player, false)
	var unseen: float = _settled(player)
	assert_true(unseen < seen)
	_place(CreatureBrain.State.CHASE, 8.0, player, true)
	_tm.set_refuges([_model.layout_of(0).spawn_cell] as Array[Vector2i])
	var sheltered: float = _settled(player)
	assert_true(_tm.player_in_refuge())
	assert_true(sheltered < unseen, "il rifugio attenua più dell'assenza di vista")
	assert_true(sheltered > 0.0, "la presenza si avverte ancora")


## Giocatore su una cella aperta accanto alla tana della creatura 0, che sta nella tana.
func _adjacent_player() -> Vector2:
	var actor: CreatureActor = _tm.primary()
	for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not _model.is_solid(actor.lair_cell() + offset):
			return WorldParams.cell_center(actor.lair_cell() + offset)
	return Vector2.ZERO


func test_the_value_rises_and_falls_gradually_and_never_jumps() -> void:
	_boot()
	var actor: CreatureActor = _tm.primary()
	var player: Vector2 = _adjacent_player()
	assert_true(player != Vector2.ZERO)
	actor.brain._state = CreatureBrain.State.TELEGRAPH
	actor.state = CreatureBrain.State.TELEGRAPH
	var previous: float = 0.0
	for i: int in 40:
		_tm.advance(0.01, player, 0.0, 0.25, Vector2.ZERO)
		var value: float = _tm.menace()
		assert_true(
			value - previous <= _tm.def.menace_rise_rate * 0.01 + 0.00001, "salita limitata"
		)
		previous = value
	assert_true(previous > 0.3 and previous < 1.0, "dopo 0,4 s: %.2f" % previous)
	for i: int in 200:
		_tm.advance(0.01, player, 0.0, 0.25, Vector2.ZERO)
	assert_true(_tm.menace() > 0.99, "a regime con la creatura addosso: %.3f" % _tm.menace())
	# La creatura torna dormiente e il giocatore è lontano: la minaccia scende piano.
	actor.brain._state = CreatureBrain.State.DORMANT
	actor.state = CreatureBrain.State.DORMANT
	var far: Vector2 = player + Vector2(2000.0, 0.0)
	_tm.advance(0.5, far, 0.0, 0.25, Vector2.ZERO)
	var after_half: float = _tm.menace()
	assert_true(after_half < 1.0 and after_half > 0.7, "scende piano: %.2f" % after_half)
	for i: int in 40:
		_tm.advance(0.1, far, 0.0, 0.25, Vector2.ZERO)
	assert_eq(_tm.menace(), 0.0, "torna a zero")


func test_death_and_level_change_clear_the_menace() -> void:
	_boot()
	var player: Vector2 = Vector2(100.0, 100.0)
	_place(CreatureBrain.State.CHASE, 2.0, player)
	assert_true(_settled(player) > 0.5)
	_tm.reset()
	assert_eq(_tm.menace(), 0.0, "dopo la morte")
	_place(CreatureBrain.State.CHASE, 2.0, player)
	assert_true(_settled(player) > 0.5)
	_model.set_level(1)
	_tm.on_level_changed(0, 1, _model.layout_of(1).shaft_cell)
	assert_eq(_tm.menace(), 0.0, "cambio di livello")
