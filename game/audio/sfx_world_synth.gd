class_name SfxWorldSynth
extends RefCounted
## Effetti SEGNAPOSTO degli oggetti, del rifugio, della minaccia e dell'ambiente per area
## (Ciclo 4), generati dal codice del progetto (Q-21 cat. 2 e 3, C-28): nessun file audio.
##
## Funzioni statiche pure e deterministiche, come `SfxSynth` (che le richiama da `render`).
## Formato condiviso: `SfxSynth.MIX_RATE`. Nessun suono dice nulla sull'origine di ciò che si
## sente (N-01…N-15): sono materiali fisici neutri (legno, metallo, roccia, cristallo, aria).
##
## Eventi ambientali per area (programmati dal direttore, posizionali):
## - naturale: `amb_drip` (goccia con eco di caverna), `amb_crack` (roccia che si assesta),
##   `amb_rumble` (rombo lontano);
## - servizio: `amb_creak` (metallo che cede), `amb_wind` (aria nei condotti);
## - cristallo: `amb_chime` (tintinnii e armoniche);
## - frattura: `amb_crack` e `amb_creak` (scricchiolii).

const SALT_CRACK: int = 619


## Campioni float grezzi dell'effetto `id`; vuoto se non appartiene a questo insieme.
static func render(id: StringName) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	match id:
		SfxSynth.CRATE_OPEN:
			out = _crate_open()
		SfxSynth.CELL_CHARGE:
			out = _cell_charge()
		SfxSynth.LAMP_IGNITE:
			out = _lamp_ignite()
		SfxSynth.TERMINAL_OPEN:
			out = _terminal_open()
		SfxSynth.TERMINAL_TICK:
			out = _terminal_tick()
		SfxSynth.FIND_PICK:
			out = _find_pick()
		SfxSynth.AID_USE:
			out = _aid_use()
		SfxSynth.REFUGE_ENTER:
			out = _refuge_enter()
		SfxSynth.HEARTBEAT:
			out = _heartbeat()
		SfxSynth.AMB_DRIP:
			out = _amb_drip()
		SfxSynth.AMB_CRACK:
			out = _amb_crack()
		SfxSynth.AMB_CREAK:
			out = _amb_creak()
		SfxSynth.AMB_CHIME:
			out = _amb_chime()
		SfxSynth.AMB_RUMBLE:
			out = _amb_rumble()
		SfxSynth.AMB_WIND:
			out = _amb_wind()
	return out


# --- Oggetti -------------------------------------------------------------------


## Cassa che si apre: scatto del fermo, cigolio del coperchio (stick-slip) e tonfo finale; 0,5 s.
static func _crate_open() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.5)
	var lp: float = 0.0
	var lp_thud: float = 0.0
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var x: float = _noise(601, i)
		lp += (x - lp) * 0.5
		var click: float = (x - lp) * exp(-t * 350.0) * 0.5
		click += sin(TAU * 1500.0 * t) * exp(-t * 250.0) * 0.25
		var tc: float = t - 0.05
		var creak: float = 0.0
		phase += TAU * (170.0 + 90.0 * clampf(tc / 0.32, 0.0, 1.0)) / SfxSynth.MIX_RATE
		if tc >= 0.0 and tc < 0.32:
			var slip: float = 0.55 + 0.25 * sin(TAU * 31.0 * tc) + 0.2 * sin(TAU * 47.0 * tc + 1.0)
			var saw: float = (
				sin(phase)
				+ sin(2.0 * phase) * 0.5
				+ sin(3.0 * phase) * 0.33
				+ sin(4.0 * phase) * 0.25
			)
			creak = saw * sin(PI * tc / 0.32) * slip * 0.3
		var tt: float = t - 0.38
		var thud: float = 0.0
		lp_thud += (x - lp_thud) * 0.1
		if tt >= 0.0:
			thud = (sin(TAU * 105.0 * tt) * 0.7 + lp_thud * 1.5) * exp(-tt * 38.0)
		out[i] = click + creak + thud
	return out


