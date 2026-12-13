class_name Terrain
extends RefCounted
## Identificatori del terreno di una cella (valore di `ChunkData.terrain`).
##
## Durezze come in GDD §5.4 [B-06]: H1 terra · H2 roccia tenera · H3 roccia ·
## H4 roccia dura · indistruttibile (roccia di confine).

const OPEN: int = 0
const ROCK_H1: int = 1
const ROCK_H2: int = 2
const ROCK_H3: int = 3
const ROCK_H4: int = 4
const BEDROCK: int = 5
const RUBBLE: int = 6

## Durezza di scavo di un terreno diggabile (indice in tempi/potenze); 0 se non applicabile.
const INDESTRUCTIBLE_HARDNESS: int = 99


## True se la cella blocca il passaggio.
static func is_solid(terrain: int) -> bool:
	return terrain >= ROCK_H1 and terrain <= BEDROCK


## True se la cella è roccia che si può (in linea di principio) scavare.
static func is_diggable(terrain: int) -> bool:
	return terrain >= ROCK_H1 and terrain <= ROCK_H4


## Durezza: 1..4 per la roccia, 99 per la roccia indistruttibile, 0 per le celle aperte.
static func hardness(terrain: int) -> int:
	if is_diggable(terrain):
		return terrain
	if terrain == BEDROCK:
		return INDESTRUCTIBLE_HARDNESS
	return 0
