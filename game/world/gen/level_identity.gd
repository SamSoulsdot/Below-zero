class_name LevelIdentity
extends RefCounted
## Identità visiva di un livello (gen_version 4): moduli, temi e tracciati precalcolati; con la
## gen_version 5 anche i nascondigli (`SecretPlanner`).
##
## Riempie i campi `modules`, `node_themes`, `gallery_themes`, `theme_map` e `track_map` di
## un `WorldLayout` già costruito dal piano. Funzione pura di `(seed, plan, livello)`:
## nessun float, nessun tempo. Le mappe coprono l'intera sezione (una cella = un byte), così
## `ChunkGenerator` legge il tema di una cella in modo indipendente dall'ordine dei chunk.

## Lato (celle) dei blocchi di stabilità, per dipingere le zone fragili.
const ZONE: int = FragileZones.ZONE_SIZE
## Una traversina di assi accanto alla rotaia ogni `SLEEPER_SPAN` dischi della galleria.
const SLEEPER_SPAN: int = 9


## Costruisce l'identità di `layout` (livello `layout.level`) dal piano `plan`.
static func build(layout: WorldLayout, plan: WorldPlan) -> void:
	var assignment: ModuleAssigner.Result = ModuleAssigner.assign_plan(plan, layout.gen_version)
	layout.modules = assignment.of_level(plan, layout.level)
	var region: RegionDef = RegionDef.for_level(layout.level)
	var count: int = layout.waypoints.size()
	layout.node_themes.resize(count)
	for k: int in count:
		var theme: int = assignment.node_themes.get(layout.node_ids[k], AreaTheme.NATURAL)
		layout.node_themes[k] = theme
		layout.crystal_chamber[k] = 1 if theme == AreaTheme.CRYSTAL else 0
	var galleries: int = layout.gallery_nodes.size() / 2
	layout.gallery_themes.resize(galleries)
	for g: int in galleries:
		layout.gallery_themes[g] = AreaTheme.pick_gallery_theme(
			plan.world_seed, layout.gallery_nodes[g * 2], layout.gallery_nodes[g * 2 + 1], region
		)
	var cells: int = WorldParams.SECTION_CELLS.x * WorldParams.SECTION_CELLS.y
	layout.theme_map.resize(cells)
	layout.track_map.resize(cells)
	_paint_galleries(layout)
	_paint_nodes(layout)
	_paint_fragile(layout)
	if WorldParams.uses_objects(layout.gen_version):
		layout.secrets = SecretPlanner.plan_level(plan, layout)


static func _paint_galleries(layout: WorldLayout) -> void:
	var discs: PackedInt32Array = layout.corridor_discs
	for g: int in layout.gallery_themes.size():
		var first: int = layout.gallery_spans[g * 2]
		var length: int = layout.gallery_spans[g * 2 + 1]
		var theme: int = layout.gallery_themes[g]
		for i: int in range(first, first + length):
			_paint_disc(layout.theme_map, discs[i * 3], discs[i * 3 + 1], discs[i * 3 + 2], theme)
		if theme == AreaTheme.SERVICE and length >= WorldLayout.RAILS_MIN_DISCS:
			_lay_rails(layout, first, length)


static func _paint_nodes(layout: WorldLayout) -> void:
	for k: int in layout.waypoints.size():
		var radius: int = layout.chamber_radius[k] + WorldLayout.NODE_THEME_MARGIN
		_paint_disc(
			layout.theme_map,
			layout.waypoints[k].x,
			layout.waypoints[k].y,
			radius,
			layout.node_themes[k]
		)


## Zone di stabilità fragili (`FragileZones`): tema `FRACTURE` su tutto il blocco.
static func _paint_fragile(layout: WorldLayout) -> void:
	var size: Vector2i = WorldParams.SECTION_CELLS
	for zy: int in range(0, size.y, ZONE):
		for zx: int in range(0, size.x, ZONE):
			if not FragileZones.is_fragile(layout, Vector2i(zx, zy)):
				continue
			for y: int in range(zy, mini(zy + ZONE, size.y)):
				for x: int in range(zx, mini(zx + ZONE, size.x)):
					layout.theme_map[y * size.x + x] = AreaTheme.FRACTURE


## Rotaie lungo la linea centrale di una galleria lavorata: orizzontali o verticali a
## seconda dell'orientamento dominante; un tratto perpendicolare raccorda i salti di riga e
## qualche traversina di assi sta accanto alla rotaia.
static func _lay_rails(layout: WorldLayout, first: int, length: int) -> void:
	var discs: PackedInt32Array = layout.corridor_discs
	var last: int = first + length - 1
	var horizontal: bool = (
		absi(discs[last * 3] - discs[first * 3]) >= absi(discs[last * 3 + 1] - discs[first * 3 + 1])
	)
	var code: int = ChunkData.DECOR_RAIL_H if horizontal else ChunkData.DECOR_RAIL_V
	var width: int = WorldParams.SECTION_CELLS.x
	var previous: Vector2i = Vector2i(-1, -1)
	for i: int in range(first, last + 1):
		var cell: Vector2i = Vector2i(discs[i * 3], discs[i * 3 + 1])
		layout.track_map[cell.y * width + cell.x] = code
		if (i - first) % SLEEPER_SPAN == SLEEPER_SPAN / 2:
			var beside: Vector2i = cell + (Vector2i.DOWN if horizontal else Vector2i.RIGHT)
			layout.track_map[beside.y * width + beside.x] = ChunkData.DECOR_PLANKS
		if previous.x >= 0 and horizontal and cell.y != previous.y:
			layout.track_map[previous.y * width + cell.x] = ChunkData.DECOR_RAIL_V
		elif previous.x >= 0 and not horizontal and cell.x != previous.x:
			layout.track_map[cell.y * width + previous.x] = ChunkData.DECOR_RAIL_H
		previous = cell


static func _paint_disc(map: PackedByteArray, cx: int, cy: int, radius: int, theme: int) -> void:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var r2: int = radius * radius
	for dy: int in range(-radius, radius + 1):
		var y: int = cy + dy
		if y < 0 or y >= size.y:
			continue
		for dx: int in range(-radius, radius + 1):
			var x: int = cx + dx
			if x < 0 or x >= size.x or dx * dx + dy * dy > r2:
				continue
			map[y * size.x + x] = theme
