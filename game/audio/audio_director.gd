# gdlint: disable=max-public-methods
class_name AudioDirector
extends Node
## Regia audio minima di M2: bus, pool di player, cache e limitatore (placeholder).
##
## Riproduce gli effetti segnaposto di `SfxSynth` (generati dal codice, Q-21; nessuna
## musica, Q-06 è aperta). Gli stream si pregenerano in `_ready` (`warm_up`), non nel frame.
## Il «suono senza fonte» si AGGIUNGE all'indicatore visivo, non lo sostituisce (C-34).
## Nessuna allocazione per frame: i player sono un pool creato in `_ready`.
##
## Ciclo 4: `tick` programma eventi ambientali brevi scelti per area (`set_area_theme`, seme
## fisso, 6-20 s, posizionali a 6-14 celle) sopra i bed; `set_menace` abbassa il bed (il silenzio
## che anticipa) e ripete `heartbeat` a frequenza crescente (<= 2 Hz). Mai loop nativi del
## motore: i bed e gli eventi sono stream normali.

const BUS_MASTER: StringName = &"Master"
const BUS_SFX: StringName = &"SFX"
const BUS_AMBIENCE: StringName = &"Ambience"
const BUS_MUSIC: StringName = &"Music"
const POOL_SIZE: int = 6
## Attenuazione lineare degli effetti aggressivi con `reduced_effects` (circa -8 dB).
const REDUCED_GAIN: float = 0.4
## Effetti attenuati (non eliminati) quando `reduced_effects` è attivo.
const AGGRESSIVE: Array[StringName] = [
	SfxSynth.PICK,
	SfxSynth.COLLAPSE,
	SfxSynth.HIT_TAKEN,
	SfxSynth.CREATURE_TELEGRAPH,
	SfxSynth.DEATH,
	SfxSynth.WHOOSH,
	SfxSynth.CREATURE_SCRAPE,
	SfxSynth.CREATURE_BREATH,
	SfxSynth.HEARTBEAT,
	SfxSynth.AMB_RUMBLE,
	SfxSynth.AMB_CREAK,
	SfxSynth.AMB_CRACK,
]
## Cue della minaccia ammessi da `play_cue` (sempre posizionali).
const CUES: Array[StringName] = [
	SfxSynth.SHAFT_SCRAPE,
	SfxSynth.CREATURE_SCRAPE,
	SfxSynth.CREATURE_BREATH,
]
## Posizionale 2D dei cue: oltre `CUE_MAX_DISTANCE` px dall'ascoltatore non si sente.
## L'ascoltatore è la `Camera2D` corrente (nessun `AudioListener2D` nel progetto).
const CUE_MAX_DISTANCE: float = 520.0
const CUE_ATTENUATION: float = 1.6
## Valori predefiniti di `AudioStreamPlayer2D`, ripristinati per gli effetti non-cue.
const DEFAULT_MAX_DISTANCE: float = 2000.0
const DEFAULT_ATTENUATION: float = 1.0
## Cross-fade del bed ambientale (secondi) e volume di un bed spento.
const AMBIENCE_FADE_S: float = 0.8
const AMBIENCE_OFF_DB: float = -60.0
## Eventi ambientali: giocatori 2D dedicati (non rubano slot agli effetti), sul bus Ambience.
const EVENT_POOL_SIZE: int = 3
const EVENT_MAX_DISTANCE: float = 420.0
const EVENT_ATTENUATION: float = 1.3
## Volume base degli eventi ambientali (dB) e finestra di silenzio tra due ripetizioni dello stesso.
const EVENT_BASE_DB: float = -3.0
## Transizione tra aree: gli eventi in corso sfumano in `THEME_FADE_OUT_S`, poi si cambia
## tabella e risalgono in `THEME_FADE_IN_S`; nel frattempo nessun evento nuovo.
const THEME_FADE_OUT_S: float = 1.0
const THEME_FADE_IN_S: float = 1.5
## Minima attesa (s) dopo un cambio d'area prima del prossimo evento.
const THEME_MIN_WAIT_S: float = 2.0
## Sopra questa minaccia non partono nuovi eventi ambientali (silenzio che anticipa).
const MENACE_EVENT_CUTOFF: float = 0.5
## Velocità (unità/s) con cui la minaccia smussata sale e scende.
const MENACE_RISE_PER_S: float = 0.8
const MENACE_FALL_PER_S: float = 0.5
## Battito: volume (dB) alla minaccia minima e massima; con `reduced_effects` l'intervallo
## minimo tra due battiti (s).
const HEART_MIN_DB: float = -12.0
const HEART_MAX_DB: float = -2.0
const HEART_REDUCED_INTERVAL_S: float = 0.8
## `tick`: passo massimo accettato (s), contro i salti dopo una pausa.
const MAX_TICK_S: float = 0.25
## Variazione minima del volume dei bed (dB) per riapplicarlo.
const BED_APPLY_EPS_DB: float = 0.05
## Effetti prioritari: a pool pieno rubano il player che suona da più tempo.
const PRIORITY: Array[StringName] = [
	SfxSynth.CREATURE_TELEGRAPH,
	SfxSynth.COLLAPSE_WARNING,
	SfxSynth.HIT_TAKEN,
	SfxSynth.DEATH,
]
## Voci di storico per effetto nel limitatore (>= max `x` delle regole).
const HISTORY_SIZE: int = 3
## Istante «mai» per le voci di storico vuote.
const NEVER_MS: int = -(1 << 40)
## Limitatore: massimo di riproduzioni (x) per finestra in ms (y), per effetto.
const DEFAULT_RULE: Vector2i = Vector2i(3, 400)
const RULES: Dictionary = {
	SfxSynth.STEP: Vector2i(1, 220),
	SfxSynth.PICK: Vector2i(2, 200),
	SfxSynth.LOW_ENERGY: Vector2i(1, 1500),
	SfxSynth.COLLAPSE_WARNING: Vector2i(1, 1200),
	SfxSynth.SHAFT_SCRAPE: Vector2i(1, 800),
	SfxSynth.CREATURE_SCRAPE: Vector2i(1, 800),
	SfxSynth.CREATURE_BREATH: Vector2i(1, 800),
	SfxSynth.LADDER: Vector2i(1, 300),
	SfxSynth.LAND: Vector2i(1, 300),
	SfxSynth.WHOOSH: Vector2i(1, 300),
	SfxSynth.HEARTBEAT: Vector2i(1, 480),
	SfxSynth.TERMINAL_TICK: Vector2i(2, 200),
	SfxSynth.AMB_DRIP: Vector2i(1, 4000),
	SfxSynth.AMB_CRACK: Vector2i(1, 4000),
	SfxSynth.AMB_CREAK: Vector2i(1, 4000),
	SfxSynth.AMB_CHIME: Vector2i(1, 4000),
	SfxSynth.AMB_RUMBLE: Vector2i(1, 4000),
	SfxSynth.AMB_WIND: Vector2i(1, 4000),
}