## Ricarica di una colonnina: ronzio elettrico che sale (140 -> 420 Hz) con crepitio sottile e
## un tintinnio finale morbido; 1,05 s.
static func _cell_charge() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(1.05)
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var rise: float = clampf(t / 0.8, 0.0, 1.0)
		phase += TAU * 140.0 * pow(3.0, rise) / SfxSynth.MIX_RATE
		var x: float = _noise(607, i)
		lp += (x - lp) * 0.4
		var swell: float = pow(sin(PI * 0.5 * rise), 2.0)
		var after: float = exp(-maxf(t - 0.8, 0.0) * 14.0)
		var trem: float = 0.8 + 0.2 * sin(TAU * (9.0 + 10.0 * rise) * t)
		var hum: float = (sin(phase) + sin(2.0 * phase) * 0.45 + sin(3.0 * phase) * 0.2) * 0.5
		var zap: float = (x - lp) * 0.14 * swell * (0.5 + 0.5 * sin(TAU * 53.0 * t))
		var tp: float = t - 0.8
		var ping: float = 0.0
		if tp >= 0.0:
			ping = (
				(sin(TAU * 1175.0 * tp) + sin(TAU * 2350.0 * tp) * 0.3) * exp(-tp * 10.0) * 0.55
			)
		out[i] = ((hum * swell * trem + zap) * after + ping) * minf(t / 0.01, 1.0)
	return out


## Accensione di una lampada: sfregamento breve, soffio di fiamma che cresce, tono caldo grave e
## crepitio sparso che si spegne; 1,0 s. Nessun lampeggio: è un suono unico.
static func _lamp_ignite() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(1.0)
	var lp: float = 0.0
	var f1: float = 0.0
	var f2: float = 0.0
	var crackle: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var x: float = _noise(613, i)
		lp += (x - lp) * 0.3
		var strike: float = (x - lp) * exp(-t * 28.0) * minf(t / 0.004, 1.0) * 0.6
		var body: float = pow(sin(PI * clampf((t - 0.08) / 0.55, 0.0, 1.0)), 2.0)
		var cutoff: float = 0.04 + 0.12 * body
		f1 += (_noise(614, i) - f1) * cutoff
		f2 += (f1 - f2) * cutoff
		var flame: float = f2 * 5.0 * body
		var tone_env: float = clampf((t - 0.1) / 0.25, 0.0, 1.0) * exp(-maxf(t - 0.4, 0.0) * 3.5)
		var tone: float = (
			(sin(TAU * 147.0 * t) + sin(TAU * 220.5 * t) * 0.5 + sin(TAU * 294.0 * t) * 0.3)
			* 0.25
			* tone_env
		)
		var spike: float = 0.0
		if _noise(615, i) > 0.993:
			spike = 1.6 if _noise(616, i) > 0.0 else -1.6
		crackle += (spike - crackle) * 0.35
		out[i] = strike + flame + tone + crackle * 0.3 * exp(-t * 3.0) * clampf(t / 0.1, 0.0, 1.0)
	return out


## Terminale che si apre: tre note digitali morbide ascendenti (660, 880, 1320 Hz) su un ronzio
## basso.
static func _terminal_open() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.55)
	var lp: float = 0.0
	var starts: Array[float] = [0.0, 0.1, 0.2]
	var freqs: Array[float] = [660.0, 880.0, 1320.0]
	var amps: Array[float] = [0.8, 0.7, 0.6]
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var x: float = _noise(621, i)
		lp += (x - lp) * 0.5
		var v: float = (x - lp) * exp(-t * 40.0) * 0.08
		for k: int in starts.size():
			var tk: float = t - starts[k]
			if tk < 0.0:
				continue
			var env: float = minf(tk / 0.004, 1.0) * exp(-tk * 14.0) * amps[k]
			v += (sin(TAU * freqs[k] * tk) + sin(TAU * freqs[k] * 2.0 * tk) * 0.2) * env
		out[i] = v + sin(TAU * 220.0 * t) * 0.1 * sin(PI * float(i) / n)
	return out


## Battito di tasto del terminale: un tic breve e secco ma tondo (1100 Hz), 0,07 s.
static func _terminal_tick() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.07)
	var lp: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var x: float = _noise(623, i)
		lp += (x - lp) * 0.3
		out[i] = (
			(sin(TAU * 1100.0 * t) * exp(-t * 70.0) + (x - lp) * exp(-t * 300.0) * 0.3)
			* minf(t / 0.003, 1.0)
		)
	return out


