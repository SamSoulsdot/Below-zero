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
]


## True se `id` è un effetto noto.
static func has_effect(id: StringName) -> bool:
	return ALL_IDS.has(id)


## Picco lineare (0–1) a cui l'effetto è normalizzato. Gli effetti d'ambiente sono più bassi.
static func peak_of(id: StringName) -> float:
	match id:
		SOURCELESS:
			return 0.45
		STEP:
			return 0.4
		LOW_ENERGY, PICKUP:
			return 0.5
		COLLAPSE_WARNING:
			return 0.6
		CREATURE_TELEGRAPH:
			return 0.7
	return PEAK_LIMIT


## Genera lo stream dell'effetto `id`; stream vuoto (0 campioni) se l'id è ignoto.
static func build(id: StringName) -> AudioStreamWAV:
	var samples: PackedFloat32Array = render(id)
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


# --- Strumenti -----------------------------------------------------------------


static func _buffer(seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(seconds * MIX_RATE))
	return out


## Rumore bianco deterministico in [-1, 1) dall'`Rng` a interi.
static func _noise(seed_value: int, index: int) -> float:
	return float(Rng.hash1(seed_value, index) & 0xFFFF) / 32768.0 - 1.0


## Normalizza al picco richiesto, applica dissolvenze e converte in PCM 16 bit.
static func _to_stream(samples: PackedFloat32Array, peak: float) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.stereo = false
	stream.mix_rate = MIX_RATE
	var count: int = samples.size()
	var max_abs: float = 0.0
	for i: int in count:
		max_abs = maxf(max_abs, absf(samples[i]))
	var gain: float = 0.0 if max_abs <= 0.0 else minf(peak, PEAK_LIMIT) / max_abs
	var fade_in: int = int(FADE_IN_S * MIX_RATE)
	var fade_out: int = int(FADE_OUT_S * MIX_RATE)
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
