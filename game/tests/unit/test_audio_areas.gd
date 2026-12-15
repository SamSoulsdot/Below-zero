# gdlint: disable=max-public-methods
extends TestCase
## Audio del Ciclo 4: effetti nuovi, eventi ambientali per area, minaccia e battito.
## Nessun file audio: tutto dal codice (Q-21); nessun loop nativo del motore.

const NEW_EFFECTS: Array[StringName] = [
	&"crate_open",
	&"cell_charge",
	&"lamp_ignite",
	&"terminal_open",
	&"terminal_tick",
	&"find_pick",
	&"aid_use",
	&"refuge_enter",
	&"heartbeat",
	&"amb_drip",
	&"amb_crack",
	&"amb_creak",
	&"amb_chime",
	&"amb_rumble",
	&"amb_wind",
]
const AMBIENT_EVENTS: Array[StringName] = [
	&"amb_drip", &"amb_crack", &"amb_creak", &"amb_chime", &"amb_rumble", &"amb_wind"
]
const DT: float = 1.0 / 60.0


func _samples(stream: AudioStreamWAV) -> PackedInt32Array:
	# `stream.data` copia l'intero buffer a ogni lettura: una sola volta.
	var data: PackedByteArray = stream.data
	var out: PackedInt32Array = PackedInt32Array()
	var count: int = data.size() / 2
	out.resize(count)
	for i: int in count:
		out[i] = data.decode_s16(i * 2)
	return out


func _zero_crossing_rate(id: StringName) -> float:
	var s: PackedInt32Array = _samples(SfxSynth.build(id))
	var crossings: int = 0
	for i: int in range(1, s.size()):
		if (s[i - 1] < 0) != (s[i] < 0):
			crossings += 1
	return float(crossings) / float(s.size())


func _make_director() -> AudioDirector:
	var director: AudioDirector = AudioDirector.new()
	tree.root.add_child(director)
	return director


func _free_director(director: AudioDirector) -> void:
	tree.root.remove_child(director)
	director.free()


## Ferma gli eventi ambientali in corso (il tempo simulato corre piu' in fretta dell'audio reale).
func _stop_events(director: AudioDirector) -> void:
	for p: AudioStreamPlayer2D in director._event_players:
		p.stop()


## Esegue `seconds` di tick a 60 Hz; ritorna gli eventi avviati, in ordine. Gli eventi che nel
## tempo simulato sarebbero gia' finiti (4,2 s, oltre la durata piu' lunga) si fermano.
func _run(director: AudioDirector, seconds: float, pos: Vector2) -> Array[StringName]:
	_stop_events(director)
	var seen: Array[StringName] = []
	var started_at: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0])
	var steps: int = int(seconds / DT)
	for i: int in steps:
		var before: int = director._events_started
		director.tick(DT, pos)
		if director._events_started != before:
			seen.append(director._last_event_id)
		for k: int in started_at.size():
			var p: AudioStreamPlayer2D = director._event_players[k]
			if p.playing and started_at[k] < 0.0:
				started_at[k] = director._clock_s
			elif started_at[k] >= 0.0 and director._clock_s - started_at[k] > 4.2:
				p.stop()
				started_at[k] = -1.0
	return seen


# --- Effetti -------------------------------------------------------------------


func test_new_effects_are_registered_and_valid() -> void:
	var limit: int = int(SfxSynth.PEAK_LIMIT * 32767.0)
	for id: StringName in NEW_EFFECTS:
		assert_true(SfxSynth.has_effect(id), "non registrato: %s" % id)
		assert_false(SfxSynth.is_bed(id), "non e' un bed: %s" % id)
		var stream: AudioStreamWAV = SfxSynth.build(id)
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_DISABLED, "loop nativo: %s" % id)
		var s: PackedInt32Array = _samples(stream)
		var seconds: float = float(s.size()) / SfxSynth.MIX_RATE
		assert_true(seconds >= 0.05 and seconds <= 4.0, "durata %s: %f" % [id, seconds])
		assert_eq(s[0], 0, "inizio non nullo: %s" % id)
		assert_eq(s[s.size() - 1], 0, "fine non nulla: %s" % id)
		var peak: int = 0
		for value: int in s:
			peak = maxi(peak, absi(value))
		var declared: float = SfxSynth.peak_of(id) * 32767.0
		assert_true(peak <= limit, "oltre il limite %s: %d" % [id, peak])
		assert_true(float(peak) <= declared + 1.0, "oltre il dichiarato %s" % id)
		assert_true(float(peak) >= declared * 0.9, "picco troppo basso %s: %d" % [id, peak])
		print("[audio] %s: %.2f s, picco %.2f" % [id, seconds, float(peak) / 32767.0])


