class_name ShaftMarker
extends Node2D
## Visuale del connettore verticale (pozzo con scala), disegnata da codice: segnaposto
## procedurale (Q-21), non arte definitiva.
##
## Livello superiore: imboccatura scura con la scala che scende. Livello inferiore: piede
## della scala con un filo di luce fredda che viene dall'alto (non illuminato, così il
## punto di risalita si ritrova anche al buio). Nessun testo, nessun contenuto narrativo.

const PIT_COLOR: Color = Color(0.01, 0.01, 0.02, 1.0)
const RIM_COLOR: Color = Color(0.20, 0.18, 0.16, 1.0)
const RAIL_COLOR: Color = Color(0.42, 0.30, 0.18, 1.0)
const GLOW_COLOR: Color = Color(0.55, 0.75, 0.85, 1.0)
## Mezza larghezza dell'imboccatura e della scala (px).
const PIT_HALF: float = 11.0
const LADDER_HALF: float = 5.0

## True = imboccatura (si scende); false = piede della scala (si sale).
var descends: bool = true

var _glow: Node2D


func _ready() -> void:
	z_index = 0
	_glow = _GlowLayer.new()
	var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.material = unshaded
	add_child(_glow)
	_refresh()


## Posiziona il marcatore sulla cella del pozzo e ne sceglie il verso.
func show_at(cell: Vector2i, goes_down: bool) -> void:
	position = WorldParams.cell_center(cell)
	descends = goes_down
	visible = true
	_refresh()


func _refresh() -> void:
	if _glow != null:
		(_glow as _GlowLayer).descends = descends
		_glow.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if descends:
		var pit: Rect2 = Rect2(-PIT_HALF, -PIT_HALF, PIT_HALF * 2.0, PIT_HALF * 2.0)
		draw_rect(pit.grow(2.0), RIM_COLOR)
		draw_rect(pit, PIT_COLOR)
	_draw_ladder(-PIT_HALF + 2.0, PIT_HALF - 2.0)


func _draw_ladder(top: float, bottom: float) -> void:
	draw_line(Vector2(-LADDER_HALF, top), Vector2(-LADDER_HALF, bottom), RAIL_COLOR, 2.0)
	draw_line(Vector2(LADDER_HALF, top), Vector2(LADDER_HALF, bottom), RAIL_COLOR, 2.0)
	var y: float = top + 2.0
	while y < bottom:
		draw_line(Vector2(-LADDER_HALF, y), Vector2(LADDER_HALF, y), RAIL_COLOR, 1.0)
		y += 4.0


## Bagliore non illuminato: imboccatura appena visibile al buio, luce dall'alto sotto.
class _GlowLayer:
	extends Node2D

	var descends: bool = true

	func _draw() -> void:
		if descends:
			var rim: Color = ShaftMarker.GLOW_COLOR
			rim.a = 0.06
			draw_rect(Rect2(-13.0, -13.0, 26.0, 26.0), rim, false, 1.0)
		else:
			var glow: Color = ShaftMarker.GLOW_COLOR
			glow.a = 0.10
			draw_circle(Vector2.ZERO, 14.0, glow)
			glow.a = 0.08
			draw_rect(Rect2(-4.0, -40.0, 8.0, 40.0), glow)
