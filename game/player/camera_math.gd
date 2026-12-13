class_name CameraMath
extends RefCounted
## Calcoli della camera (GDD §5.2): anticipo, giocatore sopra il centro, snap al pixel.

## Anticipo massimo nella direzione di movimento, in pixel (≈2,5 celle).
const LOOK_AHEAD_PX: float = 40.0
## Quota dell'altezza visibile a cui sta il giocatore, dall'alto (≈40%).
const PLAYER_SCREEN_FRACTION: float = 0.40
## Velocità di inseguimento (1/s) dell'anticipo e della posizione.
const FOLLOW_RATE: float = 8.0


## Posizione obiettivo del centro camera per un giocatore in `player_pos`.
static func target_center(player_pos: Vector2, look_ahead: Vector2, view_height: float) -> Vector2:
	var offset_y: float = (0.5 - PLAYER_SCREEN_FRACTION) * view_height
	return player_pos + look_ahead + Vector2(0.0, offset_y)


## Anticipo desiderato (lunghezza ≤ `LOOK_AHEAD_PX`) da un vettore di movimento 0..1.
static func desired_look_ahead(move: Vector2) -> Vector2:
	return move.limit_length(1.0) * LOOK_AHEAD_PX


## Inseguimento esponenziale indipendente dal frame rate.
static func smooth(current: Vector2, target: Vector2, delta: float) -> Vector2:
	return current.lerp(target, 1.0 - exp(-FOLLOW_RATE * delta))


## Aggancio ai pixel logici (nessun jitter sub-pixel).
static func snap(position: Vector2) -> Vector2:
	return position.round()
