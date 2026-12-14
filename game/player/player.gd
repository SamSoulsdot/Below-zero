class_name Player
extends Node2D
## Il protagonista: movimento libero a 360°, collisione su griglia, scavo, lampada.
##
## La posizione del nodo è il punto dei piedi (ancora del fotogramma, pixel (12,31)).
## Il collider è un rettangolo basso centrato 3 px sopra i piedi (mezze misure 5×3).
## Tenendo premuto lo scavo con un bersaglio valido il personaggio resta fermo e
## orienta lo sguardo con l'input (GDD §5.4).

signal cell_dug(cell: Vector2i)
signal dig_impact(cell: Vector2i)
signal dig_blocked(cell: Vector2i)
signal extracted(cell: Vector2i, units: int)
signal extract_blocked(cell: Vector2i)

const FRAME_SIZE: Vector2i = Vector2i(24, 32)
const FRAME_ANCHOR: Vector2 = Vector2(12.0, 31.0)
const COLLIDER_HALF: Vector2 = Vector2(5.0, 3.0)
const COLLIDER_LIFT: float = 3.0
const SPRITE_PATH: String = "res://assets/art/player.png"
const LAMP_PATH: String = "res://assets/art/light_lamp.png"
const IDLE_FPS: float = 2.0
const WALK_FPS: float = 8.0
const RUN_FPS: float = 12.0
const DIG_FPS: float = 8.0
const DIG_IMPACT_FRAME: int = 2
const DIG_ROW_OFFSET: int = 3
const WALK_FIRST_COLUMN: int = 2
const WALK_FRAMES: int = 4
const IDLE_FRAMES: int = 2
const DIG_FRAMES: int = 4
const LAMP_COLOR: Color = Color(1.0, 0.72, 0.38)
const LAMP_ENERGY: float = 1.7
const LAMP_SCALE: float = 1.0
const LAMP_FLICKER: float = 0.08
## Le pareti sono illuminate da una seconda luce senza ombre (livello 2): l'interno degli
## occlusori resterebbe altrimenti nero e la roccia vicina non si leggerebbe.
const WALL_LIGHT_ENERGY: float = 0.6
const WALL_LIGHT_SCALE: float = 0.62
## Disturbo della lampada: profondità e frequenza (≤ 3 Hz, GDD §13).
const DISTURB_DEPTH: float = 0.35
const DISTURB_HZ: float = 2.0

var world: WorldModel
var input: PlayerInput = PlayerInput.new()
var dig: DigSystem = DigSystem.new()
var extract: ExtractSystem = ExtractSystem.new()
var stats: PlayerStats = PlayerStats.new()
var inventory: Inventory = Inventory.new()
## Puntelli di equipaggiamento (restano al giocatore alla morte).
var supports: int = PlayerState.START_SUPPORTS
## Se true l'azione tenuta non scava né estrae (la usa un'altra interazione, es. lo zaino).
var action_suppressed: bool = false
## Se true la lampada non consuma (nessuna esplorazione: base, test).
var lamp_on: bool = true
var velocity: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.DOWN
## Se true la lampada non sfarfalla (accessibilità, GDD §13).
var reduced_effects: bool = false
var digging: bool = false
## Se true il personaggio resta fermo (animazione del pozzo): niente movimento né scavo.
var frozen: bool = false
## Asse dell'ultimo movimento (`RIGHT` orizzontale, `DOWN` verticale): spareggio (CX-29).
var move_axis: Vector2i = Vector2i.RIGHT
## Cella che lo scavo colpirebbe ora (evidenziata); `DigTargeting.NONE` se nessuna.
var aim_cell: Vector2i = DigTargeting.NONE

