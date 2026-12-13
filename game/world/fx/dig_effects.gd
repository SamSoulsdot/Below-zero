class_name DigEffects
extends Node2D
## Feedback visivo dello scavo: crepe a 3 stadi, polvere/schegge, scintille «troppo duro».
##
## Pool fisso di emettitori CPU (nessuna allocazione per evento). Con
## `reduced_effects` gli emettitori usano meno particelle e niente scintille.

const CRACK_TEXTURE: String = "res://assets/art/dig_cracks.png"
const POOL_SIZE: int = 4
const DUST_AMOUNT: int = 16
const CHIP_AMOUNT: int = 6
const SPARK_AMOUNT: int = 5
const DUST_COLORS: Array[Color] = [
	Color(0.58, 0.45, 0.33),
	Color(0.52, 0.42, 0.32),
	Color(0.42, 0.45, 0.52),
	Color(0.55, 0.62, 0.72),
	Color(0.30, 0.34, 0.42),
]

var reduced_effects: bool = false

var _crack: Sprite2D
var _pool: Array[CPUParticles2D] = []
var _next: int = 0
var _spark: CPUParticles2D


func _ready() -> void:
	_crack = Sprite2D.new()
	_crack.texture = load(CRACK_TEXTURE) as Texture2D
	_crack.region_enabled = true
	_crack.centered = false
	_crack.visible = false
	add_child(_crack)
	for i: int in POOL_SIZE:
		var emitter: CPUParticles2D = _make_emitter(false)
		_pool.append(emitter)
		add_child(emitter)
	_spark = _make_emitter(true)
	add_child(_spark)


## Mostra lo stadio di crepe (0 = nessuna) sulla cella `cell`.
func show_cracks(cell: Vector2i, stage: int) -> void:
	_crack.visible = stage > 0
	if stage > 0:
		_crack.position = Vector2(cell * WorldParams.CELL_PX)
		_crack.region_rect = Rect2(Vector2((stage - 1) * WorldParams.CELL_PX, 0), Vector2(16, 16))


## Schegge a ogni colpo di piccone.
func chips(cell: Vector2i, terrain: int) -> void:
	_emit(_next_emitter(), cell, terrain, CHIP_AMOUNT, 38.0)


## Esplosione di polvere al completamento dello scavo.
func dust(cell: Vector2i, terrain: int) -> void:
	_emit(_next_emitter(), cell, terrain, DUST_AMOUNT, 26.0)


## Scintille chiare quando il piccone è troppo debole (nessuna in modalità ridotta).
func sparks(cell: Vector2i) -> void:
	if reduced_effects or _spark.emitting:
		return
	_spark.position = WorldParams.cell_center(cell)
	_spark.amount = SPARK_AMOUNT
	_spark.restart()
	_spark.emitting = true


func _next_emitter() -> CPUParticles2D:
	var emitter: CPUParticles2D = _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	return emitter


func _emit(
	emitter: CPUParticles2D, cell: Vector2i, terrain: int, amount: int, speed: float
) -> void:
	emitter.position = WorldParams.cell_center(cell)
	emitter.amount = maxi(2, amount / 2) if reduced_effects else amount
	emitter.color = DUST_COLORS[clampi(ChunkTiler.material_of(terrain), 0, DUST_COLORS.size() - 1)]
	emitter.initial_velocity_min = speed * 0.4
	emitter.initial_velocity_max = speed
	emitter.restart()
	emitter.emitting = true


func _make_emitter(is_spark: bool) -> CPUParticles2D:
	var emitter: CPUParticles2D = CPUParticles2D.new()
	emitter.emitting = false
	emitter.one_shot = true
	emitter.explosiveness = 1.0
	emitter.lifetime = 0.25 if is_spark else 0.55
	emitter.direction = Vector2(0.0, -1.0)
	emitter.spread = 180.0
	emitter.gravity = Vector2(0.0, 90.0)
	emitter.damping_min = 20.0
	emitter.damping_max = 40.0
	emitter.scale_amount_min = 1.0
	emitter.scale_amount_max = 2.0
	emitter.local_coords = false
	if is_spark:
		emitter.color = Color(1.0, 0.86, 0.55)
		emitter.initial_velocity_min = 30.0
		emitter.initial_velocity_max = 70.0
		var material: CanvasItemMaterial = CanvasItemMaterial.new()
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		emitter.material = material
	return emitter
