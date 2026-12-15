class_name CreatureActor
extends Node2D
## Vista e movimento della creatura da imboscata (GDD §5.11): collega `CreatureBrain` al
## mondo. La creatura non è uccidibile e non è mai obbligatoria: sta in un nascondiglio
## (la camera più vicina oltre `MIN_LAIR_DISTANCE` dalla partenza), reagisce a rumore e a
## vista, annuncia l'attacco (telegraph ≥ 0,5 s) e si ritira alla luce diretta della lampada.
## `narrative_role` resta indefinito (slot N non assegnati). Nessun testo; l'audio
## (suono del preavviso) è di WorldRoot, tramite `event_raised`.

signal hit_player(damage: int)
signal event_raised(event: StringName)
## Segnale sonoro direzionale (raschio o respiro) alla posizione della creatura.
signal cue_requested(cue: StringName, world_pos: Vector2)

## Versione del formato di `save_state()`.
const SAVE_VERSION: int = 1
## Limite (px) di una coordinata salvata: oltre è dato corrotto.
const MAX_COORD_PX: float = 1.0e7
const SPRITE_PATH: String = "res://assets/art/creature.png"
const FRAME_SIZE: Vector2i = Vector2i(32, 32)
const FRAME_ANCHOR: Vector2 = Vector2(16.0, 31.0)
const COLUMNS: int = 6
const AI_INTERVAL: float = 0.1
const MAP_INTERVAL: float = 0.25
const MIN_LAIR_DISTANCE: int = 36
## Distanza minima (celle) tra una tana e il pozzo del proprio livello, e dalla partenza dei
## livelli inferiori: nessuna creatura dorme dove il giocatore arriva.
const MIN_SHAFT_DISTANCE: int = 24
## Distanza minima (celle) tra la tana propria e quella di una creatura ospite.
const MIN_LAIR_SEPARATION: int = 12
## Valore di «nessuna tana da evitare».
const NO_LAIR: Vector2i = Vector2i(-2147483648, -2147483648)
## Oltre questa distanza (px) dal giocatore la mappa di inseguimento non si ricalcola da ferma.
const MAP_RANGE_PX: float = 320.0
## Fuori da questa distanza dal giocatore, una creatura senza via per la tana vi rientra.
const UNSEEN_DISTANCE_PX: float = 224.0
## Raggio (px) della luce della lampada a Energia piena: metà del lato della texture.
const LAMP_RADIUS_PX: float = 160.0
## La luce «diretta» è quella puntata verso la creatura: entro questo semi-cono (coseno ≈ 56°).
## Provvisorio: la lampada disegnata è circolare, la regola di gioco è direzionale (da valutare).
const LIGHT_CONE_DOT: float = 0.55
const ROW_IDLE: int = 0
const ROW_DOWN: int = 1
const ROW_UP: int = 2
const ROW_SIDE: int = 3
const ROW_ACTION: int = 4
## Velocità (1/s) con cui lo sguardo ruota verso la direzione decisa dal cervello.
const LOOK_TURN_RATE: float = 6.0

var def: CreatureDef = CreatureDef.ambusher()
var brain: CreatureBrain = CreatureBrain.new()
var world: WorldModel
var state: int = CreatureBrain.State.DORMANT
var telegraph_progress: float = 0.0
## Livello in cui si trova ora la creatura (diverso da `home_level` se ha seguito il giocatore).
var level: int = 0
## Livello d'origine (tana propria).
var home_level: int = 0
## Vero se il giocatore è nella zona sicura della base (impostato dal `ThreatManager`).
var safe_zone: bool = false
## Vero se il giocatore è dentro un rifugio (impostato dal `ThreatManager`): mai colpi.
var player_in_refuge: bool = false
## Centri (px) dei rifugi del livello attivo e raggio (px) in cui la creatura non entra.
var refuge_centers: PackedVector2Array = PackedVector2Array()
var refuge_keep_out_px: float = 0.0
## Il `ThreatManager` limita a una le ricostruzioni di mappa per fotogramma tra le creature:
## se falso questa creatura rimanda la ricostruzione al fotogramma seguente.
var rebuild_allowed: bool = true
## Vero se in questo `advance` la creatura ha ricostruito una mappa di distanze.
var rebuilt_this_frame: bool = false
## Vero se in questo `advance` avrebbe dovuto ricostruirla ma il budget lo ha impedito: il
## manager le dà la precedenza nel fotogramma seguente.
var rebuild_deferred: bool = false
## Ricostruzioni di mappa eseguite finora (misure e test).
var rebuild_count: int = 0
## Linea di vista sul giocatore all'ultimo tick dell'IA (per la minaccia percepita).
var los_player: bool = false

