class_name ThreatManager
extends Node2D
## Minaccia multilivello: una creatura per livello, simulata solo sul livello attivo, che può
## seguire il giocatore dal pozzo (TECHNICAL_DESIGN §12; GDD §5.11-5.12; P-41).
##
## Principi: tensione e anticipazione, mai ingiustizia. Il giocatore può sempre evitare la
## minaccia con luce, silenzio o fuga. Una creatura che segue annuncia l'arrivo con un suono
## dal pozzo almeno 2 s prima e compare in ALERT (preavviso allungato); il giocatore, al suo
## arrivo, non trova mai una creatura attiva a meno di `freeze_safe_distance_cells`.
##
## Le interrogazioni del terreno valgono per il livello ATTIVO del `WorldModel`: per questo si
## simulano solo le creature del livello attivo. Le altre sono congelate (nessun movimento);
## al ritorno del giocatore, se sono passati `freeze_settle_time` secondi (o sono troppo vicine
## all'arrivo), una creatura attiva torna dormiente nella propria tana (deterministico, mai
## davanti al giocatore). Nessun RNG né tempo di sistema: ogni scelta è un hash di
## `(seed del mondo, livello, contatore)`.
##
## Formato di `save_state()` (versione 2):
## `{v, trips, actors: [{home, level, lair, cooldown, state}], pending: {actor, origin, target,
## delay, elapsed}}`. Le creature su un livello non attivo si salvano senza `state` e
## ripartono dormienti nella tana. Il vecchio formato (`{v: 1, pos, brain}` di una sola
## creatura) si legge come creatura del livello 0.

## Colpo subito dal giocatore (da una qualunque creatura attiva).
signal hit_player(damage: int)
## Stessi eventi di `CreatureActor.event_raised` più `follower_pending`/`follower_arrived`.
signal event_raised(event: StringName, level: int)
## Suono direzionale da riprodurre alla posizione indicata (`shaft_scrape`, `creature_scrape`,
## `creature_breath`).
signal cue_requested(cue: StringName, world_pos: Vector2, level: int)

const SAVE_VERSION: int = 2
const CUE_SHAFT_SCRAPE: StringName = &"shaft_scrape"
const SALT_PROWL: int = 0x50524F
const SALT_FOLLOW: int = 0x464F4C
const NO_ACTOR: int = -1
## Margine (s) sul ritardo di un seguace salvato: dopo un caricamento restano sempre >= 2 s
## di preavviso prima dell'arrivo.
const LOAD_WARNING_S: float = 2.0
## Distanza (celle) entro cui un'altra creatura attiva «occupa» il pozzo.
const SHAFT_OCCUPIED_CELLS: float = 3.0
## Rango di pericolo degli stati (indice = valore di `CreatureBrain.State`).
const STATE_RANK: Array[int] = [0, 4, 5, 6, 7, 1, 2, 3]

var def: CreatureDef = CreatureDef.ambusher()
var model: WorldModel

var _actors: Array[CreatureActor] = []
var _home_lairs: Array[Vector2i] = []
var _alt_lairs: Array[Vector2i] = []
var _cooldowns: Array[float] = []
var _frozen_at: Array[float] = []
var _clock: float = 0.0
var _trips: int = 0
var _last_player: Vector2 = Vector2.ZERO
var _pending_actor: int = NO_ACTOR
var _pending_origin: int = 0
var _pending_target: int = 0
var _pending_delay: float = 0.0
var _pending_elapsed: float = 0.0
var _pending_cue: float = 0.0
var _pending_hold: float = 0.0


## Rango di pericolo di uno stato: DORMANT 0, RETREAT 1, SEARCH 2, PROWL 3, ALERT 4, CHASE 5,
## TELEGRAPH 6, ATTACK 7.
static func state_rank(state: int) -> int:
	if state < 0 or state >= STATE_RANK.size():
		return 0
	return STATE_RANK[state]