## Se true, gli effetti aggressivi sono attenuati.
var reduced_effects: bool = false

var _cache: Dictionary = {}
## Storico piatto preallocato: HISTORY_SIZE istanti per id (indice = posizione in ALL_IDS).
var _history: PackedInt64Array = PackedInt64Array()
var _pool: Array[AudioStreamPlayer] = []
var _pool_2d: Array[AudioStreamPlayer2D] = []
var _order: PackedInt64Array = PackedInt64Array()
var _order_2d: PackedInt64Array = PackedInt64Array()
var _counter: int = 0
## Livello del bed ambientale attivo (-1 = nessuno) e relativi player dedicati.
var _ambience_level: int = -1
var _ambience_players: Array[AudioStreamPlayer] = []
var _ambience_tween: Tween = null
## Volume (dB) della dissolvenza di ciascun bed e riduzione per la minaccia (<= 0), sommati.
var _bed_fade_db: PackedFloat32Array = PackedFloat32Array()
var _bed_duck_db: float = 0.0
## Eventi ambientali: tema richiesto, tema in uso, mescola (0..1) della transizione.
var _theme: int = AreaTheme.NATURAL
var _active_theme: int = AreaTheme.NATURAL
var _theme_mix: float = 1.0
var _applied_mix: float = 1.0
var _event_players: Array[AudioStreamPlayer2D] = []
var _event_base_db: PackedFloat32Array = PackedFloat32Array()
var _ambient_seed: int = AmbientScheduler.DEFAULT_SEED
var _event_index: int = 0
var _event_timer: float = 0.0
## Minaccia richiesta e smussata; battito.
var _menace_target: float = 0.0
var _menace: float = 0.0
var _heart_timer: float = 0.0
## Orologio del direttore (s), avanzato solo da `tick`: rende deterministico lo scheduling.
var _clock_s: float = 0.0
## Contatori per i test: eventi ambientali e battiti effettivamente avviati.
var _events_started: int = 0
var _heartbeats_started: int = 0
var _last_event_id: StringName = &""
var _last_event_position: Vector2 = Vector2.ZERO


