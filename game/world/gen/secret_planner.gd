class_name SecretPlanner
extends RefCounted
## Assegnazione dei nascondigli di un livello (gen_version >= 5).
##
## Funzione pura di `(piano, layout del livello)`: usa solo `Rng` e aritmetica intera, nessun
## float né tempo, e non dipende dall'ordine di visita dei chunk. Per ogni livello sceglie 1–3
## camere ordinarie senza modulo e attacca a ciascuna un «cunicolo di saggio» cieco che parte
## dentro la camera (la prima cella cade sempre nel disco garantito aperto, sull'asse o spostata
## di lato) ed esce dal suo bordo per 3–6 celle visibili, poi 2–3 celle di roccia e una tasca
## chiusa (`ROLE_SECRET`) con una cassa di rifornimenti, un reperto anonimo e a volte una
## colonnina di carica.
##
## La tasca e il cunicolo si compongono in un solo modulo (`ModuleDef.blank`) che il
## `ModuleStamper` applica come gli altri: l'interno è circondato da roccia forzata (anello della
## tasca e rivestimento del cunicolo), quindi nessuna caverna o galleria può aprirlo per caso.
## Distanze di sicurezza (aritmetica intera sul layout): `CLEARANCE` celle da gallerie, altre
## camere e pozzo, `MODULE_GAP` dai moduli, `SECRET_GAP` dagli altri nascondigli. Si scartano le
## candidate con roccia dura (H4) o fragile nelle celle da scavare: il piccone base arriva a H3.
## Il terreno finale si verifica sulla geometria reale in `WorldValidator`.

## Numero massimo di nascondigli per livello (se ne assegnano 1..MAX, se c'è posto).
const MAX_PER_LEVEL: int = 3
## Celle visibili del cunicolo oltre il bordo massimo della camera: VISIBLE_MIN + [0, SPREAD).
const VISIBLE_MIN: int = 3
const VISIBLE_SPREAD: int = 4
## Celle di roccia da scavare tra il fondo del cunicolo e la tasca: PLUG_MIN + [0, SPREAD).
const PLUG_MIN: int = 2
const PLUG_SPREAD: int = 2
## Le celle a distanza <= raggio - CHAMBER_INNER dal centro sono sempre aperte; oltre
## raggio + CHAMBER_OUTER la camera non apre più nulla (rumore del bordo in `ChunkGenerator`).
## Il cunicolo parte da una cella del disco sicuro (distanza dal centro <= raggio - 3).
const CHAMBER_INNER: int = 3
const CHAMBER_OUTER: int = 2
## Celle libere tra il sito e gallerie, altre camere e pozzo (oltre il loro raggio). Se un
## livello resta senza nascondigli si riprova una volta con `CLEARANCE_RELAXED`.
const CLEARANCE: int = 3
const CLEARANCE_RELAXED: int = 2
const MODULE_GAP: int = 2
const SECRET_GAP: int = 3
## Margine in più dall'anello di roccia di confine.
const EDGE_EXTRA: int = 3

const SALT_COUNT: int = 0x2401
const SALT_NODE: int = 0x2402
const SALT_SHAPE: int = 0x2403

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)
]


## Nascondigli del livello di `layout` (costruito da `plan`): da 0 a `MAX_PER_LEVEL`.
static func plan_level(plan: WorldPlan, layout: WorldLayout) -> Array[SecretSite]:
	var result: Array[SecretSite] = []
	var pockets: Array[ModuleDef] = ModuleLibrary.with_role(
		ModuleDef.ROLE_SECRET, layout.gen_version
	)
	if pockets.is_empty():
		return result
	var target: int = 1 + Rng.hash2(plan.world_seed, layout.level, SALT_COUNT) % MAX_PER_LEVEL
	var candidates: Array[PlanNode] = _candidates(plan, layout)
	for clearance: int in [CLEARANCE, CLEARANCE_RELAXED]:
		_fill(plan, layout, candidates, pockets, clearance, target, result)
		if not result.is_empty():
			return result
	# Ultima possibilità: un cunicolo che parte dal fianco di una galleria (il livello resta
	# senza nascondigli solo se non c'è posto neppure lì).
	_fill(plan, layout, _gallery_spurs(plan, layout), pockets, CLEARANCE_RELAXED, target, result)
	return result


static func _fill(
	plan: WorldPlan,
	layout: WorldLayout,
	candidates: Array[PlanNode],
	pockets: Array[ModuleDef],
	clearance: int,
	target: int,
	result: Array[SecretSite]
) -> void:
	for node: PlanNode in candidates:
		if result.size() >= target:
			return
		var site: SecretSite = _site_for(plan, layout, node, pockets, result, clearance)
		if site != null:
			result.append(site)