## Reperto raccolto: fruscio breve di terra e due tintinnii metallico-cristallini inarmonici;
## 0,55 s.
static func _find_pick() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.55)
	var lp_a: float = 0.0
	var lp_b: float = 0.0
	var freqs: Array[float] = [1250.0, 1930.0, 3010.0, 4400.0]
	var amps: Array[float] = [1.0, 0.55, 0.25, 0.1]
	var rates: Array[float] = [26.0, 34.0, 48.0, 70.0]
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var x: float = _noise(631, i)
		lp_a += (x - lp_a) * 0.4
		lp_b += (lp_a - lp_b) * 0.08
		var rustle: float = 0.0
		if t < 0.12:
			rustle = (lp_a - lp_b) * sin(PI * t / 0.12) * (0.6 + 0.4 * sin(TAU * 40.0 * t)) * 0.4
		var v: float = rustle
		for k: int in freqs.size():
			var tk: float = t - 0.1
			if tk >= 0.0:
				v += (
					sin(TAU * freqs[k] * tk)
					* exp(-tk * rates[k])
					* amps[k]
					* 0.4
					* minf(tk / 0.003, 1.0)
				)
			var tk2: float = t - 0.23
			if tk2 >= 0.0:
				v += (
					sin(TAU * freqs[k] * 1.12 * tk2)
					* exp(-tk2 * rates[k] * 1.2)
					* amps[k]
					* 0.18
					* minf(tk2 / 0.003, 1.0)
				)
		out[i] = v
	return out


## Uso dell'armadietto di soccorso: fruscio di stoffa e tre note morbide ascendenti (quinta,
## ottava), calde e rassicuranti; 0,9 s.
static func _aid_use() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.9)
	var lp: float = 0.0
	var lp2: float = 0.0
	var starts: Array[float] = [0.0, 0.14, 0.3]
	var freqs: Array[float] = [330.0, 495.0, 660.0]
	var amps: Array[float] = [1.0, 0.9, 0.5]
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		lp += (_noise(641, i) - lp) * 0.1
		lp2 += (lp - lp2) * 0.2
		var cloth: float = lp2 * 3.0 * pow(sin(PI * clampf(t / 0.35, 0.0, 1.0)), 2.0) * 0.5
		var v: float = cloth
		for k: int in starts.size():
			var tk: float = t - starts[k]
			if tk < 0.0:
				continue
			var env: float = minf(tk / 0.03, 1.0) * exp(-tk * 5.0) * amps[k]
			var f: float = freqs[k]
			v += (
				(sin(TAU * f * tk) + sin(TAU * 2.0 * f * tk) * 0.3 + sin(TAU * 3.0 * f * tk) * 0.12)
				* env
				* 0.5
			)
		out[i] = v
	return out


## Ingresso in un rifugio: soffio caldo di aria che cresce e si spegne, con un pad grave
## lievemente scordato (146,8 e 147,6 Hz); 1,4 s.
static func _refuge_enter() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(1.4)
	var lp: float = 0.0
	var lp2: float = 0.0
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var swell: float = pow(sin(PI * float(i) / n), 2.0)
		lp += (_noise(651, i) - lp) * 0.09
		lp2 += (lp - lp2) * 0.12
		var pad: float = (
			sin(TAU * 146.8 * t)
			+ sin(TAU * 147.6 * t) * 0.8
			+ sin(TAU * 220.0 * t) * 0.5
			+ sin(TAU * 293.7 * t) * 0.25
		)
		out[i] = lp2 * 6.0 * swell + pad * 0.3 * pow(swell, 1.5)
	return out


## Battito: un solo colpo basso e sordo (83 -> 48 Hz con un corpo a 118 Hz udibile anche su
## altoparlanti
## piccoli); 0,45 s. Il direttore lo ripete a <= 2 Hz.
static func _heartbeat() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.45)
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		phase += TAU * (48.0 + 35.0 * exp(-t * 25.0)) / SfxSynth.MIX_RATE
		lp += (_noise(661, i) - lp) * 0.06
		var body: float = sin(phase) * minf(t / 0.006, 1.0) * exp(-t * 11.0) * 0.5
		var mid: float = (sin(TAU * 118.0 * t) + sin(TAU * 177.0 * t) * 0.5) * exp(-t * 24.0) * 0.8
		out[i] = (body + mid + lp * exp(-t * 45.0) * 2.0) * minf(t / 0.004, 1.0)
	return out


# --- Eventi ambientali ---------------------------------------------------------