func _init() -> void:
	_history.resize(SfxSynth.ALL_IDS.size() * HISTORY_SIZE)
	_history.fill(NEVER_MS)
	_order.resize(POOL_SIZE)
	_order_2d.resize(POOL_SIZE)
	_bed_fade_db.resize(2)
	_bed_fade_db.fill(AMBIENCE_OFF_DB)
	_event_timer = AmbientScheduler.delay_s(_ambient_seed, 0)


func _ready() -> void:
	ensure_buses()
	for i: int in POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_pool.append(player)
		var player_2d: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		add_child(player_2d)
		_pool_2d.append(player_2d)
	for bed: StringName in [SfxSynth.AMBIENCE_UPPER, SfxSynth.AMBIENCE_LOWER]:
		var ambience_player: AudioStreamPlayer = AudioStreamPlayer.new()
		ambience_player.bus = BUS_AMBIENCE
		ambience_player.volume_db = AMBIENCE_OFF_DB
		add_child(ambience_player)
		# Nessun loop del motore: alla fine dello stream (dissolvenze incluse) si rilancia.
		ambience_player.finished.connect(_on_bed_finished.bind(_ambience_players.size()))
		_ambience_players.append(ambience_player)
	for i: int in EVENT_POOL_SIZE:
		var event_player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		event_player.bus = BUS_AMBIENCE
		event_player.max_distance = EVENT_MAX_DISTANCE
		event_player.attenuation = EVENT_ATTENUATION
		event_player.panning_strength = 1.0
		add_child(event_player)
		_event_players.append(event_player)
	_event_base_db.resize(EVENT_POOL_SIZE)
	_event_base_db.fill(EVENT_BASE_DB)
	warm_up()
	if _ambience_level != -1:
		var wanted: int = _ambience_level
		_ambience_level = -1
		set_ambience(wanted)


## Genera e mette in cache tutti gli stream (idempotente).
func warm_up() -> void:
	for id: StringName in SfxSynth.ALL_IDS:
		get_stream(id)


## True se lo stream dell'effetto è già in cache.
func is_cached(id: StringName) -> bool:
	return _cache.has(id)


## Crea i bus SFX, Ambience e Music (verso Master) se mancano; idempotente.
## Music: oggi non c'è musica (Q-06 aperta); il bus e il cursore esistono comunque (C-34).
static func ensure_buses() -> void:
	for bus_name: StringName in [BUS_SFX, BUS_AMBIENCE, BUS_MUSIC]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var index: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, BUS_MASTER)


## Applica i tre volumi: Master, Music ed effetti (SFX e Ambience insieme); 0 = muto.
static func apply_volumes(settings: GameSettings) -> void:
	ensure_buses()
	set_bus_volume_linear(BUS_MASTER, settings.master_volume)
	set_bus_volume_linear(BUS_MUSIC, settings.music_volume)
	set_bus_volume_linear(BUS_SFX, settings.effects_volume)
	set_bus_volume_linear(BUS_AMBIENCE, settings.effects_volume)


## Volume lineare 0–1 di un bus (clamp); 0 = muto. False se il bus non esiste.
static func set_bus_volume_linear(bus: StringName, value: float) -> bool:
	var index: int = AudioServer.get_bus_index(bus)
	if index == -1:
		return false
	var clamped: float = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_mute(index, clamped <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(clamped, 0.0001)))
	return true


## Guadagno lineare applicato all'effetto, tenuto conto di `reduced_effects`.
func gain_for(id: StringName) -> float:
	if reduced_effects and AGGRESSIVE.has(id):
		return REDUCED_GAIN
	return 1.0


