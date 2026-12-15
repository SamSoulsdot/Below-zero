class_name SfxSynth
extends RefCounted
## Effetti sonori SEGNAPOSTO generati dal codice del progetto (Q-21 cat. 2 e 3, C-28).
##
## Nessun file audio e nessun modello generativo: sono forme d'onda semplici
## (rumore filtrato, sinusoidi, glissati) calcolate da `Rng` con seed fissi.
## NON sono audio definitivo e non sono musica (Q-06 è aperta): servono solo a
## dare un riscontro acustico provvisorio. Il giudizio spetta al proprietario in scena.
##
## Funzioni statiche pure e deterministiche: stessi parametri, stessi byte.
## Formato: 16 bit, mono, 22050 Hz. Picco massimo assoluto `PEAK_LIMIT`.

const MIX_RATE: int = 22050
## Picco lineare massimo di qualsiasi effetto (circa -2 dBFS): nessun suono improvviso forte.
const PEAK_LIMIT: float = 0.8
## Dissolvenze minime in secondi, per evitare click.
const FADE_IN_S: float = 0.004
const FADE_OUT_S: float = 0.02

const PICK: StringName = &"pick"
const EXTRACT: StringName = &"extract"
const STEP: StringName = &"step"
const COLLAPSE_WARNING: StringName = &"collapse_warning"
const COLLAPSE: StringName = &"collapse"
const PROP_PLACED: StringName = &"prop_placed"
const PICKUP: StringName = &"pickup"
const LOW_ENERGY: StringName = &"low_energy"
const CREATURE_TELEGRAPH: StringName = &"creature_telegraph"
const HIT_TAKEN: StringName = &"hit_taken"
const SOURCELESS: StringName = &"sourceless"
const DEATH: StringName = &"death"
## Transizioni tra livelli e cue della minaccia (Ciclo 3).
const LADDER: StringName = &"ladder"
const LAND: StringName = &"land"
const WHOOSH: StringName = &"whoosh"
const SHAFT_SCRAPE: StringName = &"shaft_scrape"
const CREATURE_SCRAPE: StringName = &"creature_scrape"
const CREATURE_BREATH: StringName = &"creature_breath"
## Effetti degli oggetti, del rifugio e della minaccia (Ciclo 4).
const CRATE_OPEN: StringName = &"crate_open"
const CELL_CHARGE: StringName = &"cell_charge"
const LAMP_IGNITE: StringName = &"lamp_ignite"
const TERMINAL_OPEN: StringName = &"terminal_open"
const TERMINAL_TICK: StringName = &"terminal_tick"
const FIND_PICK: StringName = &"find_pick"
const AID_USE: StringName = &"aid_use"
const REFUGE_ENTER: StringName = &"refuge_enter"
const HEARTBEAT: StringName = &"heartbeat"
## Eventi ambientali brevi, scelti dal direttore in base all'area (posizionali, rari).
const AMB_DRIP: StringName = &"amb_drip"
const AMB_CRACK: StringName = &"amb_crack"
const AMB_CREAK: StringName = &"amb_creak"
const AMB_CHIME: StringName = &"amb_chime"
const AMB_RUMBLE: StringName = &"amb_rumble"
const AMB_WIND: StringName = &"amb_wind"
## Bed ambientali continui. Il contenuto base dura AMBIENCE_SECONDS (periodo intero) ed è ripetuto
## AMBIENCE_REPEATS volte in uno stream normale con dissolvenze lunghe: il motore NON esegue il
## loop (il loop di AudioStreamWAV mandava in crash il thread audio su Android); il direttore
## rilancia il bed quando finisce.
const AMBIENCE_UPPER: StringName = &"ambience_upper"
const AMBIENCE_LOWER: StringName = &"ambience_lower"
## Durata del bed ambientale: tutte le frequenze sono multipli di 1/AMBIENCE_SECONDS.
const AMBIENCE_SECONDS: float = 4.0
## Ripetizioni del contenuto base in un unico stream e dissolvenza ai suoi estremi.
const AMBIENCE_REPEATS: int = 5
const AMBIENCE_FADE_S: float = 1.0

