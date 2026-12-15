extends TestCase
## Persistenza della creatura: `CreatureBrain.to_dict/from_dict` (formato 2, il 1 si legge
## ancora) e `CreatureActor.save_state/restore_state` (formato 1).

const DT: float = 0.05
const LAIR: Vector2i = Vector2i(10, 0)
const SEARCH_KEYS: Array[String] = [
	"search_phase", "search_kind", "search_count", "look_time", "search_target"
]

var _def: CreatureDef
var _brain: CreatureBrain


func before_each() -> void:
	_def = CreatureDef.ambusher()
	_brain = _new_brain()


func _new_brain() -> CreatureBrain:
	var brain: CreatureBrain = CreatureBrain.new()
	brain.setup(_def, LAIR)
	return brain


func _px(cell_x: float) -> Vector2:
	return Vector2((cell_x + 0.5) * CreatureBrain.CELL_PX, 8.0)


func _tick(brain: CreatureBrain, player_pos: Vector2) -> Dictionary:
	return (
		brain
		. tick(
			DT,
			{
				"creature_pos": _px(10.0),
				"player_pos": player_pos,
				"noise": 0.0,
				"light_on_creature": 0.0,
				"player_has_line_of_sight": true,
			}
		)
	)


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


func test_round_trip_for_every_machine_state() -> void:
	for state_id: int in CreatureBrain.State.values():
		var source: CreatureBrain = _new_brain()
		source._state = state_id as CreatureBrain.State
		source._state_time = 0.3
		source._light_time = 0.1
		source._cooldown = 1.25
		source._arrival_flag = true
		var data: Dictionary = source.to_dict()
		var target: CreatureBrain = _new_brain()
		assert_true(target.from_dict(data), "stato %d accettato" % state_id)
		var offensive: bool = (
			state_id == CreatureBrain.State.TELEGRAPH or state_id == CreatureBrain.State.ATTACK
		)
		if offensive:
			# Regola di sicurezza: nessun ripristino offensivo.
			assert_eq(target.get_state(), CreatureBrain.State.ALERT, "stato %d" % state_id)
		else:
			assert_eq(target.get_state(), state_id as CreatureBrain.State, "stato %d" % state_id)
			assert_eq(target.to_dict(), data, "round-trip identico, stato %d" % state_id)


func test_restore_during_telegraph_does_not_hit_immediately() -> void:
	# Giocatore adiacente: il telegraph era quasi concluso (0,69 di 0,7 s).
	var source: CreatureBrain = _new_brain()
	source._state = CreatureBrain.State.TELEGRAPH
	source._state_time = _def.telegraph_duration - 0.01
	var data: Dictionary = source.to_dict()
	var target: CreatureBrain = _new_brain()
	assert_true(target.from_dict(data))
	var hits: int = 0
	var elapsed: float = 0.0
	while elapsed < _def.alert_duration + _def.telegraph_duration - DT:
		var out: Dictionary = _tick(target, _px(10.5))
		if (out["events"] as Array).has(&"attack_hit"):
			hits += 1
		elapsed += DT
	assert_eq(hits, 0, "nessun colpo prima del preavviso e di un nuovo telegraph completo")
	assert_true(target._cooldown > 0.0 or target.get_state() != CreatureBrain.State.ATTACK)


func test_restore_during_attack_does_not_hit_immediately() -> void:
	var source: CreatureBrain = _new_brain()
	source._state = CreatureBrain.State.ATTACK
	var target: CreatureBrain = _new_brain()
	assert_true(target.from_dict(source.to_dict()))
	assert_eq(target.get_state(), CreatureBrain.State.ALERT)
	assert_true(target._cooldown >= _def.attack_cooldown, "cooldown d'attacco pieno")
	var out: Dictionary = _tick(target, _px(10.5))
	assert_false((out["events"] as Array).has(&"attack_hit"))
	assert_eq(out["telegraph_progress"], 0.0)


