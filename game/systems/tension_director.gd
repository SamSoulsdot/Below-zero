class_name TensionDirector
extends RefCounted
## Regista della tensione (GDD §5.12, TECHNICAL_DESIGN §13): un valore 0..1 che sale con
## il tempo trascorso in esplorazione (più in fretta con la lampada debole) e, a soglia,
## richiede un evento orrorifico. Barriere (guardrail): almeno `MIN_GAP_S` secondi tra due
## eventi maggiori [B-09], nessun evento mentre la creatura è in azione o poco dopo un danno,
## intensità ridotta con gli effetti ridotti. Nessun danno diretto; nessun contenuto
## narrativo: l'evento è una sagoma ai bordi della luce e un indicatore visivo.
## Deterministico: la direzione dell'evento è una funzione di (seed, indice evento).

signal event_requested(angle_index: int, intensity: float)

const MIN_GAP_S: float = 90.0
## Secondi di esplorazione per portare la tensione da 0 a 1 (provvisorio, B-09).
const RISE_SECONDS: float = 120.0
const LOW_LAMP_RISE_BONUS: float = 0.5
const AFTER_DANGER_QUIET_S: float = 15.0
const AFTER_EVENT_TENSION: float = 0.25
const ANGLE_STEPS: int = 8
const SALT: int = 0x100C

var tension: float = 0.0
var seconds_since_event: float = 0.0
var events_fired: int = 0
var reduced_effects: bool = false
var world_seed: int = 0

var _since_danger: float = AFTER_DANGER_QUIET_S


## `lamp_low`: Energia ≤ 25%; `danger`: la creatura è attiva o il giocatore ha subito danno.
func update(delta: float, lamp_low: bool, danger: bool) -> void:
	seconds_since_event += delta
	_since_danger = 0.0 if danger else _since_danger + delta
	var rise: float = delta / RISE_SECONDS * (1.0 + (LOW_LAMP_RISE_BONUS if lamp_low else 0.0))
	tension = minf(1.0, tension + rise)
	if tension >= 1.0 and can_fire():
		fire()


## Vero se le barriere permettono un evento maggiore ora.
func can_fire() -> bool:
	return seconds_since_event >= MIN_GAP_S and _since_danger >= AFTER_DANGER_QUIET_S


## Fa partire un evento (anche forzato dai test e dagli strumenti di sviluppo).
func fire() -> void:
	var angle_index: int = Rng.hash2(world_seed, events_fired, SALT) % ANGLE_STEPS
	events_fired += 1
	seconds_since_event = 0.0
	tension = AFTER_EVENT_TENSION
	event_requested.emit(angle_index, 0.5 if reduced_effects else 1.0)
