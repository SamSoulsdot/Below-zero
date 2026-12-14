class_name ShadeActor
extends Node2D
## Sagoma ambigua ai bordi della luce (evento orrorifico, GDD §5.12): niente collider, niente
## danno, nessun movimento. Compare con una dissolvenza a dither e svanisce se il giocatore
## si avvicina o allo scadere del tempo. Nessun testo né audio.

signal vanished(position_px: Vector2)

const SPRITE_PATH: String = "res://assets/art/shade.png"
const FRAME_SIZE: Vector2i = Vector2i(24, 32)
const FRAME_ANCHOR: Vector2 = Vector2(12.0, 31.0)
const LEVELS: int = 4
const FADE_STEP_S: float = 0.35
const LIFETIME_S: float = 5.0
## La sagoma svanisce se il giocatore le si avvicina a meno di questa distanza (px).
const VANISH_DISTANCE_PX: float = 56.0

var duration: float = LIFETIME_S

var _sprite: Sprite2D
var _age: float = 0.0
var _gone: bool = false


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = load(SPRITE_PATH) as Texture2D
	_sprite.hframes = LEVELS
	_sprite.centered = false
	_sprite.offset = -FRAME_ANCHOR
	add_child(_sprite)
	_sprite.frame = 0


func is_gone() -> bool:
	return _gone


## Avanza; `player_center` in px. Dà a `vanished` la posizione e si libera quando ha finito.
func advance(delta: float, player_center: Vector2) -> void:
	if _gone:
		return
	_age += delta
	var near: bool = position.distance_to(player_center) < VANISH_DISTANCE_PX
	if near or _age >= duration:
		_vanish()
		return
	# Sale di un livello di dither per volta e resta al massimo.
	_sprite.frame = mini(int(_age / FADE_STEP_S), LEVELS - 1)


func _vanish() -> void:
	_gone = true
	vanished.emit(position)
	queue_free()
