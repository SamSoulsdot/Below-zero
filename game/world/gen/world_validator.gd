class_name WorldValidator
extends RefCounted
## Validatore della sezione generata (TECHNICAL_DESIGN §6.5, versione minima di M1).
##
## Genera tutti i chunk della sezione e verifica che il punto di partenza sia
## aperto, che ogni camera sia raggiungibile a piedi dal punto di partenza e che
## la proporzione di spazio aperto sia ragionevole. Funzione pura del seed.
##
## `validate_world` copre anche le gen_version 3 e 4: per ogni livello del piano controlla,
## con un flood fill sulla geometria REALE dei chunk generati (non sul grafo), che dalla
## partenza del livello si raggiungano tutti i nodi e il pozzo (criterio «nessun softlock»).
## Con la 4 la geometria include i moduli ambientali: si verifica anche che nessun modulo
## chiuda un nodo, che gli ingombri non si sovrappongano e che ogni landmark abbia il suo.
## Con la 5 si controllano anche i nascondigli sulla geometria reale (`_check_secrets`): interno
## sconnesso dalla partenza ma chiuso su se stesso, cunicolo raggiungibile, al più 3 celle di
## roccia da scavare (non indistruttibile, non dura oltre il piccone base, non fragile) e il
## terminale della stazione.

const MIN_OPEN_FRACTION: float = 0.20
const MAX_OPEN_FRACTION: float = 0.55
## Limite superiore per i livelli di gen 3 (vedi `validate_grid`).
const MAX_OPEN_FRACTION_LEVELS: float = 0.70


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


## Validazione di un mondo completo: `{valid, errors, levels}` dove `levels` contiene un
## risultato per livello (`validate_layout`). Per gen 2 c'è un solo livello (come `validate`).
## `plan` può essere fornito (altrimenti si genera da `world_seed`); ignorato per gen 2.
static func validate_world(
	world_seed: int, gen_version: int = WorldParams.GEN_VERSION, plan: WorldPlan = null
) -> Dictionary:
	var errors: Array[String] = []
	var levels: Array[Dictionary] = []
	if gen_version == WorldParams.LEGACY_GEN_VERSION:
		var legacy: Dictionary = validate(world_seed)
		levels.append(legacy)
		errors.append_array(legacy["errors"])
		return {"valid": errors.is_empty(), "errors": errors, "levels": levels}
	if not WorldParams.uses_plan(gen_version):
		errors.append("gen_version non supportata: %d" % gen_version)
		return {"valid": false, "errors": errors, "levels": levels}
	var the_plan: WorldPlan = plan
	if the_plan == null:
		the_plan = WorldPlan.generate(world_seed)
	var shafts: Array[Vector2i] = []
	var first_layout: WorldLayout = null
	for level: int in WorldPlan.LEVEL_COUNT:
		var layout: WorldLayout = WorldLayout.from_plan(the_plan, level, gen_version)
		if layout == null:
			errors.append("livello %d senza nodi" % level)
			continue
		if level == 0:
			first_layout = layout
		var result: Dictionary = validate_layout(layout)
		levels.append(result)
		shafts.append(layout.shaft_cell)
		for message: String in result["errors"]:
			errors.append("livello %d: %s" % [level, message])
	if shafts.size() == WorldPlan.LEVEL_COUNT and shafts[0] != shafts[1]:
		errors.append("il pozzo non ha la stessa (x, y) sui due livelli")
	if WorldParams.uses_modules(gen_version):
		errors.append_array(_check_landmark_modules(the_plan, gen_version))
	if WorldParams.uses_objects(gen_version) and first_layout != null:
		errors.append_array(_check_station_terminal(first_layout))
	return {"valid": errors.is_empty(), "errors": errors, "levels": levels}


## Validazione di un livello: partenza e pozzo aperti, tutti i nodi (camere) e il pozzo
## raggiungibili dalla partenza sulla geometria reale; con moduli (gen 4) anche i controlli
## di `_check_modules`. Restituisce `{valid, errors, open_fraction, reachable_waypoints,
## waypoint_count, shaft_reachable, module_count, secret_count}`.
static func validate_layout(layout: WorldLayout) -> Dictionary:
	var grid: PackedByteArray = build_grid(layout)
	return validate_grid(layout, grid)