## Crea una creatura per livello del modello (tana deterministica dal layout del livello).
func setup(world_model: WorldModel) -> void:
	for actor: CreatureActor in _actors:
		remove_child(actor)
		actor.free()
	_actors.clear()
	_home_lairs.clear()
	_alt_lairs.clear()
	_cooldowns.clear()
	_frozen_at.clear()
	model = world_model
	_clock = 0.0
	_trips = 0
	_clear_pending()
	for z: int in model.level_count():
		var layout: WorldLayout = model.layout_of(z)
		var home: Vector2i = CreatureActor.lair_for_level(layout)
		_home_lairs.append(home)
		_alt_lairs.append(CreatureActor.lair_for_level(layout, home))
		var actor: CreatureActor = CreatureActor.new()
		add_child(actor)
		actor.setup_for(model, z, home)
		actor.configure_prowl(Rng.hash2(model.world_seed, z, SALT_PROWL))
		actor.hit_player.connect(_on_actor_hit)
		actor.event_raised.connect(_on_actor_event.bind(actor))
		actor.cue_requested.connect(_on_actor_cue.bind(actor))
		_actors.append(actor)
		_cooldowns.append(0.0)
		_frozen_at.append(0.0)
	_update_visibility()


## Creatura del livello 0 (compatibilità con il prototipo a una creatura).
func primary() -> CreatureActor:
	return actor_for_level(0)


## Creatura d'origine del livello `z` (null se non esiste): anche se ha seguito il giocatore
## altrove, resta «quella di z»; `CreatureActor.level` dice dove si trova ora.
func actor_for_level(z: int) -> CreatureActor:
	if z < 0 or z >= _actors.size():
		return null
	return _actors[z]


## Creature che si trovano ora sul livello `z`.
func actors_on_level(z: int) -> Array[CreatureActor]:
	var found: Array[CreatureActor] = []
	for actor: CreatureActor in _actors:
		if actor.level == z:
			found.append(actor)
	return found


## Avanza il tempo astratto (cooldown, seguace in arrivo) e simula le creature del livello
## attivo. `noise` 0..1, `lamp_factor` dall'Energia, `facing` verso cui guarda il giocatore.
func advance(
	delta: float, player_center: Vector2, noise: float, lamp_factor: float, facing: Vector2
) -> void:
	if model == null:
		return
	_clock += delta
	_last_player = player_center
	for i: int in _cooldowns.size():
		_cooldowns[i] = maxf(_cooldowns[i] - delta, 0.0)
	_tick_pending(delta)
	var safe: bool = _in_safe_zone(player_center)
	for actor: CreatureActor in _actors:
		if actor.level == model.level:
			actor.safe_zone = safe
			actor.advance(delta, player_center, noise, lamp_factor, facing)


## Da chiamare dopo `model.set_level(new_level)` quando il giocatore usa il pozzo.
## 1) congela le creature del livello lasciato; 2) annulla un seguace in arrivo se il giocatore
## è tornato indietro; 3) se una creatura del livello lasciato era all'inseguimento vicino al
## pozzo, la mette in arrivo; 4) scongela quelle del nuovo livello (mai attive vicino
## all'arrivo, `player_cell`).
func on_level_changed(old_level: int, new_level: int, player_cell: Vector2i) -> void:
	if model == null or old_level == new_level:
		return
	_trips += 1
	for i: int in _actors.size():
		if _actors[i].level == old_level:
			_frozen_at[i] = _clock
	if _pending_actor != NO_ACTOR and _pending_target != new_level:
		_cancel_pending()
	if _pending_actor == NO_ACTOR:
		_try_create_follower(old_level, new_level)
	var arrival: Vector2 = WorldParams.cell_center(player_cell)
	for i: int in _actors.size():
		if _actors[i].level == new_level and i != _pending_actor:
			_thaw(i, arrival)
	_update_visibility()


## Morte del giocatore: tutte dormienti nelle tane di origine, nessun seguace in arrivo.
func reset() -> void:
	_clear_pending()
	_trips = 0
	for i: int in _actors.size():
		_actors[i].rehome(i, _home_lairs[i])
		_actors[i].safe_zone = false
		_cooldowns[i] = 0.0
		_frozen_at[i] = _clock
	_update_visibility()


