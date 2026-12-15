# gdlint: disable=max-public-methods
extends TestCase

const NEW_IDS: Array[StringName] = [
	&"ladder",
	&"land",
	&"whoosh",
	&"shaft_scrape",
	&"creature_scrape",
	&"creature_breath",
	&"ambience_upper",
	&"ambience_lower",
]
## Audio segnaposto: sintesi deterministica, bus, limitatore (logica, non riproduzione).


func _samples(stream: AudioStreamWAV) -> PackedInt32Array:
	# `stream.data` copia l'intero buffer a ogni lettura: una sola volta.
	var data: PackedByteArray = stream.data
	var out: PackedInt32Array = PackedInt32Array()
	var count: int = data.size() / 2
	out.resize(count)
	for i: int in count:
		out[i] = data.decode_s16(i * 2)
	return out


func test_every_effect_is_valid() -> void:
	for id: StringName in SfxSynth.ALL_IDS:
		var stream: AudioStreamWAV = SfxSynth.build(id)
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, str(id))
		assert_eq(stream.mix_rate, 22050, str(id))
		assert_false(stream.stereo, str(id))
		assert_true(stream.data.size() > 0, "dati vuoti: %s" % id)
		var seconds: float = float(stream.data.size() / 2) / SfxSynth.MIX_RATE
		var max_seconds: float = 22.0 if SfxSynth.is_bed(id) else 4.0
		assert_true(seconds >= 0.05 and seconds <= max_seconds, "durata %s: %f" % [id, seconds])
		print("[audio] %s: durata %.3f s" % [id, seconds])


func test_peak_is_limited_and_reached() -> void:
	var limit: int = int(SfxSynth.PEAK_LIMIT * 32767.0)
	for id: StringName in SfxSynth.ALL_IDS:
		var peak: int = 0
		for value: int in _samples(SfxSynth.build(id)):
			peak = maxi(peak, absi(value))
		assert_true(peak <= limit, "oltre il limite: %s (%d)" % [id, peak])
		# Mai oltre il dichiarato; i nuovi effetti lo raggiungono entro il 10% (i fade lo
		# tagliano al piu' di poco), gli esistenti restano sopra un quarto del limite.
		var declared: float = minf(SfxSynth.peak_of(id), SfxSynth.PEAK_LIMIT) * 32767.0
		assert_true(float(peak) <= declared + 1.0, "picco oltre il dichiarato %s: %d" % [id, peak])
		var lower_bound: float = declared * 0.9 if NEW_IDS.has(id) else float(limit) / 4.0
		assert_true(float(peak) >= lower_bound, "picco %s: %d" % [id, peak])
		print("[audio] %s: picco %.3f" % [id, float(peak) / 32767.0])


func test_fades_avoid_clicks() -> void:
	for id: StringName in SfxSynth.ALL_IDS:
		var s: PackedInt32Array = _samples(SfxSynth.build(id))
		assert_eq(s[0], 0, "inizio non nullo: %s" % id)
		assert_eq(s[s.size() - 1], 0, "fine non nulla: %s" % id)


func test_synthesis_is_deterministic() -> void:
	for id: StringName in SfxSynth.ALL_IDS:
		assert_eq(SfxSynth.build(id).data, SfxSynth.build(id).data, str(id))


func test_unknown_effect_is_empty() -> void:
	assert_false(SfxSynth.has_effect(&"inesistente"))
	assert_eq(SfxSynth.build(&"inesistente").data.size(), 0)
	var director: AudioDirector = AudioDirector.new()
	assert_true(director.get_stream(&"inesistente") == null, "atteso null")
	director.free()


func test_effects_are_distinct() -> void:
	var seen: Dictionary = {}
	for id: StringName in SfxSynth.ALL_IDS:
		var h: int = hash(SfxSynth.build(id).data)
		assert_false(seen.has(h), "effetto duplicato: %s" % id)
		seen[h] = true


func test_ensure_buses_is_idempotent() -> void:
	AudioDirector.ensure_buses()
	var count: int = AudioServer.bus_count
	AudioDirector.ensure_buses()
	assert_eq(AudioServer.bus_count, count)
	assert_true(AudioServer.get_bus_index(AudioDirector.BUS_SFX) != -1)
	assert_true(AudioServer.get_bus_index(AudioDirector.BUS_AMBIENCE) != -1)


