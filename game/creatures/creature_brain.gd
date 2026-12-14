class_name CreatureBrain
extends RefCounted
## FSM pura e deterministica della creatura d'imboscata (TECHNICAL_DESIGN §12.3;
## GDD §5.11-5.12; P-41). Nessun RNG, nessun tempo di sistema, nessun nodo.
## Il danno è consegnato solo come evento: la creatura non conosce la Salute.

## PROWL è l'ultimo valore: i valori numerici dei salvataggi precedenti restano validi.
enum State { DORMANT, ALERT, CHASE, TELEGRAPH, ATTACK, RETREAT, SEARCH, PROWL }

## Valore di `move_target_cell` quando non c'è movimento.
const NO_CELL: Vector2i = Vector2i(-2147483648, -2147483648)
## Lato della cella in pixel (come PlayerMotion: 48 px/s = 3 celle/s).
const CELL_PX: float = 16.0
## Tolleranza (px) per considerare raggiunto il centro della tana.
const LAIR_ARRIVAL_PX: float = 2.0
## Oltre questa distanza (in multipli del raggio d'attacco) il telegraph si annulla.
const TELEGRAPH_BREAK_FACTOR: float = 1.5
## Versione del formato di `to_dict()` (la 1 si legge ancora: nessun campo di ronda).
const SAVE_VERSION: int = 2
## Salt degli hash della ronda (seed, indice di ronda, salt).
const SALT_INTERVAL: int = 1
const SALT_STANDOFF: int = 2
const SALT_DWELL: int = 3
const SALT_CUE_FIRST: int = 4
const SALT_CUE_GAP: int = 5
const SALT_CUE_KIND: int = 6
## Segnali sonori emessi come eventi dal cervello (l'attore li trasforma in `cue_requested`).
const EVENT_CUE_SCRAPE: StringName = &"cue_scrape"
const EVENT_CUE_BREATH: StringName = &"cue_breath"
## Limite (s) dei timer salvati: il tempo di stato cresce senza limite in DORMANT, e un
## valore illimitato non deve far rifiutare il salvataggio (regressione M2). Le soglie di
## gioco sono tutte molto più piccole.
const MAX_SAVED_TIMER: float = 600.0
## Limite dei contatori salvati (ronde, segnali).
const MAX_SAVED_COUNT: int = 1000000

var _def: CreatureDef
var _lair_cell: Vector2i = Vector2i.ZERO
var _map: DistanceMap
var _state: State = State.DORMANT
var _state_time: float = 0.0
var _light_time: float = 0.0
var _cooldown: float = 0.0
var _arrival_flag: bool = false
var _creature_pos: Vector2 = Vector2.ZERO
var _prowl_enabled: bool = false
var _prowl_seed: int = 0
## Ronde iniziate finora (indice della prossima = questo valore).
var _prowl_count: int = 0
var _prowl_wait: float = 0.0
var _prowl_reached: bool = false
var _prowl_dwell: float = 0.0
var _prowl_stuck: float = 0.0
var _cue_timer: float = 0.0
var _cue_index: int = 0
## Vero se la ritirata in corso segue una ronda: alla tana la creatura si calma (nessun
## nuovo allarme immediato).
var _retreat_calm: bool = false


## Inizializza la creatura in agguato alla tana.
func setup(def: CreatureDef, lair_cell: Vector2i) -> void:
	_def = def
	_lair_cell = lair_cell
	_state = State.DORMANT
	_state_time = 0.0
	_light_time = 0.0
	_cooldown = 0.0
	_prowl_wait = 0.0
	_prowl_count = 0
	_prowl_reached = false
	_prowl_dwell = 0.0
	_prowl_stuck = 0.0
	_cue_timer = 0.0
	_cue_index = 0
	_retreat_calm = false