## Picco effettivo (lineare) con cui l'effetto suona.
func effective_peak(id: StringName) -> float:
	return SfxSynth.peak_of(id) * gain_for(id)


## Stream dell'effetto, generato alla prima richiesta e poi in cache; null se ignoto.
func get_stream(id: StringName) -> AudioStreamWAV:
	if not SfxSynth.has_effect(id):
		return null
	if not _cache.has(id):
		_cache[id] = SfxSynth.build(id)
	return _cache[id] as AudioStreamWAV


## Limitatore di ripetizioni: true (e registra l'istante) se l'effetto può suonare ora.
## Nessuna allocazione: ring buffer piatto preallocato. False per id ignoto.
func allow_at(id: StringName, now_ms: int) -> bool:
	var idx: int = SfxSynth.ALL_IDS.find(id)
	if idx == -1:
		return false
	var rule: Vector2i = RULES.get(id, DEFAULT_RULE) as Vector2i
	var base: int = idx * HISTORY_SIZE
	var active: int = 0
	var oldest: int = base
	for k: int in HISTORY_SIZE:
		var t: int = _history[base + k]
		if now_ms - t < rule.y:
			active += 1
		if t < _history[oldest]:
			oldest = base + k
	if active >= rule.x:
		return false
	_history[oldest] = now_ms
	return true


## Riproduce l'effetto `id`. Con `position` (Vector2, pixel di mondo) è posizionale.
## Ritorna false se ignoto, limitato o senza player liberi (silenzio, mai errore).
func play(id: StringName, position: Variant = null) -> bool:
	if get_stream(id) == null or not is_inside_tree() or SfxSynth.is_bed(id):
		return false
	if not allow_at(id, Time.get_ticks_msec()):
		return false
	return _start(id, position, 0.0)


## Avvia l'effetto (già ammesso dal limitatore) su un player del pool; `extra_db` si somma al
## guadagno dell'effetto. False se non c'è un player libero.
func _start(id: StringName, position: Variant, extra_db: float) -> bool:
	var stream: AudioStreamWAV = get_stream(id)
	var bus_name: StringName = BUS_AMBIENCE if id == SfxSynth.SOURCELESS else BUS_SFX
	var db: float = linear_to_db(gain_for(id)) + extra_db
	var priority: bool = PRIORITY.has(id)
	_counter += 1
	if position is Vector2:
		var slot_2d: int = _slot_2d(priority)
		if slot_2d == -1:
			return false
		var player_2d: AudioStreamPlayer2D = _pool_2d[slot_2d]
		_order_2d[slot_2d] = _counter
		player_2d.stream = stream
		player_2d.bus = bus_name
		player_2d.volume_db = db
		var is_cue: bool = CUES.has(id)
		player_2d.max_distance = CUE_MAX_DISTANCE if is_cue else DEFAULT_MAX_DISTANCE
		player_2d.attenuation = CUE_ATTENUATION if is_cue else DEFAULT_ATTENUATION
		player_2d.panning_strength = 1.0
		player_2d.global_position = position as Vector2
		player_2d.play()
		return true
	var slot: int = _slot_1d(priority)
	if slot == -1:
		return false
	var player: AudioStreamPlayer = _pool[slot]
	_order[slot] = _counter
	player.stream = stream
	player.bus = bus_name
	player.volume_db = db
	player.play()
	return true


## Cue della minaccia (`shaft_scrape`, `creature_scrape`, `creature_breath`) alla
## posizione di mondo `position` (px): posizionale con attenuazione e pan, max 1 ogni 0,8 s
## per cue. False per ID non ammessi, limitati o senza player (silenzio, mai errore).
func play_cue(cue: StringName, position: Vector2) -> bool:
	if not CUES.has(cue):
		return false
	return play(cue, position)