## Come `validate_layout` su una griglia già costruita (`build_grid`).
static func validate_grid(layout: WorldLayout, grid: PackedByteArray) -> Dictionary:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var errors: Array[String] = []
	var open_cells: int = 0
	for value: int in grid:
		if not Terrain.is_solid(value):
			open_cells += 1
	var fraction: float = float(open_cells) / float(grid.size())
	# Solo un controllo di sanità (non decide la struttura): limiti più larghi di gen 2,
	# perché nei livelli del plan le camere sono più numerose (misurato 0,22–0,61).
	if fraction < MIN_OPEN_FRACTION or fraction > MAX_OPEN_FRACTION_LEVELS:
		errors.append("frazione aperta %.3f fuori dai limiti" % fraction)
	if Terrain.is_solid(grid[layout.spawn_cell.y * size.x + layout.spawn_cell.x]):
		errors.append("la partenza non è aperta")
	var reached: PackedByteArray = _flood_fill(grid, layout.spawn_cell)
	var reachable: int = 0
	for k: int in layout.waypoints.size():
		var w: Vector2i = layout.waypoints[k]
		if reached[w.y * size.x + w.x] == 1:
			reachable += 1
		else:
			errors.append("il nodo %d non è raggiungibile dalla partenza" % k)
	var shaft_ok: bool = true
	if layout.has_shaft():
		var s: Vector2i = layout.shaft_cell
		shaft_ok = reached[s.y * size.x + s.x] == 1
		if not shaft_ok:
			errors.append("il pozzo non è raggiungibile dalla partenza")
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				if Terrain.is_solid(grid[(s.y + dy) * size.x + s.x + dx]):
					shaft_ok = false
					errors.append("il pozzo non è aperto")
					break
			if not shaft_ok:
				break
	errors.append_array(_check_modules(layout, grid))
	errors.append_array(_check_secrets(layout, grid, reached))
	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"open_fraction": fraction,
		"reachable_waypoints": reachable,
		"waypoint_count": layout.waypoints.size(),
		"shaft_reachable": shaft_ok,
		"module_count": layout.modules.size(),
		"secret_count": layout.secrets.size(),
	}


## Terreno dell'intera sezione in un array piatto (riga per riga). Solo il terreno: le
## decorazioni e i giacimenti non servono alla validazione e non si generano.
static func build_grid(layout: WorldLayout) -> PackedByteArray:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var cs: int = WorldParams.CHUNK_SIZE
	var grid: PackedByteArray = PackedByteArray()
	grid.resize(size.x * size.y)
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			var chunk: ChunkData = ChunkGenerator.generate(layout, Vector2i(cx, cy), false)
			for y: int in cs:
				for x: int in cs:
					grid[(cy * cs + y) * size.x + cx * cs + x] = chunk.terrain[y * cs + x]
	return grid


## Controlli sui moduli di un livello: ingombro dentro la sezione, nessuna sovrapposizione e
## cella del nodo aperta (nessun modulo chiude un nodo). Vuoto senza moduli.
static func _check_modules(layout: WorldLayout, grid: PackedByteArray) -> Array[String]:
	var errors: Array[String] = []
	var width: int = WorldParams.SECTION_CELLS.x
	var ring: int = WorldParams.BEDROCK_RING
	var inner: Rect2i = Rect2i(
		Vector2i(ring, ring), WorldParams.SECTION_CELLS - Vector2i(ring * 2, ring * 2)
	)
	for i: int in layout.modules.size():
		var placement: ModulePlacement = layout.modules[i]
		if not inner.encloses(placement.area):
			errors.append("il modulo %s esce dalla sezione" % placement.module_id)
			continue
		var center: Vector2i = placement.center_cell()
		if Terrain.is_solid(grid[center.y * width + center.x]):
			errors.append(
				"il modulo %s chiude il nodo %d" % [placement.module_id, placement.node_id]
			)
		for j: int in range(i + 1, layout.modules.size()):
			if placement.area.intersects(layout.modules[j].area):
				errors.append(
					(
						"i moduli %s e %s si sovrappongono"
						% [placement.module_id, layout.modules[j].module_id]
					)
				)
	return errors


