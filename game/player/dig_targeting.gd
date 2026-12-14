class_name DigTargeting
extends RefCounted
## Scelta del bersaglio di scavo (GDD §5.4, TECHNICAL_DESIGN §9.1, P-35, CX-29).
##
## Cardinali prima: la cella bersaglio è sempre una delle quattro adiacenti (mai una
## diagonale, che si aprirebbe in una tasca irraggiungibile). I candidati sono i
## cardinali che stanno davanti allo sguardo, dal più allineato al meno; a parità
## (sguardo diagonale) vince quello sull'asse dell'ultimo movimento. Si sceglie il primo
## candidato solido e non indistruttibile. Nessun nodo: puro e testabile.

const NONE: Vector2i = Vector2i(-2147483648, -2147483648)

const CARDINALS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
## Un cardinale è candidato solo se sta davanti allo sguardo (prodotto scalare > soglia).
const MIN_DOT: float = 0.1
## Due prodotti scalari più vicini di così sono considerati uguali (sguardo diagonale).
const TIE_EPSILON: float = 0.0001


## Candidati in ordine di preferenza (senza duplicati, al massimo due). `prefer_axis` è
## `Vector2i.RIGHT` (ultimo movimento orizzontale) o `Vector2i.DOWN` (verticale) e decide
## gli spareggi.
static func candidates(
	origin: Vector2i, facing: Vector2, prefer_axis: Vector2i = Vector2i.RIGHT
) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if facing.length_squared() < 0.0001:
		return out
	var unit: Vector2 = facing.normalized()
	var horizontal_first: bool = prefer_axis.x != 0
	var chosen: Array[Vector2i] = []
	for _round: int in 2:
		var best: Vector2i = Vector2i.ZERO
		var best_dot: float = MIN_DOT
		for cardinal: Vector2i in CARDINALS:
			if chosen.has(cardinal):
				continue
			var dot: float = unit.x * cardinal.x + unit.y * cardinal.y
			var wins: bool = dot > best_dot + TIE_EPSILON
			var ties: bool = absf(dot - best_dot) <= TIE_EPSILON and best != Vector2i.ZERO
			if ties and (cardinal.x != 0) == horizontal_first:
				wins = true
			if wins:
				best = cardinal
				best_dot = dot
		if best == Vector2i.ZERO:
			break
		chosen.append(best)
		out.append(origin + best)
	return out


## Primo candidato solido e non indistruttibile, oppure `NONE`.
static func pick(
	world: WorldModel, origin: Vector2i, facing: Vector2, prefer_axis: Vector2i = Vector2i.RIGHT
) -> Vector2i:
	for cell: Vector2i in candidates(origin, facing, prefer_axis):
		if Terrain.is_diggable(world.terrain_at(cell)):
			return cell
	return NONE
