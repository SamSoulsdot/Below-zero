class_name SecretSite
extends RefCounted
## Nascondiglio (gen_version >= 5): una tasca di roccia chiusa, raggiungibile solo scavando.
##
## È attaccata a una camera del piano da un «cunicolo di saggio» cieco di 3–6 celle visibili che
## parte dal bordo della camera e finisce a 2–3 celle di roccia dalla tasca: l'indizio è un
## cunicolo che non porta da nessuna parte; scavare in fondo (`dig_cells`) apre la tasca.
## Dati puri e deterministici, calcolati da `SecretPlanner`. Solo geometria fisica e neutra:
## dentro stanno una cassa di rifornimenti, un reperto anonimo e a volte una colonnina.

## Durezza massima della roccia da scavare (il piccone base arriva a H3).
const MAX_DIG_HARDNESS: int = 3
## Numero massimo di celle di roccia tra il fondo del cunicolo e l'interno.
const MAX_DIG_CELLS: int = 3

## Nodo del piano (camera) a cui è attaccato il cunicolo; -1 se il cunicolo parte dal fianco di
## una galleria (ultima possibilità quando le camere libere non hanno posto).
var node_id: int = -1
## Ingombro completo (cunicolo, tappo di roccia e tasca) con un modulo composto a codice.
var placement: ModulePlacement
## Verso del cunicolo (uno dei quattro versi cardinali).
var direction: Vector2i = Vector2i.RIGHT
## Celle del cunicolo forzate aperte, dalla camera verso la tasca (le prime sono nella camera).
var tunnel_cells: Array[Vector2i] = []
## Indice in `tunnel_cells` della prima cella fuori dalla portata massima della camera.
var outer_from: int = 0
## Ultima cella del cunicolo (il fondo cieco).
var tunnel_end: Vector2i = Vector2i.ZERO
## Celle di roccia da scavare, dal fondo del cunicolo verso la tasca (2 o 3).
var dig_cells: Array[Vector2i] = []
## Prima cella aperta della tasca (subito dopo `dig_cells`).
var entry_cell: Vector2i = Vector2i.ZERO
## Rettangolo della tasca (anello di roccia compreso).
var pocket_rect: Rect2i = Rect2i()
## Id del modulo-tasca usato.
var pocket_id: StringName = &""
## Celle aperte dell'interno della tasca.
var interior_cells: Array[Vector2i] = []
## Oggetti interagibili previsti nella tasca, come terne `(x, y, codice)`.
var object_cells: Array[Vector3i] = []


## Cella centrale della tasca.
func center() -> Vector2i:
	return pocket_rect.position + pocket_rect.size / 2


## True se `cell` è una delle celle aperte dell'interno.
func has_interior_cell(cell: Vector2i) -> bool:
	return interior_cells.has(cell)
