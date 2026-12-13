class_name DigTargeting
extends RefCounted
## Scelta del bersaglio di scavo (GDD §5.4, TECHNICAL_DESIGN §9.1, P-35).
##
## Dalla cella del giocatore e dalla direzione di sguardo si costruisce un elenco
## di candidati: prima la cella nella direzione quantizzata a 8 direzioni, poi i
## due vicini cardinali più vicini allo sguardo. Si sceglie il primo candidato
## solido e non indistruttibile. Nessun nodo: puro e testabile.

const NONE: Vector2i = Vector2i(-2147483648, -2147483648)

const CARDINALS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

const SECTORS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, 1),
	Vector2i(0, 1),
	Vector2i(-1, 1),
	Vector2i(-1, 0),
	Vector2i(-1, -1),
	Vector2i(0, -1),
	Vector2i(1, -1),
]
## Un cardinale è un ripiego valido solo se sta davanti allo sguardo (prodotto scalare > soglia).
const FALLBACK_MIN_DOT: float = 0.1
const MAX_FALLBACKS: int = 2


## Direzione quantizzata a 8 direzioni (componenti -1, 0, 1). `Vector2i.ZERO` se `facing` è nullo.
static func quantize8(facing: Vector2) -> Vector2i:
	if facing.length_squared() < 0.0001:
		return Vector2i.ZERO
	var sector: int = posmod(roundi(facing.angle() / (PI / 4.0)), 8)
	return SECTORS[sector]


## Candidati in ordine di preferenza (senza duplicati): la cella nella direzione
## quantizzata, poi al massimo due vicini cardinali che stanno davanti allo sguardo
## (mai uno laterale o alle spalle: GDD §5.4 «la cella solida davanti»).
static func candidates(origin: Vector2i, facing: Vector2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var direction: Vector2i = quantize8(facing)
	if direction == Vector2i.ZERO:
		return out
	out.append(origin + direction)
	var unit: Vector2 = facing.normalized()
	var used: int = 0
	for _round: int in MAX_FALLBACKS:
		var best: Vector2i = Vector2i.ZERO
		var best_dot: float = FALLBACK_MIN_DOT
		for cardinal: Vector2i in CARDINALS:
			var cell: Vector2i = origin + cardinal
			var dot: float = unit.x * cardinal.x + unit.y * cardinal.y
			# Strettamente maggiore: a parità vince il primo in ordine CARDINALS (stabile).
			if dot > best_dot and not out.has(cell):
				best = cardinal
				best_dot = dot
		if best == Vector2i.ZERO:
			break
		out.append(origin + best)
		used += 1
	return out


## Primo candidato solido e non indistruttibile, oppure `NONE`.
static func pick(world: WorldModel, origin: Vector2i, facing: Vector2) -> Vector2i:
	for cell: Vector2i in candidates(origin, facing):
		if Terrain.is_diggable(world.terrain_at(cell)):
			return cell
	return NONE
