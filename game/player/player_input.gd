class_name PlayerInput
extends RefCounted
## Lettura dell'input del giocatore, indipendente dal dispositivo.
##
## Unifica tastiera/gamepad (azioni `move_*`) e un vettore touch fornito da un
## futuro joystick virtuale (`touch_vector`). Zona morta ≈10% e diagonale
## normalizzata come da GDD §5.1. Non contiene movimento né fisica.

## Zona morta del movimento analogico (GDD §5.1).
const DEADZONE: float = 0.1

## Vettore impostato dal joystick virtuale (lunghezza 0..1). Zero se non attivo.
var touch_vector: Vector2 = Vector2.ZERO
## Stato dei pulsanti virtuali di corsa e azione/scavo.
var touch_run: bool = false
var touch_action: bool = false
## Impostato dal pulsante virtuale del puntello; azzerato da `consume_place`.
var touch_place: bool = false


## Direzione di movimento richiesta, con lunghezza 0..1 (0 dentro la zona morta).
func get_move_vector() -> Vector2:
	if touch_vector.length() >= DEADZONE:
		return touch_vector.limit_length(1.0)
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down", DEADZONE)


## True se il pulsante di corsa è premuto.
func is_running() -> bool:
	return touch_run or Input.is_action_pressed(&"run")


## True finché il pulsante di azione/scavo è tenuto premuto.
func is_action_held() -> bool:
	return touch_action or Input.is_action_pressed(&"action")


## True se il pulsante di azione è stato premuto in questo frame.
func is_action_just_pressed() -> bool:
	return Input.is_action_just_pressed(&"action")


## Impulso «posa un puntello» (tasto o pulsante virtuale): vero una sola volta per pressione.
func consume_place() -> bool:
	if touch_place:
		touch_place = false
		return true
	return Input.is_action_just_pressed(&"place")