var _prowl_enabled: bool = false
var _prowl_seed: int = 0
var _lair_map_dirty: bool = false
var _sprite: Sprite2D
var _chase_map: DistanceMap = DistanceMap.new()
var _lair_map: DistanceMap = DistanceMap.new()
var _search_map: DistanceMap = DistanceMap.new()
var _lair_cell: Vector2i
var _ai_clock: float = 0.0
var _map_clock: float = 0.0
var _anim: float = 0.0
var _last_output: Dictionary = {}
var _facing: Vector2 = Vector2.DOWN
var _last_player_distance: float = 0.0


## Nascondiglio deterministico: la camera più vicina alla partenza oltre `MIN_LAIR_DISTANCE`.
static func lair_cell_for(layout: WorldLayout) -> Vector2i:
	var best: Vector2i = layout.waypoints[layout.waypoints.size() - 1]
	var best_distance: int = 1 << 30
	for k: int in range(1, layout.waypoints.size()):
		var offset: Vector2i = layout.waypoints[k] - layout.spawn_cell
		var distance: int = offset.x * offset.x + offset.y * offset.y
		if distance >= MIN_LAIR_DISTANCE * MIN_LAIR_DISTANCE and distance < best_distance:
			best = layout.waypoints[k]
			best_distance = distance
	return best


## Tana di un livello: la camera più vicina alla partenza oltre `MIN_LAIR_DISTANCE` (livello 0)
## o `MIN_SHAFT_DISTANCE` (livelli inferiori), sempre ad almeno `MIN_SHAFT_DISTANCE` dal pozzo
## e, per una creatura ospite, ad almeno `MIN_LAIR_SEPARATION` dalla tana `avoid`. Se nessuna
## camera soddisfa tutto si prende la più lontana da pozzo, partenza e `avoid`. Se nessun
## vincolo del pozzo è violato, il livello 0 dà lo stesso risultato di `lair_cell_for`.
static func lair_for_level(layout: WorldLayout, avoid: Vector2i = NO_LAIR) -> Vector2i:
	var min_start: int = MIN_LAIR_DISTANCE if layout.level == 0 else MIN_SHAFT_DISTANCE
	var best: Vector2i = NO_LAIR
	var best_distance: int = 1 << 30
	var fallback: Vector2i = layout.waypoints[layout.waypoints.size() - 1]
	var fallback_score: int = -1
	for k: int in range(1, layout.waypoints.size()):
		var cell: Vector2i = layout.waypoints[k]
		var from_start: int = _squared(cell - layout.spawn_cell)
		var from_shaft: int = _squared(cell - layout.shaft_cell) if layout.has_shaft() else 1 << 30
		var from_avoid: int = _squared(cell - avoid) if avoid != NO_LAIR else 1 << 30
		var score: int = mini(from_start, mini(from_shaft, from_avoid))
		if score > fallback_score:
			fallback_score = score
			fallback = cell
		var far_enough: bool = (
			from_start >= min_start * min_start
			and from_shaft >= MIN_SHAFT_DISTANCE * MIN_SHAFT_DISTANCE
			and from_avoid >= MIN_LAIR_SEPARATION * MIN_LAIR_SEPARATION
		)
		if far_enough and from_start < best_distance:
			best = cell
			best_distance = from_start
	return best if best != NO_LAIR else fallback


static func _squared(offset: Vector2i) -> int:
	return offset.x * offset.x + offset.y * offset.y


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = load(SPRITE_PATH) as Texture2D
	_sprite.hframes = COLUMNS
	_sprite.vframes = 5
	_sprite.centered = false
	_sprite.offset = -FRAME_ANCHOR
	add_child(_sprite)
	_show(ROW_IDLE, 0, false)