func test_bus_volume_clamp_and_mute() -> void:
	AudioDirector.ensure_buses()
	var index: int = AudioServer.get_bus_index(AudioDirector.BUS_SFX)
	assert_true(AudioDirector.set_bus_volume_linear(AudioDirector.BUS_SFX, 5.0))
	assert_almost_eq(AudioServer.get_bus_volume_db(index), 0.0, 0.001)
	assert_false(AudioServer.is_bus_mute(index))
	AudioDirector.set_bus_volume_linear(AudioDirector.BUS_SFX, 0.5)
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(index)), 0.5, 0.001)
	AudioDirector.set_bus_volume_linear(AudioDirector.BUS_SFX, -2.0)
	assert_true(AudioServer.is_bus_mute(index), "0 = muto")
	AudioDirector.set_bus_volume_linear(AudioDirector.BUS_SFX, 1.0)
	assert_false(AudioServer.is_bus_mute(index))
	assert_false(AudioDirector.set_bus_volume_linear(&"NonEsiste", 1.0))


func test_repeat_limiter() -> void:
	var director: AudioDirector = AudioDirector.new()
	assert_true(director.allow_at(SfxSynth.STEP, 1000))
	assert_false(director.allow_at(SfxSynth.STEP, 1100), "passo troppo ravvicinato")
	assert_true(director.allow_at(SfxSynth.STEP, 1300), "finestra scaduta")
	# Regola predefinita: 3 in 400 ms.
	assert_true(director.allow_at(SfxSynth.PICKUP, 0))
	assert_true(director.allow_at(SfxSynth.PICKUP, 50))
	assert_true(director.allow_at(SfxSynth.PICKUP, 100))
	assert_false(director.allow_at(SfxSynth.PICKUP, 150))
	assert_true(director.allow_at(SfxSynth.PICKUP, 450))
	# Effetti diversi non si limitano a vicenda.
	assert_true(director.allow_at(SfxSynth.DEATH, 1300))
	director.free()


func test_reduced_effects_lowers_peak() -> void:
	var director: AudioDirector = AudioDirector.new()
	var normal: float = director.effective_peak(SfxSynth.COLLAPSE)
	director.reduced_effects = true
	var reduced: float = director.effective_peak(SfxSynth.COLLAPSE)
	assert_true(reduced < normal and reduced > 0.0, "attenuato ma non eliminato")
	assert_eq(director.effective_peak(SfxSynth.STEP), SfxSynth.peak_of(SfxSynth.STEP))
	for id: StringName in AudioDirector.AGGRESSIVE:
		assert_true(SfxSynth.has_effect(id), str(id))
	director.free()


func test_cache_returns_same_stream() -> void:
	var director: AudioDirector = AudioDirector.new()
	var first: AudioStreamWAV = director.get_stream(SfxSynth.STEP)
	var second: AudioStreamWAV = director.get_stream(SfxSynth.STEP)
	assert_true(first == second, "stesso oggetto dalla cache")
	director.free()


func test_play_without_tree_is_silent() -> void:
	var director: AudioDirector = AudioDirector.new()
	assert_false(director.play(SfxSynth.STEP))
	assert_false(director.play(&"inesistente", Vector2(1, 2)))
	director.free()


func test_total_generation_time() -> void:
	var start: int = Time.get_ticks_msec()
	for id: StringName in SfxSynth.ALL_IDS:
		SfxSynth.build(id)
	var elapsed: int = Time.get_ticks_msec() - start
	print("[audio] generazione totale: %d ms" % elapsed)
	assert_true(elapsed < 2500, "generazione troppo lenta: %d ms" % elapsed)


func test_warm_up_caches_every_effect() -> void:
	var director: AudioDirector = AudioDirector.new()
	for id: StringName in SfxSynth.ALL_IDS:
		assert_false(director.is_cached(id), "non atteso prima: %s" % id)
	tree.root.add_child(director)
	await tree.process_frame
	for id: StringName in SfxSynth.ALL_IDS:
		assert_true(director.is_cached(id), "non in cache: %s" % id)
	tree.root.remove_child(director)
	director.free()


func test_priority_effect_steals_oldest_when_pool_full() -> void:
	var director: AudioDirector = AudioDirector.new()
	tree.root.add_child(director)
	await tree.process_frame
	var spot: Vector2 = Vector2(10, 10)
	var filled: int = 0
	for i: int in AudioDirector.POOL_SIZE:
		# DEATH ha regola predefinita 3/400 ms: usa un id diverso per ogni riempimento.
		var id: StringName = [
			SfxSynth.PICK,
			SfxSynth.EXTRACT,
			SfxSynth.COLLAPSE,
			SfxSynth.PROP_PLACED,
			SfxSynth.SOURCELESS,
			SfxSynth.PICKUP
		][i]
		if director.play(id, spot):
			filled += 1
	assert_eq(filled, AudioDirector.POOL_SIZE)
	# Non prioritario a pool pieno: scartato.
	assert_false(director.play(SfxSynth.STEP, spot), "ordinario scartato")
	# Prioritario: ruba il più vecchio (il primo avviato, PICK).
	assert_true(director.play(SfxSynth.CREATURE_TELEGRAPH, spot), "preavviso non scartato")
	var telegraph: AudioStream = director.get_stream(SfxSynth.CREATURE_TELEGRAPH)
	var found: int = 0
	for child: Node in director.get_children():
		var p2: AudioStreamPlayer2D = child as AudioStreamPlayer2D
		if p2 != null and p2.playing and p2.stream == telegraph:
			found += 1
	assert_eq(found, 1)
	tree.root.remove_child(director)
	director.free()


