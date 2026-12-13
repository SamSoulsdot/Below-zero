class_name ValueNoise
extends RefCounted
## Rumore di valore a interi, con interpolazione smoothstep in virgola fissa.
##
## Restituisce valori 0..255. Nessun float: determinismo garantito (§6.2).

const FIXED_ONE: int = 1024
const FIXED_SHIFT: int = 10


## Rumore 2D con reticolo di lato `scale` celle.
static func sample(seed_value: int, x: int, y: int, scale: int) -> int:
	var fx: int = posmod(x, scale)
	var fy: int = posmod(y, scale)
	var gx: int = (x - fx) / scale
	var gy: int = (y - fy) / scale
	var tx: int = _smooth(fx * FIXED_ONE / scale)
	var ty: int = _smooth(fy * FIXED_ONE / scale)
	var v00: int = Rng.hash2(seed_value, gx, gy) & 0xFF
	var v10: int = Rng.hash2(seed_value, gx + 1, gy) & 0xFF
	var v01: int = Rng.hash2(seed_value, gx, gy + 1) & 0xFF
	var v11: int = Rng.hash2(seed_value, gx + 1, gy + 1) & 0xFF
	var top: int = v00 + (((v10 - v00) * tx) >> FIXED_SHIFT)
	var bottom: int = v01 + (((v11 - v01) * tx) >> FIXED_SHIFT)
	return top + (((bottom - top) * ty) >> FIXED_SHIFT)


## Rumore 1D con reticolo di lato `scale`.
static func sample_1d(seed_value: int, i: int, scale: int) -> int:
	var f: int = posmod(i, scale)
	var g: int = (i - f) / scale
	var t: int = _smooth(f * FIXED_ONE / scale)
	var a: int = Rng.hash1(seed_value, g) & 0xFF
	var b: int = Rng.hash1(seed_value, g + 1) & 0xFF
	return a + (((b - a) * t) >> FIXED_SHIFT)


static func _smooth(t: int) -> int:
	return (t * t * (3 * FIXED_ONE - 2 * t)) >> (2 * FIXED_SHIFT)


## Riempie una finestra `width`×`height` di rumore 2D con origine `(x0, y0)`.
##
## Equivale a chiamare `sample` per ogni cella, ma calcola ogni angolo del
## reticolo una volta sola (molto più veloce). Il risultato è identico.
static func fill(
	seed_value: int,
	x0: int,
	y0: int,
	width: int,
	height: int,
	scale: int,
) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	out.resize(width * height)
	var gx0: int = (x0 - posmod(x0, scale)) / scale
	var gy0: int = (y0 - posmod(y0, scale)) / scale
	var gx1: int = (x0 + width - 1 - posmod(x0 + width - 1, scale)) / scale + 1
	var gy1: int = (y0 + height - 1 - posmod(y0 + height - 1, scale)) / scale + 1
	var corners_w: int = gx1 - gx0 + 1
	var corners: PackedByteArray = PackedByteArray()
	corners.resize(corners_w * (gy1 - gy0 + 1))
	for gy: int in range(gy0, gy1 + 1):
		for gx: int in range(gx0, gx1 + 1):
			corners[(gy - gy0) * corners_w + (gx - gx0)] = Rng.hash2(seed_value, gx, gy) & 0xFF
	var smooth_table: PackedInt32Array = PackedInt32Array()
	smooth_table.resize(scale)
	for f: int in scale:
		smooth_table[f] = _smooth(f * FIXED_ONE / scale)
	for row: int in height:
		var y: int = y0 + row
		var fy: int = posmod(y, scale)
		var gy: int = (y - fy) / scale
		var ty: int = smooth_table[fy]
		var base_row: int = (gy - gy0) * corners_w
		for col: int in width:
			var x: int = x0 + col
			var fx: int = posmod(x, scale)
			var gx: int = (x - fx) / scale
			var tx: int = smooth_table[fx]
			var ci: int = base_row + (gx - gx0)
			var v00: int = corners[ci]
			var v10: int = corners[ci + 1]
			var v01: int = corners[ci + corners_w]
			var v11: int = corners[ci + corners_w + 1]
			var top: int = v00 + (((v10 - v00) * tx) >> FIXED_SHIFT)
			var bottom: int = v01 + (((v11 - v01) * tx) >> FIXED_SHIFT)
			out[row * width + col] = top + (((bottom - top) * ty) >> FIXED_SHIFT)
	return out
