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
const SALT_LOOK: int = 7
const SALT_SEARCH_TIME: int = 8
## Segnali sonori emessi come eventi dal cervello (l'attore li trasforma in `cue_requested`).
const EVENT_CUE_SCRAPE: StringName = &"cue_scrape"
const EVENT_CUE_BREATH: StringName = &"cue_breath"
## Limite (s) dei timer salvati: il tempo di stato cresce senza limite in DORMANT, e un
## valore illimitato non deve far rifiutare il salvataggio (regressione M2). Le soglie di
## gioco sono tutte molto più piccole.
const MAX_SAVED_TIMER: float = 600.0
## Limite dei contatori salvati (ronde, segnali).
const MAX_SAVED_COUNT: int = 1000000
## Fasi della ricerca (SEARCH): attesa sul posto (anche formato 2 senza campi di ricerca) o
## tragitto verso la meta.
const PHASE_LOOK: int = 0
const PHASE_GO: int = 1
## Tipi di ricerca: calma alla tana (comportamento storico), giocatore perso, rumore.
const KIND_PLAIN: int = 0
const KIND_LOST: int = 1
const KIND_NOISE: int = 2
## Attesa massima (s) della mappa verso la meta prima di guardarsi intorno sul posto.
const SEARCH_MAP_WAIT: float = 1.0
## Distanza minima (celle) tra la meta attuale e una nuova sorgente di rumore per ripartire.
const RETARGET_MIN_CELLS: int = 3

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
var _search_map: DistanceMap
var _search_phase: int = PHASE_LOOK
var _search_kind: int = KIND_PLAIN
var _search_target: Vector2i = NO_CELL
var _search_count: int = 0
var _look_time: float = 0.0
var _search_wait: float = 0.0
var _noise_retarget: float = 0.0
var _refuge_time: float = 0.0
## Ultima cella in cui il giocatore è stato percepito (vista o udito): meta della ricerca.
var _last_known: Vector2i = NO_CELL
## Scratch del tick corrente (impostati all'inizio di `tick`).
var _in_refuge: bool = false
var _noise_audible: bool = false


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
	_search_phase = PHASE_LOOK
	_search_kind = KIND_PLAIN
	_search_target = NO_CELL
	_search_count = 0
	_look_time = 0.0
	_search_wait = 0.0
	_noise_retarget = 0.0
	_refuge_time = 0.0
	_last_known = NO_CELL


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
		"search_phase": _search_phase,
		"search_kind": _search_kind,
		"search_count": clampi(_search_count, 0, MAX_SAVED_COUNT),
		"look_time": clampf(_look_time, 0.0, MAX_SAVED_TIMER),
		"search_target": _target_list(),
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
	_search_phase = parsed["search_phase"]
	_search_kind = parsed["search_kind"]
	_search_count = parsed["search_count"]
	_look_time = parsed["look_time"]
	_search_target = parsed["search_target"]
	_prowl_stuck = 0.0
	_search_wait = 0.0
	_noise_retarget = 0.0
	_refuge_time = 0.0
	_last_known = NO_CELL
	_normalize_search()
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
		"search_phase": PHASE_LOOK,
		"search_kind": KIND_PLAIN,
		"search_count": 0,
		"look_time": 0.0,
		"search_target": NO_CELL,
	}
	if int(version) == 1:
		return result
	result = _parse_prowl_fields(data, result)
	if result.is_empty():
		return result
	return _parse_search_fields(data, result)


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


## Campi di ricerca (ciclo 4) del formato 2: tutti OPZIONALI (assenti nei salvataggi più
## vecchi: valori predefiniti), ma se presenti devono essere validi.
func _parse_search_fields(data: Dictionary, result: Dictionary) -> Dictionary:
	if data.has("search_phase"):
		var phase: Variant = _int_of(data["search_phase"])
		if phase == null or int(phase) < PHASE_LOOK or int(phase) > PHASE_GO:
			return {}
		result["search_phase"] = int(phase)
	if data.has("search_kind"):
		var kind: Variant = _int_of(data["search_kind"])
		if kind == null or int(kind) < KIND_PLAIN or int(kind) > KIND_NOISE:
			return {}
		result["search_kind"] = int(kind)
	if data.has("search_count"):
		var count: Variant = _int_of(data["search_count"])
		if count == null or int(count) < 0:
			return {}
		result["search_count"] = mini(int(count), MAX_SAVED_COUNT)
	if data.has("look_time"):
		var look: Variant = _timer_of(data["look_time"])
		if look == null:
			return {}
		result["look_time"] = float(look)
	if data.has("search_target"):
		var target: Variant = _parse_target(data["search_target"])
		if target == null:
			return {}
		result["search_target"] = target
	return result