func test_limiter_does_not_allocate_per_call() -> void:
	var director: AudioDirector = AudioDirector.new()
	var before: int = director._history.size()
	for i: int in 50:
		director.allow_at(SfxSynth.PICKUP, i * 10)
	assert_eq(director._history.size(), before, "storico a dimensione fissa")
	assert_false(director.allow_at(&"inesistente", 0))
	director.free()


func test_no_clicks_between_consecutive_samples() -> void:
	# Soglia: salto massimo tra campioni consecutivi, come frazione del fondo scala.
	# Misurato (righe «[audio] salto max»): gli effetti tonali stanno sotto 0,27; il rumore
	# filtrato di PICK (0,48) e COLLAPSE (0,32) e' intrinsecamente piu' irregolare, quindi ha
	# soglia piu' larga. Un gradino/click vero (apertura o chiusura brusca) supera 0,5-1,0.
	var noisy: Array[StringName] = [SfxSynth.PICK, SfxSynth.COLLAPSE]
	for id: StringName in SfxSynth.ALL_IDS:
		var s: PackedInt32Array = _samples(SfxSynth.build(id))
		var worst: int = 0
		for i: int in range(1, s.size()):
			worst = maxi(worst, absi(s[i] - s[i - 1]))
		var ratio: float = float(worst) / 32767.0
		print("[audio] salto max %s: %.3f" % [id, ratio])
		var limit: float = 0.6 if noisy.has(id) else 0.35
		assert_true(ratio <= limit, "salto %s: %.3f" % [id, ratio])


func test_new_effects_exist_and_beds_never_use_the_engine_loop() -> void:
	var ids: Array[StringName] = [
		&"ladder", &"land", &"whoosh", &"shaft_scrape", &"creature_scrape", &"creature_breath"
	]
	for id: StringName in ids:
		assert_true(SfxSynth.has_effect(id), str(id))
		assert_false(SfxSynth.is_bed(id), str(id))
		assert_eq(SfxSynth.build(id).loop_mode, AudioStreamWAV.LOOP_DISABLED, str(id))
	for id: StringName in [&"ambience_upper", &"ambience_lower"]:
		var stream: AudioStreamWAV = SfxSynth.build(id)
		assert_true(SfxSynth.is_bed(id), str(id))
		# Il loop di AudioStreamWAV mandava in crash il thread audio su Android (ciclo 3).
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_DISABLED, str(id))
		assert_true(SfxSynth.peak_of(id) <= 0.15, "bed molto basso: %s" % id)


func test_raw_samples_are_finite() -> void:
	var bad: int = 0
	for id: StringName in SfxSynth.ALL_IDS:
		for value: float in SfxSynth.render(id):
			if is_nan(value) or is_inf(value):
				bad += 1
	assert_eq(bad, 0, "campioni non finiti")


func test_ambience_content_repeats_exactly_and_beds_differ() -> void:
	var upper: PackedInt32Array = _samples(SfxSynth.build(SfxSynth.AMBIENCE_UPPER))
	var lower: PackedInt32Array = _samples(SfxSynth.build(SfxSynth.AMBIENCE_LOWER))
	var base: int = int(SfxSynth.AMBIENCE_SECONDS * SfxSynth.MIX_RATE)
	for s: PackedInt32Array in [upper, lower]:
		assert_eq(s.size(), base * SfxSynth.AMBIENCE_REPEATS, "durata del bed")
		# Dopo le dissolvenze il contenuto è periodico: il secondo e il terzo periodo coincidono.
		var diff: int = 0
		for i: int in base:
			diff += absi(s[base * 2 + i] - s[base * 3 + i])
		assert_eq(diff, 0, "contenuto periodico")
		# Estremi nulli (dissolvenza lunga): nessuno scatto quando il bed viene rilanciato.
		assert_eq(s[0], 0)
		assert_eq(s[s.size() - 1], 0)
	assert_true(upper != lower, "bed distinti")
	# Il bed inferiore e' piu' scuro: energia di variazione tra campioni minore.
	var rough_up: int = 0
	var rough_low: int = 0
	for i: int in range(1, upper.size()):
		rough_up += absi(upper[i] - upper[i - 1])
		rough_low += absi(lower[i] - lower[i - 1])
	assert_true(rough_low < rough_up, "inferiore piu' sordo")


