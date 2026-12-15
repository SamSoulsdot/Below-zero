class_name ObjectEffects
extends RefCounted
## Effetti degli oggetti interagibili (gen_version >= 5). Valori provvisori da bilanciare
## (B-xx). Nessun testo: le chiavi di messaggio sono in `UiStrings`. Ogni oggetto si usa una
## volta sola; un oggetto inutile in questo momento (risorsa già piena) non si consuma.

enum Result { OK, NOT_NEEDED }

## Distanza (px) entro cui si usa un oggetto.
const REACH_PX: float = 24.0
const NO_OBJECT: Vector2i = Vector2i(-99999, -99999)

## Puntelli contenuti in una cassa di rifornimenti.
const SUPPLY_SUPPORTS: int = 2
## Frazione dell'Energia massima ricaricata da una colonnina.
const CELL_ENERGY_FRACTION: float = 0.45
## Salute ripristinata da un armadietto di soccorso.
const AID_HEALTH: float = 40.0
## Minerale necessario per un puntello al banco della stazione.
const ORE_PER_SUPPORT: int = 2
const MESSAGES: Dictionary = {
	ChunkData.DECOR_SUPPLY_CRATE: &"ui.use.crate",
	ChunkData.DECOR_CELL_RACK: &"ui.use.cell",
	ChunkData.DECOR_AID_LOCKER: &"ui.use.aid",
	ChunkData.DECOR_SERVICE_LAMP: &"ui.use.lamp",
	ChunkData.DECOR_FIND: &"ui.use.find",
}
const MESSAGES_NOT_NEEDED: Dictionary = {
	ChunkData.DECOR_SUPPLY_CRATE: &"ui.use.crate_full",
	ChunkData.DECOR_CELL_RACK: &"ui.use.cell_full",
	ChunkData.DECOR_AID_LOCKER: &"ui.use.aid_full",
}
const SOUNDS: Dictionary = {
	ChunkData.DECOR_SUPPLY_CRATE: &"crate_open",
	ChunkData.DECOR_CELL_RACK: &"cell_charge",
	ChunkData.DECOR_AID_LOCKER: &"aid_use",
	ChunkData.DECOR_SERVICE_LAMP: &"lamp_ignite",
	ChunkData.DECOR_FIND: &"find_pick",
	ChunkData.DECOR_TERMINAL: &"terminal_open",
}


## True se l'oggetto `code` richiede il tempo di pressione lungo (tutti, meno il terminale).
static func is_usable(code: int) -> bool:
	return ChunkData.is_object(code)


## Applica l'effetto al giocatore. `NOT_NEEDED` (nulla cambia) se non serve ora.
static func apply(code: int, player: Player) -> int:
	match code:
		ChunkData.DECOR_SUPPLY_CRATE:
			if player.supports >= PlayerState.MAX_SUPPORTS:
				return Result.NOT_NEEDED
			player.supports = mini(player.supports + SUPPLY_SUPPORTS, PlayerState.MAX_SUPPORTS)
		ChunkData.DECOR_CELL_RACK:
			if player.stats.energy >= PlayerStats.MAX_ENERGY - 1.0:
				return Result.NOT_NEEDED
			player.stats.add_energy(PlayerStats.MAX_ENERGY * CELL_ENERGY_FRACTION)
		ChunkData.DECOR_AID_LOCKER:
			if player.stats.health >= PlayerStats.MAX_HEALTH - 0.5:
				return Result.NOT_NEEDED
			player.stats.heal(AID_HEALTH)
	return Result.OK


## Chiave del messaggio mostrato all'uso (esito `result`); vuota se nessuno.
static func message_key(code: int, result: int) -> StringName:
	var table: Dictionary = MESSAGES_NOT_NEEDED if result == Result.NOT_NEEDED else MESSAGES
	return table.get(code, &"") as StringName


## Identificativo dell'effetto sonoro dell'uso (vuoto se nessuno).
static func sound_for(code: int, result: int) -> StringName:
	if result == Result.NOT_NEEDED:
		return &"terminal_tick"
	return SOUNDS.get(code, &"") as StringName


## Oggetto interagibile più vicino al punto `point` (px) entro `REACH_PX`; `NO_OBJECT` se
## nessuno. Gli oggetti già usati non contano (il loro codice non è più un oggetto).
static func nearest_object(model: WorldModel, point: Vector2) -> Vector2i:
	if not WorldParams.uses_objects(model.gen_version):
		return NO_OBJECT
	var center: Vector2i = WorldParams.cell_of_point(point)
	var best: Vector2i = NO_OBJECT
	var best_distance: float = REACH_PX
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var cell: Vector2i = center + Vector2i(dx, dy)
			if not ChunkData.is_object(model.decor_at(cell)):
				continue
			# Come lo sprite (`ChunkView`): un oggetto senza parete a nord non si vede né si usa.
			if model.is_solid(cell) or not model.is_solid(cell + Vector2i.UP):
				continue
			var distance: float = WorldParams.cell_center(cell).distance_to(point)
			if distance < best_distance:
				best_distance = distance
				best = cell
	return best


## Banco della stazione: un puntello per `ORE_PER_SUPPORT` minerale della scorta.
## False se la scorta non basta o i puntelli sono al massimo.
static func craft_support(player: Player, journal: Journal) -> bool:
	if player.supports >= PlayerState.MAX_SUPPORTS:
		return false
	if not journal.spend_ore(ORE_PER_SUPPORT):
		return false
	player.supports += 1
	journal.supports_made += 1
	return true


## Rientro alla stazione: il minerale dello zaino entra nella scorta, Salute ed Energia si
## ripristinano e la spedizione si chiude. Restituisce il minerale depositato.
static func bank_return(player: Player, journal: Journal) -> int:
	var ore: int = player.inventory.remove(ItemDefs.ORE, player.inventory.count(ItemDefs.ORE))
	journal.bank_ore(ore)
	journal.returns += 1
	journal.expedition_no += 1
	journal.expedition_active = false
	player.stats.restore_at_base()
	return ore
