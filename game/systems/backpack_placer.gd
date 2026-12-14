class_name BackpackPlacer
extends RefCounted
## Sceglie dove cade uno zaino: la cella aperta più vicina e raggiungibile dallo spawn.


## Cella non solida più vicina a `from` (distanza di Manhattan; spareggio: y poi x
## crescenti), raggiungibile (4-connessa) dallo spawn entro la sezione. Se non c'è
## nulla entro `max_radius` restituisce la cella di spawn.
## `reachable` (opzionale) è la maschera di `reachable_from_spawn`: riusarla evita di
## ricalcolare il flood fill a ogni chiamata (ma va ricalcolata se il mondo cambia).
static func nearest_safe_cell(
	world: WorldModel,
	from: Vector2i,
	max_radius: int = 24,
	reachable: PackedByteArray = PackedByteArray()
) -> Vector2i:
	var mask: PackedByteArray = reachable
	if mask.is_empty():
		mask = reachable_from_spawn(world)
	var spawn: Vector2i = world.layout.spawn_cell
	for d: int in range(0, max_radius + 1):
		for dy: int in range(-d, d + 1):
			var rest: int = d - absi(dy)
			# Prima x minore (spareggio: y poi x crescenti).
			if _is_marked(mask, Vector2i(from.x - rest, from.y + dy)):
				return Vector2i(from.x - rest, from.y + dy)
			if rest > 0 and _is_marked(mask, Vector2i(from.x + rest, from.y + dy)):
				return Vector2i(from.x + rest, from.y + dy)
	return spawn


## Maschera (una cella per byte, riga per riga nella sezione) delle celle non solide
## connesse allo spawn con spostamenti 4-connessi (ordine: destra, giù, sinistra, su).
static func reachable_from_spawn(world: WorldModel) -> PackedByteArray:
	var width: int = WorldParams.SECTION_CELLS.x
	var height: int = WorldParams.SECTION_CELLS.y
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(width * height)
	var spawn: Vector2i = world.layout.spawn_cell
	if not _in_section(spawn) or world.is_solid(spawn):
		return mask
	var queue: Array[Vector2i] = [spawn]
	mask[spawn.y * width + spawn.x] = 1
	var head: int = 0
	var steps: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for step: Vector2i in steps:
			var nxt: Vector2i = cur + step
			if not _in_section(nxt) or mask[nxt.y * width + nxt.x] != 0 or world.is_solid(nxt):
				continue
			mask[nxt.y * width + nxt.x] = 1
			queue.append(nxt)
	return mask


static func _in_section(cell: Vector2i) -> bool:
	return (
		cell.x >= 0
		and cell.y >= 0
		and cell.x < WorldParams.SECTION_CELLS.x
		and cell.y < WorldParams.SECTION_CELLS.y
	)


static func _is_marked(mask: PackedByteArray, cell: Vector2i) -> bool:
	return _in_section(cell) and mask[cell.y * WorldParams.SECTION_CELLS.x + cell.x] != 0
