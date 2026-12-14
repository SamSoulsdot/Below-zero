class_name CollapseWarning
extends Node2D
## Area marcata di un crollo imminente (GDD §5.10): campitura a righe diagonali con bordo,
## leggibile anche in bianco e nero (P-39). Con gli effetti ridotti non pulsa.

const FILL: Color = Color(0.95, 0.35, 0.25, 0.22)
const LINE: Color = Color(1.0, 0.55, 0.4, 0.75)
const PULSE_HZ: float = 1.5

var reduced_effects: bool = false

var _zones: Dictionary[Vector2i, Array] = {}
var _clock: float = 0.0


func _ready() -> void:
	# Disegnata senza luce: l'avviso deve vedersi anche al buio.
	var material: CanvasItemMaterial = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	self.material = material


func show_zone(zone: Vector2i, cells: Array[Vector2i]) -> void:
	_zones[zone] = cells
	queue_redraw()


func hide_zone(zone: Vector2i) -> void:
	_zones.erase(zone)
	queue_redraw()


func clear() -> void:
	_zones.clear()
	queue_redraw()


func zone_count() -> int:
	return _zones.size()


func _process(delta: float) -> void:
	if _zones.is_empty():
		return
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var pulse: float = 1.0
	if not reduced_effects:
		pulse = 0.75 + 0.25 * sin(_clock * TAU * PULSE_HZ)
	var px: float = float(WorldParams.CELL_PX)
	for zone: Vector2i in _zones:
		var cells: Array = _zones[zone]
		for cell: Vector2i in cells:
			var rect: Rect2 = Rect2(Vector2(cell) * px, Vector2(px, px))
			draw_rect(rect, Color(FILL.r, FILL.g, FILL.b, FILL.a * pulse), true)
			draw_rect(rect, Color(LINE.r, LINE.g, LINE.b, LINE.a * pulse), false, 1.0)
			for k: int in range(4, int(px), 5):
				var a: Vector2 = rect.position + Vector2(float(k), 0.0)
				var b: Vector2 = rect.position + Vector2(0.0, float(k))
				draw_line(a, b, Color(LINE.r, LINE.g, LINE.b, LINE.a * 0.5 * pulse), 1.0)