## Stato massimo (per rango di pericolo) tra le creature del livello attivo; DORMANT se
## nessuna è attiva. Restituisce un valore di `CreatureBrain.State`.
func strongest_state() -> int:
	var best: int = CreatureBrain.State.DORMANT
	if model == null:
		return best
	for actor: CreatureActor in _actors:
		if actor.level == model.level and state_rank(actor.state) > state_rank(best):
			best = actor.state
	return best


## Vero se una creatura del livello attivo è «in azione»: qualunque stato tranne DORMANT e
## PROWL (la ronda è presenza, non pericolo diretto; non blocca il recupero dell'Energia).
func is_in_action() -> bool:
	if model == null:
		return false
	for actor: CreatureActor in _actors:
		var in_state: bool = actor.state != CreatureBrain.State.DORMANT
		if actor.level == model.level and in_state and actor.state != CreatureBrain.State.PROWL:
			return true
	return false


## Distanza (px) dal giocatore alla creatura più vicina del livello attivo (INF se nessuna).
func nearest_distance_px() -> float:
	var best: float = INF
	if model == null:
		return best
	for actor: CreatureActor in _actors:
		if actor.level == model.level:
			best = minf(best, actor.position.distance_to(_last_player))
	return best


## Vero se una creatura sta per arrivare dal pozzo.
func follower_pending() -> bool:
	return _pending_actor != NO_ACTOR


## Secondi all'arrivo del seguace (-1 se nessuno).
func follower_eta() -> float:
	if _pending_actor == NO_ACTOR:
		return -1.0
	return maxf(_pending_delay - _pending_elapsed, 0.0)


## 0..1: quanto è vicino l'arrivo del seguace (0 se nessuno), per modulare l'intensità
## dell'avviso (i segnali si fanno più frequenti e questo valore sale).
func follower_proximity() -> float:
	if _pending_actor == NO_ACTOR or _pending_delay <= 0.0:
		return 0.0
	return clampf(_pending_elapsed / _pending_delay, 0.0, 1.0)


## Stato serializzabile (solo int, float, String, bool, Array, Dictionary).
func save_state() -> Dictionary:
	var entries: Array = []
	for i: int in _actors.size():
		var actor: CreatureActor = _actors[i]
		var entry: Dictionary = {
			"home": i,
			"level": actor.level,
			"lair": [actor.lair_cell().x, actor.lair_cell().y],
			"cooldown": clampf(_cooldowns[i], 0.0, CreatureBrain.MAX_SAVED_TIMER),
			"state": {},
		}
		if model != null and actor.level == model.level:
			entry["state"] = actor.save_state()
		entries.append(entry)
	var pending: Dictionary = {}
	if _pending_actor != NO_ACTOR:
		pending = {
			"actor": _pending_actor,
			"origin": _pending_origin,
			"target": _pending_target,
			"delay": _pending_delay,
			"elapsed": _pending_elapsed,
		}
	return {"v": SAVE_VERSION, "trips": _trips, "actors": entries, "pending": pending}


## Ripristina lo stato (dopo `setup()` e con le celle scavate già nel modello). Accetta anche il
## vecchio formato di una sola creatura (assegnata al livello 0). Restituisce false, senza
## modificare nulla, se la struttura è malformata; singoli stati di creatura non validi
## lasciano quella creatura dormiente nella tana.
func restore_state(data: Dictionary) -> bool:
	if model == null or _actors.is_empty():
		return false
	if data.has("actors"):
		return _restore_current(data)
	return _restore_legacy(data)


func _restore_legacy(data: Dictionary) -> bool:
	var brain_value: Variant = data.get("brain")
	if not (brain_value is Dictionary):
		return false
	var primary_actor: CreatureActor = _actors[0]
	if primary_actor.level == model.level:
		return primary_actor.restore_state(data)
	# Livello 0 non attivo: si valida solo il cervello; la creatura resta nella tana.
	var probe: CreatureBrain = CreatureBrain.new()
	probe.setup(def, _home_lairs[0])
	return CreatureBrain._int_of(data.get("v")) == 1 and probe.from_dict(brain_value)


