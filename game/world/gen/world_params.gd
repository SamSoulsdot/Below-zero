class_name WorldParams
extends RefCounted
## Parametri fissi del mondo di M1 (una sezione di miniera limitata).
##
## Cambiare un valore che entra nella generazione richiede di incrementare
## `GEN_VERSION` (TECHNICAL_DESIGN §6.9) e di rigenerare gli hash golden dei test.

const GEN_VERSION: int = 2
const DEFAULT_SEED: int = 20261213

## Lato di un chunk in celle (P-05) e di una cella in pixel logici (ART §2.1).
const CHUNK_SIZE: int = 32
const CELL_PX: int = 16

## Dimensione della sezione esplorabile, in chunk e in celle.
const SECTION_CHUNKS: Vector2i = Vector2i(4, 6)
const SECTION_CELLS: Vector2i = Vector2i(128, 192)

## Spessore della roccia di confine indistruttibile ai bordi della sezione.
const BEDROCK_RING: int = 2

const WAYPOINT_COUNT: int = 9


## Chunk che contiene la cella (divisione intera per difetto, valida anche per negativi).
static func chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(
		(cell.x - posmod(cell.x, CHUNK_SIZE)) / CHUNK_SIZE,
		(cell.y - posmod(cell.y, CHUNK_SIZE)) / CHUNK_SIZE,
	)


## Indice piatto di una cella dentro il proprio chunk.
static func local_index(cell: Vector2i) -> int:
	return posmod(cell.y, CHUNK_SIZE) * CHUNK_SIZE + posmod(cell.x, CHUNK_SIZE)


## True se il chunk appartiene alla sezione (fuori è solo roccia di confine).
static func chunk_in_section(key: Vector2i) -> bool:
	return key.x >= 0 and key.y >= 0 and key.x < SECTION_CHUNKS.x and key.y < SECTION_CHUNKS.y


## Posizione in pixel del centro di una cella.
static func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * float(CELL_PX)


## Cella che contiene un punto in pixel.
static func cell_of_point(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / CELL_PX), floori(point.y / CELL_PX))