func test_malformed_data_is_rejected_without_changing_the_state() -> void:
	_brain._state = CreatureBrain.State.SEARCH
	_brain._state_time = 2.0
	_brain._cooldown = 0.5
	var before: Dictionary = _brain.to_dict()
	var good: Dictionary = before.duplicate(true)
	var cases: Array[Dictionary] = []
	cases.append({})
	var bad: Dictionary = good.duplicate(true)
	bad["state"] = 99
	cases.append(bad)
	bad = good.duplicate(true)
	bad["state"] = -1
	cases.append(bad)
	bad = good.duplicate(true)
	bad["state"] = "SEARCH"
	cases.append(bad)
	bad = good.duplicate(true)
	bad["state"] = 2.5
	cases.append(bad)
	bad = good.duplicate(true)
	bad["state_time"] = -1.0
	cases.append(bad)
	bad = good.duplicate(true)
	bad["cooldown"] = NAN
	cases.append(bad)
	bad = good.duplicate(true)
	bad["light_time"] = INF
	cases.append(bad)
	bad = good.duplicate(true)
	bad["cooldown"] = "1.0"
	cases.append(bad)
	bad = good.duplicate(true)
	bad["arrival"] = 1
	cases.append(bad)
	bad = good.duplicate(true)
	bad["lair"] = [1, 2, 3]
	cases.append(bad)
	bad = good.duplicate(true)
	bad["lair"] = [0, 0]
	cases.append(bad)
	bad = good.duplicate(true)
	bad["lair"] = "10,0"
	cases.append(bad)
	bad = good.duplicate(true)
	bad.erase("state_time")
	cases.append(bad)
	for i: int in cases.size():
		assert_false(_brain.from_dict(cases[i]), "caso malformato %d" % i)
		assert_eq(_brain.to_dict(), before, "stato invariato, caso %d" % i)


func test_unknown_or_missing_version_is_rejected() -> void:
	var before: Dictionary = _brain.to_dict()
	for version: Variant in [0, 3, 999, "2", 1.5, null]:
		var data: Dictionary = before.duplicate(true)
		data["v"] = version
		assert_false(_brain.from_dict(data), "versione %s" % str(version))
	var without: Dictionary = before.duplicate(true)
	without.erase("v")
	assert_false(_brain.from_dict(without))
	assert_eq(_brain.to_dict(), before)
	var unconfigured: CreatureBrain = CreatureBrain.new()
	assert_false(unconfigured.from_dict(before), "senza setup() non si ripristina")


func test_timers_are_clamped_on_save_and_on_load() -> void:
	# Il tempo di stato cresce senza limite in DORMANT: il salvataggio deve restare valido.
	for i: int in 3:
		_brain._state_time += 1.0e6
	var data: Dictionary = _brain.to_dict()
	assert_eq(data["state_time"], CreatureBrain.MAX_SAVED_TIMER)
	var hostile: Dictionary = data.duplicate(true)
	hostile["state_time"] = 1.0e12
	hostile["cooldown"] = 5.0e9
	hostile["light_time"] = 1.0e30
	var target: CreatureBrain = _new_brain()
	assert_true(target.from_dict(hostile))
	var restored: Dictionary = target.to_dict()
	assert_eq(restored["state_time"], CreatureBrain.MAX_SAVED_TIMER)
	assert_eq(restored["cooldown"], CreatureBrain.MAX_SAVED_TIMER)
	assert_eq(restored["light_time"], CreatureBrain.MAX_SAVED_TIMER)


func test_to_dict_survives_json_and_var_to_str_without_loss() -> void:
	_brain._state = CreatureBrain.State.RETREAT
	_brain._state_time = 1.5
	_brain._light_time = 0.25
	_brain._cooldown = 1.75
	_brain._arrival_flag = true
	var data: Dictionary = _brain.to_dict()
	assert_true(_is_json_safe(data), "solo int, float, String, bool, Array, Dictionary")
	var via_json: Variant = JSON.parse_string(JSON.stringify(data))
	assert_true(via_json is Dictionary)
	var from_json: CreatureBrain = _new_brain()
	assert_true(from_json.from_dict(via_json), "dopo JSON (int diventano float)")
	assert_eq(from_json.to_dict(), data)
	var via_var: Variant = str_to_var(var_to_str(data))
	assert_eq(via_var, data)
	var from_var: CreatureBrain = _new_brain()
	assert_true(from_var.from_dict(via_var))
	assert_eq(from_var.to_dict(), data)


func test_version_1_brain_data_is_still_read_with_no_prowl_state() -> void:
	var legacy: Dictionary = {
		"v": 1,
		"state": int(CreatureBrain.State.SEARCH),
		"state_time": 2.0,
		"light_time": 0.0,
		"cooldown": 0.5,
		"arrival": true,
		"lair": [LAIR.x, LAIR.y],
	}
	assert_true(_brain.from_dict(legacy), "formato 1 accettato")
	assert_eq(_brain.get_state(), CreatureBrain.State.SEARCH)
	var current: Dictionary = _brain.to_dict()
	assert_eq(current["v"], CreatureBrain.SAVE_VERSION)
	assert_eq(current["prowl_count"], 0)
	assert_eq(current["calm"], false)