## Meta salvata `[x, y]` (o `[]` = nessuna) come Vector2i; null se malformata.
static func _parse_target(value: Variant) -> Variant:
	if not (value is Array):
		return null
	var list: Array = value
	if list.is_empty():
		return NO_CELL
	if list.size() != 2:
		return null
	var target_x: Variant = _int_of(list[0])
	var target_y: Variant = _int_of(list[1])
	if target_x == null or target_y == null:
		return null
	return Vector2i(int(target_x), int(target_y))


func _target_list() -> Array:
	if _search_target == NO_CELL:
		return []
	return [_search_target.x, _search_target.y]


## Una ricerca in corso senza meta (o fuori da SEARCH) non può essere in fase di tragitto.
func _normalize_search() -> void:
	if _state != State.SEARCH:
		_search_phase = PHASE_LOOK
		_search_kind = KIND_PLAIN
		_search_target = NO_CELL
	elif _search_target == NO_CELL:
		_search_phase = PHASE_LOOK


## Mappa di distanze dal giocatore, condivisa e fornita dal chiamante.
func set_distance_map(map: DistanceMap) -> void:
	_map = map


## Mappa di distanze verso la meta della ricerca (la ricostruisce il chiamante quando
## `wants_search_map()` è vero e la meta non è quella della mappa). Senza mappa la ricerca si
## svolge sul posto.
func set_search_map(map: DistanceMap) -> void:
	_search_map = map


## Vero se sta andando verso una meta di ricerca (serve la mappa verso `search_target()`).
func wants_search_map() -> bool:
	return _state == State.SEARCH and _search_phase == PHASE_GO and _search_target != NO_CELL


## Meta della ricerca in corso (`NO_CELL` se nessuna).
func search_target() -> Vector2i:
	return _search_target


## Ritirata tranquilla (nessun nuovo allarme alla tana): per una creatura che si trova dove non
## deve stare (es. dentro il raggio di un rifugio appena acceso). Ignorata se dormiente o già
## in ritirata.
func calm_retreat() -> void:
	if _state == State.DORMANT or _state == State.RETREAT:
		return
	var ignored: Array[StringName] = []
	_start_retreat(ignored, true)


## Stato corrente.
func get_state() -> State:
	return _state


## Cella della tana.
func get_lair_cell() -> Vector2i:
	return _lair_cell


## Un tick. `input`: creature_pos (Vector2 px), player_pos (Vector2 px), noise (float),
## light_on_creature (float 0..1), player_has_line_of_sight (bool); facoltativi: lamp_low
## (bool, lampada al minimo), safe_zone (bool, il giocatore è nella zona sicura della base),
## refuge (bool, il giocatore è in un rifugio), creature_facing (Vector2, verso cui guarda la
## creatura: in ricerca la vista è un cono; nullo = nessun cono).
## Restituisce: state (int), move_target_cell (Vector2i o NO_CELL), speed_cells_per_s (float),
## telegraph_progress (float 0..1), look_dir (Vector2, direzione dello sguardo in ricerca, nulla
## altrimenti), events (Array[StringName]; &"attack_hit" ha anche `damage`).
func tick(delta: float, input: Dictionary) -> Dictionary:
	var events: Array[StringName] = []
	var result: Dictionary = {
		"state": int(_state),
		"move_target_cell": NO_CELL,
		"speed_cells_per_s": 0.0,
		"telegraph_progress": 0.0,
		"look_dir": Vector2.ZERO,
		"events": events,
	}
	var creature_pos: Vector2 = input.get("creature_pos", Vector2.ZERO)
	var player_pos: Vector2 = input.get("player_pos", Vector2.ZERO)
	var noise: float = input.get("noise", 0.0)
	var light: float = input.get("light_on_creature", 0.0)
	var has_los: bool = input.get("player_has_line_of_sight", false)
	var lamp_low: bool = input.get("lamp_low", false)
	var safe_zone: bool = input.get("safe_zone", false)
	var refuge: bool = input.get("refuge", false)
	var creature_facing: Vector2 = input.get("creature_facing", Vector2.ZERO)
	var dist: float = creature_pos.distance_to(player_pos) / CELL_PX
	var creature_cell: Vector2i = _cell_of(creature_pos)
	var player_cell: Vector2i = _cell_of(player_pos)
	_creature_pos = creature_pos
	_in_refuge = refuge

	_state_time += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	var lit_threshold: float = _def.light_threshold
	if _state == State.PROWL:
		lit_threshold = _def.prowl_light_threshold
	if light >= lit_threshold:
		_light_time += delta
	else:
		_light_time = 0.0

	# Né base né rifugio: lì il giocatore non viene percepito (nessun cheat altrove: la vista
	# vuole linea libera, distanza e, in ricerca, il cono davanti alla creatura).
	var perceivable: bool = not safe_zone and not refuge
	var hears: bool = noise > 0.0 and dist <= _def.hearing_radius_cells * noise
	var sees: bool = (
		has_los
		and dist <= _def.sight_radius_cells
		and _in_view(creature_pos, player_pos, creature_facing, dist)
	)
	var stimulus: bool = perceivable and (hears or sees)
	_noise_audible = (
		perceivable
		and noise >= _def.investigate_noise_min
		and dist <= _def.investigate_radius_cells * noise
	)
	if perceivable and (hears or (has_los and dist <= _def.lose_interest_distance_cells)):
		_last_known = player_cell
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

	_tick_refuge(delta, refuge, events)

	match _state:
		State.DORMANT:
			if stimulus:
				_enter(State.ALERT)
				events.append(&"alerted")
			elif _noise_audible and _cooldown <= 0.0:
				_begin_search(events, player_cell, KIND_NOISE)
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
			_tick_search(delta, stimulus, creature_cell, player_cell, events, result)
		State.PROWL:
			var escalate: bool = (
				not refuge and _prowl_escalates(dist, noise, has_los, lamp_low, stimulus)
			)
			_tick_prowl(delta, creature_cell, dist, escalate, events, result)

	result["state"] = int(_state)
	return result


