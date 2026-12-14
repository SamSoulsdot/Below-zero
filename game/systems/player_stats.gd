class_name PlayerStats
extends RefCounted
## Salute e Energia del giocatore (GDD §5.8, §5.9; B-04, B-05, P-14, P-15).
##
## Solo due valori più la capienza dello zaino (in `Inventory`). Deterministico:
## nessun tempo di sistema, nessun RNG; il tempo entra solo tramite `update(delta)`.

signal damaged(amount: int, source: StringName)
signal died(source: StringName)
## 0 normale (>25%), 1 (≤25%), 2 (≤10%), 3 (Energia 0: luce di emergenza).
signal energy_state_changed(state: int)

const MAX_HEALTH: float = 100.0
const MAX_ENERGY: float = 600.0
const INVULNERABILITY_S: float = 0.8
## Consumo della lampada accesa, unità al secondo (25 min ≈ 600 u).
const LAMP_DRAIN_PER_S: float = 0.4
## Il recupero lento non porta oltre questa frazione della salute massima.
const REGEN_CAP_FRACTION: float = 0.4
const REGEN_DELAY_S: float = 20.0
## Provvisorio (prototipo M2): velocità del recupero lento, salute al secondo.
const REGEN_PER_S: float = 1.0
const STATE_LOW_FRACTION: float = 0.25
const STATE_CRITICAL_FRACTION: float = 0.10
## Moltiplicatori del raggio della lampada per stato (P-14). Mai 0.
const LAMP_FACTORS: Array[float] = [1.0, 0.7, 0.45, 0.25]

var health: float = MAX_HEALTH
var energy: float = MAX_ENERGY

var _invulnerable_s: float = 0.0
var _calm_s: float = 0.0
var _energy_state: int = 0


## Applica danno. False se in invulnerabilità, già morto o `amount` non positivo.
func damage(amount: float, source: StringName) -> bool:
	if is_dead() or _invulnerable_s > 0.0 or amount <= 0.0:
		return false
	health = maxf(0.0, health - amount)
	_invulnerable_s = INVULNERABILITY_S
	_calm_s = 0.0
	damaged.emit(int(ceilf(amount)), source)
	if health <= 0.0:
		died.emit(source)
	return true


## Avanza di `delta` secondi: lampada, invulnerabilità, recupero lento.
func update(delta: float, lamp_on: bool, in_danger: bool) -> void:
	if delta <= 0.0:
		return
	_invulnerable_s = maxf(0.0, _invulnerable_s - delta)
	if lamp_on and energy > 0.0:
		energy = maxf(0.0, energy - LAMP_DRAIN_PER_S * delta)
		_refresh_energy_state()
	if is_dead():
		return
	if in_danger:
		_calm_s = 0.0
		return
	_calm_s = minf(_calm_s + delta, REGEN_DELAY_S)
	var cap: float = MAX_HEALTH * REGEN_CAP_FRACTION
	if _calm_s >= REGEN_DELAY_S and health < cap:
		health = minf(cap, health + REGEN_PER_S * delta)


## Segnala un pericolo presente (azzera il conto del recupero).
func note_danger() -> void:
	_calm_s = 0.0


## Cura (kit medico): può superare il limite del recupero lento, mai la salute massima.
func heal(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	health = minf(MAX_HEALTH, health + amount)


func add_energy(amount: float) -> void:
	if amount <= 0.0:
		return
	energy = minf(MAX_ENERGY, energy + amount)
	_refresh_energy_state()


## Consuma Energia (scanner ecc.). False, senza consumare, se insufficiente.
func use_energy(amount: float) -> bool:
	if amount < 0.0 or energy < amount:
		return false
	energy -= amount
	_refresh_energy_state()
	return true


## Moltiplicatore del raggio della lampada (mai 0: luce di emergenza a Energia 0).
func lamp_factor() -> float:
	return LAMP_FACTORS[_state_for(energy_fraction())]


## Stato corrente dell'Energia (0..3).
func energy_state() -> int:
	return _energy_state


func is_dead() -> bool:
	return health <= 0.0


func is_invulnerable() -> bool:
	return _invulnerable_s > 0.0


func health_fraction() -> float:
	return health / MAX_HEALTH


func energy_fraction() -> float:
	return energy / MAX_ENERGY


## Ricarica gratuita alla base: tutto pieno, invulnerabilità azzerata.
func restore_at_base() -> void:
	health = MAX_HEALTH
	energy = MAX_ENERGY
	_invulnerable_s = 0.0
	_calm_s = 0.0
	_refresh_energy_state()


func to_dict() -> Dictionary:
	return {
		"health": health,
		"energy": energy,
		"invulnerable": _invulnerable_s,
		"calm": _calm_s,
	}


## Ricostruisce da `to_dict()`; null se tipi o intervalli non sono validi.
static func from_dict(d: Dictionary) -> PlayerStats:
	var limits: Dictionary = {
		"health": MAX_HEALTH,
		"energy": MAX_ENERGY,
		"invulnerable": INVULNERABILITY_S,
		"calm": REGEN_DELAY_S,
	}
	var values: Dictionary = {}
	for key: String in limits:
		if not d.has(key):
			return null
		var raw: Variant = d[key]
		if typeof(raw) != TYPE_FLOAT and typeof(raw) != TYPE_INT:
			return null
		var value: float = float(raw)
		if is_nan(value) or value < 0.0 or value > float(limits[key]):
			return null
		values[key] = value
	var stats: PlayerStats = PlayerStats.new()
	stats.health = values["health"]
	stats.energy = values["energy"]
	stats._invulnerable_s = values["invulnerable"]
	stats._calm_s = values["calm"]
	stats._energy_state = _state_for(stats.energy_fraction())
	return stats


static func _state_for(fraction: float) -> int:
	if fraction <= 0.0:
		return 3
	if fraction <= STATE_CRITICAL_FRACTION:
		return 2
	if fraction <= STATE_LOW_FRACTION:
		return 1
	return 0


func _refresh_energy_state() -> void:
	var state: int = _state_for(energy_fraction())
	if state != _energy_state:
		_energy_state = state
		energy_state_changed.emit(state)
