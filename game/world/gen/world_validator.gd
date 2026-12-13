class_name WorldValidator
extends RefCounted
## Validatore della sezione generata (TECHNICAL_DESIGN §6.5, versione minima di M1).
##
## Genera tutti i chunk della sezione e verifica che il punto di partenza sia
## aperto, che ogni camera sia raggiungibile a piedi dal punto di partenza e che
## la proporzione di spazio aperto sia ragionevole. Funzione pura del seed.

const MIN_OPEN_FRACTION: float = 0.20
const MAX_OPEN_FRACTION: float = 0.55


## Restituisce `{valid, errors, open_fraction, reachable_waypoints, hardness_counts}`.
static func validate(world_seed: int) -> Dictionary:
	var layout: WorldLayout = WorldLayout.new(world_seed)
	var grid: PackedByteArray = build_grid(layout)
	var size: Vector2i = WorldParams.SECTION_CELLS
	var errors: Array[String] = []
	var open_cells: int = 0
	var hardness_counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
	for value: int in grid:
		hardness_counts[value] += 1
		if not Terrain.is_solid(value):
			open_cells += 1
	var fraction: float = float(open_cells) / float(grid.size())
	if fraction < MIN_OPEN_FRACTION or fraction > MAX_OPEN_FRACTION:
		errors.append("proporzione di spazio aperto fuori misura: %.3f" % fraction)
	if Terrain.is_solid(grid[layout.spawn_cell.y * size.x + layout.spawn_cell.x]):
		errors.append("il punto di partenza non è aperto")
	var reached: PackedByteArray = _flood_fill(grid, layout.spawn_cell)
	var reachable: int = 0
	for k: int in layout.waypoints.size():
		var w: Vector2i = layout.waypoints[k]
		if reached[w.y * size.x + w.x] == 1:
			reachable += 1
		else:
			errors.append("la camera %d non è raggiungibile dalla partenza" % k)
	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"open_fraction": fraction,
		"reachable_waypoints": reachable,
		"hardness_counts": hardness_counts,
	}


## Terreno dell'intera sezione in un array piatto (riga per riga).
static func build_grid(layout: WorldLayout) -> PackedByteArray:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var cs: int = WorldParams.CHUNK_SIZE
	var grid: PackedByteArray = PackedByteArray()
	grid.resize(size.x * size.y)
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			var chunk: ChunkData = ChunkGenerator.generate(layout, Vector2i(cx, cy))
			for y: int in cs:
				for x: int in cs:
					grid[(cy * cs + y) * size.x + cx * cs + x] = chunk.terrain[y * cs + x]
	return grid


static func _flood_fill(grid: PackedByteArray, start: Vector2i) -> PackedByteArray:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(grid.size())
	var queue: PackedInt32Array = PackedInt32Array()
	queue.append(start.y * size.x + start.x)
	seen[queue[0]] = 1
	var head: int = 0
	while head < queue.size():
		var index: int = queue[head]
		head += 1
		var x: int = index % size.x
		var y: int = index / size.x
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + step.x
			var ny: int = y + step.y
			if nx < 0 or ny < 0 or nx >= size.x or ny >= size.y:
				continue
			var n_index: int = ny * size.x + nx
			if seen[n_index] == 0 and not Terrain.is_solid(grid[n_index]):
				seen[n_index] = 1
				queue.append(n_index)
	return seen