## Goccia in una caverna: nota che sale (800 -> 1500 Hz) e tre riflessi sempre più deboli e
## più scuri; 0,8 s. Area naturale (e un po' servizio/cristallo).
static func _amb_drip() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.8)
	var starts: Array[float] = [0.0, 0.17, 0.31, 0.46]
	var amps: Array[float] = [1.0, 0.3, 0.14, 0.06]
	var scales: Array[float] = [1.0, 0.85, 0.75, 0.7]
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var v: float = 0.0
		for k: int in starts.size():
			v += _drop(t - 0.006 - starts[k], 800.0 * scales[k]) * amps[k]
		out[i] = v
	return out


## Campione di una goccia: sinusoide che sale, attacco di 2 ms e decadimento rapido.
static func _drop(tk: float, f0: float) -> float:
	if tk < 0.0:
		return 0.0
	var phase: float = TAU * f0 * (tk + 0.9 * (tk - (1.0 - exp(-tk * 30.0)) / 30.0))
	return (sin(phase) + sin(2.0 * phase) * 0.12) * minf(tk / 0.002, 1.0) * exp(-tk * 38.0)


## Scricchiolio di roccia che si assesta: nove tic irregolari e sempre più radi (granulosi, tra 220
## e 900 Hz) con un fruscio di ghiaia; 0,7 s. Aree naturale e frattura.
static func _amb_crack() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(0.7)
	var starts: Array[float] = []
	var amps: Array[float] = []
	var freqs: Array[float] = []
	for k: int in 9:
		starts.append(0.02 + 0.062 * float(k) + 0.045 * _unit(SALT_CRACK, k))
		amps.append((0.35 + 0.65 * _unit(SALT_CRACK + 1, k)) * (1.0 - float(k) / 14.0))
		freqs.append(220.0 + 680.0 * _unit(SALT_CRACK + 2, k))
	var lp: float = 0.0
	var grit: float = 0.0
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var x: float = _noise(617, i)
		lp += (x - lp) * 0.35
		grit += (lp - grit) * 0.3
		var v: float = grit * 0.05 * sin(PI * float(i) / n)
		for k: int in starts.size():
			var tk: float = t - starts[k]
			if tk < 0.0 or tk > 0.06:
				continue
			v += (
				(lp * 0.8 + sin(TAU * freqs[k] * tk) * 0.7)
				* exp(-tk * 230.0)
				* amps[k]
				* minf(tk / 0.0008, 1.0)
			)
		out[i] = v
	return out


## Metallo che cede: cigolio lungo con inviluppo a stick-slip (una nota dente di sega con picco di
## risonanza a ~720 Hz che deriva lentamente) e un piccolo suono di assestamento finale; 1,8 s.
## Aree servizio e frattura.
static func _amb_creak() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(1.8)
	var phase: float = 0.0
	var slip_phase: float = 0.0
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var swell: float = pow(sin(PI * float(i) / n), 1.2)
		var f0: float = (
			88.0 + 22.0 * sin(TAU * 0.7 * t + 0.4) + 9.0 * sin(TAU * 1.9 * t) + 14.0 * t / 1.8
		)
		phase += TAU * f0 / SfxSynth.MIX_RATE
		slip_phase += TAU * (22.0 + 10.0 * sin(TAU * 1.1 * t)) / SfxSynth.MIX_RATE
		var slip: float = 0.3 + 0.7 * _sq(0.5 + 0.5 * sin(slip_phase))
		var v: float = 0.0
		for h: int in 10:
			var k: float = float(h + 1)
			var w: float = exp(-pow((k * f0 - 720.0) / 380.0, 2.0)) + 0.05
			v += sin(k * phase) * w / sqrt(k)
		var tp: float = t - 1.35
		var ring: float = 0.0
		if tp >= 0.0:
			ring = (sin(TAU * 1130.0 * tp) + sin(TAU * 1710.0 * tp) * 0.6) * exp(-tp * 9.0) * 0.12
			ring *= minf(tp / 0.003, 1.0)
		out[i] = v * slip * swell * 0.4 + ring
	return out