## Collega il mondo e posiziona la creatura nel nascondiglio.
func setup(model: WorldModel) -> void:
	world = model
	level = model.level
	home_level = model.level
	_lair_cell = lair_cell_for(model.layout)
	reset()


## Collega il mondo con tana e livello scelti dal `ThreatManager` (anche se il livello non è
## quello attivo: nessuna interrogazione del terreno finché non lo diventa).
func setup_for(model: WorldModel, home: int, lair: Vector2i) -> void:
	world = model
	level = home
	home_level = home
	_lair_cell = lair
	reset()


## Abilita le ronde (PROWL) con un seed deterministico: vedi `CreatureBrain.configure_prowl`.
func configure_prowl(seed_value: int) -> void:
	_prowl_enabled = true
	_prowl_seed = seed_value
	brain.configure_prowl(seed_value)


## Cambia tana e livello (creatura ospite o ritorno a casa) e la riporta dormiente.
func rehome(new_level: int, lair: Vector2i) -> void:
	level = new_level
	_lair_cell = lair
	reset()


## Torna dormiente nella tana attuale (nessun teletrasporto davanti al giocatore: il chiamante
## garantisce che accada solo fuori dalla vista, su un livello non attivo o al ritorno).
func send_home() -> void:
	reset()


## Arrivo dal pozzo: la creatura compare in `cell` del livello attivo in ALERT, con la tana
## `lair` e un preavviso allungato di `grace` secondi.
func arrive_from_shaft(new_level: int, lair: Vector2i, cell: Vector2i, grace: float) -> void:
	level = new_level
	_lair_cell = lair
	reset()
	position = WorldParams.cell_center(cell)
	brain.begin_arrival(grace)
	state = brain.get_state()
	_map_clock = MAP_INTERVAL


## Dopo un congelamento: nessun colpo immediato (TELEGRAPH/ATTACK ripartono da ALERT).
func settle_after_freeze() -> void:
	brain.settle_after_freeze()
	state = brain.get_state()
	telegraph_progress = 0.0
	_map_clock = MAP_INTERVAL


## Apparizione rara: la creatura (dormiente, non simulata) compare in `spot` rivolta verso
## `toward`; `step_glimpse` la fa poi arretrare. Alla fine il chiamante usa `send_home()`.
func begin_glimpse(spot: Vector2, toward: Vector2) -> void:
	position = spot
	_facing = (toward - spot).normalized()
	_last_output = {}
	_show_facing(0)


## Arretramento di un passo di apparizione lungo `direction` (verso opposto al giocatore), mai in
## roccia né dentro un rifugio.
func step_glimpse(delta: float, direction: Vector2) -> void:
	var step: Vector2 = direction * def.retreat_speed * float(WorldParams.CELL_PX) * delta
	var next: Vector2 = position + step
	if world.is_solid(WorldParams.cell_of_point(next)) or _enters_refuge(next):
		return
	position = next
	_facing = direction
	_anim += delta
	_show_facing(int(_anim * 8.0) % 4)


## Riporta la creatura dormiente nel nascondiglio (partenza, morte del giocatore).
func reset() -> void:
	brain = CreatureBrain.new()
	brain.setup(def, _lair_cell)
	brain.set_distance_map(_chase_map)
	brain.set_search_map(_search_map)
	los_player = false
	if _prowl_enabled:
		brain.configure_prowl(_prowl_seed)
	position = WorldParams.cell_center(_lair_cell)
	state = CreatureBrain.State.DORMANT
	telegraph_progress = 0.0
	_ai_clock = 0.0
	_map_clock = 0.0
	_last_output = {}
	_rebuild_lair_map()


## La mappa della tana usa il terreno del livello ATTIVO: se la creatura è su un altro livello
## si ricostruisce solo quando questo diventa attivo.
func _rebuild_lair_map() -> void:
	if world == null:
		return
	if world.level != level:
		_lair_map_dirty = true
		return
	_lair_map_dirty = false
	_lair_map.rebuild(_is_solid, _lair_cell)