## Punti di partenza alternativi sul fianco delle gallerie: finte «camere» (`id` -1) con il
## raggio del disco di galleria più 1, in ordine pseudo-casuale. Il nodo reale a cui si riferisce
## il nascondiglio è il primo estremo della galleria.
static func _gallery_spurs(plan: WorldPlan, layout: WorldLayout) -> Array[PlanNode]:
	var keys: Array[int] = []
	var discs: PackedInt32Array = layout.corridor_discs
	for g: int in layout.gallery_nodes.size() / 2:
		var first: int = layout.gallery_spans[g * 2]
		var length: int = layout.gallery_spans[g * 2 + 1]
		for q: int in range(1, 4):
			var disc: int = first + length * q / 4
			var roll: int = Rng.hash3(plan.world_seed, layout.level, disc, SALT_NODE)
			keys.append((roll & 0xFFFFF) * 4096 + disc)
	keys.sort()
	var result: Array[PlanNode] = []
	for key: int in keys:
		var disc: int = key & 0xFFF
		result.append(
			PlanNode.new(
				-1,
				layout.level,
				Vector2i(discs[disc * 3], discs[disc * 3 + 1]),
				PlanNode.KIND_CHAMBER,
				discs[disc * 3 + 2] + 1
			)
		)
	return result


## Camere ordinarie e incroci del livello senza modulo, in ordine pseudo-casuale.
static func _candidates(plan: WorldPlan, layout: WorldLayout) -> Array[PlanNode]:
	var occupied: Dictionary[int, bool] = {}
	for placement: ModulePlacement in layout.modules:
		occupied[placement.node_id] = true
	var keys: Array[int] = []
	for node: PlanNode in plan.nodes_of_level(layout.level):
		if node.kind != PlanNode.KIND_CHAMBER and node.kind != PlanNode.KIND_JUNCTION:
			continue
		if occupied.has(node.id):
			continue
		keys.append((Rng.hash2(plan.world_seed, node.id, SALT_NODE) & 0xFFFFFF) * 256 + node.id)
	keys.sort()
	var result: Array[PlanNode] = []
	for key: int in keys:
		result.append(plan.node_at(key & 0xFF))
	return result


static func _site_for(
	plan: WorldPlan,
	layout: WorldLayout,
	node: PlanNode,
	pockets: Array[ModuleDef],
	taken: Array[SecretSite],
	clearance: int
) -> SecretSite:
	var shape: int = Rng.hash3(plan.world_seed, node.pos.x, node.pos.y, SALT_SHAPE + layout.level)
	var dir_start: int = (shape >> 16) % DIRECTIONS.size()
	var pocket_start: int = (shape >> 20) % pockets.size()
	# Prima la forma preferita (asse della camera, tutte le direzioni e tasche), poi gli
	# spostamenti laterali e le varianti di lunghezza del cunicolo e del tappo: stesse regole,
	# solo più possibilità di trovare posto.
	var lateral: int = maxi(0, node.radius - CHAMBER_INNER)
	var offsets: Array[int] = [0]
	if lateral > 0:
		offsets.append(lateral)
		offsets.append(-lateral)
	for variant: int in VISIBLE_SPREAD:
		var visible: int = VISIBLE_MIN + (shape + variant) % VISIBLE_SPREAD
		var plug: int = PLUG_MIN + ((shape >> 8) + variant) % PLUG_SPREAD
		for offset: int in offsets:
			for d: int in DIRECTIONS.size():
				var dir: Vector2i = DIRECTIONS[(dir_start + d) % DIRECTIONS.size()]
				for p: int in pockets.size():
					var pocket: ModuleDef = pockets[(pocket_start + p) % pockets.size()]
					var site: SecretSite = _lay_out(node, dir, offset, visible, plug, pocket)
					if _is_clear(layout, site, node, taken, clearance):
						_compose(site, node, pocket)
						return site
	return null


## Geometria del sito (solo celle e rettangoli, niente modulo): cunicolo sull'asse della camera o
## spostato di `offset` celle di lato, tappo di roccia e posizione della tasca.
static func _lay_out(
	node: PlanNode, dir: Vector2i, offset: int, visible: int, plug: int, pocket: ModuleDef
) -> SecretSite:
	var site: SecretSite = SecretSite.new()
	site.node_id = node.id
	site.direction = dir
	site.pocket_id = pocket.id
	var base: Vector2i = node.pos + Vector2i(-dir.y, dir.x) * offset
	# Ultima cella lungo il tunnel che sta ancora dentro la portata massima della camera.
	var reach: int = node.radius + CHAMBER_OUTER
	var edge: int = 0
	while (edge + 1) * (edge + 1) + offset * offset <= reach * reach:
		edge += 1
	site.outer_from = edge + 1
	var last: int = edge + visible
	for s: int in range(0, last + 1):
		site.tunnel_cells.append(base + dir * s)
	site.tunnel_end = base + dir * last
	for j: int in range(1, plug + 1):
		site.dig_cells.append(site.tunnel_end + dir * j)
	site.entry_cell = site.tunnel_end + dir * (plug + 1)
	var origin: Vector2i = site.entry_cell - _entry_local(pocket, dir)
	site.pocket_rect = Rect2i(origin, pocket.size)
	return site


