class_name WorldLayout
extends RefCounted
## Disposizione a grande scala della sezione: camere, gallerie e punto di partenza.
##
## È una funzione pura del solo `world_seed`: stessa disposizione su qualsiasi
## piattaforma e indipendente dall'ordine di visita dei chunk. Le gallerie
## collegano le camere in sequenza (più due collegamenti alternativi), così la
## sezione è percorribile per costruzione; `WorldValidator` lo verifica.
##
## Due modi: `WorldLayout.new(seed)` è il layout «legacy» a 9 waypoint (gen_version 2,
## invariato); `WorldLayout.from_plan(plan, livello)` costruisce il layout di un livello
## dal `WorldPlan` (gen_version 3): nodi come camere, archi `gallery` come gallerie,
## nodo `shaft_head` come pozzo. In entrambi i casi `world_seed` è il seed del RUMORE
## del livello. Con gen_version 4 il layout porta anche i moduli ambientali (`modules`),
## i temi di nodi e gallerie e due mappe a risoluzione di cella (`theme_map`, `track_map`).
## Con gen_version 5 porta anche i nascondigli (`secrets`) e gli oggetti interagibili dei moduli
## (`module_objects`, `landmarks`, `terminal_cell`). Solo geometria e ambiente fisico:
## nessun contenuto narrativo.

const CHAMBER_RADIUS_MIN: int = 5
const CHAMBER_RADIUS_SPREAD: int = 4
const SPAWN_CHAMBER_RADIUS: int = 7
const CORRIDOR_RADIUS: int = 2
const CORRIDOR_WOBBLE: int = 6
const CORRIDOR_WOBBLE_SCALE: int = 12
const EDGE_MARGIN: int = 14
## Collegamenti alternativi tra camere non consecutive (indici dei waypoint).
const EXTRA_LINKS: Array[Vector2i] = [Vector2i(1, 3), Vector2i(4, 6)]
## Valore di `shaft_cell` quando il livello non ha il pozzo.
const NO_SHAFT: Vector2i = Vector2i(-1, -1)
## Raggio (celle, disco) dell'area sempre aperta attorno al pozzo: almeno 2.
const SHAFT_OPEN_RADIUS: int = 3
## Gallerie del piano: lunghezza (celle) su cui l'ondulazione si azzera verso i nodi,
## così ogni galleria arriva al centro dei due nodi che collega.
const GALLERY_TAPER: int = 8
## Primo flusso di ondulazione delle gallerie del piano (uno per arco del livello).
const PLAN_STREAM_BASE: int = 300
## Margine (celle) oltre il raggio di un nodo entro cui vale il tema del nodo (gen 4).
const NODE_THEME_MARGIN: int = 3
## Gallerie più corte (dischi) di così non hanno rotaie (gen 4).
const RAILS_MIN_DISCS: int = 12

var world_seed: int
var waypoints: Array[Vector2i] = []
var chamber_radius: PackedInt32Array = PackedInt32Array()
## True per le camere con grappoli di cristalli turchesi (luce fredda).
var crystal_chamber: PackedByteArray = PackedByteArray()
## Dischi di galleria: terne consecutive (x, y, raggio).
var corridor_discs: PackedInt32Array = PackedInt32Array()
var spawn_cell: Vector2i
## Livello (z) a cui appartiene il layout.
var level: int = 0
## Cella centrale del pozzo (stessa (x, y) su tutti i livelli), `NO_SHAFT` se assente.
var shaft_cell: Vector2i = NO_SHAFT
## Versione di generazione con cui è stato costruito il layout (2, 3, 4 o 5).
var gen_version: int = WorldParams.LEGACY_GEN_VERSION
## Id del nodo del piano per ogni waypoint (vuoto per il layout legacy).
var node_ids: PackedInt32Array = PackedInt32Array()
## Estremi (id dei nodi) di ogni galleria, a coppie, e intervalli dei suoi dischi in
## `corridor_discs`, a coppie (primo disco, numero di dischi).
var gallery_nodes: PackedInt32Array = PackedInt32Array()
var gallery_spans: PackedInt32Array = PackedInt32Array()
## Solo gen 4: tema (`AreaTheme`) di ogni waypoint e di ogni galleria.
var node_themes: PackedByteArray = PackedByteArray()
var gallery_themes: PackedByteArray = PackedByteArray()
## Solo gen 4: moduli ambientali collocati sul livello.
var modules: Array[ModulePlacement] = []
## Solo gen 4: tema di ogni cella della sezione (riga per riga); `FRACTURE` sulle zone fragili.
var theme_map: PackedByteArray = PackedByteArray()
## Solo gen 4: decalcomania di tracciato (rotaie) di ogni cella della sezione, 0 se nessuna.
var track_map: PackedByteArray = PackedByteArray()
## Solo gen 5: nascondigli (tasche di roccia chiuse, raggiungibili solo scavando).
var secrets: Array[SecretSite] = []