func test_ambient_events_are_flagged_and_reduced_where_sudden() -> void:
	for id: StringName in AMBIENT_EVENTS:
		assert_true(SfxSynth.is_ambient_event(id), str(id))
	assert_false(SfxSynth.is_ambient_event(SfxSynth.PICK))
	assert_false(SfxSynth.is_ambient_event(SfxSynth.AMBIENCE_UPPER))
	var director: AudioDirector = AudioDirector.new()
	director.reduced_effects = true
	for id: StringName in [
		SfxSynth.HEARTBEAT, SfxSynth.AMB_RUMBLE, SfxSynth.AMB_CREAK, SfxSynth.AMB_CRACK
	]:
		assert_eq(director.gain_for(id), AudioDirector.REDUCED_GAIN, "attenuato: %s" % id)
	for id: StringName in [SfxSynth.AMB_CHIME, SfxSynth.AMB_DRIP, SfxSynth.AMB_WIND]:
		assert_eq(director.gain_for(id), 1.0, "morbido, non attenuato: %s" % id)
	for id: StringName in NEW_EFFECTS:
		assert_true(director.effective_peak(id) <= SfxSynth.PEAK_LIMIT, str(id))
	director.free()


func test_area_events_have_distinct_character() -> void:
	# Tasso di attraversamenti dello zero per campione ~ frequenza dominante / 11025.
	var rumble: float = _zero_crossing_rate(SfxSynth.AMB_RUMBLE)
	var wind: float = _zero_crossing_rate(SfxSynth.AMB_WIND)
	var creak: float = _zero_crossing_rate(SfxSynth.AMB_CREAK)
	var chime: float = _zero_crossing_rate(SfxSynth.AMB_CHIME)
	print(
		(
			"[audio] zcr rombo %.3f vento %.3f cigolio %.3f tintinnio %.3f"
			% [rumble, wind, creak, chime]
		)
	)
	assert_true(rumble < wind, "il rombo e' piu' grave del vento")
	assert_true(wind < chime and creak < chime, "il cristallo e' la voce piu' acuta")
	assert_true(rumble < 0.05, "rombo grave: %f" % rumble)
	assert_true(chime > 0.1, "tintinnio acuto: %f" % chime)
	var hashes: Dictionary = {}
	for id: StringName in AMBIENT_EVENTS:
		var h: int = hash(SfxSynth.build(id).data)
		assert_false(hashes.has(h), "evento duplicato: %s" % id)
		hashes[h] = true


func test_heartbeat_is_a_single_low_hit() -> void:
	var s: PackedInt32Array = _samples(SfxSynth.build(SfxSynth.HEARTBEAT))
	var quarter: int = s.size() / 4
	var energy: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for i: int in quarter * 4:
		energy[i / quarter] += float(s[i]) * float(s[i])
	assert_true(energy[0] > energy[1] and energy[1] > energy[2], "un solo colpo che decade")
	assert_true(energy[3] < energy[0] * 0.01, "coda quasi nulla")
	var seconds: float = float(s.size()) / SfxSynth.MIX_RATE
	assert_true(seconds <= 0.5, "ripetibile a 2 Hz senza sovrapposizioni: %f" % seconds)


func test_new_effects_have_no_clicks() -> void:
	for id: StringName in NEW_EFFECTS:
		var s: PackedInt32Array = _samples(SfxSynth.build(id))
		var worst: int = 0
		for i: int in range(1, s.size()):
			worst = maxi(worst, absi(s[i] - s[i - 1]))
		var ratio: float = float(worst) / 32767.0
		assert_true(ratio <= 0.35, "salto %s: %.3f" % [id, ratio])


# --- Scheduler -----------------------------------------------------------------