## Ingombro completo del sito: la parte esterna (`outer_rect`) più il tratto di cunicolo
## dentro la camera.
static func bounds_of(site: SecretSite) -> Rect2i:
	var bounds: Rect2i = outer_rect(site)
	for i: int in site.outer_from:
		bounds = bounds.merge(Rect2i(site.tunnel_cells[i], Vector2i.ONE))
	return bounds


## Compone il modulo del sito (cunicolo, rivestimento di roccia, tappo e tasca) e la collocazione.
static func _compose(site: SecretSite, node: PlanNode, pocket: ModuleDef) -> void:
	var bounds: Rect2i = bounds_of(site)
	var side: Vector2i = Vector2i(-site.direction.y, site.direction.x)
	var def: ModuleDef = ModuleDef.blank(
		StringName("secret_" + String(pocket.id)),
		ModuleDef.ROLE_SECRET,
		AreaTheme.NATURAL,
		bounds.size
	)
	# Secondo anello di roccia attorno alla tasca: nessuna caverna naturale le sta a contatto.
	var shell: Rect2i = site.pocket_rect.grow(1)
	for y: int in range(shell.position.y, shell.end.y):
		for x: int in range(shell.position.x, shell.end.x):
			_force(def, bounds, Vector2i(x, y), ModuleDef.OP_ROCK)
	for i: int in range(site.outer_from, site.tunnel_cells.size()):
		_force(def, bounds, site.tunnel_cells[i] + side, ModuleDef.OP_ROCK)
		_force(def, bounds, site.tunnel_cells[i] - side, ModuleDef.OP_ROCK)
	for cell: Vector2i in site.dig_cells:
		_force(def, bounds, cell + side, ModuleDef.OP_ROCK)
		_force(def, bounds, cell - side, ModuleDef.OP_ROCK)
	for cell: Vector2i in site.tunnel_cells:
		_force(def, bounds, cell, ModuleDef.OP_OPEN)
	for cell: Vector2i in site.dig_cells:
		_force(def, bounds, cell, ModuleDef.OP_ROCK)
	_stamp_pocket(def, bounds, site, pocket)
	site.placement = ModulePlacement.new()
	site.placement.def = def
	site.placement.module_id = def.id
	site.placement.origin = bounds.position
	site.placement.node_id = node.id
	site.placement.area = bounds


## Cella locale (del modulo non specchiato) della prima cella aperta sulla linea centrale,
## incontrata andando nel verso `dir`: è la cella di ingresso della tasca.
static func _entry_local(pocket: ModuleDef, dir: Vector2i) -> Vector2i:
	var center: Vector2i = pocket.center()
	var count: int = pocket.size.x if dir.x != 0 else pocket.size.y
	for step: int in count:
		var along: int = step if dir.x + dir.y > 0 else count - 1 - step
		var cell: Vector2i = Vector2i(along, center.y) if dir.x != 0 else Vector2i(center.x, along)
		if pocket.op_at(cell.x, cell.y, false) == ModuleDef.OP_OPEN:
			return cell
	return center


static func _stamp_pocket(
	def: ModuleDef, bounds: Rect2i, site: SecretSite, pocket: ModuleDef
) -> void:
	var origin: Vector2i = site.pocket_rect.position
	for y: int in pocket.size.y:
		for x: int in pocket.size.x:
			var op: int = pocket.op_at(x, y, false)
			var code: int = pocket.decor_at(x, y, false)
			var cell: Vector2i = origin + Vector2i(x, y)
			def.set_cell(cell.x - bounds.position.x, cell.y - bounds.position.y, op, code)
			if op == ModuleDef.OP_OPEN:
				site.interior_cells.append(cell)
			if ChunkData.is_object(code):
				site.object_cells.append(Vector3i(cell.x, cell.y, code))


static func _force(def: ModuleDef, bounds: Rect2i, cell: Vector2i, op: int) -> void:
	def.set_cell(cell.x - bounds.position.x, cell.y - bounds.position.y, op)


