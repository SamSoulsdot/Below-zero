class_name RenderCheck
extends RefCounted
## Controllo dell'immagine del mondo: verifica che il mondo illuminato sia stato disegnato.
##
## Nato dal test su emulatore Android (2026-12-14): lo shader 2D illuminato non veniva
## collegato dal driver (uniform oltre GL_MAX_FRAGMENT_UNIFORM_VECTORS) e tessere e
## personaggio sparivano, lasciando il colore di pulizia grigio uniforme (0,3) del
## SubViewport. Il giocatore è al centro della vista e la lampada illumina il pavimento
## attorno a lui: il riquadro centrale deve avere pixel illuminati E variazione (tessere,
## bordo della luce). Un riquadro uniforme (grigio di pulizia o nero) è un guasto.
## Dipende dallo stato (raggio della lampada con Energia bassa): vale solo con stato
## noto (cattura di check_game con `--ephemeral`, Energia piena). L'autocontrollo su
## dispositivo usa `RenderProbe`, che non dipende dallo stato. Soglie provvisorie,
## tarate sul rendering del prototipo (sano: media ≈0,073, illuminati ≈0,16).

const MARKER: String = "WORLD_CHECK"
## Riquadro centrale analizzato, in frazioni della vista.
const BOX_W: float = 0.30
const BOX_H: float = 0.20
## Luminanza (0–1) oltre la quale un pixel conta come «illuminato».
const LIT_LUMINANCE: float = 0.12
## Soglie minime: luminanza media del riquadro e frazione di pixel illuminati.
const MIN_MEAN: float = 0.04
const MIN_LIT_FRACTION: float = 0.05
## Deviazione standard minima della luminanza: rifiuta un riquadro uniforme.
const MIN_STDDEV: float = 0.02


## Valuta un'immagine della vista del mondo: `{ok, mean, lit_fraction, size}`.
static func evaluate(image: Image) -> Dictionary:
	var size: Vector2i = image.get_size()
	if size.x < 4 or size.y < 4:
		return {"ok": false, "mean": 0.0, "lit_fraction": 0.0, "stddev": 0.0, "size": size}
	var w: int = maxi(1, int(size.x * BOX_W))
	var h: int = maxi(1, int(size.y * BOX_H))
	var x0: int = (size.x - w) / 2
	var y0: int = (size.y - h) / 2
	var total: float = 0.0
	var total_sq: float = 0.0
	var lit: int = 0
	for y: int in range(y0, y0 + h):
		for x: int in range(x0, x0 + w):
			var c: Color = image.get_pixel(x, y)
			var luminance: float = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			total += luminance
			total_sq += luminance * luminance
			if luminance >= LIT_LUMINANCE:
				lit += 1
	var count: float = float(w * h)
	var mean: float = total / count
	var fraction: float = float(lit) / count
	var stddev: float = sqrt(maxf(0.0, total_sq / count - mean * mean))
	return {
		"ok": mean >= MIN_MEAN and fraction >= MIN_LIT_FRACTION and stddev >= MIN_STDDEV,
		"mean": mean,
		"lit_fraction": fraction,
		"stddev": stddev,
		"size": size,
	}


## Riga di log del controllo (riconosciuta da check_game).
static func format(result: Dictionary) -> String:
	return (
		"%s ok=%s mean=%.3f lit=%.3f std=%.3f size=%s"
		% [
			MARKER,
			"true" if result["ok"] else "false",
			result["mean"],
			result["lit_fraction"],
			result["stddev"],
			result["size"],
		]
	)
