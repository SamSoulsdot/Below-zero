class_name ViewScale
extends RefCounted
## Scala intera del mondo a bassa risoluzione (TECHNICAL_DESIGN §3.1, §3.6, P-01).
##
## `k` è il più piccolo intero tale che la larghezza logica `floor(W / k)` sia al
## massimo 320 px; il risultato cade in 240–320 px per le larghezze comuni. La
## verifica su dispositivi reali (spike S6) non è stata eseguita.

const MAX_LOGICAL_WIDTH: int = 320
const MIN_LOGICAL_WIDTH: int = 240


## Restituisce `{k, logical}` (fattore intero e dimensione logica del mondo).
static func compute(physical: Vector2i) -> Dictionary:
	var width: int = maxi(physical.x, 1)
	var k: int = maxi(1, ceili(float(width) / float(MAX_LOGICAL_WIDTH)))
	return {"k": k, "logical": Vector2i(width / k, maxi(physical.y, 1) / k)}