## Stato serializzabile: posizione (px) e stato del cervello. Mappe di distanze, animazione,
## ultimo output e orologi interni sono derivati e non si salvano.
func save_state() -> Dictionary:
	return {
		"v": SAVE_VERSION,
		"pos": [position.x, position.y],
		"brain": brain.to_dict(),
	}


## Ripristina lo stato di `save_state()` (dopo `setup()`). Restituisce false, senza alterare
## nulla, se i dati sono malformati, la posizione non è finita o cade in roccia, o il cervello
## è rifiutato. La regola di ripristino durante telegraph/attacco è in `CreatureBrain.from_dict`:
## la creatura riprende in preavviso, non colpisce subito.
func restore_state(data: Dictionary) -> bool:
	if world == null:
		return false
	var version: Variant = CreatureBrain._int_of(data.get("v"))
	var brain_value: Variant = data.get("brain")
	var new_pos: Variant = _parse_position(data.get("pos"))
	if version == null or int(version) != SAVE_VERSION or new_pos == null:
		return false
	if not (brain_value is Dictionary):
		return false
	var probe: CreatureBrain = CreatureBrain.new()
	probe.setup(def, _lair_cell)
	if not probe.from_dict(brain_value):
		return false
	brain.from_dict(brain_value)
	position = new_pos
	state = brain.get_state()
	telegraph_progress = 0.0
	_last_output = {}
	_ai_clock = 0.0
	# La mappa di inseguimento si ricostruisce al primo `advance`.
	_map_clock = MAP_INTERVAL
	_rebuild_lair_map()
	return true


## Posizione salvata valida (finita, entro `MAX_COORD_PX`, non in roccia) o null.
func _parse_position(value: Variant) -> Variant:
	if not (value is Array) or (value as Array).size() != 2:
		return null
	var coords: Array = value
	for coord: Variant in coords:
		var is_number: bool = typeof(coord) == TYPE_FLOAT or typeof(coord) == TYPE_INT
		if not is_number or not is_finite(float(coord)) or absf(float(coord)) > MAX_COORD_PX:
			return null
	var point: Vector2 = Vector2(float(coords[0]), float(coords[1]))
	if world.is_solid(WorldParams.cell_of_point(point)):
		return null
	return point


func lair_cell() -> Vector2i:
	return _lair_cell


## Quanto la lampada illumina la creatura (0..1): 0 senza linea di vista o fuori dal cono
## verso cui guarda il giocatore (`facing`; vettore nullo = nessuna direzione, luce intorno).
func light_on_creature(player_center: Vector2, lamp_factor: float, facing: Vector2) -> float:
	# La luce di emergenza (Energia 0) serve a vedere, non è un'arma (P-14).
	if lamp_factor <= PlayerStats.LAMP_FACTORS[PlayerStats.LAMP_FACTORS.size() - 1]:
		return 0.0
	var radius: float = LAMP_RADIUS_PX * lamp_factor
	var distance: float = position.distance_to(player_center)
	if distance >= radius or not _line_of_sight(player_center):
		return 0.0
	if facing != Vector2.ZERO and distance > 0.01:
		var toward: Vector2 = (position - player_center) / distance
		if toward.dot(facing.normalized()) < LIGHT_CONE_DOT:
			return 0.0
	return 1.0 - distance / radius


## Avanza la simulazione. `player_center` in px, `noise` 0..1, `lamp_factor` dalla Energia.
func advance(
	delta: float, player_center: Vector2, noise: float, lamp_factor: float, facing: Vector2
) -> void:
	rebuilt_this_frame = false
	rebuild_deferred = false
	if _lair_map_dirty:
		_rebuild_lair_map()
	_ai_clock += delta
	_map_clock += delta
	_last_player_distance = position.distance_to(player_center)
	_sync_search_map()
	if _map_clock >= MAP_INTERVAL:
		if _may_rebuild():
			_map_clock = 0.0
			_refresh_maps(player_center)
		else:
			rebuild_deferred = true
	if _ai_clock >= AI_INTERVAL:
		var step: float = _ai_clock
		_ai_clock = 0.0
		_last_output = brain.tick(step, _brain_input(player_center, noise, lamp_factor, facing))
		_apply_events(_last_output)
		state = _last_output["state"]
		telegraph_progress = _last_output["telegraph_progress"]
	_move(delta)
	_anim += delta
	_animate()