## Imposta il bed ambientale del livello (0 = superiore, >= 1 = inferiore) con cross-fade
## di `AMBIENCE_FADE_S`. Idempotente. Il bed resta con `reduced_effects`; il volume
## utente passa dal bus `Ambience` (`apply_volumes`). Prima di `_ready` memorizza solo il livello.
func set_ambience(level: int) -> void:
	var wanted: int = 0 if level <= 0 else 1
	if wanted == _ambience_level:
		return
	_ambience_level = wanted
	if _ambience_players.size() != 2 or not is_inside_tree():
		return
	if _ambience_tween != null and _ambience_tween.is_valid():
		_ambience_tween.kill()
	_ambience_tween = create_tween().set_parallel(true)
	for i: int in 2:
		var player: AudioStreamPlayer = _ambience_players[i]
		if i == wanted:
			if not player.playing:
				player.stream = get_stream(
					SfxSynth.AMBIENCE_LOWER if i == 1 else SfxSynth.AMBIENCE_UPPER
				)
				_set_bed_fade(AMBIENCE_OFF_DB, i)
				player.play()
			_ambience_tween.tween_method(
				_set_bed_fade.bind(i), _bed_fade_db[i], 0.0, AMBIENCE_FADE_S
			)
		elif player.playing:
			_ambience_tween.tween_method(
				_set_bed_fade.bind(i), _bed_fade_db[i], AMBIENCE_OFF_DB, AMBIENCE_FADE_S
			)
	_ambience_tween.finished.connect(_stop_silent_beds)


## Livello del bed ambientale richiesto (-1 = nessuno).
func ambience_level() -> int:
	return _ambience_level


## True se il bed del livello `level` (0/1) sta suonando.
func is_ambience_playing(level: int) -> bool:
	if level < 0 or level >= _ambience_players.size():
		return false
	return _ambience_players[level].playing


## Tema d'area (`AreaTheme`: 0 naturale, 1 servizio, 2 cristallo, 3 frattura) che sceglie gli
## eventi ambientali. Il cambio è dolce: gli eventi in corso sfumano e gli altri partono dopo la
## transizione; nessuno scatto. Valori fuori intervallo sono limitati.
func set_area_theme(theme: int) -> void:
	_theme = clampi(theme, 0, AreaTheme.COUNT - 1)


## Tema d'area richiesto.
func area_theme() -> int:
	return _theme


## Minaccia percepita (0..1, da `ThreatManager.menace()`). Sopra `DUCK_THRESHOLD` il bed si
## abbassa; sopra `HEART_THRESHOLD` parte il battito con frequenza crescente (<= 2 Hz); sopra
## `MENACE_EVENT_CUTOFF` gli eventi ambientali tacciono. A 0 si torna al normale con dissolvenza.
func set_menace(value: float) -> void:
	_menace_target = clampf(value, 0.0, 1.0)


## Minaccia smussata attualmente applicata (0..1).
func menace() -> float:
	return _menace


## Da chiamare ogni frame dal mondo: avanza minaccia, transizione d'area, eventi ambientali e
## battito. Nessuna allocazione; al più un evento e un battito per chiamata.
func tick(delta: float, player_pos: Vector2) -> void:
	if _event_players.is_empty() or not is_inside_tree():
		return
	var dt: float = clampf(delta, 0.0, MAX_TICK_S)
	_clock_s += dt
	_update_menace(dt)
	_update_theme_mix(dt)
	_update_events(dt, player_pos)
	_update_heartbeat(dt)


func _update_menace(dt: float) -> void:
	var step: float = (MENACE_RISE_PER_S if _menace_target > _menace else MENACE_FALL_PER_S) * dt
	_menace = move_toward(_menace, _menace_target, step)
	var duck: float = AmbientScheduler.bed_duck_db(_menace)
	if absf(duck - _bed_duck_db) >= BED_APPLY_EPS_DB or (duck == 0.0 and _bed_duck_db != 0.0):
		_bed_duck_db = duck
		_apply_bed_volumes()


func _update_theme_mix(dt: float) -> void:
	if _active_theme != _theme:
		_theme_mix = move_toward(_theme_mix, 0.0, dt / THEME_FADE_OUT_S)
		if _theme_mix <= 0.0:
			_active_theme = _theme
			_event_timer = maxf(_event_timer, THEME_MIN_WAIT_S)
	else:
		_theme_mix = move_toward(_theme_mix, 1.0, dt / THEME_FADE_IN_S)
	if _theme_mix != _applied_mix:
		_applied_mix = _theme_mix
		_apply_event_volumes()


