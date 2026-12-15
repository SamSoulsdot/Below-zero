class_name ModulePlacement
extends RefCounted
## Collocazione di un modulo sul livello: dove sta, se è specchiato, a quale nodo appartiene.

var module_id: StringName = &""
## Angolo in alto a sinistra dell'ingombro, in celle della sezione.
var origin: Vector2i = Vector2i.ZERO
var mirrored: bool = false
## Id del nodo del piano a cui il modulo è agganciato (il suo centro è la cella del nodo).
var node_id: int = -1
var def: ModuleDef
## Parte dell'ingombro effettivamente applicata: coincide con `rect()` salvo quando due nodi
## vicini costringono a ritagliare il modulo per non sovrapporlo a un altro (mai il centro).
var area: Rect2i = Rect2i()


## Collocazione di `module` centrata sulla cella `center`.
static func centered(
	module: ModuleDef, center: Vector2i, node: int, is_mirrored: bool
) -> ModulePlacement:
	var placement: ModulePlacement = ModulePlacement.new()
	placement.def = module
	placement.module_id = module.id
	placement.origin = center - module.center()
	placement.mirrored = is_mirrored and not module.no_mirror
	placement.node_id = node
	placement.area = placement.rect()
	return placement


## Ingombro del modulo, in celle della sezione.
func rect() -> Rect2i:
	return Rect2i(origin, def.size)


## True se l'ingombro è stato ritagliato (`area` più piccola di `rect()`).
func is_clipped() -> bool:
	return area != rect()


## Cella centrale (la cella del nodo).
func center_cell() -> Vector2i:
	return origin + def.center()


## Oggetti interagibili del modulo in coordinate della sezione, come terne `(x, y, codice)`
## (tiene conto della specchiatura e dell'ingombro ritagliato `area`). Sono le posizioni
## PREVISTE dal modulo: il terreno reale può scartarne uno se una galleria apre la roccia a
## nord (vedi `WorldModel.object_at`).
func object_cells() -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for local: Vector3i in def.objects():
		var lx: int = def.size.x - 1 - local.x if mirrored else local.x
		var cell: Vector2i = Vector2i(origin.x + lx, origin.y + local.y)
		if area.has_point(cell):
			result.append(Vector3i(cell.x, cell.y, local.z))
	return result
