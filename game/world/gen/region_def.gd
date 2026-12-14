class_name RegionDef
extends Resource
## Regione del mondo: identità visiva e pesi dei temi (ART_DIRECTION §8.1).
##
## Per ora esiste solo la Crosta (livelli 0 e 1). Solo dati realmente usati dal gioco:
## nessuna regione futura è definita qui.

const CROSTA: StringName = &"crosta"
## Chiave di localizzazione del nome (il testo sta in `UiStrings`, mai nel codice).
const CROSTA_NAME_KEY: StringName = &"ui.map.region_crosta"
## Indici di `theme_weights`: pesi di `AreaTheme.SERVICE`, `NATURAL`, `CRYSTAL`.
const WEIGHT_SERVICE: int = 0
const WEIGHT_NATURAL: int = 1
const WEIGHT_CRYSTAL: int = 2

var id: StringName = CROSTA
var name_key: StringName = CROSTA_NAME_KEY
## Livello (z) per cui è stata costruita la definizione.
var level: int = 0
## Colore ambiente (illuminazione di base molto scura, provvisorio).
var ambient: Color = Color(0.10, 0.10, 0.16)
## Pesi relativi dei temi di nodi e gallerie (vedi gli indici `WEIGHT_*`).
var theme_weights: PackedInt32Array = PackedInt32Array([50, 30, 20])


## Definizione della regione al livello `z`: il livello 0 è lavorato e caldo-neutro, il
## livello 1 (più profondo) pesa cristalli e roccia naturale ed è più freddo.
static func for_level(z: int) -> RegionDef:
	var region: RegionDef = RegionDef.new()
	region.level = z
	if z <= 0:
		region.ambient = Color(0.10, 0.10, 0.16)
		region.theme_weights = PackedInt32Array([55, 25, 20])
	else:
		region.ambient = Color(0.07, 0.10, 0.17)
		region.theme_weights = PackedInt32Array([15, 35, 50])
	return region


## Peso del tema `theme` (0 per i temi senza peso, come `FRACTURE`).
func weight_of(theme: int) -> int:
	match theme:
		AreaTheme.SERVICE:
			return theme_weights[WEIGHT_SERVICE]
		AreaTheme.NATURAL:
			return theme_weights[WEIGHT_NATURAL]
		AreaTheme.CRYSTAL:
			return theme_weights[WEIGHT_CRYSTAL]
	return 0
