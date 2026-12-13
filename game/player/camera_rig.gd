class_name CameraRig
extends Camera2D
## Camera del mondo (GDD §5.2): giocatore a ≈40% dall'alto, anticipo, aggancio al pixel.
##
## Non usa lo smorzamento integrato di Godot: la posizione è calcolata da `CameraMath`
## e arrotondata ai pixel logici (nessun jitter sub-pixel nel render a bassa risoluzione).

var _look_ahead: Vector2 = Vector2.ZERO
var _center: Vector2 = Vector2.ZERO


func _ready() -> void:
	position_smoothing_enabled = false
	anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER


## Inquadra `target` (piedi del giocatore) con movimento `move` (0..1).
## Con `instant` salta lo smorzamento (primo frame, teletrasporto).
func follow(
	target: Vector2, move: Vector2, view_size: Vector2i, delta: float, instant: bool
) -> void:
	var desired_ahead: Vector2 = CameraMath.desired_look_ahead(move)
	var goal: Vector2 = CameraMath.target_center(target, Vector2.ZERO, float(view_size.y))
	if instant:
		_look_ahead = desired_ahead
		_center = goal
	else:
		_look_ahead = CameraMath.smooth(_look_ahead, desired_ahead, delta)
		_center = CameraMath.smooth(_center, goal, delta)
	position = CameraMath.snap(_center + _look_ahead)
	# Con dimensioni dispari il bordo sinistro/alto cadrebbe a mezzo pixel: si compensa.
	offset = Vector2(float(view_size.x % 2), float(view_size.y % 2)) * 0.5
