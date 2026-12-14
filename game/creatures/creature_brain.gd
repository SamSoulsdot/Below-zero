class_name CreatureBrain
extends RefCounted
## FSM pura e deterministica della creatura d'imboscata (TECHNICAL_DESIGN §12.3;
## GDD §5.11-5.12; P-41). Nessun RNG, nessun tempo di sistema, nessun nodo.
## Il danno è consegnato solo come evento: la creatura non conosce la Salute.

enum State { DORMANT, ALERT, CHASE, TELEGRAPH, ATTACK, RETREAT, SEARCH }

## Valore di `move_target_cell` quando non c'è movimento.
const NO_CELL: Vector2i = Vector2i(-2147483648, -2147483648)
## Lato della cella in pixel (come PlayerMotion: 48 px/s = 3 celle/s).
const CELL_PX: float = 16.0
## Tolleranza (px) per considerare raggiunto il centro della tana.
const LAIR_ARRIVAL_PX: float = 2.0
## Oltre questa distanza (in multipli del raggio d'attacco) il telegraph si annulla.
const TELEGRAPH_BREAK_FACTOR: float = 1.5
## Versione del formato di `to_dict()`.
const SAVE_VERSION: int = 1
## Limite (s) dei timer salvati: il tempo di stato cresce senza limite in DORMANT, e un
## valore illimitato non deve far rifiutare il salvataggio (regressione M2). Le soglie di
## gioco sono tutte molto più piccole.
const MAX_SAVED_TIMER: float = 600.0

var _def: CreatureDef
var _lair_cell: Vector2i = Vector2i.ZERO
var _map: DistanceMap
var _state: State = State.DORMANT
var _state_time: float = 0.0
var _light_time: float = 0.0
var _cooldown: float = 0.0
var _arrival_flag: bool = false
var _creature_pos: Vector2 = Vector2.ZERO


## Inizializza la creatura in agguato alla tana.
func setup(def: CreatureDef, lair_cell: Vector2i) -> void:
	_def = def
	_lair_cell = lair_cell
	_state = State.DORMANT
	_state_time = 0.0
	_light_time = 0.0
	_cooldown = 0.0


## Stato serializzabile (solo int, float, String, bool, Array, Dictionary). Contiene lo stato
## della macchina, i timer (limitati a `MAX_SAVED_TIMER`) e la tana (per riconoscere un
## salvataggio di un altro mondo). La mappa di distanze, la posizione e la definizione sono
## derivate e non si salvano.
func to_dict() -> Dictionary:
	return {
		"v": SAVE_VERSION,
		"state": int(_state),
		"state_time": clampf(_state_time, 0.0, MAX_SAVED_TIMER),
		"light_time": clampf(_light_time, 0.0, MAX_SAVED_TIMER),
		"cooldown": clampf(_cooldown, 0.0, MAX_SAVED_TIMER),
		"arrival": _arrival_flag,
		"lair": [_lair_cell.x, _lair_cell.y],
	}


## Ripristina lo stato da `to_dict()`. Restituisce false, lasciando lo stato invariato, se i
## dati sono malformati (versione sconosciuta, tipi errati, enum fuori intervallo, timer
## negativi o non finiti, tana diversa) o se `setup()` non è stato chiamato. Timer troppo
## grandi vengono limitati. Regola di sicurezza (P-41, margine per il giocatore): una creatura
## salvata in TELEGRAPH o ATTACK riprende in ALERT (preavviso `alert_duration`, poi
## inseguimento e nuovo telegraph completo) con il cooldown d'attacco pieno: nessun colpo
## immediato al caricamento.
func from_dict(data: Dictionary) -> bool:
	if _def == null:
		return false
	var parsed: Dictionary = _parse_save(data)
	if parsed.is_empty():
		return false
	_state = parsed["state"]
	_state_time = parsed["state_time"]
	_light_time = parsed["light_time"]
	_cooldown = parsed["cooldown"]
	_arrival_flag = parsed["arrival"]
	if _state == State.TELEGRAPH or _state == State.ATTACK:
		_enter(State.ALERT)
		_light_time = 0.0
		_cooldown = maxf(_cooldown, _def.attack_cooldown)
	return true


