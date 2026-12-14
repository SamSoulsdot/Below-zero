class_name PlanEdge
extends RefCounted
## Arco non orientato del World Plan (TECHNICAL_DESIGN §6.3).
##
## `gallery` collega due nodi dello stesso livello; `shaft` è il connettore
## verticale tra due nodi con la stessa (x, y) su livelli adiacenti.

const KIND_GALLERY: String = "gallery"
const KIND_SHAFT: String = "shaft"

## Tipi ammessi, nell'ordine usato dall'hash del plan (non riordinare senza versionare).
const KINDS: Array[String] = [KIND_GALLERY, KIND_SHAFT]

## Id dei due nodi estremi.
var a: int
var b: int
var kind: String
## Larghezza indicativa in celle.
var width: int


func _init(
	node_a: int = 0, node_b: int = 0, edge_kind: String = KIND_GALLERY, edge_width: int = 1
) -> void:
	a = node_a
	b = node_b
	kind = edge_kind
	width = edge_width


## Indice di `kind` in `KINDS` (-1 se sconosciuto).
func kind_index() -> int:
	return KINDS.find(kind)


## Estremo opposto a `node_id` (-1 se `node_id` non è un estremo).
func other(node_id: int) -> int:
	if node_id == a:
		return b
	if node_id == b:
		return a
	return -1
