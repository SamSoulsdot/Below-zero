class_name CreatureDef
extends RefCounted
## Definizione dati di una creatura (TECHNICAL_DESIGN §12.2; GDD §5.11-5.12).
##
## Contratto di leggibilità (P-41): telegraph >= 0,5 s, debolezza dichiarata
## (luce diretta), via di fuga (corsa del giocatore 5,0 celle/s > chase 4,0),
## nessuno scontro obbligatorio. Tutti i valori sono `provvisorio (prototipo M2)`.

## Identificatore tecnico del prototipo (nessun nome narrativo).
const AMBUSHER_ID: StringName = &"ambusher_prototype"

var id: StringName = &""
## Ruolo narrativo: non definito, slot narrativi N-xx non assegnati.
var narrative_role: StringName = &""
## Debolezza dichiarata (P-41).
var weakness: StringName = &"light"
## Solo identificatore: l'audio non esiste in M2.
var audio_signature_id: StringName = &""

## Il rumore è percepito entro hearing_radius_cells * loudness.
var hearing_radius_cells: float = 10.0
var sight_radius_cells: float = 8.0

var speed_patrol: float = 0.0
var speed_chase: float = 4.0
var retreat_speed: float = 4.5

var alert_duration: float = 0.5
var telegraph_duration: float = 0.7
var attack_range_cells: float = 1.0
var attack_damage: int = 20
var attack_cooldown: float = 2.0

## Intensità 0..1 oltre la quale la creatura è «illuminata».
var light_threshold: float = 0.5
## Esposizione continua alla luce prima di ritirarsi.
var light_retreat_time: float = 0.4

var lose_interest_distance_cells: float = 14.0
var search_time: float = 6.0


## Creatura d'imboscata del prototipo M2 (valori provvisori).
static func ambusher() -> CreatureDef:
	var def: CreatureDef = CreatureDef.new()
	def.id = AMBUSHER_ID
	def.audio_signature_id = &"ambusher.hiss"
	return def