## Valida i dati salvati senza toccare lo stato; dizionario vuoto se malformati.
func _parse_save(data: Dictionary) -> Dictionary:
	var version: Variant = _int_of(data.get("v"))
	var state_value: Variant = _int_of(data.get("state"))
	var state_time: Variant = _timer_of(data.get("state_time"))
	var light_time: Variant = _timer_of(data.get("light_time"))
	var cooldown: Variant = _timer_of(data.get("cooldown"))
	var lair: Variant = data.get("lair")
	var valid: bool = (
		version != null
		and int(version) == SAVE_VERSION
		and state_value != null
		and int(state_value) >= 0
		and int(state_value) < State.size()
		and state_time != null
		and light_time != null
		and cooldown != null
		and typeof(data.get("arrival")) == TYPE_BOOL
		and lair is Array
		and (lair as Array).size() == 2
	)
	if not valid:
		return {}
	var lair_x: Variant = _int_of((lair as Array)[0])
	var lair_y: Variant = _int_of((lair as Array)[1])
	if lair_x == null or lair_y == null:
		return {}
	# Confronto a 64 bit: Vector2i tronca a 32 bit e accetterebbe `lair.x + 2^32`.
	if int(lair_x) != _lair_cell.x or int(lair_y) != _lair_cell.y:
		return {}
	return {
		"state": int(state_value) as State,
		"state_time": float(state_time),
		"light_time": float(light_time),
		"cooldown": float(cooldown),
		"arrival": data["arrival"],
	}


## Mappa di distanze dal giocatore, condivisa e fornita dal chiamante.
func set_distance_map(map: DistanceMap) -> void:
	_map = map


## Stato corrente.
func get_state() -> State:
	return _state


## Cella della tana.
func get_lair_cell() -> Vector2i:
	return _lair_cell


## Un tick. `input`: creature_pos (Vector2 px), player_pos (Vector2 px), noise (float),
## light_on_creature (float 0..1), player_has_line_of_sight (bool).
## Restituisce: state (int), move_target_cell (Vector2i o NO_CELL), speed_cells_per_s (float),
## telegraph_progress (float 0..1), events (Array[StringName]; &"attack_hit" ha anche `damage`).
func tick(delta: float, input: Dictionary) -> Dictionary:
	var events: Array[StringName] = []
	var result: Dictionary = {
		"state": int(_state),
		"move_target_cell": NO_CELL,
		"speed_cells_per_s": 0.0,
		"telegraph_progress": 0.0,
		"events": events,
	}
	var creature_pos: Vector2 = input.get("creature_pos", Vector2.ZERO)
	var player_pos: Vector2 = input.get("player_pos", Vector2.ZERO)
	var noise: float = input.get("noise", 0.0)
	var light: float = input.get("light_on_creature", 0.0)
	var has_los: bool = input.get("player_has_line_of_sight", false)
	var dist: float = creature_pos.distance_to(player_pos) / CELL_PX
	var creature_cell: Vector2i = _cell_of(creature_pos)
	_creature_pos = creature_pos

	_state_time += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	if light >= _def.light_threshold:
		_light_time += delta
	else:
		_light_time = 0.0

	var stimulus: bool = (
		(noise > 0.0 and dist <= _def.hearing_radius_cells * noise)
		or (has_los and dist <= _def.sight_radius_cells)
	)

	# La luce continua forza la ritirata da qualunque stato attivo (tranne DORMANT e RETREAT).
	if (
		_light_time >= _def.light_retreat_time
		and _state != State.DORMANT
		and _state != State.RETREAT
	):
		_start_retreat(events)

	match _state:
		State.DORMANT:
			if stimulus:
				_enter(State.ALERT)
				events.append(&"alerted")
		State.ALERT:
			if _state_time >= _def.alert_duration:
				_enter(State.CHASE)
				events.append(&"chase_started")
		State.CHASE:
			_tick_chase(creature_cell, dist, events, result)
		State.TELEGRAPH:
			_tick_telegraph(dist, events, result)
		State.ATTACK:
			_enter(State.CHASE)
		State.RETREAT:
			_tick_retreat(dist, events, result)
		State.SEARCH:
			_tick_search(stimulus, events)

	result["state"] = int(_state)
	return result