## Abilita le ronde: gli intervalli dipendono solo da `(seed_value, indice di ronda)`.
## Senza questa chiamata la creatura resta una pura imboscata (comportamento di M2).
func configure_prowl(seed_value: int) -> void:
	_prowl_enabled = true
	_prowl_seed = seed_value & Rng.MASK32


## Arrivo dal pozzo: la creatura passa in ALERT con un preavviso allungato di `grace` secondi
## (oltre `alert_duration`) e il cooldown d'attacco pieno.
func begin_arrival(grace: float) -> void:
	_enter(State.ALERT)
	_state_time = -maxf(grace, 0.0)
	_light_time = 0.0
	_cooldown = maxf(_cooldown, _def.attack_cooldown)
	_retreat_calm = false
	_prowl_reached = false


## Dopo un congelamento: TELEGRAPH e ATTACK non riprendono (preavviso e cooldown pieni).
func settle_after_freeze() -> void:
	if _state == State.TELEGRAPH or _state == State.ATTACK:
		_enter(State.ALERT)
		_light_time = 0.0
		_cooldown = maxf(_cooldown, _def.attack_cooldown)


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
		"prowl_wait": clampf(_prowl_wait, 0.0, MAX_SAVED_TIMER),
		"prowl_count": clampi(_prowl_count, 0, MAX_SAVED_COUNT),
		"prowl_reached": _prowl_reached,
		"prowl_dwell": clampf(_prowl_dwell, 0.0, MAX_SAVED_TIMER),
		"cue_timer": clampf(_cue_timer, 0.0, MAX_SAVED_TIMER),
		"cue_index": clampi(_cue_index, 0, MAX_SAVED_COUNT),
		"calm": _retreat_calm,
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
	_prowl_wait = parsed["prowl_wait"]
	_prowl_count = parsed["prowl_count"]
	_prowl_reached = parsed["prowl_reached"]
	_prowl_dwell = parsed["prowl_dwell"]
	_cue_timer = parsed["cue_timer"]
	_cue_index = parsed["cue_index"]
	_retreat_calm = parsed["calm"]
	_prowl_stuck = 0.0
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
		and (int(version) == SAVE_VERSION or int(version) == 1)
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
	var result: Dictionary = {
		"state": int(state_value) as State,
		"state_time": float(state_time),
		"light_time": float(light_time),
		"cooldown": float(cooldown),
		"arrival": data["arrival"],
		"prowl_wait": 0.0,
		"prowl_count": 0,
		"prowl_reached": false,
		"prowl_dwell": 0.0,
		"cue_timer": 0.0,
		"cue_index": 0,
		"calm": false,
	}
	if int(version) == 1:
		return result
	return _parse_prowl_fields(data, result)