func test_prowl_fields_round_trip_and_hostile_values_are_rejected() -> void:
	_brain._state = CreatureBrain.State.PROWL
	_brain._prowl_count = 3
	_brain._prowl_wait = 12.5
	_brain._prowl_reached = true
	_brain._prowl_dwell = 4.0
	_brain._cue_timer = 1.5
	_brain._cue_index = 7
	_brain._retreat_calm = true
	var data: Dictionary = _brain.to_dict()
	var parsed: Variant = JSON.parse_string(JSON.stringify(data))
	var target: CreatureBrain = _new_brain()
	assert_true(target.from_dict(parsed), "stato PROWL dopo JSON")
	assert_eq(target.get_state(), CreatureBrain.State.PROWL)
	assert_eq(target.to_dict(), data, "round-trip identico")
	for key: String in ["prowl_wait", "prowl_dwell", "cue_timer"]:
		var bad: Dictionary = data.duplicate(true)
		bad[key] = -1.0
		assert_false(_new_brain().from_dict(bad), "%s negativo" % key)
		bad[key] = NAN
		assert_false(_new_brain().from_dict(bad), "%s NaN" % key)
	for key: String in ["prowl_count", "cue_index"]:
		var bad: Dictionary = data.duplicate(true)
		bad[key] = -3
		assert_false(_new_brain().from_dict(bad), "%s negativo" % key)
		bad[key] = "x"
		assert_false(_new_brain().from_dict(bad), "%s non numerico" % key)
	for key: String in ["prowl_reached", "calm"]:
		var bad: Dictionary = data.duplicate(true)
		bad[key] = 1
		assert_false(_new_brain().from_dict(bad), "%s non booleano" % key)
	var missing: Dictionary = data.duplicate(true)
	missing.erase("calm")
	assert_false(_new_brain().from_dict(missing), "il formato 2 richiede tutti i campi")


func test_search_fields_round_trip_and_survive_json() -> void:
	_brain._state = CreatureBrain.State.SEARCH
	_brain._search_kind = CreatureBrain.KIND_NOISE
	_brain._search_phase = CreatureBrain.PHASE_GO
	_brain._search_target = Vector2i(31, -4)
	_brain._search_count = 6
	_brain._look_time = 2.25
	var data: Dictionary = _brain.to_dict()
	assert_true(_is_json_safe(data))
	assert_eq(data["search_target"], [31, -4])
	var target: CreatureBrain = _new_brain()
	assert_true(target.from_dict(JSON.parse_string(JSON.stringify(data))), "dopo JSON")
	assert_eq(target.to_dict(), data, "round-trip identico")
	assert_eq(target.search_target(), Vector2i(31, -4))
	assert_true(target.wants_search_map(), "riprende il tragitto verso la meta")
	# Senza meta: l'attesa sul posto, e `[]` come «nessuna meta».
	var idle: CreatureBrain = _new_brain()
	idle._state = CreatureBrain.State.SEARCH
	assert_eq(idle.to_dict()["search_target"], [])
	var reloaded: CreatureBrain = _new_brain()
	assert_true(reloaded.from_dict(idle.to_dict()))
	assert_eq(reloaded.search_target(), CreatureBrain.NO_CELL)


func test_a_format_2_save_without_search_fields_still_loads_with_defaults() -> void:
	_brain._state = CreatureBrain.State.SEARCH
	_brain._state_time = 3.0
	var data: Dictionary = _brain.to_dict()
	for key: String in SEARCH_KEYS:
		data.erase(key)
	var target: CreatureBrain = _new_brain()
	assert_true(target.from_dict(data), "salvataggio precedente al ciclo 4")
	assert_eq(target.get_state(), CreatureBrain.State.SEARCH)
	var current: Dictionary = target.to_dict()
	assert_eq(current["search_phase"], CreatureBrain.PHASE_LOOK)
	assert_eq(current["search_kind"], CreatureBrain.KIND_PLAIN)
	assert_eq(current["search_count"], 0)
	assert_eq(current["search_target"], [])
	assert_false(target.wants_search_map())


func test_hostile_search_fields_are_rejected_without_changing_the_state() -> void:
	_brain._state = CreatureBrain.State.SEARCH
	_brain._search_target = Vector2i(5, 5)
	var before: Dictionary = _brain.to_dict()
	var cases: Array[Dictionary] = []
	for entry: Array in [
		["search_phase", 2],
		["search_phase", -1],
		["search_phase", "go"],
		["search_kind", 3],
		["search_kind", 1.5],
		["search_count", -1],
		["search_count", "x"],
		["look_time", -1.0],
		["look_time", NAN],
		["search_target", [1]],
		["search_target", [1, 2, 3]],
		["search_target", "1,2"],
		["search_target", ["a", 2]],
		["search_target", 7],
	]:
		var bad: Dictionary = before.duplicate(true)
		bad[entry[0]] = entry[1]
		cases.append(bad)
	for i: int in cases.size():
		assert_false(_brain.from_dict(cases[i]), "caso malformato %d" % i)
		assert_eq(_brain.to_dict(), before, "stato invariato, caso %d" % i)


