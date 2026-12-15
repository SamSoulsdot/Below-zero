class_name WorldParams
extends RefCounted
## Parametri fissi del mondo (una sezione di miniera limitata per livello).
##
## Cambiare un valore che entra nella generazione richiede di incrementare
## `GEN_VERSION` (TECHNICAL_DESIGN §6.9) e di rigenerare gli hash golden dei test.
##
## Versioni (Q-19): la 2 è il mondo a un livello di M1 (`WorldLayout` «legacy»), che
## continua a servire le campagne esistenti e non deve cambiare di un bit; la 3 è il
## mondo a due livelli costruito dal `WorldPlan`; la 4 è la 3 con moduli ambientali
## autoriali, temi d'area e oggetti di scena (nuove partite). Le versioni 2 e 3 sono
## congelate: devono restare identiche bit per bit (hash golden).

## Versione di generazione delle nuove partite.
const GEN_VERSION: int = 5
## Prima versione con moduli ambientali, temi e oggetti di scena (partite esistenti).
const MODULES_GEN_VERSION: int = 4
## Versione del mondo a due livelli senza moduli (partite esistenti).
const PLAN_GEN_VERSION: int = 3
## Versione del mondo a un livello, ancora supportata per i salvataggi esistenti.
const LEGACY_GEN_VERSION: int = 2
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
## Flusso di hash che separa il rumore dei livelli successivi al primo.
const STREAM_LEVEL_NOISE: int = 0x4C564C


## True per le versioni di generazione che questo codice sa ricostruire (2, 3 e 4).
static func is_supported_gen(version: int) -> bool:
	return (
		version == LEGACY_GEN_VERSION
		or version == PLAN_GEN_VERSION
		or version == MODULES_GEN_VERSION
		or version == GEN_VERSION
	)


## True se la versione costruisce il mondo dal `WorldPlan` (3 e successive).
static func uses_plan(version: int) -> bool:
	return version >= PLAN_GEN_VERSION and is_supported_gen(version)


## True se la versione applica moduli ambientali, temi e oggetti di scena (4 e successive).
static func uses_modules(version: int) -> bool:
	return version >= MODULES_GEN_VERSION and is_supported_gen(version)


## True se la versione aggiunge oggetti interagibili, nascondigli e moduli estesi (5 e successive).
static func uses_objects(version: int) -> bool:
	return version >= GEN_VERSION and is_supported_gen(version)


## Seed del rumore del livello `level`: il livello 0 usa il seed del mondo (a 32 bit),
## gli altri un hash a interi di `(seed, livello)`. Indipendente dall'ordine di visita.
static func level_noise_seed(world_seed: int, level: int) -> int:
	var masked: int = world_seed & Rng.MASK32
	if level == 0:
		return masked
	return Rng.hash2(masked, STREAM_LEVEL_NOISE, level)


## Chunk che contiene la cella (divisione intera per difetto, valida anche per negativi).
static func chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(
		(cell.x - posmod(cell.x, CHUNK_SIZE)) / CHUNK_SIZE,
		(cell.y - posmod(cell.y, CHUNK_SIZE)) / CHUNK_SIZE,
	)


## Cella a partire dal chunk e dall'indice piatto (inverso di `chunk_of` + `local_index`).
static func cell_from_chunk_index(key: Vector2i, index: int) -> Vector2i:
	return Vector2i(
		key.x * CHUNK_SIZE + index % CHUNK_SIZE, key.y * CHUNK_SIZE + index / CHUNK_SIZE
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