func test_scheduler_is_deterministic_and_in_range() -> void:
	var min_px: float = float(AmbientScheduler.MIN_CELLS * WorldParams.CELL_PX)
	var max_px: float = float(AmbientScheduler.MAX_CELLS * WorldParams.CELL_PX)
	for i: int in 300:
		var seed_value: int = AmbientScheduler.DEFAULT_SEED
		var d: float = AmbientScheduler.delay_s(seed_value, i)
		assert_eq(d, AmbientScheduler.delay_s(seed_value, i), "ritardo ripetibile")
		assert_true(d >= 6.0 and d <= 20.0, "ritardo %f" % d)
		var o: Vector2 = AmbientScheduler.offset_px(seed_value, i)
		assert_eq(o, AmbientScheduler.offset_px(seed_value, i), "posizione ripetibile")
		assert_true(
			o.length() >= min_px - 0.01 and o.length() <= max_px + 0.01, "distanza %f" % o.length()
		)
		var pitch: float = AmbientScheduler.pitch_for(seed_value, i, SfxSynth.AMB_DRIP)
		assert_true(pitch >= 0.88 and pitch <= 1.12, "tono %f" % pitch)
		var chime_pitch: float = AmbientScheduler.pitch_for(seed_value, i, SfxSynth.AMB_CHIME)
		assert_true(AmbientScheduler.CHIME_PITCHES.has(chime_pitch), "tono del tintinnio")
	assert_true(AmbientScheduler.delay_s(1, 3) != AmbientScheduler.delay_s(2, 3), "il seme conta")


func test_events_follow_the_area_theme() -> void:
	var expected: Dictionary = {
		AreaTheme.NATURAL: [&"amb_drip", &"amb_crack", &"amb_rumble"],
		AreaTheme.SERVICE: [&"amb_creak", &"amb_wind", &"amb_drip", &"amb_rumble"],
		AreaTheme.CRYSTAL: [&"amb_chime", &"amb_drip", &"amb_wind"],
		AreaTheme.FRACTURE: [&"amb_crack", &"amb_creak", &"amb_rumble"],
	}
	for theme: int in AreaTheme.COUNT:
		var allowed: Array = expected[theme]
		var seen: Dictionary = {}
		for i: int in 400:
			var id: StringName = AmbientScheduler.event_id(AmbientScheduler.DEFAULT_SEED, theme, i)
			assert_true(allowed.has(id), "evento %s fuori area %d" % [id, theme])
			assert_true(SfxSynth.is_ambient_event(id), str(id))
			seen[id] = true
		assert_eq(seen.size(), allowed.size(), "tutti gli eventi dell'area compaiono: %d" % theme)
	# Il cristallo e' dominato dal tintinnio, la frattura da scricchiolii (non dal rombo).
	var chimes: int = 0
	for i: int in 400:
		if (
			AmbientScheduler.event_id(AmbientScheduler.DEFAULT_SEED, AreaTheme.CRYSTAL, i)
			== &"amb_chime"
		):
			chimes += 1
	assert_true(chimes > 200, "tintinnii prevalenti nel cristallo: %d" % chimes)
	assert_eq(
		AmbientScheduler.events_for(99), AmbientScheduler.NATURAL_EVENTS, "tema ignoto = naturale"
	)


func test_menace_curves_are_monotone_and_bounded() -> void:
	var last_interval: float = 1.0e9
	var last_duck: float = 0.0
	for k: int in 101:
		var m: float = float(k) / 100.0
		var interval: float = AmbientScheduler.heartbeat_interval(m)
		assert_true(interval >= 0.5 - 0.0001, "battito <= 2 Hz: %f" % interval)
		assert_true(interval <= last_interval + 0.0001, "frequenza crescente con la minaccia")
		last_interval = interval
		var duck: float = AmbientScheduler.bed_duck_db(m)
		assert_true(duck <= 0.0 and duck >= -AmbientScheduler.DUCK_MAX_DB - 0.0001)
		assert_true(duck <= last_duck + 0.0001, "il bed scende con la minaccia")
		last_duck = duck
		if m <= AmbientScheduler.DUCK_THRESHOLD:
			assert_eq(duck, 0.0, "nessun effetto sotto soglia")
	assert_almost_eq(AmbientScheduler.heartbeat_interval(1.0), 0.5, 0.0001)