func test_a_save_in_a_non_search_state_drops_stale_search_data() -> void:
	var data: Dictionary = _brain.to_dict()
	data["search_phase"] = CreatureBrain.PHASE_GO
	data["search_target"] = [3, 3]
	data["search_kind"] = CreatureBrain.KIND_NOISE
	var target: CreatureBrain = _new_brain()
	assert_true(target.from_dict(data), "dormiente con dati di ricerca superflui")
	var cleaned: Dictionary = target.to_dict()
	assert_eq(cleaned["search_phase"], CreatureBrain.PHASE_LOOK)
	assert_eq(cleaned["search_target"], [])
	assert_false(target.wants_search_map())


# --- Attore -----------------------------------------------------------------


func _new_actor(model: WorldModel) -> CreatureActor:
	var actor: CreatureActor = CreatureActor.new()
	actor.setup(model)
	return actor


func test_actor_round_trip_through_json() -> void:
	var model: WorldModel = WorldModel.new(WorldParams.DEFAULT_SEED)
	var source: CreatureActor = _new_actor(model)
	source.brain._state = CreatureBrain.State.SEARCH
	source.brain._state_time = 2.0
	var data: Dictionary = source.save_state()
	assert_true(_is_json_safe(data))
	var parsed: Variant = JSON.parse_string(JSON.stringify(data))
	var target: CreatureActor = _new_actor(model)
	assert_true(target.restore_state(parsed))
	assert_vec2_almost_eq(target.position, source.position, 0.001)
	assert_eq(target.state, CreatureBrain.State.SEARCH)
	assert_eq(target.brain.get_state(), CreatureBrain.State.SEARCH)
	assert_eq(target.save_state(), data)
	source.free()
	target.free()


func test_actor_restore_in_attack_resumes_non_offensive() -> void:
	var model: WorldModel = WorldModel.new(WorldParams.DEFAULT_SEED)
	var source: CreatureActor = _new_actor(model)
	source.brain._state = CreatureBrain.State.TELEGRAPH
	source.brain._state_time = 0.6
	var target: CreatureActor = _new_actor(model)
	assert_true(target.restore_state(source.save_state()))
	assert_eq(target.state, CreatureBrain.State.ALERT)
	assert_eq(target.telegraph_progress, 0.0)
	source.free()
	target.free()


func test_actor_rejects_malformed_data_without_changes() -> void:
	var model: WorldModel = WorldModel.new(WorldParams.DEFAULT_SEED)
	var actor: CreatureActor = _new_actor(model)
	actor.brain._state = CreatureBrain.State.SEARCH
	var before: Dictionary = actor.save_state()
	var before_pos: Vector2 = actor.position
	var solid: Vector2i = actor.lair_cell()
	while not model.is_solid(solid):
		solid += Vector2i(1, 0)
	var good: Dictionary = before.duplicate(true)
	var cases: Array[Dictionary] = []
	cases.append({})
	var bad: Dictionary = good.duplicate(true)
	bad["v"] = 2
	cases.append(bad)
	bad = good.duplicate(true)
	bad["pos"] = [1.0]
	cases.append(bad)
	bad = good.duplicate(true)
	bad["pos"] = [NAN, 0.0]
	cases.append(bad)
	bad = good.duplicate(true)
	bad["pos"] = ["a", "b"]
	cases.append(bad)
	bad = good.duplicate(true)
	bad["pos"] = [1.0e12, 0.0]
	cases.append(bad)
	bad = good.duplicate(true)
	bad["pos"] = [WorldParams.cell_center(solid).x, WorldParams.cell_center(solid).y]
	cases.append(bad)
	bad = good.duplicate(true)
	bad["brain"] = 5
	cases.append(bad)
	bad = good.duplicate(true)
	(bad["brain"] as Dictionary)["state"] = 77
	cases.append(bad)
	for i: int in cases.size():
		assert_false(actor.restore_state(cases[i]), "caso malformato %d" % i)
		assert_eq(actor.save_state(), before, "stato invariato, caso %d" % i)
		assert_vec2_almost_eq(actor.position, before_pos, 0.001)
	var detached: CreatureActor = CreatureActor.new()
	assert_false(detached.restore_state(before), "senza mondo non si ripristina")
	detached.free()
	actor.free()
