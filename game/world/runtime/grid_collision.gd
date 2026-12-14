class_name GridCollision
extends RefCounted
## Collisioni del terreno su griglia (TECHNICAL_DESIGN §9.5, P-07): nessuna fisica.
##
## Un rettangolo allineato agli assi si muove un asse alla volta contro le celle
## solide. Se un asse è bloccato da uno spigolo sporgente di pochi pixel, il
## rettangolo scivola lateralmente (assistenza per varchi larghi una cella).

## Scostamento laterale massimo (px) corretto in automatico su uno spigolo.
const CORNER_ASSIST_PX: int = 4
const EPSILON: float = 0.001


## Muove il rettangolo con centro `center` e semi-lati `half` di `motion`.
## Restituisce il nuovo centro.
static func move(world: WorldModel, center: Vector2, half: Vector2, motion: Vector2) -> Vector2:
	var result: Vector2 = center
	if not is_zero_approx(motion.x):
		result = _move_axis(world, result, half, Vector2(motion.x, 0.0))
	if not is_zero_approx(motion.y):
		result = _move_axis(world, result, half, Vector2(0.0, motion.y))
	return result


## True se il rettangolo si sovrappone ad almeno una cella solida.
static func overlaps_solid(world: WorldModel, center: Vector2, half: Vector2) -> bool:
	var min_cell: Vector2i = WorldParams.cell_of_point(center - half)
	var max_cell: Vector2i = WorldParams.cell_of_point(center + half - Vector2(EPSILON, EPSILON))
	for cy: int in range(min_cell.y, max_cell.y + 1):
		for cx: int in range(min_cell.x, max_cell.x + 1):
			if world.is_solid(Vector2i(cx, cy)):
				return true
	return false


static func _move_axis(
	world: WorldModel, center: Vector2, half: Vector2, motion: Vector2
) -> Vector2:
	var target: Vector2 = center + motion
	if not overlaps_solid(world, target, half):
		return target
	var along_x: bool = not is_zero_approx(motion.x)
	# Assistenza sugli spigoli: prova piccoli scostamenti laterali.
	for offset: int in range(1, CORNER_ASSIST_PX + 1):
		for sign_value: int in [-1, 1]:
			var shift: Vector2 = (
				Vector2(0.0, sign_value * offset) if along_x else Vector2(sign_value * offset, 0.0)
			)
			if (
				not overlaps_solid(world, center + shift + motion, half)
				and not overlaps_solid(world, center + shift, half)
			):
				var nudge: float = minf(float(offset), motion.length()) * sign_value
				var nudged: Vector2 = (
					center + (Vector2(0.0, nudge) if along_x else Vector2(nudge, 0.0))
				)
				if not overlaps_solid(world, nudged, half):
					return nudged
	# Altrimenti si ferma contro la parete: aderisce al bordo della cella bloccante.
	var cell_size: float = float(WorldParams.CELL_PX)
	if along_x:
		if motion.x > 0.0:
			var edge_cell: int = floori((target.x + half.x - EPSILON) / cell_size)
			return Vector2(edge_cell * cell_size - half.x - EPSILON, center.y)
		var edge_left: int = floori((target.x - half.x) / cell_size)
		return Vector2((edge_left + 1) * cell_size + half.x + EPSILON, center.y)
	if motion.y > 0.0:
		var edge_down: int = floori((target.y + half.y - EPSILON) / cell_size)
		return Vector2(center.x, edge_down * cell_size - half.y - EPSILON)
	var edge_up: int = floori((target.y - half.y) / cell_size)
	return Vector2(center.x, (edge_up + 1) * cell_size + half.y + EPSILON)


## True se nessuna cella solida si trova sul segmento tra i due punti (campionato a 4 px).
static func line_clear(world: WorldModel, from: Vector2, to: Vector2) -> bool:
	var steps: int = maxi(int(from.distance_to(to) / 4.0), 1)
	for i: int in range(1, steps):
		var sample: Vector2 = from.lerp(to, float(i) / float(steps))
		if world.is_solid(WorldParams.cell_of_point(sample)):
			return false
	return true


## Celle coperte dal rettangolo di centro `center` e mezze misure `half`.
static func covered_cells(center: Vector2, half: Vector2) -> Array[Vector2i]:
	var low: Vector2i = WorldParams.cell_of_point(center - half)
	var high: Vector2i = WorldParams.cell_of_point(center + half - Vector2(EPSILON, EPSILON))
	var cells: Array[Vector2i] = []
	for y: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			cells.append(Vector2i(x, y))
	return cells