# --- Direttore -----------------------------------------------------------------


func test_tick_is_safe_before_ready_and_without_tree() -> void:
	var director: AudioDirector = AudioDirector.new()
	director.tick(0.1, Vector2.ZERO)
	director.set_menace(0.9)
	director.set_area_theme(2)
	director.tick(0.1, Vector2.ZERO)
	assert_eq(director._events_started, 0)
	assert_eq(director.area_theme(), 2)
	director.set_area_theme(99)
	assert_eq(director.area_theme(), AreaTheme.COUNT - 1, "limitato")
	director.set_area_theme(-4)
	assert_eq(director.area_theme(), 0, "limitato")
	director.free()


func test_scheduling_is_deterministic_and_matches_the_plan() -> void:
	var a: AudioDirector = _make_director()
	var b: AudioDirector = _make_director()
	await tree.process_frame
	a.set_area_theme(AreaTheme.SERVICE)
	b.set_area_theme(AreaTheme.SERVICE)
	var player_pos: Vector2 = Vector2(500, -300)
	# Il tema cambia subito: la transizione (1 s) precede il primo evento (>= 6 s).
	var seen_a: Array[StringName] = _run(a, 90.0, player_pos)
	var seen_b: Array[StringName] = _run(b, 90.0, player_pos)
	assert_eq(seen_a, seen_b, "stessa sequenza con lo stesso seme")
	assert_true(seen_a.size() >= 4 and seen_a.size() <= 15, "eventi in 90 s: %d" % seen_a.size())
	assert_eq(a._events_started, seen_a.size())
	for id: StringName in seen_a:
		assert_true(AmbientScheduler.SERVICE_EVENTS.has(id), "evento di servizio: %s" % id)
	assert_eq(a._clock_s, b._clock_s)
	assert_eq(a._event_index, b._event_index)
	_free_director(a)
	_free_director(b)


func test_events_are_positional_nearby_and_bounded_in_number() -> void:
	var director: AudioDirector = _make_director()
	await tree.process_frame
	var player_pos: Vector2 = Vector2(1000, 2000)
	var min_px: float = float(AmbientScheduler.MIN_CELLS * WorldParams.CELL_PX)
	var max_px: float = float(AmbientScheduler.MAX_CELLS * WorldParams.CELL_PX)
	var started: int = 0
	var most_playing: int = 0
	var started_at: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0])
	for i: int in int(120.0 / DT):
		var before: int = director._events_started
		director.tick(DT, player_pos)
		if director._events_started != before:
			started += 1
			var dist: float = director._last_event_position.distance_to(player_pos)
			assert_true(dist >= min_px - 0.5 and dist <= max_px + 0.5, "distanza %f" % dist)
		for k: int in started_at.size():
			var ep: AudioStreamPlayer2D = director._event_players[k]
			if ep.playing and started_at[k] < 0.0:
				started_at[k] = director._clock_s
			elif started_at[k] >= 0.0 and director._clock_s - started_at[k] > 4.2:
				ep.stop()
				started_at[k] = -1.0
		var playing: int = 0
		for p: AudioStreamPlayer2D in director._event_players:
			if p.playing:
				playing += 1
		most_playing = maxi(most_playing, playing)
	assert_true(started >= 5, "eventi in 120 s: %d" % started)
	assert_true(most_playing <= AudioDirector.EVENT_POOL_SIZE)
	for p: AudioStreamPlayer2D in director._event_players:
		assert_eq(p.bus, AudioDirector.BUS_AMBIENCE, "bus Ambience")
		assert_true(p.max_distance > max_px, "udibile alla distanza massima")
	for id: StringName in AMBIENT_EVENTS:
		assert_eq(director.get_stream(id).loop_mode, AudioStreamWAV.LOOP_DISABLED, str(id))
	_free_director(director)


