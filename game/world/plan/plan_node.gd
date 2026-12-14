class_name PlanNode
extends RefCounted
## Nodo del World Plan (TECHNICAL_DESIGN §6.3): un punto notevole della miniera.
##
## Dato puro e tecnico: nessun testo, nessun contenuto narrativo. La posizione è
## in celle della sezione del livello `level`.

const KIND_STATION: String = "station"
const KIND_CHAMBER: String = "chamber"
const KIND_JUNCTION: String = "junction"
const KIND_LANDMARK: String = "landmark"
const KIND_SHAFT_HEAD: String = "shaft_head"

## Tipi ammessi, nell'ordine usato dall'hash del plan (non riordinare senza versionare).
const KINDS: Array[String] = [
	KIND_STATION, KIND_CHAMBER, KIND_JUNCTION, KIND_LANDMARK, KIND_SHAFT_HEAD
]

## Indice del nodo nell'array `WorldPlan.nodes` (coincide con l'id).
var id: int
## Quota: 0 = livello superiore.
var level: int
var pos: Vector2i
var kind: String
## Raggio indicativo della caverna, in celle (la forma finale è decisa dai chunk).
var radius: int


func _init(
	node_id: int = 0,
	node_level: int = 0,
	node_pos: Vector2i = Vector2i.ZERO,
	node_kind: String = KIND_CHAMBER,
	node_radius: int = 1
) -> void:
	id = node_id
	level = node_level
	pos = node_pos
	kind = node_kind
	radius = node_radius


## Indice di `kind` in `KINDS` (-1 se sconosciuto).
func kind_index() -> int:
	return KINDS.find(kind)
