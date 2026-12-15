class_name ThreatMenace
extends RefCounted
## Minaccia percepita da una creatura (0..1): funzione pura e liscia della distanza, con pesi
## per stato, linea di vista e rifugio. La usano luci e audio per «stringere» l'atmosfera
## senza che il giocatore perda il controllo. Nessuna informazione sulla natura della creatura.

## Peso per stato (indice = valore di `CreatureBrain.State`): DORMANT, ALERT, CHASE, TELEGRAPH,
## ATTACK, RETREAT, SEARCH, PROWL.
const STATE_WEIGHT: Array[float] = [0.0, 0.85, 1.0, 1.0, 1.0, 0.25, 0.55, 0.7]
## Fattore se la creatura non ha linea di vista sul giocatore (lo sente soltanto).
const NO_SIGHT_FACTOR: float = 0.65
## Fattore se il giocatore è in un rifugio: la presenza si avverte, la minaccia è attenuata.
const REFUGE_FACTOR: float = 0.3


## Minaccia di una creatura: `smoothstep` della vicinanza per il peso dello stato. Non
## crescente con la distanza (a parità di stato, vista e rifugio). 0 se dormiente.
static func of_creature(
	def: CreatureDef, distance_cells: float, state: int, has_los: bool, in_refuge: bool
) -> float:
	if state < 0 or state >= STATE_WEIGHT.size():
		return 0.0
	var weight: float = STATE_WEIGHT[state]
	if weight <= 0.0:
		return 0.0
	var span: float = maxf(def.menace_far_cells - def.menace_near_cells, 0.001)
	var closeness: float = 1.0 - clampf((distance_cells - def.menace_near_cells) / span, 0.0, 1.0)
	var value: float = closeness * closeness * (3.0 - 2.0 * closeness) * weight
	if not has_los:
		value *= NO_SIGHT_FACTOR
	if in_refuge:
		value *= REFUGE_FACTOR
	return clampf(value, 0.0, 1.0)