## Campi di ronda del formato 2: tutti obbligatori e validi, altrimenti dizionario vuoto.
func _parse_prowl_fields(data: Dictionary, result: Dictionary) -> Dictionary:
	var wait: Variant = _timer_of(data.get("prowl_wait"))
	var dwell: Variant = _timer_of(data.get("prowl_dwell"))
	var cue_timer: Variant = _timer_of(data.get("cue_timer"))
	var count: Variant = _int_of(data.get("prowl_count"))
	var cue_index: Variant = _int_of(data.get("cue_index"))
	var flags_ok: bool = (
		typeof(data.get("prowl_reached")) == TYPE_BOOL and typeof(data.get("calm")) == TYPE_BOOL
	)
	if wait == null or dwell == null or cue_timer == null or count == null or cue_index == null:
		return {}
	if not flags_ok or int(count) < 0 or int(cue_index) < 0:
		return {}
	result["prowl_wait"] = float(wait)
	result["prowl_dwell"] = float(dwell)
	result["cue_timer"] = float(cue_timer)
	result["prowl_count"] = mini(int(count), MAX_SAVED_COUNT)
	result["cue_index"] = mini(int(cue_index), MAX_SAVED_COUNT)
	result["prowl_reached"] = data["prowl_reached"]
	result["calm"] = data["calm"]
	return result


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
## light_on_creature (float 0..1), player_has_line_of_sight (bool); facoltativi: lamp_low
## (bool, lampada al minimo), safe_zone (bool, il giocatore è nella zona sicura della base).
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
	var lamp_low: bool = input.get("lamp_low", false)
	var safe_zone: bool = input.get("safe_zone", false)
	var dist: float = creature_pos.distance_to(player_pos) / CELL_PX
	var creature_cell: Vector2i = _cell_of(creature_pos)
	_creature_pos = creature_pos

	_state_time += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	var lit_threshold: float = _def.light_threshold
	if _state == State.PROWL:
		lit_threshold = _def.prowl_light_threshold
	if light >= lit_threshold:
		_light_time += delta
	else:
		_light_time = 0.0

	var stimulus: bool = (
		not safe_zone
		and (
			(noise > 0.0 and dist <= _def.hearing_radius_cells * noise)
			or (has_los and dist <= _def.sight_radius_cells)
		)
	)
	# La base è una zona sicura: nessuna creatura attiva vi resta (si ritira, senza colpire).
	if safe_zone and _is_engaged():
		_start_retreat(events, true)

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
			else:
				_tick_dormant(delta, dist, light, safe_zone, events)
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
		State.PROWL:
			var escalate: bool = _prowl_escalates(dist, noise, has_los, lamp_low, stimulus)
			_tick_prowl(delta, creature_cell, dist, escalate, events, result)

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
	if _retreat_calm:
		# Dopo una ronda (o in zona sicura) la creatura si calma: attenzione, poi sonno.
		_retreat_calm = false
		_enter(State.SEARCH)
	elif dist > _def.lose_interest_distance_cells:
		_enter(State.SEARCH)
	elif _cooldown <= 0.0:
		_enter(State.ALERT)
		events.append(&"alerted")


## Vero per gli stati in cui la creatura è attiva e vicina al giocatore.
func _is_engaged() -> bool:
	return (
		_state == State.ALERT
		or _state == State.CHASE
		or _state == State.TELEGRAPH
		or _state == State.ATTACK
		or _state == State.PROWL
	)


## DORMANT senza stimoli: se le ronde sono abilitate accumula il tempo di attesa (solo con il
## giocatore entro `prowl_trigger_cells`, fuori dalla luce e fuori dalla zona sicura) e, scaduto
## l'intervallo deterministico, parte la ronda (se il giocatore è abbastanza vicino da
## raggiungere con la mappa di distanze).
func _tick_dormant(
	delta: float, dist: float, light: float, safe_zone: bool, events: Array[StringName]
) -> void:
	if not _prowl_enabled or safe_zone or _cooldown > 0.0:
		return
	if dist > _def.prowl_trigger_cells or light >= _def.prowl_light_threshold:
		return
	_prowl_wait += delta
	if _prowl_wait < _prowl_interval(_prowl_count):
		return
	if dist > _def.prowl_start_reach_cells or dist < _def.prowl_start_min_cells:
		return
	_begin_prowl(events)


func _begin_prowl(events: Array[StringName]) -> void:
	_enter(State.PROWL)
	_prowl_count = mini(_prowl_count + 1, MAX_SAVED_COUNT)
	_prowl_wait = 0.0
	_prowl_reached = false
	_prowl_dwell = 0.0
	_prowl_stuck = 0.0
	_cue_timer = _span(
		_hash(_prowl_count - 1, SALT_CUE_FIRST), _def.prowl_cue_first_min, _def.prowl_cue_first_max
	)
	events.append(&"prowl_started")


