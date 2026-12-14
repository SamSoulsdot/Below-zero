class_name OverlayTextures
extends RefCounted
## Texture di sovrapposizione create dal codice del progetto (Q-21 cat. 2, bozza).
##
## Per ora: crepe sul pavimento delle zone fragili (la geologia fragile si deve
## leggere prima di scavare, GDD §5.10). Quattro varianti da 16×16, deterministiche.

const CRACK_COLOR: Color = Color(0.05, 0.04, 0.07, 0.85)
const CRACK_LIGHT: Color = Color(0.62, 0.55, 0.47, 0.35)
const VARIANTS: int = 4

static var _cached: Texture2D = null


## Atlante 64×16 con le crepe (alpha 0 o parziale fisso, nessun rumore casuale).
static func fragile_cracks() -> Texture2D:
	if _cached == null:
		_cached = ImageTexture.create_from_image(_build())
	return _cached


static func _build() -> Image:
	var image: Image = Image.create(16 * VARIANTS, 16, false, Image.FORMAT_RGBA8)
	# Ogni variante: una crepa a zig-zag tra due bordi, con un ramo corto.
	var paths: Array[PackedInt32Array] = [
		PackedInt32Array([2, 0, 3, 3, 5, 5, 4, 8, 7, 10, 8, 13, 9, 15]),
		PackedInt32Array([0, 4, 3, 5, 6, 4, 9, 7, 12, 8, 15, 11]),
		PackedInt32Array([11, 0, 10, 3, 8, 6, 9, 9, 6, 11, 5, 15]),
		PackedInt32Array([0, 11, 4, 10, 7, 8, 10, 9, 13, 6, 15, 3]),
	]
	for v: int in VARIANTS:
		var points: PackedInt32Array = paths[v]
		for i: int in range(0, points.size() - 2, 2):
			_line(image, v * 16, points[i], points[i + 1], points[i + 2], points[i + 3])
	return image


static func _line(image: Image, ox: int, x0: int, y0: int, x1: int, y1: int) -> void:
	var steps: int = maxi(absi(x1 - x0), absi(y1 - y0))
	for s: int in steps + 1:
		var t: float = float(s) / float(maxi(steps, 1))
		var x: int = roundi(lerpf(float(x0), float(x1), t))
		var y: int = roundi(lerpf(float(y0), float(y1), t))
		image.set_pixel(ox + x, y, CRACK_COLOR)
		if x + 1 < 16:
			image.set_pixel(ox + x + 1, y, CRACK_LIGHT)