func _restore_current(data: Dictionary) -> bool:
	var plan: Dictionary = _parse_save(data)
	if plan.is_empty():
		return false
	var entries: Array = data["actors"]
	_clear_pending()
	_trips = plan["trips"]
	for i: int in _actors.size():
		var entry: Dictionary = entries[i]
		var actor: CreatureActor = _actors[i]
		actor.rehome(plan["levels"][i], plan["lairs"][i])
		_cooldowns[i] = plan["cooldowns"][i]
		_frozen_at[i] = _clock
		var state: Variant = entry.get("state")
		if (
			actor.level == model.level
			and state is Dictionary
			and not (state as Dictionary).is_empty()
		):
			if not actor.restore_state(state):
				actor.send_home()
	if not (plan["pending"] as Dictionary).is_empty():
		_apply_pending(plan["pending"])
	_update_visibility()
	return true


## Valida la struttura del salvataggio senza toccare nulla; dizionario vuoto se malformato.
func _parse_save(data: Dictionary) -> Dictionary:
	var version: Variant = CreatureBrain._int_of(data.get("v"))
	var trips: Variant = CreatureBrain._int_of(data.get("trips"))
	var entries: Variant = data.get("actors")
	var pending: Variant = data.get("pending")
	if version == null or int(version) != SAVE_VERSION or trips == null or int(trips) < 0:
		return {}
	if not (entries is Array) or (entries as Array).size() != _actors.size():
		return {}
	if not (pending is Dictionary):
		return {}
	var levels: Array[int] = []
	var lairs: Array[Vector2i] = []
	var cooldowns: Array[float] = []
	for i: int in _actors.size():
		var parsed: Dictionary = _parse_entry((entries as Array)[i], i)
		if parsed.is_empty():
			return {}
		levels.append(parsed["level"])
		lairs.append(parsed["lair"])
		cooldowns.append(parsed["cooldown"])
	return {
		"trips": mini(int(trips), CreatureBrain.MAX_SAVED_COUNT),
		"levels": levels,
		"lairs": lairs,
		"cooldowns": cooldowns,
		"pending": _parse_pending(pending),
	}


func _parse_entry(entry: Variant, index: int) -> Dictionary:
	if not (entry is Dictionary):
		return {}
	var fields: Dictionary = entry
	var home: Variant = CreatureBrain._int_of(fields.get("home"))
	var level_value: Variant = CreatureBrain._int_of(fields.get("level"))
	var cooldown: Variant = CreatureBrain._timer_of(fields.get("cooldown"))
	var in_range: bool = level_value != null and int(level_value) >= 0
	in_range = in_range and int(level_value) < _actors.size()
	if home == null or int(home) != index or cooldown == null or not in_range:
		return {}
	var cell: Vector2i = _parse_lair(fields.get("lair"))
	var allowed: bool = (
		cell == _home_lairs[int(level_value)] or cell == _alt_lairs[int(level_value)]
	)
	if cell == CreatureActor.NO_LAIR or not allowed:
		return {}
	return {"level": int(level_value), "lair": cell, "cooldown": float(cooldown)}


## Tana salvata `[x, y]` o `CreatureActor.NO_LAIR` se malformata.
func _parse_lair(value: Variant) -> Vector2i:
	if not (value is Array) or (value as Array).size() != 2:
		return CreatureActor.NO_LAIR
	var lair_x: Variant = CreatureBrain._int_of((value as Array)[0])
	var lair_y: Variant = CreatureBrain._int_of((value as Array)[1])
	if lair_x == null or lair_y == null:
		return CreatureActor.NO_LAIR
	return Vector2i(int(lair_x), int(lair_y))


