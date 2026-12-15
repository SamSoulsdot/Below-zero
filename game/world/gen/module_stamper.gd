class_name ModuleStamper
extends RefCounted
## Applica i moduli ambientali a una finestra di celle (chunk + cornice).
##
## Funzione pura di `(layout, finestra)`: ogni modulo scrive solo le celle della propria
## collocazione, in coordinate assolute, quindi il risultato non dipende dall'ordine dei
## chunk e i moduli a cavallo del bordo di un chunk sono coerenti tra i chunk vicini. Con la
## gen_version 5 si applicano anche i moduli composti dei nascondigli (`layout.secrets`).

## Maschera dell'operazione sul terreno (`ModuleDef.OP_*`) nel byte di `ops`.
const OP_MASK: int = 3
## Bit che segna le celle dentro l'ingombro di un modulo (anche se invariate).
const FOOTPRINT: int = 4


## Restituisce `[ops, decor]` (una cella per cella della finestra `side`×`side` con angolo
## `origin - halo`), oppure un array vuoto se nessun modulo tocca la finestra.
static func stamp_window(
	layout: WorldLayout, origin: Vector2i, side: int, halo: int
) -> Array[PackedByteArray]:
	var window: Rect2i = Rect2i(origin - Vector2i(halo, halo), Vector2i(side, side))
	var result: Array[PackedByteArray] = []
	for placement: ModulePlacement in layout.modules:
		_stamp(placement, window, side, result)
	for site: SecretSite in layout.secrets:
		_stamp(site.placement, window, side, result)
	return result


static func _stamp(
	placement: ModulePlacement, window: Rect2i, side: int, result: Array[PackedByteArray]
) -> void:
	var area: Rect2i = placement.area.intersection(window)
	if area.size.x <= 0 or area.size.y <= 0:
		return
	if result.is_empty():
		result.append(PackedByteArray())
		result.append(PackedByteArray())
		result[0].resize(side * side)
		result[1].resize(side * side)
	var def: ModuleDef = placement.def
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var lx: int = x - placement.origin.x
			var ly: int = y - placement.origin.y
			var index: int = (y - window.position.y) * side + (x - window.position.x)
			result[0][index] = def.op_at(lx, ly, placement.mirrored) | FOOTPRINT
			result[1][index] = def.decor_at(lx, ly, placement.mirrored)
