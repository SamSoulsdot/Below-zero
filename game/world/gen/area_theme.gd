class_name AreaTheme
extends RefCounted
## Temi d'area della Crosta (gen_version >= 4): identità visiva di nodi e gallerie.
##
## Un tema è un intero piccolo (valore di `WorldLayout.theme_map`). Solo ambiente fisico
## neutro: nessun significato narrativo. La scelta è una funzione pura di `(seed, livello,
## nodo/arco)` e dei pesi della regione (`RegionDef`), mai di float né di tempo.
##
## `NATURAL` è anche il valore delle celle non dipinte da nodi o gallerie.

## Irregolare: stalagmiti e pozzanghere.
const NATURAL: int = 0
## Lavorato: telai e puntelli di legno, rotaie, lampade, cavi.
const SERVICE: int = 1
## Cristalli fitti e luce fredda.
const CRYSTAL: int = 2
## Zona fragile (derivata da `FragileZones`): puntelli e telai rotti, fuliggine.
const FRACTURE: int = 3
const COUNT: int = 4

const SALT_NODE_THEME: int = 0x2101
const SALT_GALLERY_THEME: int = 0x2102


## Identificatore tecnico del tema (per test e strumenti).
static func id_of(theme: int) -> StringName:
	match theme:
		SERVICE:
			return &"service"
		CRYSTAL:
			return &"crystal"
		FRACTURE:
			return &"fracture"
	return &"natural"


## Tema di una camera ordinaria o di un incrocio: scelta pesata tra lavorato, naturale e
## cristallo secondo i pesi della regione. Il tema `FRACTURE` non si assegna ai nodi.
static func pick_node_theme(world_seed: int, node_id: int, region: RegionDef) -> int:
	var total: int = (
		region.weight_of(SERVICE) + region.weight_of(NATURAL) + region.weight_of(CRYSTAL)
	)
	if total <= 0:
		return NATURAL
	var roll: int = Rng.hash2(world_seed, node_id, SALT_NODE_THEME) % total
	if roll < region.weight_of(SERVICE):
		return SERVICE
	roll -= region.weight_of(SERVICE)
	if roll < region.weight_of(NATURAL):
		return NATURAL
	return CRYSTAL


## Tema di una galleria, secondo un hash dell'arco `(a, b)`: lavorata o naturale, in
## proporzione ai pesi della regione, così non sembrano tutte uguali.
static func pick_gallery_theme(world_seed: int, node_a: int, node_b: int, region: RegionDef) -> int:
	var service: int = region.weight_of(SERVICE)
	var natural: int = region.weight_of(NATURAL)
	var total: int = service + natural
	if total <= 0:
		return NATURAL
	var roll: int = Rng.hash3(world_seed, node_a, node_b, SALT_GALLERY_THEME) % total
	return SERVICE if roll < service else NATURAL