func test_cue_limiter_and_allowed_ids() -> void:
	var director: AudioDirector = AudioDirector.new()
	assert_false(director.play_cue(&"step", Vector2.ZERO), "cue non ammesso")
	assert_false(director.play_cue(&"ambience_upper", Vector2.ZERO), "bed non e' un cue")
	assert_false(director.play_cue(&"inesistente", Vector2.ZERO))
	for cue: StringName in AudioDirector.CUES:
		assert_true(director.allow_at(cue, 1000))
		assert_false(director.allow_at(cue, 1700), "meno di 0,8 s: %s" % cue)
		assert_true(director.allow_at(cue, 1800), "0,8 s trascorsi: %s" % cue)
	director.free()


func test_play_cue_is_positional_with_attenuation() -> void:
	var director: AudioDirector = AudioDirector.new()
	tree.root.add_child(director)
	await tree.process_frame
	assert_true(director.play_cue(SfxSynth.CREATURE_SCRAPE, Vector2(300, -40)))
	assert_false(director.play_cue(SfxSynth.CREATURE_SCRAPE, Vector2(300, -40)), "limitatore")
	var stream: AudioStream = director.get_stream(SfxSynth.CREATURE_SCRAPE)
	var found: AudioStreamPlayer2D = null
	for child: Node in director.get_children():
		var p2: AudioStreamPlayer2D = child as AudioStreamPlayer2D
		if p2 != null and p2.playing and p2.stream == stream:
			found = p2
	assert_true(found != null, "player posizionale attivo")
	assert_almost_eq(found.max_distance, 520.0, 0.001)
	assert_almost_eq(found.attenuation, 1.6, 0.001)
	assert_almost_eq(found.panning_strength, 1.0, 0.001)
	assert_eq(found.global_position, Vector2(300, -40))
	assert_eq(found.bus, AudioDirector.BUS_SFX)
	# Un effetto non-cue riporta i valori predefiniti sul player riusato.
	assert_true(director.play(SfxSynth.PICKUP, Vector2(1, 1)))
	tree.root.remove_child(director)
	director.free()


func test_reduced_effects_attenuates_new_aggressive_but_not_ambience() -> void:
	var director: AudioDirector = AudioDirector.new()
	director.reduced_effects = true
	for id: StringName in [SfxSynth.WHOOSH, SfxSynth.CREATURE_SCRAPE, SfxSynth.CREATURE_BREATH]:
		assert_eq(director.gain_for(id), AudioDirector.REDUCED_GAIN, str(id))
	for id: StringName in [SfxSynth.AMBIENCE_UPPER, SfxSynth.AMBIENCE_LOWER, SfxSynth.SHAFT_SCRAPE]:
		assert_eq(director.gain_for(id), 1.0, str(id))
	director.free()


func test_set_ambience_is_idempotent_and_crossfades() -> void:
	var director: AudioDirector = AudioDirector.new()
	director.set_ambience(1)
	assert_eq(director.ambience_level(), 1, "memorizzato prima di _ready")
	tree.root.add_child(director)
	await tree.process_frame
	assert_true(director.is_ambience_playing(1), "bed inferiore avviato da _ready")
	assert_false(director.is_ambience_playing(0))
	director.set_ambience(1)
	director.set_ambience(0)
	assert_eq(director.ambience_level(), 0)
	assert_true(director.is_ambience_playing(0))
	assert_true(director.is_ambience_playing(1), "ancora in dissolvenza")
	await tree.create_timer(AudioDirector.AMBIENCE_FADE_S + 0.3).timeout
	assert_true(director.is_ambience_playing(0))
	assert_false(director.is_ambience_playing(1), "spento a fine dissolvenza")
	assert_almost_eq(director._ambience_players[0].volume_db, 0.0, 0.5)
	assert_eq(director._ambience_players[0].bus, AudioDirector.BUS_AMBIENCE)
	tree.root.remove_child(director)
	director.free()


func test_beds_are_relaunched_by_the_director_when_they_finish() -> void:
	var director: AudioDirector = AudioDirector.new()
	tree.root.add_child(director)
	await tree.process_frame
	director.set_ambience(1)
	assert_true(director.is_ambience_playing(1))
	director._ambience_players[1].stop()
	assert_false(director.is_ambience_playing(1))
	director._ambience_players[1].finished.emit()
	assert_true(director.is_ambience_playing(1), "il bed richiesto riparte alla fine dello stream")
	# Un bed non richiesto non riparte.
	director._ambience_players[0].finished.emit()
	assert_false(director.is_ambience_playing(0))
	tree.root.remove_child(director)
	director.free()