var _objects: Array[Vector3i] = []
var _objects_ready: bool = false


## Con `legacy = true` costruisce il layout di gen_version 2 (comportamento invariato);
## con `false` crea un layout vuoto con il solo seed, da riempire con `from_plan`.
func _init(seed_value: int, legacy: bool = true) -> void:
	world_seed = seed_value & Rng.MASK32
	if not legacy:
		return
	_build_waypoints()
	spawn_cell = waypoints[0]
	for k: int in range(WorldParams.WAYPOINT_COUNT - 1):
		_add_corridor(waypoints[k], waypoints[k + 1], 100 + k)
	for i: int in EXTRA_LINKS.size():
		var link: Vector2i = EXTRA_LINKS[i]
		_add_corridor(waypoints[link.x], waypoints[link.y], 200 + i)


## Costruisce il layout del livello `level` dal piano (gen_version 3 o 4). Restituisce
## `null` se il piano non ha nodi su quel livello. Il rumore usa `WorldParams.level_noise_seed`.
## Con `gen >= 4` aggiunge moduli, temi e mappe d'identità (`_build_identity`).
static func from_plan(
	plan: WorldPlan, level: int, gen: int = WorldParams.PLAN_GEN_VERSION
) -> WorldLayout:
	var nodes: Array[PlanNode] = plan.nodes_of_level(level)
	if nodes.is_empty():
		push_error("WorldLayout.from_plan: nessun nodo sul livello %d" % level)
		return null
	var layout: WorldLayout = WorldLayout.new(
		WorldParams.level_noise_seed(plan.world_seed, level), false
	)
	layout.level = level
	layout.gen_version = gen
	layout._build_from_nodes(plan, nodes)
	if WorldParams.uses_modules(gen):
		layout._build_identity(plan)
	return layout


## True se il livello ha un pozzo.
func has_shaft() -> bool:
	return shaft_cell != NO_SHAFT


## True se il layout è di gen_version 4 (moduli, temi e oggetti di scena).
func has_identity() -> bool:
	return WorldParams.uses_modules(gen_version)


## True se il layout è di gen_version 5 (oggetti interagibili, nascondigli, moduli estesi).
func has_objects() -> bool:
	return WorldParams.uses_objects(gen_version)


## Collocazioni dei moduli landmark del livello (id modulo in `module_id`, centro in
## `center_cell()`), nell'ordine di assegnazione. Vuoto prima di gen 4.
func landmarks() -> Array[ModulePlacement]:
	var result: Array[ModulePlacement] = []
	for placement: ModulePlacement in modules:
		if placement.def.role == ModuleDef.ROLE_LANDMARK:
			result.append(placement)
	return result


## Collocazione del modulo con il ruolo `role` (`ModuleDef.ROLE_*`) sul livello, `null` se manca
## (la stazione sul livello 0, la testa di pozzo su entrambi).
func placement_with_role(role: int) -> ModulePlacement:
	for placement: ModulePlacement in modules:
		if placement.def.role == role:
			return placement
	return null


## Oggetti interagibili PREVISTI dai moduli e dai nascondigli del livello, come terne
## `(x, y, codice)` in coordinate della sezione (specchiatura inclusa). Il terreno reale può
## scartarne uno se una galleria apre la roccia a nord: il dato definitivo è `WorldModel.object_at`.
func module_objects() -> Array[Vector3i]:
	if not _objects_ready:
		for placement: ModulePlacement in modules:
			_objects.append_array(placement.object_cells())
		for site: SecretSite in secrets:
			_objects.append_array(site.object_cells)
		_objects_ready = true
	return _objects