## Picchi dichiarati per effetto; gli id assenti usano `PEAK_LIMIT`.
const PEAKS: Dictionary = {
	CRATE_OPEN: 0.55,
	CELL_CHARGE: 0.45,
	LAMP_IGNITE: 0.5,
	TERMINAL_OPEN: 0.4,
	TERMINAL_TICK: 0.3,
	FIND_PICK: 0.45,
	AID_USE: 0.4,
	REFUGE_ENTER: 0.35,
	HEARTBEAT: 0.6,
	AMB_DRIP: 0.4,
	AMB_CRACK: 0.4,
	AMB_CREAK: 0.4,
	AMB_CHIME: 0.35,
	AMB_RUMBLE: 0.45,
	AMB_WIND: 0.3,
	AMBIENCE_UPPER: 0.12,
	AMBIENCE_LOWER: 0.12,
	CREATURE_BREATH: 0.4,
	SHAFT_SCRAPE: 0.45,
	WHOOSH: 0.5,
	CREATURE_SCRAPE: 0.55,
	LADDER: 0.55,
	LAND: 0.55,
	SOURCELESS: 0.45,
	STEP: 0.4,
	LOW_ENERGY: 0.5,
	PICKUP: 0.5,
	COLLAPSE_WARNING: 0.6,
	CREATURE_TELEGRAPH: 0.7,
}

const ALL_IDS: Array[StringName] = [
	PICK,
	EXTRACT,
	STEP,
	COLLAPSE_WARNING,
	COLLAPSE,
	PROP_PLACED,
	PICKUP,
	LOW_ENERGY,
	CREATURE_TELEGRAPH,
	HIT_TAKEN,
	SOURCELESS,
	DEATH,
	LADDER,
	LAND,
	WHOOSH,
	SHAFT_SCRAPE,
	CREATURE_SCRAPE,
	CREATURE_BREATH,
	AMBIENCE_UPPER,
	AMBIENCE_LOWER,
	CRATE_OPEN,
	CELL_CHARGE,
	LAMP_IGNITE,
	TERMINAL_OPEN,
	TERMINAL_TICK,
	FIND_PICK,
	AID_USE,
	REFUGE_ENTER,
	HEARTBEAT,
	AMB_DRIP,
	AMB_CRACK,
	AMB_CREAK,
	AMB_CHIME,
	AMB_RUMBLE,
	AMB_WIND,
]


## True se `id` è un effetto noto.
static func has_effect(id: StringName) -> bool:
	return ALL_IDS.has(id)


## True se `id` è un bed ambientale continuo (ripetuto dal direttore, non dal motore).
static func is_bed(id: StringName) -> bool:
	return id == AMBIENCE_UPPER or id == AMBIENCE_LOWER


## True se `id` è un evento ambientale breve (programmato dal direttore, mai un bed).
static func is_ambient_event(id: StringName) -> bool:
	return (
		id == AMB_DRIP
		or id == AMB_CRACK
		or id == AMB_CREAK
		or id == AMB_CHIME
		or id == AMB_RUMBLE
		or id == AMB_WIND
	)


## Picco lineare (0–1) a cui l'effetto è normalizzato. Gli effetti d'ambiente sono più bassi.
static func peak_of(id: StringName) -> float:
	return PEAKS.get(id, PEAK_LIMIT) as float


## Genera lo stream dell'effetto `id`; stream vuoto (0 campioni) se l'id è ignoto.
static func build(id: StringName) -> AudioStreamWAV:
	var samples: PackedFloat32Array = render(id)
	if is_bed(id):
		var tiled: PackedFloat32Array = PackedFloat32Array()
		for i: int in AMBIENCE_REPEATS:
			tiled.append_array(samples)
		return _to_stream(tiled, peak_of(id), AMBIENCE_FADE_S)
	return _to_stream(samples, peak_of(id))


## Campioni float grezzi (non normalizzati) dell'effetto: utile ai test.
static func render(id: StringName) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	match id:
		PICK:
			out = _pick()
		EXTRACT:
			out = _extract()
		STEP:
			out = _step()
		COLLAPSE_WARNING:
			out = _collapse_warning()
		COLLAPSE:
			out = _collapse()
		PROP_PLACED:
			out = _prop_placed()
		PICKUP:
			out = _pickup()
		LOW_ENERGY:
			out = _low_energy()
		CREATURE_TELEGRAPH:
			out = _telegraph()
		HIT_TAKEN:
			out = _hit_taken()
		SOURCELESS:
			out = _sourceless()
		DEATH:
			out = _death()
		LADDER:
			out = _ladder()
		LAND:
			out = _land()
		WHOOSH:
			out = _whoosh()
		SHAFT_SCRAPE:
			out = _shaft_scrape()
		CREATURE_SCRAPE:
			out = _creature_scrape()
		CREATURE_BREATH:
			out = _creature_breath()
		AMBIENCE_UPPER:
			out = _ambience(0.06, 55.0, 82.5, 0.5, 301)
		AMBIENCE_LOWER:
			out = _ambience(0.025, 43.0, 64.5, 0.25, 307)
		_:
			out = SfxWorldSynth.render(id)
	return out


