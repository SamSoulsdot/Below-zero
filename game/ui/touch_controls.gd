class_name TouchControls
extends Control
## Controlli touch a risoluzione nativa (GDD §5.1, §13): joystick fluttuante a sinistra,
## pulsanti di scavo e corsa a destra. Nessun testo: solo forme (P-34).
##
## Gestisce più tocchi contemporanei per indice. I bersagli hanno diametro di almeno
## 48 dp (stimati dal DPI, con una soglia minima sulla larghezza dello schermo).
## Scrive su `PlayerInput`; con `emulate_touch_from_mouse` funziona anche col mouse.

const MIN_TARGET_DP: float = 48.0
const STICK_ZONE_FRACTION: float = 0.58
const IDLE_ALPHA: float = 0.22
const ACTIVE_ALPHA: float = 0.42
const COLOR_RING: Color = Color(0.85, 0.9, 1.0)
const COLOR_ACTION: Color = Color(1.0, 0.72, 0.38)
const COLOR_RUN: Color = Color(0.45, 0.85, 0.9)

var input: PlayerInput

var _stick_index: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_pos: Vector2 = Vector2.ZERO
var _action_index: int = -1
var _run_index: int = -1
var _place_index: int = -1
## Controlli che assorbono i tocchi mentre sono visibili (pulsante e vista della mappa).
var _guards: Array[Control] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()
	get_viewport().size_changed.connect(_fit)


## Collega il lettore di input da alimentare.
func bind(player_input: PlayerInput) -> void:
	input = player_input


## Diametro dei pulsanti in pixel fisici.
func button_diameter() -> float:
	var dpi: float = maxf(float(DisplayServer.screen_get_dpi()), 96.0)
	var from_dpi: float = MIN_TARGET_DP * dpi / 160.0 * 1.6
	return maxf(from_dpi, size.x * 0.19)


## Centro del pulsante di scavo.
func action_center() -> Vector2:
	return Vector2(size.x - button_diameter() * 0.85, size.y - button_diameter() * 1.05)


## Centro del pulsante di corsa.
func run_center() -> Vector2:
	return action_center() + Vector2(-button_diameter() * 0.95, button_diameter() * 0.55)


## Centro del pulsante del puntello (sopra il pulsante di scavo).
func place_center() -> Vector2:
	return action_center() + Vector2(-button_diameter() * 0.2, -button_diameter() * 1.05)


func stick_radius() -> float:
	return button_diameter() * 0.75


## Protegge un controllo: finché è visibile, un tocco iniziato sul suo riquadro non muove né
## agisce sul mondo (pulsante della mappa, vista della mappa a schermo intero).
func guard(control: Control) -> void:
	if control != null and not _guards.has(control):
		_guards.append(control)


## Toglie la protezione data da `guard`.
func unguard(control: Control) -> void:
	_guards.erase(control)


## True se `point` cade su un controllo protetto e visibile.
func is_guarded(point: Vector2) -> bool:
	for control: Control in _guards:
		if is_instance_valid(control) and control.is_visible_in_tree():
			if control.get_global_rect().has_point(point):
				return true
	return false


## Rilascia stick e pulsanti (p. es. quando si apre la mappa con un dito appoggiato).
func release_all() -> void:
	_stick_index = -1
	_action_index = -1
	_run_index = -1
	_place_index = -1
	if input != null:
		input.touch_vector = Vector2.ZERO
		input.touch_action = false
		input.touch_run = false
	queue_redraw()


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	queue_redraw()


func _input(event: InputEvent) -> void:
	if input == null:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_press(touch.index, touch.position)
		else:
			_release(touch.index)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _stick_index:
			_stick_pos = drag.position
			_update_vector()
			queue_redraw()


func _press(index: int, point: Vector2) -> void:
	if is_guarded(point):
		return
	var radius: float = button_diameter() * 0.5 * 1.15
	if _action_index == -1 and point.distance_to(action_center()) <= radius:
		_action_index = index
		input.touch_action = true
	elif _place_index == -1 and point.distance_to(place_center()) <= radius * 0.85:
		_place_index = index
		input.touch_place = true
	elif _run_index == -1 and point.distance_to(run_center()) <= radius:
		_run_index = index
		input.touch_run = true
	elif _stick_index == -1 and point.x <= size.x * STICK_ZONE_FRACTION:
		_stick_index = index
		_stick_origin = point
		_stick_pos = point
		_update_vector()
	queue_redraw()