func _update_events(dt: float, player_pos: Vector2) -> void:
	_event_timer -= dt
	if _event_timer > 0.0:
		return
	if _active_theme != _theme or _menace > MENACE_EVENT_CUTOFF:
		_event_timer = 0.0
		return
	var id: StringName = AmbientScheduler.event_id(_ambient_seed, _active_theme, _event_index)
	var offset: Vector2 = AmbientScheduler.offset_px(_ambient_seed, _event_index)
	var pitch: float = AmbientScheduler.pitch_for(_ambient_seed, _event_index, id)
	_start_event(id, player_pos + offset, pitch)
	_event_index += 1
	_event_timer = AmbientScheduler.delay_s(_ambient_seed, _event_index)


## Avvia un evento ambientale su un player dedicato libero (se c'è) e se il limitatore lo ammette.
func _start_event(id: StringName, position: Vector2, pitch: float) -> bool:
	var slot: int = -1
	for i: int in _event_players.size():
		if not _event_players[i].playing:
			slot = i
			break
	if slot == -1 or not allow_at(id, int(_clock_s * 1000.0)):
		return false
	var player: AudioStreamPlayer2D = _event_players[slot]
	_event_base_db[slot] = EVENT_BASE_DB + linear_to_db(gain_for(id))
	player.stream = get_stream(id)
	player.pitch_scale = pitch
	player.global_position = position
	player.volume_db = _event_base_db[slot] + linear_to_db(maxf(_theme_mix, 0.001))
	player.play()
	_events_started += 1
	_last_event_id = id
	_last_event_position = position
	return true


func _update_heartbeat(dt: float) -> void:
	if _menace <= AmbientScheduler.HEART_THRESHOLD:
		_heart_timer = 0.3
		return
	_heart_timer -= dt
	if _heart_timer > 0.0:
		return
	var interval: float = AmbientScheduler.heartbeat_interval(_menace)
	if reduced_effects:
		interval = maxf(interval, HEART_REDUCED_INTERVAL_S)
	_heart_timer = interval
	var level: float = clampf(
		(_menace - AmbientScheduler.HEART_THRESHOLD) / (1.0 - AmbientScheduler.HEART_THRESHOLD),
		0.0,
		1.0
	)
	if allow_at(SfxSynth.HEARTBEAT, int(_clock_s * 1000.0)):
		_start(SfxSynth.HEARTBEAT, null, lerpf(HEART_MIN_DB, HEART_MAX_DB, level))
		_heartbeats_started += 1


func _apply_event_volumes() -> void:
	var mix_db: float = linear_to_db(maxf(_theme_mix, 0.001))
	for i: int in _event_players.size():
		_event_players[i].volume_db = _event_base_db[i] + mix_db


func _set_bed_fade(value: float, index: int) -> void:
	_bed_fade_db[index] = value
	if index < _ambience_players.size():
		_ambience_players[index].volume_db = value + _bed_duck_db


func _apply_bed_volumes() -> void:
	for i: int in _ambience_players.size():
		_ambience_players[i].volume_db = _bed_fade_db[i] + _bed_duck_db


## Fine di uno stream di bed: se è ancora quello richiesto lo si rilancia (dissolvenza lunga
## ai suoi estremi, quindi nessuno scatto udibile).
func _on_bed_finished(index: int) -> void:
	if index == _ambience_level and is_inside_tree():
		_ambience_players[index].play()


func _stop_silent_beds() -> void:
	for i: int in _ambience_players.size():
		if i != _ambience_level and _ambience_players[i].playing:
			_ambience_players[i].stop()


## Slot 2D: primo libero; altrimenti, se prioritario, il più vecchio; altrimenti -1.
func _slot_2d(priority: bool) -> int:
	var oldest: int = 0
	for i: int in _pool_2d.size():
		if not _pool_2d[i].playing:
			return i
		if _order_2d[i] < _order_2d[oldest]:
			oldest = i
	return oldest if priority else -1


## Slot non posizionale: stessa regola di `_slot_2d`.
func _slot_1d(priority: bool) -> int:
	var oldest: int = 0
	for i: int in _pool.size():
		if not _pool[i].playing:
			return i
		if _order[i] < _order[oldest]:
			oldest = i
	return oldest if priority else -1