## Vero se in questo fotogramma si può ancora ricostruire una mappa (una per creatura).
func _may_rebuild() -> bool:
	return rebuild_allowed and not rebuilt_this_frame


func _count_rebuild() -> void:
	rebuilt_this_frame = true
	rebuild_count += 1


## Mappe periodiche: in ritirata solo quella della tana (la mappa verso il giocatore non serve),
## altrimenti quella verso il giocatore se la creatura è vicina o attiva.
func _refresh_maps(player_center: Vector2) -> void:
	if state == CreatureBrain.State.RETREAT:
		_lair_map.rebuild(_is_solid, _lair_cell)
		_count_rebuild()
		return
	var near: bool = position.distance_to(player_center) <= MAP_RANGE_PX
	if near or state != CreatureBrain.State.DORMANT:
		_chase_map.rebuild(_is_solid, WorldParams.cell_of_point(player_center))
		_count_rebuild()


## La mappa della ricerca si ricostruisce solo quando cambia la meta.
func _sync_search_map() -> void:
	if not brain.wants_search_map():
		return
	var target: Vector2i = brain.search_target()
	if _search_map.distance_at(target) == 0:
		return
	if not _may_rebuild():
		rebuild_deferred = true
		return
	_search_map.rebuild(_is_solid, target)
	_count_rebuild()


func _brain_input(
	player_center: Vector2, noise: float, lamp_factor: float, facing: Vector2
) -> Dictionary:
	los_player = _line_of_sight(player_center)
	return {
		"creature_pos": position,
		"player_pos": player_center,
		"noise": noise,
		"light_on_creature": light_on_creature(player_center, lamp_factor, facing),
		"player_has_line_of_sight": los_player,
		"lamp_low": lamp_factor <= PlayerStats.LAMP_FACTORS[PlayerStats.LAMP_FACTORS.size() - 1],
		"safe_zone": safe_zone,
		"refuge": player_in_refuge,
		"creature_facing": _facing,
	}


func _apply_events(output: Dictionary) -> void:
	var events: Array = output["events"]
	for event: StringName in events:
		event_raised.emit(event)
		if event == &"attack_hit":
			# Mai un colpo dentro un rifugio (il cervello già non lo prepara: doppia garanzia).
			if not player_in_refuge:
				hit_player.emit(output.get("damage", def.attack_damage))
		elif event == CreatureBrain.EVENT_CUE_SCRAPE:
			cue_requested.emit(&"creature_scrape", position)
		elif event == CreatureBrain.EVENT_CUE_BREATH:
			cue_requested.emit(&"creature_breath", position)
		elif event == &"prowl_started":
			# La mappa verso il giocatore serve subito (era ferma da dormiente).
			_map_clock = MAP_INTERVAL


func _move(delta: float) -> void:
	if _last_output.is_empty():
		return
	var target_cell: Vector2i = _last_output["move_target_cell"]
	var speed: float = _last_output["speed_cells_per_s"]
	if target_cell == CreatureBrain.NO_CELL or speed <= 0.0:
		_turn_to_look(delta)
		return
	var here: Vector2i = WorldParams.cell_of_point(position)
	# Verso la tana si segue il percorso, non la linea retta (le pareti la bloccano).
	if state == CreatureBrain.State.RETREAT and here != _lair_cell:
		var next: Vector2i = _lair_map.next_step(here)
		if next == here:
			# Nessun percorso noto (mappa locale): mai attraversare la roccia.
			_handle_no_path()
			return
		target_cell = next
	var goal: Vector2 = WorldParams.cell_center(target_cell)
	var to_goal: Vector2 = goal - position
	if to_goal.length() > 0.01:
		_facing = to_goal.normalized()
	var new_position: Vector2 = position + to_goal.limit_length(speed * WorldParams.CELL_PX * delta)
	if _enters_refuge(new_position):
		# Un rifugio è invalicabile: la creatura si ferma al bordo (un'eventuale ritirata
		# bloccata e non vista rientra comunque alla tana).
		if state == CreatureBrain.State.RETREAT:
			_handle_no_path()
		return
	position = new_position