## Condizioni di escalation PROWL -> ALERT: stimolo normale (rumore/vista entro 8 celle),
## vicinanza, rumore forte vicino, lampada al minimo con la creatura in vista.
func _prowl_escalates(
	dist: float, noise: float, has_los: bool, lamp_low: bool, stimulus: bool
) -> bool:
	if stimulus or dist < _def.prowl_alert_distance_cells:
		return true
	if noise >= _def.prowl_loud_noise and dist <= _def.prowl_noise_radius_cells:
		return true
	return lamp_low and has_los and dist <= _def.prowl_lamp_low_radius_cells


## Ronda: avvicinamento lento lungo il percorso fino alla distanza di osservazione, sosta,
## poi ritirata. Mai TELEGRAPH/ATTACK da qui: l'escalation passa sempre da ALERT.
func _tick_prowl(
	delta: float,
	creature_cell: Vector2i,
	dist: float,
	escalate: bool,
	events: Array[StringName],
	result: Dictionary
) -> void:
	if escalate:
		events.append(&"prowl_ended")
		_enter(State.ALERT)
		events.append(&"alerted")
		return
	if _state_time >= _def.prowl_max_total:
		_start_retreat(events)
		return
	var index: int = maxi(_prowl_count - 1, 0)
	_tick_prowl_cues(delta, index, events)
	var standoff: float = _span(
		_hash(index, SALT_STANDOFF), _def.prowl_standoff_min_cells, _def.prowl_standoff_max_cells
	)
	if _prowl_reached and dist > standoff + _def.prowl_trail_slack_cells:
		_prowl_reached = false
	if not _prowl_reached and dist <= standoff:
		_prowl_reached = true
	if _prowl_reached:
		_prowl_dwell += delta
		var dwell: float = _span(
			_hash(index, SALT_DWELL), _def.prowl_dwell_min, _def.prowl_dwell_max
		)
		if _prowl_dwell >= dwell:
			_start_retreat(events)
		return
	var step: Vector2i = creature_cell
	if _map != null:
		step = _map.next_step(creature_cell)
	if step == creature_cell:
		_prowl_stuck += delta
		if _prowl_stuck >= _def.prowl_no_path_abort:
			_start_retreat(events)
		return
	_prowl_stuck = 0.0
	result["move_target_cell"] = step
	result["speed_cells_per_s"] = _def.prowl_speed


## Segnali sonori direzionali a intervalli irregolari: raschio o respiro (hash).
func _tick_prowl_cues(delta: float, index: int, events: Array[StringName]) -> void:
	_cue_timer -= delta
	if _cue_timer > 0.0:
		return
	var kind: int = _hash(index * 4096 + _cue_index, SALT_CUE_KIND) % 2
	events.append(EVENT_CUE_SCRAPE if kind == 0 else EVENT_CUE_BREATH)
	_cue_index = mini(_cue_index + 1, MAX_SAVED_COUNT)
	_cue_timer = _span(
		_hash(index * 4096 + _cue_index, SALT_CUE_GAP),
		_def.prowl_cue_interval_min,
		_def.prowl_cue_interval_max
	)


## Intervallo (s) di attesa prima della ronda `index`: hash deterministico.
func _prowl_interval(index: int) -> float:
	return _span(_hash(index, SALT_INTERVAL), _def.prowl_interval_min, _def.prowl_interval_max)


func _hash(index: int, salt: int) -> int:
	return Rng.hash2(_prowl_seed, index, salt)


## Valore in [low, high] da un hash (risoluzione 1 ms).
static func _span(hash_value: int, low: float, high: float) -> float:
	return low + float(hash_value % 1001) / 1000.0 * (high - low)


func _tick_search(stimulus: bool, events: Array[StringName]) -> void:
	if stimulus:
		_enter(State.ALERT)
		events.append(&"alerted")
	elif _state_time >= _def.search_time:
		if _at_lair():
			_enter(State.DORMANT)
		else:
			_start_retreat(events)


func _start_retreat(events: Array[StringName], calm: bool = false) -> void:
	if _state == State.PROWL:
		calm = true
		events.append(&"prowl_ended")
	_retreat_calm = calm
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
