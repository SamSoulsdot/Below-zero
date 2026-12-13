class_name PlayerMotion
extends RefCounted
## Cinematica del protagonista (GDD §5.1): velocità, accelerazione, frenata, direzione.
##
## Funzioni pure: nessun nodo, nessuna fisica. Le velocità sono in pixel logici/s
## (1 cella = 16 px): camminata 3,0 celle/s, corsa 5,0 celle/s [B-01].

const WALK_SPEED: float = 48.0
const RUN_SPEED: float = 80.0
## Tempo per raggiungere la velocità piena e per fermarsi, in secondi.
const ACCEL_TIME: float = 0.12
const STOP_TIME: float = 0.10
## Passo massimo di simulazione (evita tunnelling dopo un frame lungo).
const MAX_STEP: float = 0.05


## Velocità successiva date direzione desiderata (0..1), corsa e `delta`.
static func step_velocity(
	current: Vector2, direction: Vector2, running: bool, delta: float
) -> Vector2:
	var top: float = RUN_SPEED if running else WALK_SPEED
	var target: Vector2 = direction.limit_length(1.0) * top
	var rate: float = top / (ACCEL_TIME if target.length() > current.length() else STOP_TIME)
	return current.move_toward(target, rate * minf(delta, MAX_STEP))


## Quantizza una direzione di sguardo sulle quattro viste disponibili.
## Restituisce `{row: 0 giù | 1 su | 2 lato, flip: bool}`; il lato Ovest è lo specchio dell'Est.
static func view_of(facing: Vector2) -> Dictionary:
	if absf(facing.x) > absf(facing.y) * 0.5 and facing.x != 0.0:
		return {"row": 2, "flip": facing.x < 0.0}
	if facing.y < 0.0:
		return {"row": 1, "flip": false}
	return {"row": 0, "flip": false}