## Durante l'attesa in ricerca lo sguardo ruota verso la direzione decisa dal cervello.
func _turn_to_look(delta: float) -> void:
	var look: Vector2 = _last_output.get("look_dir", Vector2.ZERO)
	if look.length_squared() < 0.0001:
		return
	_facing = _facing.slerp(look, minf(delta * LOOK_TURN_RATE, 1.0))


## Vero se `point` è dentro il raggio di un rifugio e più vicino al centro della posizione
## attuale: chi è già dentro (tana o arrivo nel raggio) può solo uscire.
func _enters_refuge(point: Vector2) -> bool:
	for center: Vector2 in refuge_centers:
		var after: float = point.distance_to(center)
		if after < refuge_keep_out_px and after < position.distance_to(center):
			return true
	return false


## Vero se `point` è dentro il raggio di un rifugio.
func in_refuge_zone(point: Vector2) -> bool:
	for center: Vector2 in refuge_centers:
		if point.distance_to(center) < refuge_keep_out_px:
			return true
	return false


## Aggiorna i rifugi del livello attivo. Una creatura attiva che si trova dentro un nuovo raggio
## si ritira (a piedi, mai teletrasportata).
func set_refuges(centers: PackedVector2Array, keep_out_px: float) -> void:
	refuge_centers = centers
	refuge_keep_out_px = keep_out_px
	var inactive: bool = (
		state == CreatureBrain.State.DORMANT or state == CreatureBrain.State.RETREAT
	)
	if not inactive and in_refuge_zone(position):
		brain.calm_retreat()
		state = brain.get_state()


## Senza via per la tana la creatura resta ferma; se il giocatore non la vede, rientra.
func _handle_no_path() -> void:
	if _last_player_distance > UNSEEN_DISTANCE_PX:
		position = WorldParams.cell_center(_lair_cell)


func _animate() -> void:
	if _sprite == null:
		return
	var attacking: bool = state == CreatureBrain.State.TELEGRAPH
	if attacking:
		var frame: int = 0 if telegraph_progress < 0.5 else 1
		_show(ROW_ACTION, frame, false)
		return
	if state == CreatureBrain.State.ATTACK:
		_show(ROW_ACTION, 2 + int(_anim * 8.0) % 2, false)
		return
	var moving: bool = (
		state == CreatureBrain.State.CHASE
		or state == CreatureBrain.State.RETREAT
		or state == CreatureBrain.State.PROWL and _last_output.get("speed_cells_per_s", 0.0) > 0.0
		or state == CreatureBrain.State.SEARCH and _last_output.get("speed_cells_per_s", 0.0) > 0.0
	)
	if not moving and state == CreatureBrain.State.SEARCH:
		_show_facing(0)
		return
	if not moving:
		_show(ROW_IDLE, int(_anim * 1.5) % 2, false)
		return
	_show_facing(int(_anim * 8.0) % 4)


## Riga dello sprite secondo la direzione verso cui guarda la creatura.
func _show_facing(frame_index: int) -> void:
	if absf(_facing.x) > absf(_facing.y):
		_show(ROW_SIDE, frame_index, _facing.x < 0.0)
	elif _facing.y < 0.0:
		_show(ROW_UP, frame_index, false)
	else:
		_show(ROW_DOWN, frame_index, false)


func _show(row: int, column: int, flip: bool) -> void:
	if _sprite == null:
		return
	_sprite.frame = row * COLUMNS + column
	_sprite.flip_h = flip
	var anchor_x: float = FRAME_SIZE.x - 1.0 - FRAME_ANCHOR.x if flip else FRAME_ANCHOR.x
	_sprite.offset = Vector2(-anchor_x, -FRAME_ANCHOR.y)


func _is_solid(cell: Vector2i) -> bool:
	return world.is_solid(cell)


## Linea di vista sulla griglia tra la creatura e un punto.
func _line_of_sight(point: Vector2) -> bool:
	return GridCollision.line_clear(world, position, point)
