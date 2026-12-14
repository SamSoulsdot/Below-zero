class_name RenderProbe
extends Node
## Sonda di rendering 2D illuminato, indipendente dallo stato di gioco.
##
## Regressione «mondo grigio» (emulatore Android, 2026-12-14): il driver non collegava
## la variante illuminata dello shader canvas (uniform oltre
## GL_MAX_FRAGMENT_UNIFORM_VECTORS) e ogni elemento illuminato spariva, lasciando il
## colore di pulizia grigio. La sonda disegna in un piccolo SubViewport proprio:
## - uno sfondo NON illuminato color sentinella (magenta);
## - sopra, un quadrato bianco illuminato (materiale predefinito) che copre tutta la vista;
## - una CanvasModulate nera e una PointLight2D calda al centro, con ombre attive e un
##   occlusore in un angolo (stessa via di lampada e tessere del gioco).
## Atteso: centro caldo, bordo lontano scuro, nessun pixel sentinella. Se lo shader
## illuminato non è disegnato si vede la sentinella; se la luce non è applicata il centro
## resta nero. Il risultato non dipende da Energia, salvataggi o posizione.

signal finished(result: Dictionary)

const MARKER: String = "RENDER_CHECK"
const SIZE: int = 32
const SENTINEL: Color = Color(1.0, 0.0, 1.0, 1.0)
const LIGHT_COLOR: Color = Color(1.0, 0.6, 0.2, 1.0)
## Lato (pixel) della texture di luce: illumina un quadrato di LIGHT_SIZE al centro.
const LIGHT_SIZE: int = 16
## Fotogrammi disegnati prima della lettura.
const FRAMES: int = 3
## Soglie: il centro deve essere caldo e luminoso, il bordo lontano scuro.
const MIN_CENTER_RED: float = 0.5
const MAX_DARK_LUMINANCE: float = 0.1
## Distanza (per canale) entro cui un pixel conta come sentinella.
const SENTINEL_TOLERANCE: float = 0.15

var _viewport: SubViewport


## Esegue la sonda (coroutine): emette `finished` e restituisce il risultato, vedi
## `evaluate`. Con un driver che non disegna (headless) restituisce `skipped`.
func run() -> Dictionary:
	_build()
	for i: int in FRAMES:
		await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	_viewport.queue_free()
	_viewport = null
	var result: Dictionary = evaluate(image)
	finished.emit(result)
	return result


## Valuta l'immagine della sonda: `{ok, skipped, center, dark, sentinel_pixels}`.
static func evaluate(image: Image) -> Dictionary:
	var result: Dictionary = {
		"ok": false,
		"skipped": false,
		"center": Color.BLACK,
		"dark": Color.BLACK,
		"sentinel_pixels": 0,
	}
	if image == null or image.is_empty():
		result["skipped"] = true
		return result
	var size: Vector2i = image.get_size()
	if size.x < SIZE or size.y < SIZE:
		return result
	var center: Color = image.get_pixel(SIZE / 2, SIZE / 2)
	var dark: Color = image.get_pixel(1, SIZE - 2)
	var sentinel: int = 0
	for y: int in SIZE:
		for x: int in SIZE:
			if _is_sentinel(image.get_pixel(x, y)):
				sentinel += 1
	result["center"] = center
	result["dark"] = dark
	result["sentinel_pixels"] = sentinel
	result["ok"] = (
		sentinel == 0
		and center.r >= MIN_CENTER_RED
		and center.r > center.b + 0.2
		and _luminance(dark) <= MAX_DARK_LUMINANCE
	)
	return result


## Riga di log riconosciuta da check_game e dal test su emulatore.
static func format(result: Dictionary) -> String:
	if result["skipped"]:
		return "%s skipped (nessun rendering disponibile)" % MARKER
	var center: Color = result["center"]
	var dark: Color = result["dark"]
	return (
		"%s ok=%s center=(%.2f,%.2f,%.2f) dark=(%.2f,%.2f,%.2f) sentinel=%d"
		% [
			MARKER,
			"true" if result["ok"] else "false",
			center.r,
			center.g,
			center.b,
			dark.r,
			dark.g,
			dark.b,
			result["sentinel_pixels"],
		]
	)


static func _is_sentinel(c: Color) -> bool:
	return (
		absf(c.r - SENTINEL.r) <= SENTINEL_TOLERANCE
		and absf(c.g - SENTINEL.g) <= SENTINEL_TOLERANCE
		and absf(c.b - SENTINEL.b) <= SENTINEL_TOLERANCE
	)


static func _luminance(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b


func _build() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(SIZE, SIZE)
	_viewport.transparent_bg = false
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = SENTINEL
	backdrop.size = Vector2(SIZE, SIZE)
	var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	backdrop.material = unshaded
	_viewport.add_child(backdrop)
	var white: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	var lit: Sprite2D = Sprite2D.new()
	lit.texture = ImageTexture.create_from_image(white)
	lit.centered = false
	_viewport.add_child(lit)
	var modulate_node: CanvasModulate = CanvasModulate.new()
	modulate_node.color = Color.BLACK
	_viewport.add_child(modulate_node)
	var occluder: LightOccluder2D = LightOccluder2D.new()
	var polygon: OccluderPolygon2D = OccluderPolygon2D.new()
	polygon.polygon = PackedVector2Array([Vector2(28, 0), Vector2(32, 0), Vector2(32, 4)])
	occluder.occluder = polygon
	_viewport.add_child(occluder)
	var light_image: Image = Image.create(LIGHT_SIZE, LIGHT_SIZE, false, Image.FORMAT_RGBA8)
	light_image.fill(Color.WHITE)
	var light: PointLight2D = PointLight2D.new()
	light.texture = ImageTexture.create_from_image(light_image)
	light.color = LIGHT_COLOR
	light.energy = 1.0
	light.position = Vector2(SIZE / 2.0, SIZE / 2.0)
	light.shadow_enabled = true
	light.shadow_filter = Light2D.SHADOW_FILTER_NONE
	_viewport.add_child(light)
