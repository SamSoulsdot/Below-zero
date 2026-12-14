class_name ExtractSystem
extends RefCounted
## Estrazione di un giacimento: azione separata, a pressione tenuta (GDD §5.5, B-07).
##
## Ogni colpo completato rende 1–3 unità (deterministico: dipende da seed, cella e colpi
## rimasti, mai da un generatore con stato) e consuma un colpo del giacimento; a zero
## colpi il giacimento diventa roccia sterile (salvata nel delta). Se lo zaino non può
## accogliere altro l'estrazione non parte (nessuna perdita silenziosa).
## Scavare un giacimento intatto, invece, rende solo il 25% (P-35): vedi `dig_yield`.

signal extracted(cell: Vector2i, units: int)
signal exhausted(cell: Vector2i)

## Durata (s) di un colpo per durezza della roccia 1..4 (provvisorio, B-07).
const HIT_TIME: Array[float] = [0.0, 0.5, 0.7, 1.0, 1.8]
const MIN_UNITS: int = 1
const MAX_UNITS: int = 3
const DIG_YIELD_PERCENT: int = 25
const DECAY_SECONDS: float = 1.0
const SALT_UNITS: int = 0x100B

var target: Vector2i = DigTargeting.NONE
var progress: float = 0.0
## True se il bersaglio supera la durezza del piccone o lo zaino è pieno.
var blocked: bool = false


## Unità rese dal colpo che consuma il colpo `hits_left` del giacimento in `cell`.
static func units_for_hit(world_seed: int, cell: Vector2i, hits_left: int) -> int:
	var span: int = MAX_UNITS - MIN_UNITS + 1
	return MIN_UNITS + Rng.hash3(world_seed, cell.x, cell.y, SALT_UNITS + hits_left) % span


## Resa dello scavo diretto di un giacimento intatto con `hits_left` colpi (25%, P-35).
static func dig_yield(world_seed: int, cell: Vector2i, hits_left: int) -> int:
	var expected: int = 0
	for hit: int in range(1, hits_left + 1):
		expected += units_for_hit(world_seed, cell, hit)
	return expected * DIG_YIELD_PERCENT / 100


## Frazione 0..1 del colpo in corso.
func fraction(world: WorldModel) -> float:
	var total: float = _hit_time(world, target)
	if target == DigTargeting.NONE or total <= 0.0:
		return 0.0
	return clampf(progress / total, 0.0, 1.0)


## Avanza l'estrazione. Restituisce le unità aggiunte allo zaino in questo passo (0 se nessuna).
func step(
	world: WorldModel,
	inventory: Inventory,
	max_hardness: int,
	delta: float,
	held: bool,
	new_target: Vector2i,
) -> int:
	if new_target != target:
		target = new_target
		progress = 0.0
	blocked = false
	if not held or target == DigTargeting.NONE or not world.has_intact_deposit(target):
		_decay(world, delta)
		return 0
	if Terrain.hardness(world.terrain_at(target)) > max_hardness:
		blocked = true
		progress = 0.0
		return 0
	if not _fits(world, inventory):
		blocked = true
		progress = 0.0
		return 0
	progress += delta
	if progress < _hit_time(world, target):
		return 0
	progress = 0.0
	return _complete_hit(world, inventory)


## True se le unità del prossimo colpo entrano per intero nello zaino (limite 125%).
func _fits(world: WorldModel, inventory: Inventory) -> bool:
	var wanted: int = units_for_hit(world.world_seed, target, world.deposit_at(target))
	var limit: float = inventory.capacity_kg * Inventory.HARD_LIMIT_RATIO
	return inventory.total_weight() + float(wanted) * ItemDefs.weight_of(ItemDefs.ORE) <= limit


func _complete_hit(world: WorldModel, inventory: Inventory) -> int:
	var cell: Vector2i = target
	var hits_left: int = world.deposit_at(cell)
	var wanted: int = units_for_hit(world.world_seed, cell, hits_left)
	var units: int = inventory.add(ItemDefs.ORE, wanted)
	if units < wanted:
		# Non entra tutto: il colpo non si consuma e non si perde nulla (zaino pieno).
		inventory.remove(ItemDefs.ORE, units)
		blocked = true
		return 0
	if hits_left <= 1:
		world.set_deposit(cell, ChunkData.DEPOSIT_EXHAUSTED)
		exhausted.emit(cell)
	else:
		world.set_deposit(cell, hits_left - 1)
	extracted.emit(cell, units)
	return units


func _decay(world: WorldModel, delta: float) -> void:
	var total: float = _hit_time(world, target)
	if total <= 0.0:
		progress = 0.0
		return
	progress = maxf(0.0, progress - total / DECAY_SECONDS * delta)


func _hit_time(world: WorldModel, cell: Vector2i) -> float:
	if cell == DigTargeting.NONE:
		return 0.0
	var hardness: int = Terrain.hardness(world.terrain_at(cell))
	if hardness < 1 or hardness >= HIT_TIME.size():
		return 0.0
	return HIT_TIME[hardness]
