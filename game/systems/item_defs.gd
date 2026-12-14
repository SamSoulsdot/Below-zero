class_name ItemDefs
extends RefCounted
## Definizioni degli oggetti trasportabili (GDD §5.7). Solo dati: nessun testo di gioco.

const ORE: int = 1
const SUPPORT: int = 2

## Peso in kg per unità. Provvisorio (prototipo M2).
const ORE_WEIGHT: float = 0.5
## Provvisorio (prototipo M2).
const SUPPORT_WEIGHT: float = 1.0


## Vero se `item` è un identificativo noto.
static func is_valid(item: int) -> bool:
	return item == ORE or item == SUPPORT


## Peso in kg di una unità (0 se l'oggetto è sconosciuto).
static func weight_of(item: int) -> float:
	match item:
		ORE:
			return ORE_WEIGHT
		SUPPORT:
			return SUPPORT_WEIGHT
	return 0.0


## Chiave di localizzazione del nome (P-34).
static func name_key(item: int) -> StringName:
	match item:
		ORE:
			return &"item.ore"
		SUPPORT:
			return &"item.support"
	return &""


## Vero per i materiali (raggruppati per tipo nello zaino); il puntello è consumabile.
static func is_material(item: int) -> bool:
	return item == ORE