# --- Effetti -------------------------------------------------------------------


## Colpo secco su roccia: transiente di rumore + tonfo a 170 Hz, decadimento rapido.
static func _pick() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.12)
	var lp: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		lp += (_noise(11, i) - lp) * 0.55
		out[i] = (lp * exp(-t * 45.0) + sin(TAU * 170.0 * t) * exp(-t * 30.0) * 0.6)
	return out


## Estrazione: granuli di rumore filtrato con un tono che sale (cristallo/minerale).
static func _extract() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.35)
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		lp += (_noise(23, i) - lp) * 0.25
		phase += TAU * (420.0 + 500.0 * t) / MIX_RATE
		var grain: float = 1.0 if (i / 440) % 2 == 0 else 0.45
		out[i] = (lp * 0.7 * grain + sin(phase) * 0.45) * exp(-t * 5.0)
	return out


## Passo: tonfo basso e morbido.
static func _step() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.08)
	var lp: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		lp += (_noise(31, i) - lp) * 0.12
		out[i] = lp * exp(-t * 40.0) + sin(TAU * 90.0 * t) * exp(-t * 50.0) * 0.5
	return out


## Avviso di crollo: rombo basso (50–60 Hz) con rumore scuro modulato, cresce e decresce.
static func _collapse_warning() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(1.2)
	var lp: float = 0.0
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		lp += (_noise(41, i) - lp) * 0.04
		var swell: float = sin(PI * float(i) / n)
		var wobble: float = 0.75 + 0.25 * sin(TAU * 7.0 * t)
		out[i] = (sin(TAU * (55.0 + 5.0 * t) * t) * 0.7 + lp * 2.5) * swell * wobble
	return out


## Crollo: massa di rumore scuro con attacco rapido e coda lunga, più un tonfo a 40 Hz.
static func _collapse() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(1.8)
	var lp: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		var cutoff: float = 0.25 * exp(-t * 2.0) + 0.03
		lp += (_noise(53, i) - lp) * cutoff
		out[i] = (lp * 2.0 + sin(TAU * 40.0 * t) * 0.8) * exp(-t * 2.2)
	return out


## Puntello piazzato: due colpi sordi di legno a 260 e 330 Hz.
static func _prop_placed() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.2)
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		var t2: float = maxf(t - 0.07, 0.0)
		var knock1: float = sin(TAU * 260.0 * t) * exp(-t * 50.0)
		var knock2: float = sin(TAU * 330.0 * t2) * exp(-t2 * 50.0) if t >= 0.07 else 0.0
		out[i] = knock1 + knock2 * 0.8 + _noise(61, i) * exp(-t * 120.0) * 0.3
	return out


## Raccolta zaino: due toni morbidi ascendenti, brevi.
static func _pickup() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.12)
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		var freq: float = 520.0 if t < 0.05 else 700.0
		out[i] = sin(TAU * freq * t) * exp(-t * 18.0)
	return out


## Energia bassa: due beep sinusoidali a 440 Hz (segnale breve, non allarmante),
## con rampe di 4 ms in apertura e chiusura di ogni beep (niente click).
static func _low_energy() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.3)
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		var p: float = fmod(t, 0.15)
		var env: float = clampf(minf(p, 0.09 - p) / 0.004, 0.0, 1.0)
		out[i] = sin(TAU * 440.0 * t) * env
	return out


## Preavviso della creatura (coerente con il preavviso visivo, C-34): ringhio grave
## discendente 110 -> 60 Hz con tremolo a 12 Hz e rumore; ben distinto dagli altri suoni.
static func _telegraph() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.9)
	var phase: float = 0.0
	var lp: float = 0.0
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		phase += TAU * (110.0 - 55.0 * t) / MIX_RATE
		lp += (_noise(71, i) - lp) * 0.15
		var trem: float = 0.6 + 0.4 * sin(TAU * 12.0 * t)
		# Dente di sega a banda limitata (4 armoniche): niente salto a fondo scala (click).
		var saw: float = (
			(
				sin(phase)
				+ sin(2.0 * phase) * 0.5
				+ sin(3.0 * phase) * 0.33
				+ sin(4.0 * phase) * 0.25
			)
			* 0.5
		)
		var swell: float = minf(float(i) / (0.15 * n), 1.0)
		out[i] = (saw * 0.6 + sin(phase) * 0.5 + lp * 0.8) * trem * swell
	return out


