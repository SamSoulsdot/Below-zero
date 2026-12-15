class_name AmbientScheduler
extends RefCounted
## Scelte deterministiche del direttore audio per gli eventi ambientali e la minaccia (Ciclo 4).
##
## Funzioni statiche pure di `(seme, indice, tema)`: nessuno stato, nessuna allocazione, stessi
## byte su ogni piattaforma. Il direttore tiene il contatore degli eventi e il tempo. Nessun
## evento dice nulla sull'origine di ciò che si sente (N-01…N-15): solo materiali fisici neutri.

## Seme fisso degli eventi ambientali (stessa sequenza a ogni partita, indipendente dal mondo).
const DEFAULT_SEED: int = 0x4D1B
## Intervallo tra due eventi ambientali, in secondi.
const MIN_DELAY_S: float = 6.0
const MAX_DELAY_S: float = 20.0
## Distanza dal giocatore, in celle.
const MIN_CELLS: int = 6
const MAX_CELLS: int = 14
## Minaccia: soglia sopra cui parte il battito e frequenza (Hz) alla minaccia minima e massima.
const HEART_THRESHOLD: float = 0.45
const HEART_MIN_HZ: float = 0.6
const HEART_MAX_HZ: float = 2.0
## Minaccia: soglia sopra cui il bed si abbassa e riduzione massima (dB, positiva).
const DUCK_THRESHOLD: float = 0.35
const DUCK_MAX_DB: float = 10.0
const SALT_DELAY: int = 0x5101
const SALT_EVENT: int = 0x5102
const SALT_ANGLE: int = 0x5103
const SALT_DISTANCE: int = 0x5104
const SALT_PITCH: int = 0x5105
## Toni (rapporti di `pitch_scale`) dei tintinnii: scala pentatonica, mai sotto 0,75.
const CHIME_PITCHES: Array[float] = [0.75, 1.0, 1.125, 1.25, 1.5]
## Tabelle degli eventi per tema (indice = `AreaTheme`); le ripetizioni sono i pesi.
const NATURAL_EVENTS: Array[StringName] = [
	SfxSynth.AMB_DRIP,
	SfxSynth.AMB_DRIP,
	SfxSynth.AMB_DRIP,
	SfxSynth.AMB_DRIP,
	SfxSynth.AMB_CRACK,
	SfxSynth.AMB_CRACK,
	SfxSynth.AMB_CRACK,
	SfxSynth.AMB_RUMBLE,
	SfxSynth.AMB_RUMBLE,
]
const SERVICE_EVENTS: Array[StringName] = [
	SfxSynth.AMB_CREAK,
	SfxSynth.AMB_CREAK,
	SfxSynth.AMB_CREAK,
	SfxSynth.AMB_CREAK,
	SfxSynth.AMB_WIND,
	SfxSynth.AMB_WIND,
	SfxSynth.AMB_WIND,
	SfxSynth.AMB_DRIP,
	SfxSynth.AMB_RUMBLE,
]
const CRYSTAL_EVENTS: Array[StringName] = [
	SfxSynth.AMB_CHIME,
	SfxSynth.AMB_CHIME,
	SfxSynth.AMB_CHIME,
	SfxSynth.AMB_CHIME,
	SfxSynth.AMB_CHIME,
	SfxSynth.AMB_CHIME,
	SfxSynth.AMB_DRIP,
	SfxSynth.AMB_WIND,
]
const FRACTURE_EVENTS: Array[StringName] = [
	SfxSynth.AMB_CRACK,
	SfxSynth.AMB_CRACK,
	SfxSynth.AMB_CRACK,
	SfxSynth.AMB_CRACK,
	SfxSynth.AMB_CREAK,
	SfxSynth.AMB_CREAK,
	SfxSynth.AMB_CREAK,
	SfxSynth.AMB_RUMBLE,
	SfxSynth.AMB_RUMBLE,
]


## Ritardo (s) prima dell'evento numero `index`, in [MIN_DELAY_S, MAX_DELAY_S].
static func delay_s(seed_value: int, index: int) -> float:
	return lerpf(MIN_DELAY_S, MAX_DELAY_S, _unit(Rng.hash2(seed_value, index, SALT_DELAY)))


## Evento ambientale dell'evento numero `index` per il tema `theme` (valore di `AreaTheme`).
static func event_id(seed_value: int, theme: int, index: int) -> StringName:
	var table: Array[StringName] = events_for(theme)
	return table[Rng.hash2(seed_value, index, SALT_EVENT) % table.size()]


## Tabella degli eventi possibili per un tema; un tema ignoto vale «naturale».
static func events_for(theme: int) -> Array[StringName]:
	match theme:
		AreaTheme.SERVICE:
			return SERVICE_EVENTS
		AreaTheme.CRYSTAL:
			return CRYSTAL_EVENTS
		AreaTheme.FRACTURE:
			return FRACTURE_EVENTS
	return NATURAL_EVENTS


## Spostamento (px) dal giocatore alla sorgente: direzione qualsiasi, 6–14 celle di distanza.
static func offset_px(seed_value: int, index: int) -> Vector2:
	var angle: float = _unit(Rng.hash2(seed_value, index, SALT_ANGLE)) * TAU
	var cells: float = lerpf(
		float(MIN_CELLS), float(MAX_CELLS), _unit(Rng.hash2(seed_value, index, SALT_DISTANCE))
	)
	return Vector2.from_angle(angle) * cells * float(WorldParams.CELL_PX)


## `pitch_scale` dell'evento: lieve variazione per ogni suono; i tintinnii usano la scala
## pentatonica `CHIME_PITCHES`.
static func pitch_for(seed_value: int, index: int, id: StringName) -> float:
	var h: int = Rng.hash2(seed_value, index, SALT_PITCH)
	if id == SfxSynth.AMB_CHIME:
		return CHIME_PITCHES[h % CHIME_PITCHES.size()]
	return lerpf(0.88, 1.12, _unit(h))


## Intervallo (s) tra due battiti per la minaccia `menace` (0..1): da 1/HEART_MIN_HZ a
## 1/HEART_MAX_HZ, mai sotto 0,5 s (≤ 2 Hz).
static func heartbeat_interval(menace: float) -> float:
	var t: float = clampf((menace - HEART_THRESHOLD) / (1.0 - HEART_THRESHOLD), 0.0, 1.0)
	return 1.0 / lerpf(HEART_MIN_HZ, HEART_MAX_HZ, t)


## Riduzione (dB, <= 0) del bed per la minaccia `menace`: nulla sotto la soglia, liscia sopra.
static func bed_duck_db(menace: float) -> float:
	var t: float = clampf((menace - DUCK_THRESHOLD) / (1.0 - DUCK_THRESHOLD), 0.0, 1.0)
	return -DUCK_MAX_DB * t * t * (3.0 - 2.0 * t)


## Valore deterministico in [0, 1) da un hash a 32 bit.
static func _unit(hash_value: int) -> float:
	return float(hash_value & 0xFFFF) / 65536.0