func _tick_chase(
	creature_cell: Vector2i, dist: float, events: Array[StringName], result: Dictionary
) -> void:
	if dist > _def.lose_interest_distance_cells:
		_enter(State.SEARCH)
		events.append(&"lost_player")
		return
	if dist <= _def.attack_range_cells:
		if _cooldown <= 0.0:
			_enter(State.TELEGRAPH)
			events.append(&"telegraph_started")
		return
	if _map == null:
		return
	var step: Vector2i = _map.next_step(creature_cell)
	if step != creature_cell:
		result["move_target_cell"] = step
		result["speed_cells_per_s"] = _def.speed_chase


func _tick_telegraph(dist: float, events: Array[StringName], result: Dictionary) -> void:
	if dist > _def.attack_range_cells * TELEGRAPH_BREAK_FACTOR:
		_enter(State.CHASE)
		return
	if _state_time < _def.telegraph_duration:
		result["telegraph_progress"] = clampf(_state_time / _def.telegraph_duration, 0.0, 1.0)
		return
	result["telegraph_progress"] = 1.0
	_enter(State.ATTACK)
	_cooldown = _def.attack_cooldown
	if dist <= _def.attack_range_cells:
		events.append(&"attack_hit")
		result["damage"] = _def.attack_damage
	else:
		events.append(&"attack_missed")


func _tick_retreat(dist: float, events: Array[StringName], result: Dictionary) -> void:
	if not _at_lair():
		result["move_target_cell"] = _lair_cell
		result["speed_cells_per_s"] = _def.retreat_speed
		return
	if not _arrived_reported():
		events.append(&"returned_to_lair")
	if dist > _def.lose_interest_distance_cells:
		_enter(State.SEARCH)
	elif _cooldown <= 0.0:
		_enter(State.ALERT)
		events.append(&"alerted")


func _tick_search(stimulus: bool, events: Array[StringName]) -> void:
	if stimulus:
		_enter(State.ALERT)
		events.append(&"alerted")
	elif _state_time >= _def.search_time:
		if _at_lair():
			_enter(State.DORMANT)
		else:
			_start_retreat(events)


func _start_retreat(events: Array[StringName]) -> void:
	_enter(State.RETREAT)
	_light_time = 0.0
	_cooldown = maxf(_cooldown, _def.attack_cooldown)
	_arrival_flag = false
	events.append(&"retreat_started")


## Segnala una sola volta l'arrivo alla tana per ogni ritirata.
func _arrived_reported() -> bool:
	if _arrival_flag:
		return true
	_arrival_flag = true
	return false


func _enter(next: State) -> void:
	_state = next
	_state_time = 0.0


## Vero se la creatura è (entro 2 px) al centro della tana.
func _at_lair() -> bool:
	var center: Vector2 = (Vector2(_lair_cell) + Vector2(0.5, 0.5)) * CELL_PX
	return _creature_pos.distance_to(center) <= LAIR_ARRIVAL_PX


## Intero da un valore salvato (int, o float senza parte frazionaria come dopo JSON) o null.
static func _int_of(value: Variant) -> Variant:
	if typeof(value) == TYPE_INT:
		return value
	if typeof(value) == TYPE_FLOAT:
		var number: float = value
		if is_finite(number) and absf(number) < 1.0e9 and number == floorf(number):
			return int(number)
	return null


## Timer da un valore salvato: null se non numerico, non finito o negativo; altrimenti limitato.
static func _timer_of(value: Variant) -> Variant:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return null
	var number: float = value
	if not is_finite(number) or number < 0.0:
		return null
	return minf(number, MAX_SAVED_TIMER)


func _cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / CELL_PX), floori(pos.y / CELL_PX))