## Colpo subito: schiacciamento di rumore + tonfo a 110 Hz.
static func _hit_taken() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.25)
	var lp: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		lp += (_noise(83, i) - lp) * 0.35
		out[i] = (lp * exp(-t * 25.0) + sin(TAU * 110.0 * t) * exp(-t * 14.0)) * 0.9
	return out


## «Suono senza fonte» (evento di tensione): due toni lievemente scordati (140 e 147 Hz,
## battimento lento) con respiro di rumore, che emergono e svaniscono. Non sostituisce
## l'indicatore visivo (C-34): si aggiunge. Non dice nulla sulla sua origine (N-01…N-15).
static func _sourceless() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(1.6)
	var lp: float = 0.0
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		lp += (_noise(97, i) - lp) * 0.06
		var swell: float = pow(sin(PI * float(i) / n), 2.0)
		out[i] = (sin(TAU * 140.0 * t) + sin(TAU * 147.0 * t) + lp * 1.2) * swell
	return out


## Morte: tono discendente 220 -> 40 Hz che si spegne in rumore.
static func _death() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(2.0)
	var phase: float = 0.0
	var lp: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		phase += TAU * maxf(220.0 - 90.0 * t, 40.0) / MIX_RATE
		lp += (_noise(103, i) - lp) * 0.08
		out[i] = (sin(phase) * 0.8 + lp * 0.6 * t) * exp(-t * 1.3)
	return out


## Pioli: quattro colpi metallici sordi (240-300 Hz smorzati + rumore scuro), ~0,5 s.
static func _ladder() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.5)
	var lp: float = 0.0
	var starts: Array[float] = [0.0, 0.12, 0.25, 0.37]
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		lp += (_noise(401, i) - lp) * 0.3
		var v: float = 0.0
		for k: int in starts.size():
			var tk: float = t - starts[k]
			if tk < 0.0:
				continue
			var f: float = 240.0 + 22.0 * k
			v += (
				(sin(TAU * f * tk) * 0.8 + sin(TAU * f * 1.51 * tk) * 0.25 + lp * 0.6)
				* exp(-tk * 38.0)
			)
		out[i] = v
	return out


## Atterraggio: tonfo sordo a 75 -> 50 Hz + sbuffo di polvere (rumore scuro con coda).
static func _land() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.35)
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		phase += TAU * (75.0 - 70.0 * t) / MIX_RATE
		lp += (_noise(409, i) - lp) * 0.12
		var puff: float = lp * 1.4 * exp(-t * 9.0) * minf(t / 0.03, 1.0)
		out[i] = sin(phase) * exp(-t * 16.0) + puff * 0.6
	return out


## Aria nel pozzo: rumore a due poli con taglio che sale e scende, 0,6 s.
static func _whoosh() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.6)
	var lp1: float = 0.0
	var lp2: float = 0.0
	var n: float = float(out.size())
	for i: int in out.size():
		var swell: float = pow(sin(PI * float(i) / n), 2.0)
		var cutoff: float = 0.03 + 0.2 * swell
		lp1 += (_noise(419, i) - lp1) * cutoff
		lp2 += (lp1 - lp2) * cutoff
		out[i] = lp2 * swell
	return out


## Graffio lontano nel pozzo: tre raschi irregolari di rumore a banda scura, 0,9 s.
static func _shaft_scrape() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.9)
	var lp_a: float = 0.0
	var lp_b: float = 0.0
	var lp_c: float = 0.0
	var starts: Array[float] = [0.05, 0.34, 0.6]
	var lengths: Array[float] = [0.2, 0.16, 0.26]
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		var x: float = _noise(431, i)
		lp_a += (x - lp_a) * 0.35
		lp_b += (lp_a - lp_b) * 0.35
		lp_c += (lp_b - lp_c) * 0.05
		var band: float = lp_b - lp_c
		var env: float = 0.0
		for k: int in starts.size():
			var tk: float = (t - starts[k]) / lengths[k]
			if tk >= 0.0 and tk <= 1.0:
				env = maxf(env, sin(PI * tk) * (0.6 + 0.4 * sin(TAU * (23.0 + 9.0 * k) * t)))
		out[i] = band * env
	return out