func _parse_pending(pending: Dictionary) -> Dictionary:
	if pending.is_empty():
		return {}
	var actor: Variant = CreatureBrain._int_of(pending.get("actor"))
	var origin: Variant = CreatureBrain._int_of(pending.get("origin"))
	var target: Variant = CreatureBrain._int_of(pending.get("target"))
	var delay: Variant = CreatureBrain._timer_of(pending.get("delay"))
	var elapsed: Variant = CreatureBrain._timer_of(pending.get("elapsed"))
	if actor == null or origin == null or target == null or delay == null or elapsed == null:
		return {}
	var count: int = _actors.size()
	if int(actor) < 0 or int(actor) >= count or int(origin) < 0 or int(origin) >= count:
		return {}
	if int(target) < 0 or int(target) >= count or int(origin) == int(target):
		return {}
	return {
		"actor": int(actor),
		"origin": int(origin),
		"target": int(target),
		"delay": float(delay),
		"elapsed": float(elapsed),
	}


## Riprende un seguace salvato: solo se il giocatore è sul livello di destinazione e la
## creatura è ancora al livello d'origine; il preavviso residuo è almeno `LOAD_WARNING_S`.
func _apply_pending(pending: Dictionary) -> void:
	var index: int = pending["actor"]
	var valid: bool = (
		pending["target"] == model.level
		and _actors[index].level == pending["origin"]
		and _cooldowns[index] <= 0.0
	)
	if not valid:
		return
	_pending_actor = index
	_pending_origin = pending["origin"]
	_pending_target = pending["target"]
	var elapsed: float = float(pending["elapsed"])
	_pending_delay = maxf(float(pending["delay"]), elapsed + LOAD_WARNING_S)
	_pending_delay = minf(_pending_delay, def.follower_delay_max + LOAD_WARNING_S + elapsed)
	_pending_elapsed = elapsed
	_pending_cue = def.follower_cue_interval_end
	_pending_hold = 0.0


func _on_actor_hit(damage: int) -> void:
	hit_player.emit(damage)


func _on_actor_event(event: StringName, actor: CreatureActor) -> void:
	event_raised.emit(event, actor.level)


func _on_actor_cue(cue: StringName, world_pos: Vector2, actor: CreatureActor) -> void:
	cue_requested.emit(cue, world_pos, actor.level)


func _update_visibility() -> void:
	for actor: CreatureActor in _actors:
		actor.visible = model != null and actor.level == model.level


## Vero se il giocatore è nella zona sicura attorno alla stazione (solo livello 0).
func _in_safe_zone(player_center: Vector2) -> bool:
	if model.level != 0:
		return false
	var radius: float = def.station_safe_radius_cells * float(WorldParams.CELL_PX)
	return player_center.distance_to(model.station_position()) < radius


func _clear_pending() -> void:
	_pending_actor = NO_ACTOR
	_pending_elapsed = 0.0
	_pending_delay = 0.0
	_pending_cue = 0.0
	_pending_hold = 0.0


## Il seguace non compare più (il giocatore è tornato indietro): torna dormiente alla tana e
## non può seguire di nuovo prima del cooldown.
func _cancel_pending() -> void:
	var index: int = _pending_actor
	_clear_pending()
	if index == NO_ACTOR:
		return
	_actors[index].send_home()
	_cooldowns[index] = def.follower_cooldown


## Priorità di una creatura per seguire dal pozzo (0 = non segue).
func _follow_rank(actor: CreatureActor, distance_cells: float) -> int:
	if distance_cells > def.follower_trigger_cells:
		return 0
	match actor.state:
		CreatureBrain.State.TELEGRAPH, CreatureBrain.State.ATTACK:
			return 3
		CreatureBrain.State.CHASE:
			return 2
		CreatureBrain.State.ALERT, CreatureBrain.State.SEARCH:
			return 1 if distance_cells <= def.follower_soft_trigger_cells else 0
	return 0


