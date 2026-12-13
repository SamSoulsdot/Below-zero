class_name DigSystem
extends RefCounted
## Avanzamento dello scavo di una cella (GDD §5.4 [B-06]).
##
## Tempo di scavo = tempo base per durezza ÷ potenza dello strumento. Con il
## piccone base (potenza 1,0) si scavano H1–H3; H4 è «troppo duro» (nessun
## avanzamento, feedback dedicato). L'avanzamento usa solo il `delta` ricevuto
## (tempo di gioco), mai l'orologio di sistema. Se il bersaglio cambia o il
## pulsante viene rilasciato il progresso residuo decade in circa 1 s: a pulsante
## rilasciato il chiamante deve continuare a passare lo stesso bersaglio.

## Tempo base (s) per durezza H1..H4 (indice = durezza).
const BASE_TIME: Array[float] = [0.0, 0.35, 0.8, 1.6, 3.2]
## Potenza del piccone base e durezza massima scavabile con esso.
const BASE_TOOL_POWER: float = 1.0
const BASE_TOOL_MAX_HARDNESS: int = 3
## Secondi in cui il progresso residuo decade del tutto quando si rilascia lo scavo.
const DECAY_SECONDS: float = 1.0
## Numero di stadi di crepe mostrati (0 = nessuna crepa).
const CRACK_STAGES: int = 3

var tool_power: float = BASE_TOOL_POWER
var max_hardness: int = BASE_TOOL_MAX_HARDNESS
var target: Vector2i = DigTargeting.NONE
var progress: float = 0.0
var too_hard: bool = false


## Frazione di avanzamento 0..1 del bersaglio corrente.
func fraction(world: WorldModel) -> float:
	if target == DigTargeting.NONE:
		return 0.0
	var total: float = _total_time(world.terrain_at(target))
	if total <= 0.0:
		return 0.0
	return clampf(progress / total, 0.0, 1.0)


## Stadio di crepe 0..3 per la frazione indicata.
func crack_stage(world: WorldModel) -> int:
	var f: float = fraction(world)
	if f <= 0.0:
		return 0
	return mini(int(f * CRACK_STAGES) + 1, CRACK_STAGES)


## Fa avanzare lo scavo. `held` indica se il pulsante di scavo è premuto e
## `new_target` il bersaglio scelto da `DigTargeting.pick`. Restituisce la cella
## scavata in questo passo, oppure `DigTargeting.NONE`.
func step(world: WorldModel, delta: float, held: bool, new_target: Vector2i) -> Vector2i:
	if new_target != target:
		target = new_target
		progress = 0.0
	too_hard = false
	if not held or target == DigTargeting.NONE:
		_decay(world, delta)
		return DigTargeting.NONE
	var terrain: int = world.terrain_at(target)
	if not Terrain.is_diggable(terrain):
		progress = 0.0
		return DigTargeting.NONE
	if Terrain.hardness(terrain) > max_hardness:
		too_hard = true
		progress = 0.0
		return DigTargeting.NONE
	progress += delta
	if progress >= _total_time(terrain):
		var done: Vector2i = target
		world.dig(done)
		progress = 0.0
		target = DigTargeting.NONE
		return done
	return DigTargeting.NONE


## Il progresso scende dell'intero tempo di scavo in `DECAY_SECONDS` (≈1 s, TD §9.2).
func _decay(world: WorldModel, delta: float) -> void:
	var total: float = 0.0
	if target != DigTargeting.NONE:
		total = _total_time(world.terrain_at(target))
	if total <= 0.0:
		progress = 0.0
		return
	progress = maxf(0.0, progress - total / DECAY_SECONDS * delta)


func _total_time(terrain: int) -> float:
	var hardness: int = Terrain.hardness(terrain)
	if hardness < 1 or hardness >= BASE_TIME.size():
		return 0.0
	return BASE_TIME[hardness] / tool_power