## Tintinnii di cristallo: quattro note di una scala pentatonica (1318, 1976, 1568, 2637 Hz) con
## armoniche inarmoniche, una copia leggermente scordata per il brillio (battimento) e un velo
## sostenuto; 2,6 s. Area cristallo.
static func _amb_chime() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(2.6)
	var starts: Array[float] = [0.0, 0.24, 0.5, 0.86]
	var freqs: Array[float] = [1318.5, 1975.5, 1568.0, 2637.0]
	var amps: Array[float] = [1.0, 0.8, 0.7, 0.45]
	var ratios: Array[float] = [1.0, 2.0, 2.76]
	var part_amps: Array[float] = [1.0, 0.3, 0.15]
	var rates: Array[float] = [2.2, 3.2, 4.5]
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var v: float = 0.0
		for k: int in starts.size():
			var tk: float = t - starts[k]
			if tk < 0.0 or tk > 1.6:
				continue
			var note: float = sin(TAU * freqs[k] * 1.0035 * tk) * 0.5 * exp(-tk * rates[0])
			for p: int in ratios.size():
				var f: float = freqs[k] * ratios[p]
				note += sin(TAU * f * tk) * part_amps[p] * exp(-tk * rates[p])
			v += note * minf(tk / 0.002, 1.0) * amps[k]
		var veil: float = pow(sin(PI * float(i) / n), 2.0)
		v += (sin(TAU * 659.3 * t) * 0.1 + sin(TAU * 988.0 * t + 0.7) * 0.06) * veil
		out[i] = v
	return out


## Rombo lontano: rumore a due poli molto grave (~100 Hz) con modulazione irregolare e toni a
## 46 e 71 Hz, più un velo di detriti a ~400 Hz (udibile anche su altoparlanti piccoli); 3,4 s.
static func _amb_rumble() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(3.4)
	var lp1: float = 0.0
	var lp2: float = 0.0
	var lp3: float = 0.0
	var n: float = float(out.size())
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var env: float = pow(sin(PI * float(i) / n), 1.4)
		var irregular: float = 0.55 + 0.45 * sin(TAU * 1.3 * t + 2.0 * sin(TAU * 0.4 * t))
		lp1 += (_noise(671, i) - lp1) * 0.045
		lp2 += (lp1 - lp2) * 0.06
		lp3 += (_noise(672, i) - lp3) * 0.12
		var body: float = lp2 * 10.0 + sin(TAU * 46.0 * t) * 0.25 + sin(TAU * 71.0 * t + 1.0) * 0.15
		var debris: float = lp3 * 0.5 * _sq(0.5 + 0.5 * sin(TAU * 2.7 * t))
		out[i] = body * irregular * env + debris * env * 0.5
	return out


## Aria in un condotto: rumore a banda stretta (risonanza ~420 Hz che deriva) con un secondo
## formante e un fischio tenue; swell di 3 s con raffiche lente. Area servizio.
static func _amb_wind() -> PackedFloat32Array:
	var out: PackedFloat32Array = _buffer(3.0)
	var low1: float = 0.0
	var band1: float = 0.0
	var low2: float = 0.0
	var band2: float = 0.0
	var whistle: float = 0.0
	var soft: float = 0.0
	var n: float = float(out.size())
	var damp: float = 0.2
	for i: int in out.size():
		var t: float = float(i) / SfxSynth.MIX_RATE
		var env: float = pow(sin(PI * float(i) / n), 2.0) * (0.7 + 0.3 * sin(TAU * 0.8 * t))
		var fc: float = 420.0 + 160.0 * sin(TAU * 0.33 * t) + 70.0 * sin(TAU * 0.9 * t + 1.0)
		var f: float = 2.0 * sin(PI * fc / SfxSynth.MIX_RATE)
		var f2: float = 2.0 * sin(PI * fc * 1.9 / SfxSynth.MIX_RATE)
		var x: float = _noise(681, i)
		low1 += f * band1
		var high1: float = x - low1 - damp * band1
		band1 += f * high1
		low2 += f2 * band2
		var high2: float = x - low2 - damp * band2
		band2 += f2 * high2
		whistle += TAU * (690.0 + 60.0 * sin(TAU * 0.5 * t)) / SfxSynth.MIX_RATE
		soft += (band1 * 0.6 + band2 * 0.25 - soft) * 0.3
		out[i] = (soft + sin(whistle) * 0.05) * env
	return out


# --- Strumenti -----------------------------------------------------------------


static func _sq(x: float) -> float:
	return x * x


static func _buffer(seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(seconds * SfxSynth.MIX_RATE))
	return out


## Rumore bianco deterministico in [-1, 1) dall'`Rng` a interi.
static func _noise(seed_value: int, index: int) -> float:
	return float(Rng.hash1(seed_value, index) & 0xFFFF) / 32768.0 - 1.0


## Valore deterministico in [0, 1) per `(seed, index)`.
static func _unit(seed_value: int, index: int) -> float:
	return float(Rng.hash1(seed_value, index) & 0xFFFF) / 65536.0
