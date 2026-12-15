class_name GlimpsePlanner
extends RefCounted
## Pianificazione deterministica dell'apparizione rara («glimpse»): quando (attesa tra due
## apparizioni) e dove (un punto ai margini della luce, a 8-10 celle, in linea di vista). Solo
## funzioni pure di seme, livello e contatore: nessun RNG, nessun tempo di sistema.
## L'apparizione non è mai violenta: la creatura non viene simulata mentre è visibile.

const SALT_WAIT: int = 0x474C57
const SALT_ANGLE: int = 0x474C41
## Direzioni provate (passo 360/24 = 15 gradi) e raggi provati (frazione dell'intervallo).
const ANGLE_STEPS: int = 24
const RADIUS_FRACTIONS: Array[float] = [0.5, 0.25, 0.75]
## Coseno dell'angolo massimo (circa 80 gradi) tra la direzione dello sguardo e il punto:
## l'apparizione avviene davanti al giocatore, dove può notarla.
const FACING_DOT_MIN: float = 0.17
## Valore di «nessun punto adatto».
const NO_SPOT: Vector2 = Vector2(INF, INF)


## Secondi di gioco (con la creatura a riposo, fuori da base e rifugio) prima dell'apparizione
## numero `count` sul livello: tra `glimpse_interval_min` e `glimpse_interval_max`.
static func wait_for(def: CreatureDef, world_seed: int, level: int, count: int) -> float:
	var unit: float = float(Rng.hash3(world_seed, level, count, SALT_WAIT) % 1001) / 1000.0
	return lerpf(def.glimpse_interval_min, def.glimpse_interval_max, unit)


## Punto (centro di cella, px) per l'apparizione: aperto, in linea di vista dal giocatore, a
## `glimpse_min_cells`-`glimpse_max_cells` celle, davanti a lui (se `facing` non è nullo), fuori
## dai raggi dei rifugi (`refuges`, `keep_out_px`) e dalla zona sicura della base. `NO_SPOT` se
## nessun punto va bene.
static func find_spot(
	model: WorldModel,
	def: CreatureDef,
	world_seed: int,
	count: int,
	player_center: Vector2,
	facing: Vector2,
	refuges: PackedVector2Array,
	keep_out_px: float
) -> Vector2:
	var first: int = Rng.hash3(world_seed, model.level, count, SALT_ANGLE) % ANGLE_STEPS
	var aim: Vector2 = facing.normalized() if facing.length_squared() > 0.0001 else Vector2.ZERO
	var cell_px: float = float(WorldParams.CELL_PX)
	for k: int in ANGLE_STEPS:
		var angle: float = TAU * float((first + k) % ANGLE_STEPS) / float(ANGLE_STEPS)
		var direction: Vector2 = Vector2.from_angle(angle)
		if aim != Vector2.ZERO and direction.dot(aim) < FACING_DOT_MIN:
			continue
		for fraction: float in RADIUS_FRACTIONS:
			var cells: float = lerpf(def.glimpse_min_cells, def.glimpse_max_cells, fraction)
			var cell: Vector2i = WorldParams.cell_of_point(
				player_center + direction * cells * cell_px
			)
			var spot: Vector2 = WorldParams.cell_center(cell)
			var gap: float = spot.distance_to(player_center) / cell_px
			var usable: bool = gap >= def.glimpse_min_cells and gap <= def.glimpse_max_cells + 0.75
			if usable and _is_suitable(model, def, cell, spot, player_center, refuges, keep_out_px):
				return spot
	return NO_SPOT


static func _is_suitable(
	model: WorldModel,
	def: CreatureDef,
	cell: Vector2i,
	spot: Vector2,
	player_center: Vector2,
	refuges: PackedVector2Array,
	keep_out_px: float
) -> bool:
	if model.is_solid(cell) or not GridCollision.line_clear(model, player_center, spot):
		return false
	for center: Vector2 in refuges:
		if spot.distance_to(center) < keep_out_px:
			return false
	if model.level == 0:
		var safe_px: float = def.station_safe_radius_cells * float(WorldParams.CELL_PX)
		if spot.distance_to(model.station_position()) < safe_px:
			return false
	return true