func _tick_chase(
	creature_cell: Vector2i, dist: float, events: Array[StringName], result: Dictionary
) -> void:
	if dist > _def.lose_interest_distance_cells:
		_begin_search(events, _last_known, KIND_LOST)
		events.append(&"lost_player")
		return
	if dist <= _def.attack_range_cells:
		if _cooldown <= 0.0 and not _in_refuge:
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
	# In un rifugio nessun colpo: l'attacco in preparazione si annulla subito.
	if _in_refuge or dist > _def.attack_range_cells * TELEGRAPH_BREAK_FACTOR:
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
	if _retreat_calm or _in_refuge:
		# Dopo una ronda (o in zona sicura, o con il giocatore in un rifugio) la creatura si
		# calma: attenzione, poi sonno.
		_retreat_calm = false
		_enter_plain_search()
	elif dist > _def.lose_interest_distance_cells:
		_enter_plain_search()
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


## Ricerca: tragitto cauto verso la meta (ultima posizione nota o sorgente del rumore), attesa
## con giri di testa a tempi deterministici, poi ritorno alla tana. Un indizio (vista nel cono,
## udito) porta sempre a ALERT, mai direttamente a un attacco.
func _tick_search(
	delta: float,
	stimulus: bool,
	creature_cell: Vector2i,
	player_cell: Vector2i,
	events: Array[StringName],
	result: Dictionary
) -> void:
	if stimulus:
		_enter(State.ALERT)
		events.append(&"alerted")
		return
	_noise_retarget = maxf(_noise_retarget - delta, 0.0)
	if _should_retarget(player_cell):
		_begin_search(events, player_cell, KIND_NOISE)
		return
	if _search_phase == PHASE_GO:
		_tick_search_go(delta, creature_cell, result)
		return
	_look_time += delta
	result["look_dir"] = _look_dir()
	if _state_time < _look_duration():
		return
	if _at_lair():
		_enter(State.DORMANT)
	else:
		_start_retreat(events)


## Rumore forte che continua (o nuovo) mentre cerca: la meta si sposta alla nuova sorgente, al
## più ogni `investigate_retarget_interval` e solo se la sorgente dista almeno 3 celle.
func _should_retarget(player_cell: Vector2i) -> bool:
	if not _noise_audible or _noise_retarget > 0.0 or _cooldown > 0.0 or _search_map == null:
		return false
	if _search_target == NO_CELL:
		return true
	var offset: Vector2i = player_cell - _search_target
	return maxi(absi(offset.x), absi(offset.y)) >= RETARGET_MIN_CELLS


