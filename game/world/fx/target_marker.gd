class_name TargetMarker
extends Node2D
## Evidenzia la cella che verrà scavata (GDD §5.4, P-35): quattro angoli.
##
## Disegnata senza luce, così resta leggibile al buio. La pulsazione è lenta (1 Hz) e si
## spegne con `reduced_effects`; l'informazione è nella forma, non solo nel colore.

const COLOR: Color = Color(1.0, 0.78, 0.45, 0.85)
const COLOR_BLOCKED: Color = Color(0.75, 0.82, 0.92, 0.85)
const CORNER: float = 4.0
const PULSE_HZ: float = 1.0

var reduced_effects: bool = false

var _cell: Vector2i = DigTargeting.NONE
var _blocked: bool = false
var _clock: float = 0.0


func _ready() -> void:
	var material: CanvasItemMaterial = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	self.material = material
	visible = false


## Mostra il marcatore su `cell` (`DigTargeting.NONE` lo nasconde). `blocked` indica un
## bersaglio che il piccone attuale non scava: stesso riquadro con tratti interrotti.
func show_target(cell: Vector2i, blocked: bool) -> void:
	if cell == _cell and blocked == _blocked:
		return
	_cell = cell
	_blocked = blocked
	visible = cell != DigTargeting.NONE
	if visible:
		position = Vector2(cell * WorldParams.CELL_PX)
	queue_redraw()


## Cella attualmente evidenziata.
func target_cell() -> Vector2i:
	return _cell


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	modulate.a = 1.0 if reduced_effects else 0.7 + 0.3 * sin(_clock * TAU * PULSE_HZ)


func _draw() -> void:
	var size: float = float(WorldParams.CELL_PX)
	var color: Color = COLOR_BLOCKED if _blocked else COLOR
	for corner: Vector2 in [Vector2(0, 0), Vector2(size, 0), Vector2(size, size), Vector2(0, size)]:
		var sx: float = 1.0 if corner.x == 0.0 else -1.0
		var sy: float = 1.0 if corner.y == 0.0 else -1.0
		draw_line(
			corner + Vector2(0.5 * sx, 0.5 * sy), corner + Vector2(CORNER * sx, 0.5 * sy), color
		)
		draw_line(
			corner + Vector2(0.5 * sx, 0.5 * sy), corner + Vector2(0.5 * sx, CORNER * sy), color
		)
	if _blocked:
		draw_line(Vector2(5, 5), Vector2(size - 5, size - 5), color)
		draw_line(Vector2(size - 5, 5), Vector2(5, size - 5), color)
