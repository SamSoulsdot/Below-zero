class_name PlayerState
extends RefCounted
## Stato del giocatore che si salva con il mondo (GDD §5.22): statistiche, zaino,
## puntelli di equipaggiamento e zaini lasciati. Nessun nodo, nessuna logica.

## Puntelli che si hanno alla partenza e dopo il rifornimento alla base (B-12, provvisorio).
const START_SUPPORTS: int = 3
const MAX_SUPPORTS: int = 9

var stats: PlayerStats = PlayerStats.new()
var inventory: Inventory = Inventory.new()
var backpacks: BackpackStore = BackpackStore.new()
## Puntelli di equipaggiamento: restano al giocatore alla morte (GDD §5.9).
var supports: int = START_SUPPORTS