func _tick_search_go(delta: float, creature_cell: Vector2i, result: Dictionary) -> void:
	if _state_time >= _def.search_go_max or _search_map == null:
		_begin_look()
		return
	# La mappa è quella della meta solo se la meta ha distanza 0: altrimenti il chiamante la sta
	# ricostruendo (si attende al più `SEARCH_MAP_WAIT`).
	if _search_map.distance_at(_search_target) != 0:
		_search_wait += delta
		if _search_wait >= SEARCH_MAP_WAIT:
			_begin_look()
		return
	var here: int = _search_map.distance_at(creature_cell)
	if here < 0 or here <= 1:
		_begin_look()
		return
	var step: Vector2i = _search_map.next_step(creature_cell)
	if step == creature_cell:
		_begin_look()
		return
	result["move_target_cell"] = step
	result["speed_cells_per_s"] = _def.search_speed


func _begin_look() -> void:
	_search_phase = PHASE_LOOK
	_look_time = 0.0
	_state_time = 0.0


## Avvia una ricerca verso `target` (`NO_CELL` = sul posto). Senza mappa si guarda sul posto.
func _begin_search(events: Array[StringName], target: Vector2i, kind: int) -> void:
	_enter(State.SEARCH)
	_search_count = mini(_search_count + 1, MAX_SAVED_COUNT)
	_search_kind = kind
	_search_target = target
	var can_go: bool = target != NO_CELL and _search_map != null
	_search_phase = PHASE_GO if can_go else PHASE_LOOK
	_look_time = 0.0
	_search_wait = 0.0
	_noise_retarget = _def.investigate_retarget_interval
	if kind == KIND_NOISE:
		events.append(&"investigate_started")


## Attesa «calma» (alla tana dopo una ritirata, comportamento storico): sul posto, durata fissa.
func _enter_plain_search() -> void:
	_enter(State.SEARCH)
	_search_kind = KIND_PLAIN
	_search_phase = PHASE_LOOK
	_search_target = NO_CELL
	_look_time = 0.0


## Durata (s) dell'attesa sul posto: fissa se calma, altrimenti `search_time` per un fattore
## deterministico (hash di seme e contatore di ricerche).
func _look_duration() -> float:
	if _search_kind == KIND_PLAIN:
		return _def.search_time
	var unit: float = float(_hash(_search_count * 64 + 3, SALT_SEARCH_TIME) % 1001) / 1000.0
	return _def.search_time * lerpf(_def.search_time_var_min, _def.search_time_var_max, unit)


## Direzione dello sguardo in attesa: un giro ogni `search_turn_interval`, con angolo iniziale,
## ampiezza (70-119 gradi) e verso deterministici.
func _look_dir() -> Vector2:
	var turn: int = int(_look_time / _def.search_turn_interval)
	var base_index: int = _search_count * 64
	var start: int = _hash(base_index, SALT_LOOK) % 360
	var amplitude: int = 70 + _hash(base_index + 1, SALT_LOOK) % 50
	var direction: int = 1 if _hash(base_index + 2, SALT_LOOK) % 2 == 0 else -1
	return Vector2.from_angle(deg_to_rad(float(start + direction * amplitude * turn)))


## Vero se il giocatore è nel campo visivo. Solo in ricerca (non calma) la vista è un cono
## davanti alla creatura (tranne a distanza ravvicinata); altrove non c'è restrizione.
func _in_view(creature_pos: Vector2, player_pos: Vector2, facing: Vector2, dist: float) -> bool:
	if _state != State.SEARCH or _search_kind == KIND_PLAIN:
		return true
	if dist <= _def.search_view_close_cells:
		return true
	var direction: Vector2 = _look_dir() if _search_phase == PHASE_LOOK else facing
	var to_player: Vector2 = player_pos - creature_pos
	if direction.length_squared() < 0.0001 or to_player.length_squared() < 0.0001:
		return true
	var limit: float = cos(deg_to_rad(_def.search_view_half_angle_deg))
	return to_player.normalized().dot(direction.normalized()) >= limit


## Rifugio: dopo `refuge_lose_interest_time` s in ALERT/CHASE/TELEGRAPH/ATTACK con il giocatore
## in un rifugio la creatura perde interesse (ricerca sul posto, poi ritorno alla tana).
func _tick_refuge(delta: float, refuge: bool, events: Array[StringName]) -> void:
	var active: bool = (
		_state == State.ALERT
		or _state == State.CHASE
		or _state == State.TELEGRAPH
		or _state == State.ATTACK
	)
	if not (refuge and active):
		_refuge_time = 0.0
		return
	_refuge_time += delta
	if _refuge_time < _def.refuge_lose_interest_time:
		return
	_refuge_time = 0.0
	_begin_search(events, NO_CELL, KIND_LOST)
	events.append(&"refuge_lost_interest")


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
	if next != State.SEARCH:
		_search_phase = PHASE_LOOK
		_search_kind = KIND_PLAIN
		_search_target = NO_CELL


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