var _sprite: Sprite2D
var _lamp: PointLight2D
var _wall_lamp: PointLight2D
var _anim_time: float = 0.0
var _last_dig_frame: int = -1
var _clock: float = 0.0
var _disturb_left: float = 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = load(SPRITE_PATH) as Texture2D
	_sprite.hframes = 6
	_sprite.vframes = 6
	_sprite.centered = false
	_sprite.offset = -FRAME_ANCHOR
	add_child(_sprite)
	_lamp = PointLight2D.new()
	_lamp.texture = load(LAMP_PATH) as Texture2D
	_lamp.color = LAMP_COLOR
	_lamp.energy = LAMP_ENERGY
	_lamp.texture_scale = LAMP_SCALE
	_lamp.position = Vector2(0.0, -COLLIDER_LIFT - 4.0)
	_lamp.shadow_enabled = true
	_lamp.shadow_filter = Light2D.SHADOW_FILTER_NONE
	_lamp.range_item_cull_mask = 1
	_lamp.shadow_item_cull_mask = 1
	add_child(_lamp)
	_wall_lamp = PointLight2D.new()
	_wall_lamp.texture = _lamp.texture
	_wall_lamp.color = LAMP_COLOR
	_wall_lamp.energy = WALL_LIGHT_ENERGY
	_wall_lamp.texture_scale = WALL_LIGHT_SCALE
	_wall_lamp.position = _lamp.position
	_wall_lamp.range_item_cull_mask = ChunkView.WALL_LIGHT_LAYER
	_wall_lamp.shadow_enabled = false
	add_child(_wall_lamp)
	_show_frame(0, 0, false)


## Avanza la simulazione di un passo; chiamata da `WorldRoot` a ogni frame (e dai test).
func advance(delta: float) -> void:
	var step: float = minf(delta, PlayerMotion.MAX_STEP)
	_clock += step
	if frozen:
		velocity = Vector2.ZERO
		digging = false
		stats.update(step, lamp_on, false)
		_animate(step, DigTargeting.NONE)
		_flicker(step)
		return
	var move: Vector2 = input.get_move_vector()
	if move != Vector2.ZERO:
		facing = move
		if absf(move.x) > absf(move.y) + 0.001:
			move_axis = Vector2i.RIGHT
		elif absf(move.y) > absf(move.x) + 0.001:
			move_axis = Vector2i.DOWN
	var held: bool = input.is_action_held() and not action_suppressed
	var origin_cell: Vector2i = WorldParams.cell_of_point(center())
	aim_cell = DigTargeting.pick(world, origin_cell, facing, move_axis)
	var extracting: bool = aim_cell != DigTargeting.NONE and world.has_intact_deposit(aim_cell)
	var target: Vector2i = aim_cell if held else _retained_target(extracting)
	digging = held and target != DigTargeting.NONE
	var desired: Vector2 = Vector2.ZERO if digging else move * inventory.speed_factor()
	velocity = PlayerMotion.step_velocity(velocity, desired, input.is_running(), step)
	if velocity != Vector2.ZERO:
		var moved: Vector2 = GridCollision.move(world, center(), COLLIDER_HALF, velocity * step)
		position = moved + Vector2(0.0, COLLIDER_LIFT)
	_work(step, target, digging and extracting)
	stats.update(step, lamp_on, false)
	_animate(step, target)
	_flicker(step)


## Cella da mantenere come bersaglio a pulsante rilasciato (il progresso decade).
func _retained_target(extracting: bool) -> Vector2i:
	if extracting or extract.progress > 0.0:
		return extract.target
	return dig.target


## Scavo o estrazione del bersaglio; l'altro sistema decade a pulsante rilasciato.
func _work(step: float, target: Vector2i, extracting: bool) -> void:
	if extracting:
		dig.step(world, step, false, dig.target)
		var units: int = extract.step(world, inventory, dig.max_hardness, step, true, target)
		if units > 0:
			extracted.emit(target, units)
		elif extract.blocked:
			extract_blocked.emit(target)
		return
	extract.step(world, inventory, dig.max_hardness, step, false, extract.target)
	var finished: Vector2i = dig.step(world, step, digging, target)
	if finished != DigTargeting.NONE:
		cell_dug.emit(finished)
	elif digging and dig.too_hard:
		dig_blocked.emit(target)


## Disturbo della lampada (evento orrorifico): oscillazione lenta per `seconds` (≤ 2 Hz).
func disturb(seconds: float) -> void:
	if not reduced_effects:
		_disturb_left = maxf(_disturb_left, seconds)