## Rettangolo (in celle) del sito fuori dalla camera di origine: cunicolo oltre il bordo massimo
## della camera con il rivestimento, tappo e tasca. Le distanze di sicurezza valgono da qui.
static func outer_rect(site: SecretSite) -> Rect2i:
	var rect: Rect2i = site.pocket_rect.grow(1)
	for i: int in range(site.outer_from, site.tunnel_cells.size()):
		rect = rect.merge(Rect2i(site.tunnel_cells[i] - Vector2i.ONE, Vector2i(3, 3)))
	for cell: Vector2i in site.dig_cells:
		rect = rect.merge(Rect2i(cell - Vector2i.ONE, Vector2i(3, 3)))
	return rect


static func _is_clear(
	layout: WorldLayout, site: SecretSite, node: PlanNode, taken: Array[SecretSite], clearance: int
) -> bool:
	var area: Rect2i = bounds_of(site)
	var ring: int = WorldParams.BEDROCK_RING + EDGE_EXTRA
	var inner: Rect2i = Rect2i(
		Vector2i(ring, ring), WorldParams.SECTION_CELLS - Vector2i(ring * 2, ring * 2)
	)
	if not inner.encloses(area) or _overlaps_others(layout, area, taken):
		return false
	var outer: Rect2i = outer_rect(site)
	if not _clear_of_corridors(layout, outer, node, clearance):
		return false
	if not _clear_of_chambers(layout, outer, node, clearance):
		return false
	if _touches_fragile_zone(layout, outer):
		return false
	for cell: Vector2i in site.dig_cells:
		if ChunkGenerator.rock_class_at(layout, cell.x, cell.y) > Terrain.ROCK_H3:
			return false
	return true


## True se `area` sta a meno di `MODULE_GAP` da un modulo o a meno di `SECRET_GAP` da un altro
## nascondiglio già assegnato.
static func _overlaps_others(layout: WorldLayout, area: Rect2i, taken: Array[SecretSite]) -> bool:
	for placement: ModulePlacement in layout.modules:
		if placement.area.grow(MODULE_GAP).intersects(area):
			return true
	for other: SecretSite in taken:
		if other.placement.area.grow(SECRET_GAP).intersects(area):
			return true
	return false


## True se `outer` sta ad almeno `CLEARANCE` celle da ogni disco di galleria (e dal pozzo). I
## dischi vicini al cuore della camera di origine fanno parte della camera e si saltano.
static func _clear_of_corridors(
	layout: WorldLayout, outer: Rect2i, node: PlanNode, clearance: int
) -> bool:
	var discs: PackedInt32Array = layout.corridor_discs
	var core: int = node.radius * node.radius
	for i: int in range(0, discs.size(), 3):
		var cx: int = discs[i]
		var cy: int = discs[i + 1]
		var from_node: Vector2i = Vector2i(cx, cy) - node.pos
		if from_node.x * from_node.x + from_node.y * from_node.y <= core:
			continue
		if _near(outer, Vector2i(cx, cy), discs[i + 2] + clearance):
			return false
	if layout.has_shaft():
		if _near(outer, layout.shaft_cell, WorldLayout.SHAFT_OPEN_RADIUS + clearance):
			return false
	return true


## True se `outer` sta lontano dalle altre camere (raggio + 3 di rumore + `CLEARANCE`).
static func _clear_of_chambers(
	layout: WorldLayout, outer: Rect2i, node: PlanNode, clearance: int
) -> bool:
	for k: int in layout.waypoints.size():
		if layout.node_ids[k] == node.id:
			continue
		if _near(outer, layout.waypoints[k], layout.chamber_radius[k] + 3 + clearance):
			return false
	return true


## True se `outer` dista meno di `limit` celle (incluso) dal punto `center`.
static func _near(outer: Rect2i, center: Vector2i, limit: int) -> bool:
	if not outer.grow(limit).has_point(center):
		return false
	var nearest: Vector2i = Vector2i(
		clampi(center.x, outer.position.x, outer.end.x - 1),
		clampi(center.y, outer.position.y, outer.end.y - 1)
	)
	var d: Vector2i = center - nearest
	return d.x * d.x + d.y * d.y <= limit * limit


static func _touches_fragile_zone(layout: WorldLayout, rect: Rect2i) -> bool:
	var low: Vector2i = FragileZones.zone_of(rect.position)
	var high: Vector2i = FragileZones.zone_of(rect.end - Vector2i.ONE)
	for zy: int in range(low.y, high.y + 1):
		for zx: int in range(low.x, high.x + 1):
			if FragileZones.is_fragile(layout, Vector2i(zx, zy) * FragileZones.ZONE_SIZE):
				return true
	return false