## Sceglie al più un seguace tra le creature del livello lasciato.
func _try_create_follower(old_level: int, new_level: int) -> void:
	var old_layout: WorldLayout = model.layout_of(old_level)
	if old_layout == null or not old_layout.has_shaft():
		return
	var shaft_px: Vector2 = WorldParams.cell_center(old_layout.shaft_cell)
	var best: int = NO_ACTOR
	var best_rank: int = 0
	var best_distance: float = INF
	for i: int in _actors.size():
		var actor: CreatureActor = _actors[i]
		if actor.level != old_level or _cooldowns[i] > 0.0:
			continue
		var distance: float = actor.position.distance_to(shaft_px) / float(WorldParams.CELL_PX)
		var rank: int = _follow_rank(actor, distance)
		if rank > best_rank or (rank == best_rank and rank > 0 and distance < best_distance):
			best = i
			best_rank = rank
			best_distance = distance
	if best == NO_ACTOR:
		return
	var span_ms: int = int(round((def.follower_delay_max - def.follower_delay_min) * 1000.0)) + 1
	var extra: int = Rng.hash3(model.world_seed, old_level, _trips, SALT_FOLLOW) % span_ms
	_pending_actor = best
	_pending_origin = old_level
	_pending_target = new_level
	_pending_delay = def.follower_delay_min + float(extra) / 1000.0
	_pending_elapsed = 0.0
	_pending_cue = def.follower_warn_first
	_pending_hold = 0.0
	event_raised.emit(&"follower_pending", new_level)


## Avanza il seguace in arrivo: segnali dal pozzo sempre più frequenti, poi l'arrivo.
func _tick_pending(delta: float) -> void:
	if _pending_actor == NO_ACTOR:
		return
	_pending_elapsed += delta
	_pending_cue -= delta
	if _pending_cue <= 0.0:
		var shaft: Vector2 = WorldParams.cell_center(model.layout_of(_pending_target).shaft_cell)
		cue_requested.emit(CUE_SHAFT_SCRAPE, shaft, _pending_target)
		var progress: float = follower_proximity()
		_pending_cue = lerpf(
			def.follower_cue_interval_start, def.follower_cue_interval_end, progress
		)
	if _pending_elapsed < _pending_delay:
		return
	if _arrival_blocked(delta):
		return
	_arrive_follower()


## L'arrivo attende (al più `follower_hold_max` s) se il giocatore è fermo sul pozzo o se
## un'altra creatura attiva lo occupa: mai due creature, né una creatura addosso al giocatore,
## senza un ultimo margine.
func _arrival_blocked(delta: float) -> bool:
	var shaft_cell: Vector2i = model.layout_of(_pending_target).shaft_cell
	var shaft: Vector2 = WorldParams.cell_center(shaft_cell)
	var cell_px: float = float(WorldParams.CELL_PX)
	var blocked: bool = _last_player.distance_to(shaft) <= def.follower_player_clear_cells * cell_px
	for i: int in _actors.size():
		var other: CreatureActor = _actors[i]
		var occupying: bool = (
			i != _pending_actor
			and other.level == _pending_target
			and other.state != CreatureBrain.State.DORMANT
			and other.position.distance_to(shaft) <= SHAFT_OCCUPIED_CELLS * cell_px
		)
		blocked = blocked or occupying
	if not blocked:
		return false
	_pending_hold += delta
	return _pending_hold < def.follower_hold_max


func _arrive_follower() -> void:
	var index: int = _pending_actor
	var target: int = _pending_target
	var actor: CreatureActor = _actors[index]
	var lair: Vector2i = _home_lairs[target] if actor.home_level == target else _alt_lairs[target]
	_clear_pending()
	actor.arrive_from_shaft(
		target, lair, model.layout_of(target).shaft_cell, def.follower_arrival_grace
	)
	actor.visible = true
	_cooldowns[index] = def.follower_cooldown
	event_raised.emit(&"follower_arrived", target)


## Scongela una creatura al ritorno del giocatore. Una creatura attiva torna dormiente nella
## tana se è passato abbastanza tempo o se è troppo vicina all'arrivo; altrimenti riprende
## com'era (senza colpi immediati).
func _thaw(index: int, arrival_px: Vector2) -> void:
	var actor: CreatureActor = _actors[index]
	if actor.state == CreatureBrain.State.DORMANT:
		return
	var away: float = _clock - _frozen_at[index]
	var distance: float = actor.position.distance_to(arrival_px) / float(WorldParams.CELL_PX)
	if away >= def.freeze_settle_time or distance < def.freeze_safe_distance_cells:
		actor.send_home()
	else:
		actor.settle_after_freeze()