## Raschio basso e irregolare della creatura: rumore scuro modulato da impulsi irregolari
## (7-15 Hz, deriva lenta) più un sostegno a 62 Hz; 0,7 s.
static func _creature_scrape() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.7)
	var lp: float = 0.0
	var lp2: float = 0.0
	var phase: float = 0.0
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		lp += (_noise(443, i) - lp) * 0.12
		lp2 += (lp - lp2) * 0.2
		phase += TAU * (7.0 + 8.0 * t / 0.7 + 2.0 * sin(TAU * 3.1 * t)) / MIX_RATE
		var pulse: float = pow(maxf(sin(phase), 0.0), 1.5)
		var swell: float = sin(PI * float(i) / n)
		out[i] = (lp2 * 3.0 * pulse + sin(TAU * 62.0 * t) * 0.25) * swell
	return out


## Respiro roco molto basso (non aggressivo): soffio scuro con inspiro ed espiro, 1,0 s.
static func _creature_breath() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(1.0)
	var lp: float = 0.0
	var lp2: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		lp += (_noise(457, i) - lp) * 0.07
		lp2 += (lp - lp2) * 0.15
		var inhale: float = pow(sin(PI * clampf(t / 0.4, 0.0, 1.0)), 2.0) * 0.6
		var exhale: float = pow(sin(PI * clampf((t - 0.4) / 0.6, 0.0, 1.0)), 2.0)
		var rasp: float = 0.8 + 0.2 * sin(TAU * 31.0 * t)
		out[i] = (lp2 * 4.0 * rasp + sin(TAU * 52.0 * t) * 0.15) * (inhale + exhale)
	return out


## Bed ambientale in loop (AMBIENCE_SECONDS): drone di due sinusoidi + rumore scuro,
## con modulazione lentissima. Giunzione continua: le frequenze sono multipli esatti di
## 1/durata (periodo intero) e il rumore è unito con dissolvenza incrociata a potenza costante.
static func _ambience(
	cutoff: float, f1: float, f2: float, lfo_hz: float, seed_value: int
) -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(AMBIENCE_SECONDS)
	var n: int = out.size()
	var noise: PackedFloat32Array = PackedFloat32Array()
	noise.resize(n * 2)
	var lp: float = 0.0
	for i: int in n * 2:
		lp += (_noise(seed_value, i) - lp) * cutoff
		noise[i] = lp
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		var a: float = float(i) / n * PI * 0.5
		var joined: float = noise[i] * sin(a) + noise[i + n] * cos(a)
		var lfo: float = 0.75 + 0.25 * sin(TAU * lfo_hz * t)
		var drone: float = sin(TAU * f1 * t) * 0.6 + sin(TAU * f2 * t + 1.1) * 0.3
		out[i] = (drone + joined * 3.0) * lfo
	return out


# --- Strumenti -----------------------------------------------------------------


static func _buffer(seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(seconds * MIX_RATE))
	return out


## Rumore bianco deterministico in [-1, 1) dall'`Rng` a interi.
static func _noise(seed_value: int, index: int) -> float:
	return float(Rng.hash1(seed_value, index) & 0xFFFF) / 32768.0 - 1.0


## Normalizza al picco richiesto, applica dissolvenze e converte in PCM 16 bit.
static func _to_stream(
	samples: PackedFloat32Array, peak: float, fade_s: float = -1.0
) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.stereo = false
	stream.mix_rate = MIX_RATE
	var count: int = samples.size()
	var max_abs: float = 0.0
	for i: int in count:
		max_abs = maxf(max_abs, absf(samples[i]))
	var gain: float = 0.0 if max_abs <= 0.0 else minf(peak, PEAK_LIMIT) / max_abs
	# Dissolvenze brevi per gli effetti; lunghe (`fade_s`) per i bed ambientali.
	var fade_in: int = int((FADE_IN_S if fade_s < 0.0 else fade_s) * MIX_RATE)
	var fade_out: int = int((FADE_OUT_S if fade_s < 0.0 else fade_s) * MIX_RATE)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in count:
		var env: float = 1.0
		if i < fade_in:
			env = float(i) / fade_in
		elif i >= count - fade_out:
			env = float(count - 1 - i) / fade_out
		var value: int = clampi(roundi(samples[i] * gain * env * 32767.0), -32767, 32767)
		data.encode_s16(i * 2, value)
	stream.data = data
	return stream