func test_area_transition_is_smooth_and_switches_tables() -> void:
	var director: AudioDirector = _make_director()
	await tree.process_frame
	director.set_area_theme(AreaTheme.NATURAL)
	var pos: Vector2 = Vector2.ZERO
	_run(director, 30.0, pos)
	assert_eq(director._active_theme, AreaTheme.NATURAL)
	_stop_events(director)
	# Evento in corso al momento del cambio: avvialo a mano e cambia area.
	director._start_event(SfxSynth.AMB_RUMBLE, Vector2(100, 0), 1.0)
	director.set_area_theme(AreaTheme.CRYSTAL)
	var last_mix: float = director._theme_mix
	var max_step: float = 0.0
	var fade_steps: int = 0
	var started_during_fade: int = 0
	var events_before: int = director._events_started
	var last_linear: float = db_to_linear(director._event_players[0].volume_db)
	var max_linear_jump: float = 0.0
	while director._active_theme != AreaTheme.CRYSTAL and fade_steps < 600:
		director.tick(DT, pos)
		fade_steps += 1
		max_step = maxf(max_step, absf(director._theme_mix - last_mix))
		last_mix = director._theme_mix
		var lin: float = db_to_linear(director._event_players[0].volume_db)
		max_linear_jump = maxf(max_linear_jump, absf(lin - last_linear))
		last_linear = lin
	started_during_fade = director._events_started - events_before
	print(
		(
			"[audio] transizione: %d tick, passo max %.4f, salto lineare max %.4f"
			% [fade_steps, max_step, max_linear_jump]
		)
	)
	assert_eq(started_during_fade, 0, "nessun evento nuovo durante la dissolvenza")
	assert_eq(director._active_theme, AreaTheme.CRYSTAL)
	assert_true(max_step <= DT / AudioDirector.THEME_FADE_OUT_S + 0.0001, "passo di mescola liscio")
	assert_true(
		float(fade_steps) * DT <= AudioDirector.THEME_FADE_OUT_S + 0.1, "dissolvenza di 1 s"
	)
	# Nessuno scatto: il volume lineare dell'evento cambia al piu' di pochi per mille a tick.
	assert_true(max_linear_jump <= 0.02, "salto di volume %f" % max_linear_jump)
	# Dopo la transizione gli eventi sono quelli del cristallo e la mescola risale senza salti.
	var seen: Array[StringName] = _run(director, 60.0, pos)
	assert_true(seen.size() >= 2, "eventi dopo la transizione: %d" % seen.size())
	for id: StringName in seen:
		assert_true(AmbientScheduler.CRYSTAL_EVENTS.has(id), "evento di cristallo: %s" % id)
	assert_almost_eq(director._theme_mix, 1.0, 0.0001)
	_free_director(director)


func test_menace_ducks_the_bed_and_drives_the_heartbeat() -> void:
	var director: AudioDirector = _make_director()
	await tree.process_frame
	director.set_ambience(1)
	await tree.create_timer(AudioDirector.AMBIENCE_FADE_S + 0.3).timeout
	var bed: AudioStreamPlayer = director._ambience_players[1]
	assert_almost_eq(bed.volume_db, 0.0, 0.5, "bed normale")
	# Minaccia bassa: nessun battito e bed intatto.
	director.set_menace(0.2)
	_run(director, 3.0, Vector2.ZERO)
	assert_eq(director._heartbeats_started, 0)
	assert_almost_eq(bed.volume_db, 0.0, 0.5)
	# Minaccia alta: bed abbassato, battito a <= 2 Hz.
	director.set_menace(1.0)
	var seconds: float = 12.0
	_run(director, seconds, Vector2.ZERO)
	assert_almost_eq(director.menace(), 1.0, 0.0001)
	assert_true(
		bed.volume_db <= -AmbientScheduler.DUCK_MAX_DB + 0.5, "bed abbassato: %f" % bed.volume_db
	)
	var beats: int = director._heartbeats_started
	print("[audio] battiti a minaccia 1.0 in %.0f s: %d" % [seconds, beats])
	assert_true(beats >= 12, "battito frequente: %d" % beats)
	assert_true(beats <= int(seconds * 2.0) + 1, "mai oltre 2 Hz: %d" % beats)
	# Minaccia in calo: si torna normale con dissolvenza, senza battito.
	director.set_menace(0.0)
	var previous: float = bed.volume_db
	var max_db_step: float = 0.0
	for i: int in int(5.0 / DT):
		director.tick(DT, Vector2.ZERO)
		max_db_step = maxf(max_db_step, absf(bed.volume_db - previous))
		previous = bed.volume_db
	assert_almost_eq(bed.volume_db, 0.0, 0.01, "bed ripristinato")
	assert_true(max_db_step <= 0.5, "ripristino senza scatti: %f dB a tick" % max_db_step)
	var after: int = director._heartbeats_started
	_run(director, 3.0, Vector2.ZERO)
	assert_eq(director._heartbeats_started, after, "nessun battito a minaccia 0")
	_free_director(director)