## Celle degli oggetti previsti con il codice `code` (`ChunkData.DECOR_*`).
func object_cells_of(code: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for entry: Vector3i in module_objects():
		if entry.z == code:
			result.append(Vector2i(entry.x, entry.y))
	return result


## Cella del terminale della stazione (livello 0); `NO_SHAFT` se il livello non ne ha.
func terminal_cell() -> Vector2i:
	var cells: Array[Vector2i] = object_cells_of(ChunkData.DECOR_TERMINAL)
	return cells[0] if not cells.is_empty() else NO_SHAFT


## Tema (`AreaTheme`) della cella (`NATURAL` fuori dalla sezione o in gen < 4).
func theme_at(cell: Vector2i) -> int:
	var size: Vector2i = WorldParams.SECTION_CELLS
	if theme_map.is_empty() or cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
		return AreaTheme.NATURAL
	return theme_map[cell.y * size.x + cell.x]


## Raggio della camera `k`, in celle.
func radius_of(k: int) -> int:
	return chamber_radius[k]


## Waypoint = nodi del livello con la partenza (stazione sul livello 0, testa di pozzo
## sugli altri) all'indice 0, poi gli altri in ordine di id. Camere con cristalli: i
## landmark e una camera ordinaria su due (solo decorazione).
func _build_from_nodes(plan: WorldPlan, nodes: Array[PlanNode]) -> void:
	var start_kind: String = PlanNode.KIND_STATION if level == 0 else PlanNode.KIND_SHAFT_HEAD
	var ordered: Array[PlanNode] = []
	for node: PlanNode in nodes:
		if node.kind == start_kind:
			ordered.append(node)
			break
	if ordered.is_empty():
		ordered.append(nodes[0])
	for node: PlanNode in nodes:
		if node != ordered[0]:
			ordered.append(node)
	var index_of: Dictionary[int, int] = {}
	var ordinary: int = 0
	for node: PlanNode in ordered:
		index_of[node.id] = waypoints.size()
		node_ids.append(node.id)
		waypoints.append(node.pos)
		chamber_radius.append(node.radius)
		var crystal: int = 0
		if node.kind == PlanNode.KIND_LANDMARK:
			crystal = 1
		elif node.kind == PlanNode.KIND_CHAMBER or node.kind == PlanNode.KIND_JUNCTION:
			crystal = 1 if ordinary % 2 == 0 else 0
			ordinary += 1
		crystal_chamber.append(crystal)
		if node.kind == PlanNode.KIND_SHAFT_HEAD:
			shaft_cell = node.pos
	spawn_cell = waypoints[0]
	var gallery_index: int = 0
	for edge: PlanEdge in plan.edges:
		if edge.kind != PlanEdge.KIND_GALLERY:
			continue
		if not index_of.has(edge.a) or not index_of.has(edge.b):
			continue
		var radius: int = maxi(CORRIDOR_RADIUS, edge.width / 2)
		gallery_nodes.append(edge.a)
		gallery_nodes.append(edge.b)
		gallery_spans.append(corridor_discs.size() / 3)
		_add_corridor(
			waypoints[index_of[edge.a]],
			waypoints[index_of[edge.b]],
			PLAN_STREAM_BASE + gallery_index,
			radius,
			GALLERY_TAPER
		)
		gallery_spans.append(corridor_discs.size() / 3 - gallery_spans[gallery_spans.size() - 1])
		gallery_index += 1


## Identità visiva del livello (gen_version 4): vedi `LevelIdentity`.
func _build_identity(plan: WorldPlan) -> void:
	LevelIdentity.build(self, plan)


func _build_waypoints() -> void:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var count: int = WorldParams.WAYPOINT_COUNT
	for k: int in count:
		var x: int = 24 + Rng.hash2(world_seed, k, 11) % (size.x - 48)
		var y: int = EDGE_MARGIN + k * (size.y - 2 * EDGE_MARGIN) / (count - 1)
		y += int(Rng.hash2(world_seed, k, 12) % 11) - 5
		if k == 0:
			x = 48 + Rng.hash2(world_seed, k, 11) % 32
			y = EDGE_MARGIN
		y = clampi(y, EDGE_MARGIN, size.y - EDGE_MARGIN)
		waypoints.append(Vector2i(x, y))
		var radius: int = CHAMBER_RADIUS_MIN + Rng.hash2(world_seed, k, 13) % CHAMBER_RADIUS_SPREAD
		if k == 0:
			radius = SPAWN_CHAMBER_RADIUS
		chamber_radius.append(radius)
		crystal_chamber.append(1 if k % 2 == 0 else 0)


## Scava una galleria tra due punti. Con `taper > 0` l'ondulazione si riduce linearmente
## entro `taper` celle da ciascun estremo (la galleria arriva al centro dei nodi).
func _add_corridor(
	from: Vector2i, to: Vector2i, stream: int, radius: int = CORRIDOR_RADIUS, taper: int = 0
) -> void:
	var delta: Vector2i = to - from
	var steps: int = maxi(absi(delta.x), absi(delta.y))
	var horizontal: bool = absi(delta.x) >= absi(delta.y)
	var size: Vector2i = WorldParams.SECTION_CELLS
	for i: int in range(steps + 1):
		var x: int = from.x + delta.x * i / steps
		var y: int = from.y + delta.y * i / steps
		var wobble: int = (
			(ValueNoise.sample_1d(world_seed + stream, i, CORRIDOR_WOBBLE_SCALE) - 128)
			* CORRIDOR_WOBBLE
			/ 128
		)
		if taper > 0:
			wobble = wobble * mini(taper, mini(i, steps - i)) / taper
		if horizontal:
			y += wobble
		else:
			x += wobble
		x = clampi(x, WorldParams.BEDROCK_RING + 3, size.x - WorldParams.BEDROCK_RING - 4)
		y = clampi(y, WorldParams.BEDROCK_RING + 3, size.y - WorldParams.BEDROCK_RING - 4)
		corridor_discs.append(x)
		corridor_discs.append(y)
		corridor_discs.append(radius)
