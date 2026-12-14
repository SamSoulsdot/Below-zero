class_name MapButton
extends Control
## Pulsante della mappa (icona di una carta piegata con tre linee), disegnato da codice.
##
## Sta nell'angolo in alto a destra, subito SOTTO il pulsante delle impostazioni (stessa
## colonna e stessa misura, così non si sovrappongono). Segnale `pressed` al tocco. Il
## controllo occupa solo il proprio riquadro; il tocco si legge in `_input` come nel
## pannello delle impostazioni (i controlli touch del mondo lo ignorano se sono protetti
## con `TouchControls.guard`).

signal pressed

const MIN_SIDE_PX: float = 56.0
const COLOR_PAPER: Color = Color(0.92, 0.80, 0.55, 0.7)
const COLOR_FOLD: Color = Color(0.62, 0.50, 0.32, 0.9)
const COLOR_BACK: Color = Color(0.0, 0.0, 0.0, 0.35)

var _held: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()
	get_viewport().size_changed.connect(_fit)


## Riquadro del pulsante in coordinate schermo.
func button_rect() -> Rect2:
	return get_global_rect()


## Lato del pulsante per una larghezza di schermo (come il pulsante delle impostazioni).
static func side_for(width: float) -> float:
	return maxf(width * 0.1, MIN_SIDE_PX)


## Riquadro del pulsante per uno schermo di `view` pixel: sotto il pulsante delle impostazioni
## (che sta a y = lato × 0,2 ed è alto un lato) con un piccolo vuoto.
static func rect_for(view: Vector2) -> Rect2:
	var side: float = side_for(view.x)
	return Rect2(Vector2(view.x - side * 1.2, side * 1.4), Vector2(side, side))


func _fit() -> void:
	var rect: Rect2 = rect_for(get_viewport().get_visible_rect().size)
	position = rect.position
	size = rect.size
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var point: Vector2 = Vector2(-1.0, -1.0)
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			point = touch.position
		elif _held:
			_held = false
			queue_redraw()
	elif event is InputEventMouseButton and not Input.is_emulating_touch_from_mouse():
		# Con l'emulazione attiva il mouse arriva già come tocco: non contarlo due volte.
		var click: InputEventMouseButton = event
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			point = click.position
	if point.x >= 0.0 and get_global_rect().has_point(point):
		_held = true
		queue_redraw()
		pressed.emit()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(rect, COLOR_BACK, true)
	var outline: Color = COLOR_PAPER if not _held else Color(1.0, 0.85, 0.5, 0.95)
	draw_rect(rect, outline, false, 2.0)
	# Carta piegata a tre pannelli (zig-zag) con tre linee di «testo».
	var left: float = size.x * 0.2
	var right: float = size.x * 0.8
	var top: float = size.y * 0.24
	var bottom: float = size.y * 0.78
	var third: float = (right - left) / 3.0
	var up: float = size.y * 0.06
	var panels: PackedVector2Array = PackedVector2Array(
		[
			Vector2(left, top + up),
			Vector2(left + third, top - up),
			Vector2(left + third * 2.0, top + up),
			Vector2(right, top - up),
			Vector2(right, bottom - up),
			Vector2(left + third * 2.0, bottom + up),
			Vector2(left + third, bottom - up),
			Vector2(left, bottom + up),
		]
	)
	draw_colored_polygon(panels, Color(COLOR_PAPER.r, COLOR_PAPER.g, COLOR_PAPER.b, 0.22))
	var outline_points: PackedVector2Array = panels.duplicate()
	outline_points.append(panels[0])
	draw_polyline(outline_points, COLOR_PAPER, 2.0)
	for i: int in 2:
		var x: float = left + third * float(i + 1)
		draw_line(
			Vector2(x, top + (-up if i == 0 else up)),
			Vector2(x, bottom + (-up if i == 0 else up)),
			COLOR_FOLD,
			2.0
		)
	for i: int in 3:
		var y: float = top + (bottom - top) * (0.3 + 0.2 * float(i))
		draw_line(
			Vector2(left + third * 0.35, y), Vector2(right - third * 0.35, y), COLOR_PAPER, 2.0
		)