## Livello di rumore prodotto (0..1) per la percezione delle creature (P-22).
func noise_level() -> float:
	if digging:
		return 0.8
	if velocity.length() < 1.0:
		return 0.0
	return 1.0 if input.is_running() else 0.3


## Celle coperte dal collider (fino a 2×2) più quella dei piedi.
func covered_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = GridCollision.covered_cells(center(), COLLIDER_HALF)
	var feet: Vector2i = WorldParams.cell_of_point(position)
	if not cells.has(feet):
		cells.append(feet)
	return cells


## Centro del collider (3 px sopra i piedi).
func center() -> Vector2:
	return position - Vector2(0.0, COLLIDER_LIFT)


## Sposta e attenua solo la figura (animazione di discesa/risalita): `offset` in pixel
## rispetto ai piedi, `alpha` 0..1. Non tocca posizione, collisione né luci.
func set_dive(offset: Vector2, alpha: float) -> void:
	_sprite.position = offset
	_sprite.modulate.a = alpha


## Teletrasporta il personaggio (caricamento, test).
func place_at(feet: Vector2) -> void:
	position = feet
	velocity = Vector2.ZERO


func _animate(delta: float, target: Vector2i) -> void:
	var view: Dictionary = PlayerMotion.view_of(facing)
	var row: int = view["row"]
	var flip: bool = view["flip"]
	if digging:
		var frame: int = int(_anim_time * DIG_FPS) % DIG_FRAMES
		_anim_time += delta
		var next: int = int(_anim_time * DIG_FPS) % DIG_FRAMES
		if next == DIG_IMPACT_FRAME and next != _last_dig_frame:
			dig_impact.emit(target)
		_last_dig_frame = next
		_show_frame(DIG_ROW_OFFSET + row, maxi(frame, next), flip)
		return
	_last_dig_frame = -1
	if velocity.length() > 1.0:
		var fps: float = RUN_FPS if input.is_running() else WALK_FPS
		_anim_time += delta
		_show_frame(row, WALK_FIRST_COLUMN + int(_anim_time * fps) % WALK_FRAMES, flip)
	else:
		_anim_time += delta
		_show_frame(row, int(_anim_time * IDLE_FPS) % IDLE_FRAMES, flip)


func _show_frame(row: int, column: int, flip: bool) -> void:
	_sprite.frame = row * _sprite.hframes + column
	_sprite.flip_h = flip
	# Specchiato, il pixel d'ancora passa dalla colonna 12 alla 11: si compensa.
	var anchor_x: float = FRAME_SIZE.x - 1.0 - FRAME_ANCHOR.x if flip else FRAME_ANCHOR.x
	_sprite.offset = Vector2(-anchor_x, -FRAME_ANCHOR.y)


func _flicker(delta: float) -> void:
	# Raggio della lampada secondo l'Energia (P-14): mai spenta del tutto.
	var factor: float = stats.lamp_factor()
	_lamp.texture_scale = LAMP_SCALE * factor
	_wall_lamp.texture_scale = WALL_LIGHT_SCALE * factor
	if reduced_effects:
		_lamp.energy = LAMP_ENERGY
		_wall_lamp.energy = WALL_LIGHT_ENERGY
		return
	# Somma di due sinusoidi lente (≤ 2,3 Hz): nessun lampeggio oltre i 3 Hz (GDD §13).
	var wave: float = 0.6 * sin(_clock * TAU * 1.3) + 0.4 * sin(_clock * TAU * 2.3 + 1.1)
	var dip: float = 0.0
	if _disturb_left > 0.0:
		_disturb_left = maxf(0.0, _disturb_left - delta)
		dip = DISTURB_DEPTH * (0.5 + 0.5 * sin(_clock * TAU * DISTURB_HZ))
	_lamp.energy = LAMP_ENERGY * (1.0 + LAMP_FLICKER * wave - dip)
	_wall_lamp.energy = WALL_LIGHT_ENERGY * (1.0 + LAMP_FLICKER * wave - dip)