func _release(index: int) -> void:
	if index == _action_index:
		_action_index = -1
		input.touch_action = false
	elif index == _place_index:
		_place_index = -1
	elif index == _run_index:
		_run_index = -1
		input.touch_run = false
	elif index == _stick_index:
		_stick_index = -1
		input.touch_vector = Vector2.ZERO
	queue_redraw()


func _update_vector() -> void:
	var offset: Vector2 = _stick_pos - _stick_origin
	input.touch_vector = (offset / stick_radius()).limit_length(1.0)


func _draw() -> void:
	var diameter: float = button_diameter()
	_draw_button(action_center(), diameter, COLOR_ACTION, _action_index != -1, true)
	_draw_button(run_center(), diameter * 0.78, COLOR_RUN, _run_index != -1, false)
	_draw_support_button(place_center(), diameter * 0.66, _place_index != -1)
	if _stick_index != -1:
		draw_arc(
			_stick_origin,
			stick_radius(),
			0.0,
			TAU,
			48,
			_tint(COLOR_RING, IDLE_ALPHA),
			_line_width()
		)
		var knob: Vector2 = (
			_stick_origin + (_stick_pos - _stick_origin).limit_length(stick_radius())
		)
		draw_circle(knob, diameter * 0.22, _tint(COLOR_RING, ACTIVE_ALPHA))


func _draw_button(center: Vector2, diameter: float, color: Color, active: bool, pick: bool) -> void:
	var alpha: float = ACTIVE_ALPHA if active else IDLE_ALPHA
	draw_circle(center, diameter * 0.5, _tint(color, alpha * 0.55))
	draw_arc(center, diameter * 0.5, 0.0, TAU, 48, _tint(color, alpha + 0.2), _line_width() * 0.6)
	var unit: float = diameter * 0.18
	var glyph: Color = _tint(color, alpha + 0.35)
	if pick:
		draw_line(
			center + Vector2(-unit, unit * 1.2),
			center + Vector2(unit, -unit * 1.2),
			glyph,
			_line_width()
		)
		draw_arc(
			center + Vector2(unit * 0.7, -unit * 0.6),
			unit * 1.5,
			-2.6,
			-0.3,
			12,
			glyph,
			_line_width()
		)
	else:
		for step: int in 2:
			var x: float = (step - 0.5) * unit * 1.3
			var points: PackedVector2Array = PackedVector2Array(
				[
					center + Vector2(x - unit * 0.6, -unit),
					center + Vector2(x + unit * 0.6, 0.0),
					center + Vector2(x - unit * 0.6, unit)
				]
			)
			draw_polyline(points, glyph, _line_width())


## Pulsante del puntello: simbolo di una trave con base (forma, non solo colore).
func _draw_support_button(center: Vector2, diameter: float, active: bool) -> void:
	var alpha: float = ACTIVE_ALPHA if active else IDLE_ALPHA
	draw_circle(center, diameter * 0.5, _tint(COLOR_ACTION, alpha * 0.55))
	draw_arc(
		center, diameter * 0.5, 0.0, TAU, 48, _tint(COLOR_ACTION, alpha + 0.2), _line_width() * 0.6
	)
	var unit: float = diameter * 0.2
	var glyph: Color = _tint(COLOR_ACTION, alpha + 0.35)
	draw_line(
		center + Vector2(0.0, -unit * 1.4), center + Vector2(0.0, unit * 1.4), glyph, _line_width()
	)
	draw_line(
		center + Vector2(-unit, -unit * 1.4),
		center + Vector2(unit, -unit * 1.4),
		glyph,
		_line_width()
	)
	draw_line(
		center + Vector2(-unit, unit * 1.4),
		center + Vector2(unit, unit * 1.4),
		glyph,
		_line_width()
	)


func _tint(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)


## Spessore dei tratti proporzionale alla dimensione dei pulsanti (leggibile a ogni densità).
func _line_width() -> float:
	return maxf(3.0, button_diameter() * 0.035)