## Ogni landmark del piano ha un modulo e i moduli dei landmark sono tutti diversi.
static func _check_landmark_modules(plan: WorldPlan, gen: int) -> Array[String]:
	var errors: Array[String] = []
	var result: ModuleAssigner.Result = ModuleAssigner.assign_plan(plan, gen)
	for node_id: int in result.unplaced_landmarks:
		errors.append("il landmark %d non ha un modulo" % node_id)
	var seen: Dictionary[StringName, bool] = {}
	for placement: ModulePlacement in result.placements:
		var node: PlanNode = plan.node_at(placement.node_id)
		if node == null or node.kind != PlanNode.KIND_LANDMARK:
			continue
		if seen.has(placement.module_id):
			errors.append("il modulo %s è usato da più landmark" % placement.module_id)
		seen[placement.module_id] = true
	return errors


## Controlli dei nascondigli (gen 5) sulla geometria reale `grid` (`reached` = flood fill dalla
## partenza): (a) l'interno non è raggiungibile senza scavare e resta un insieme chiuso; (b) dal
## fondo del cunicolo bastano al più `SecretSite.MAX_DIG_CELLS` celle di roccia scavabile con il
## piccone base e non fragile; il resto del livello è già coperto dai controlli di raggiungibilità.
static func _check_secrets(
	layout: WorldLayout, grid: PackedByteArray, reached: PackedByteArray
) -> Array[String]:
	var errors: Array[String] = []
	var width: int = WorldParams.SECTION_CELLS.x
	for site: SecretSite in layout.secrets:
		var tag: String = "nascondiglio del nodo %d" % site.node_id
		for cell: Vector2i in site.interior_cells:
			var index: int = cell.y * width + cell.x
			if Terrain.is_solid(grid[index]):
				errors.append("%s: l'interno ha roccia in %s" % [tag, cell])
			elif reached[index] == 1:
				errors.append("%s: l'interno è raggiungibile senza scavare (%s)" % [tag, cell])
		if reached[site.tunnel_end.y * width + site.tunnel_end.x] != 1:
			errors.append("%s: il cunicolo non è raggiungibile" % tag)
		if site.dig_cells.is_empty() or site.dig_cells.size() > SecretSite.MAX_DIG_CELLS:
			errors.append("%s: celle da scavare fuori misura" % tag)
		var previous: Vector2i = site.tunnel_end
		for cell: Vector2i in site.dig_cells:
			var terrain: int = grid[cell.y * width + cell.x]
			if cell - previous != site.direction:
				errors.append("%s: il tappo non è in linea" % tag)
			if (
				not Terrain.is_diggable(terrain)
				or Terrain.hardness(terrain) > SecretSite.MAX_DIG_HARDNESS
			):
				errors.append("%s: roccia non scavabile in %s (terreno %d)" % [tag, cell, terrain])
			if FragileZones.is_fragile(layout, cell):
				errors.append("%s: roccia fragile in %s" % [tag, cell])
			previous = cell
		if site.entry_cell - previous != site.direction:
			errors.append("%s: l'ingresso non è in linea con il tappo" % tag)
		if _open_region_size(grid, site.entry_cell) != site.interior_cells.size():
			errors.append("%s: l'interno non è un insieme chiuso" % tag)
	return errors


## Il terminale della stazione esiste, non sta sulla partenza ed è vicino (entro 12 celle).
static func _check_station_terminal(layout: WorldLayout) -> Array[String]:
	var errors: Array[String] = []
	var cell: Vector2i = layout.terminal_cell()
	if cell == WorldLayout.NO_SHAFT:
		errors.append("la stazione non ha il terminale")
		return errors
	var d: Vector2i = cell - layout.spawn_cell
	if d == Vector2i.ZERO:
		errors.append("il terminale sta sulla partenza")
	if d.x * d.x + d.y * d.y > 144:
		errors.append("il terminale è lontano dalla partenza")
	return errors


## Numero di celle aperte connesse a `start` (flood fill locale a 4 vicini).
static func _open_region_size(grid: PackedByteArray, start: Vector2i) -> int:
	var size: Vector2i = WorldParams.SECTION_CELLS
	if Terrain.is_solid(grid[start.y * size.x + start.x]):
		return 0
	var seen: Dictionary[int, bool] = {start.y * size.x + start.x: true}
	var queue: PackedInt32Array = PackedInt32Array([start.y * size.x + start.x])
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
			if not seen.has(n_index) and not Terrain.is_solid(grid[n_index]):
				seen[n_index] = true
				queue.append(n_index)
				if queue.size() > 400:
					return queue.size()
	return queue.size()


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