func test_heartbeat_rate_grows_with_menace_and_reduced_is_gentler() -> void:
	var counts: Array[int] = []
	for level: float in [0.5, 0.7, 1.0]:
		var director: AudioDirector = _make_director()
		await tree.process_frame
		director.set_menace(level)
		_run(director, 20.0, Vector2.ZERO)
		counts.append(director._heartbeats_started)
		_free_director(director)
	print("[audio] battiti in 20 s a minaccia 0.5/0.7/1.0: %s" % [counts])
	assert_true(counts[0] < counts[1] and counts[1] < counts[2], "frequenza crescente")
	var reduced: AudioDirector = _make_director()
	await tree.process_frame
	reduced.reduced_effects = true
	reduced.set_menace(1.0)
	_run(reduced, 20.0, Vector2.ZERO)
	assert_true(
		reduced._heartbeats_started <= int(20.0 / AudioDirector.HEART_REDUCED_INTERVAL_S) + 1,
		"versione ridotta piu' rada: %d" % reduced._heartbeats_started
	)
	assert_true(reduced._heartbeats_started > 0, "ridotta ma non assente")
	_free_director(reduced)


func test_ambient_events_are_silent_under_high_menace() -> void:
	var director: AudioDirector = _make_director()
	await tree.process_frame
	director.set_menace(0.9)
	_run(director, 60.0, Vector2.ZERO)
	assert_eq(director._events_started, 0, "il silenzio anticipa: niente eventi")
	# Calata la minaccia, gli eventi ripartono.
	director.set_menace(0.0)
	_run(director, 40.0, Vector2.ZERO)
	assert_true(director._events_started >= 1, "eventi di nuovo possibili")
	_free_director(director)


func test_tick_does_not_create_objects() -> void:
	var director: AudioDirector = _make_director()
	await tree.process_frame
	director.set_menace(0.8)
	_run(director, 5.0, Vector2.ZERO)
	var nodes_before: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var cache_before: int = director._cache.size()
	director.set_menace(0.0)
	_run(director, 90.0, Vector2(30, 40))
	director.set_menace(0.7)
	_run(director, 30.0, Vector2(30, 40))
	# Costo medio di un tick (nessun evento in corso): solo aritmetica.
	director.set_menace(0.0)
	_stop_events(director)
	var start_us: int = Time.get_ticks_usec()
	for i: int in 1000:
		director.tick(0.0, Vector2.ZERO)
	var per_tick_us: float = float(Time.get_ticks_usec() - start_us) / 1000.0
	print("[audio] costo medio di un tick (idle): %.2f us" % per_tick_us)
	assert_true(per_tick_us < 200.0, "tick troppo lento: %f us" % per_tick_us)
	assert_eq(
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		nodes_before,
		"nessun nodo nuovo"
	)
	assert_eq(director._cache.size(), cache_before, "nessuno stream generato nel tick")
	assert_eq(director._event_players.size(), AudioDirector.EVENT_POOL_SIZE)
	_free_director(director)


func test_tick_survives_huge_and_zero_deltas() -> void:
	var director: AudioDirector = _make_director()
	await tree.process_frame
	director.tick(0.0, Vector2.ZERO)
	director.tick(500.0, Vector2.ZERO)
	director.tick(-1.0, Vector2.ZERO)
	assert_true(director._clock_s <= AudioDirector.MAX_TICK_S + 0.0001, "passo limitato")
	_free_director(director)


func test_every_new_effect_is_cached_by_warm_up() -> void:
	var director: AudioDirector = _make_director()
	await tree.process_frame
	for id: StringName in NEW_EFFECTS:
		assert_true(director.is_cached(id), "non in cache: %s" % id)
	assert_true(director.play(SfxSynth.CRATE_OPEN), "effetto di oggetto riproducibile")
	assert_true(director.play(SfxSynth.REFUGE_ENTER, Vector2(10, 10)), "posizionale")
	_free_director(director)
