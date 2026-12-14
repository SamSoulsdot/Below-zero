class_name WorldPlan
extends RefCounted
## «Mini-piano» del mondo di M2 (TECHNICAL_DESIGN §6.1–6.3): grafo di nodi e gallerie.
##
## Fase A della generazione, solo dati: 2 livelli della Crosta (z = 0 e z = 1), circa
## 25 nodi, una stazione, tre landmark e un connettore verticale (pozzo). È una
## funzione pura e deterministica del solo `world_seed`: usa soltanto `Rng` e
## aritmetica intera (mai float, `RandomNumberGenerator` o rumore del motore).
##
## Se la validazione (`PlanValidator`) fallisce, si ritenta con `attempt + 1` (§6.3
## punto 7) fino a `MAX_ATTEMPTS`; se tutti falliscono si usa un plan statico di
## emergenza (`emergency = true`). Nessun contenuto narrativo: solo geometria tecnica.
## Questa fase NON è ancora collegata alla generazione dei chunk né al salvataggio.
##
## Tasso di fallimento: circa metà dei tentativi viene scartata dal validatore (misurato
## una tantum su 500 seed: 255 su 500 non superano il primo tentativo). Con tentativi
## indipendenti la probabilità che tutti i `MAX_ATTEMPTS` falliscano è dell'ordine di
## 1e-6 per seed (stima, NON misurata): il plan di emergenza è quindi un esito
## statistico possibile, oltre che il segnale di un eventuale bug. Va trattato come valido.
##
## Limiti: le garanzie (connessione, frazione di archi non-ponte, conteggi) riguardano
## il GRAFO. Sulla geometria si controllano solo, sul segmento rettilineo tra i centri,
## gli incroci tra gallerie e il passaggio vicino a un terzo nodo; il corridoio che i
## chunk scaveranno (con jitter e larghezza) può deviare dal segmento e non è coperto.

## Versione del formato serializzato e dell'algoritmo: cambiarla invalida gli hash golden.
const PLAN_VERSION: int = 1

const LEVEL_COUNT: int = 2
const MAX_ATTEMPTS: int = 20

## Nodi per livello: LEVEL_NODES_MIN + [0, LEVEL_NODES_SPREAD) -> 11..13; il validatore
## impone questa finestra a ogni livello.
const LEVEL_NODES_MIN: int = 11
const LEVEL_NODES_SPREAD: int = 3
## Finestra del totale, derivata da quella per livello (22..26).
const NODE_COUNT_MIN: int = LEVEL_COUNT * LEVEL_NODES_MIN
const NODE_COUNT_MAX: int = LEVEL_COUNT * (LEVEL_NODES_MIN + LEVEL_NODES_SPREAD - 1)
const LANDMARK_COUNT: int = 3
## Codifiche intere: coppia di indici locali -> a * LINK_PAIR_BASE + b (indici <
## LINK_PAIR_BASE); chiave di posizione -> livello * LEVEL_KEY_STRIDE + indice.
const LINK_PAIR_BASE: int = 32
const LEVEL_KEY_STRIDE: int = 64

## Distanza minima (euclidea, controllata sui quadrati interi) tra nodi dello stesso
## livello. Con 16 = 8 + 8 due landmark di raggio massimo sono tangenti (non
## sovrapposti nell'area); camere di raggio minore lasciano uno spazio.
const MIN_NODE_DISTANCE: int = 16
## Margine dai bordi della sezione; copre BEDROCK_RING + raggio massimo (2 + 8 = 10).
const EDGE_MARGIN: int = 14
## Raggio massimo di un nodo (landmark): deve restare dentro EDGE_MARGIN - BEDROCK_RING.
const RADIUS_MAX: int = 8
## Larghezza del pozzo (il validatore la impone esatta).
const SHAFT_WIDTH: int = 3
## Larghezza delle gallerie: GALLERY_WIDTH_MIN + [0, GALLERY_WIDTH_SPREAD), imposta
## dal validatore.
const GALLERY_WIDTH_MIN: int = 3
const GALLERY_WIDTH_SPREAD: int = 3

## Finestra della frazione di archi non-ponte per livello, in percento (§6.3 punto 4).
const NON_BRIDGE_MIN_PCT: int = 25
const NON_BRIDGE_MAX_PCT: int = 35
## Distanza minima tra una galleria (segmento) e il centro di un terzo nodo dello stesso
## livello: pari al raggio massimo, così il corridoio non attraversa le altre caverne.
const GALLERY_CLEARANCE: int = 8
## Distanza massima di un collegamento extra (per i cicli), in celle.
const MAX_EXTRA_LINK_DISTANCE: int = 64
## Disturbo (in celle al quadrato) che rende non banale l'ordine dei collegamenti extra.
const EXTRA_LINK_JITTER: int = 400

const PLACEMENT_TRIES: int = 96
## Zona della stazione: in alto, al centro (come il punto di partenza di M1).
const STATION_X_MIN: int = 40
const STATION_X_MAX: int = 88
const STATION_Y_SPREAD: int = 12

## Flussi di hash (separano le decisioni indipendenti dello stesso seed).
const STREAM_PLAN: int = 0x504C41
const STREAM_COUNT: int = 1
const STREAM_POS: int = 2
const STREAM_RADIUS: int = 3
const STREAM_EDGE: int = 4
const STREAM_WIDTH: int = 5

## Piano di emergenza: griglia fissa 3 x 5 (spaziatura 40 celle), indipendente dal seed.
const EMERGENCY_COLUMNS: Array[int] = [24, 64, 104]
const EMERGENCY_ROWS: Array[int] = [20, 56, 92, 128, 164]
const EMERGENCY_LEVEL_SIZES: Array[int] = [13, 12]
## Alberi a serpentina sugli slot (riga * 3 + colonna), più un ciclo di 4 con (1, 4).
const EMERGENCY_LINKS: Array[Vector2i] = [
	Vector2i(0, 1),
	Vector2i(1, 2),
	Vector2i(2, 5),
	Vector2i(4, 5),
	Vector2i(3, 4),
	Vector2i(3, 6),
	Vector2i(6, 7),
	Vector2i(7, 8),
	Vector2i(8, 11),
	Vector2i(10, 11),
	Vector2i(9, 10),
	Vector2i(9, 12),
	Vector2i(1, 4),
]
const EMERGENCY_STATION_SLOT: int = 0
const EMERGENCY_SHAFT_SLOT: int = 8
## Slot dei landmark per livello.
const EMERGENCY_LANDMARK_SLOTS: Array[Array] = [[12], [9, 11]]

## Seed della partita ridotto a 32 bit.
var world_seed: int = 0
## Tentativo che ha prodotto il plan (0 = primo).
var attempt: int = 0
## Vero se il plan è il piano statico di emergenza (segnala un bug del generatore).
var emergency: bool = false
var nodes: Array[PlanNode] = []
var edges: Array[PlanEdge] = []


## Genera il plan per `world_seed`: stessa entrata, stesso risultato su ogni piattaforma.
static func generate(world_seed: int) -> WorldPlan:
	var seed_value: int = world_seed & Rng.MASK32
	for attempt_index: int in MAX_ATTEMPTS:
		var plan: WorldPlan = _try_attempt(seed_value, attempt_index)
		if plan != null and bool(PlanValidator.validate(plan)["valid"]):
			return plan
	push_warning(
		"WorldPlan: tutti i tentativi falliti per il seed %d, plan di emergenza" % seed_value
	)
	return build_emergency(seed_value)


## Plan statico di emergenza (valido per costruzione; verificato dai test).
static func build_emergency(world_seed: int) -> WorldPlan:
	var plan: WorldPlan = WorldPlan.new()
	plan.world_seed = world_seed & Rng.MASK32
	plan.attempt = MAX_ATTEMPTS
	plan.emergency = true
	var level_first_id: Array[int] = []
	for level: int in LEVEL_COUNT:
		var size: int = EMERGENCY_LEVEL_SIZES[level]
		level_first_id.append(plan.nodes.size())
		for slot: int in size:
			var kind: String = PlanNode.KIND_CHAMBER
			if slot == EMERGENCY_SHAFT_SLOT:
				kind = PlanNode.KIND_SHAFT_HEAD
			elif level == 0 and slot == EMERGENCY_STATION_SLOT:
				kind = PlanNode.KIND_STATION
			elif EMERGENCY_LANDMARK_SLOTS[level].has(slot):
				kind = PlanNode.KIND_LANDMARK
			var pos: Vector2i = Vector2i(EMERGENCY_COLUMNS[slot % 3], EMERGENCY_ROWS[slot / 3])
			plan.nodes.append(PlanNode.new(plan.nodes.size(), level, pos, kind, 1))
		for link: Vector2i in EMERGENCY_LINKS:
			if link.y < size:
				var first: int = level_first_id[level]
				plan.edges.append(
					PlanEdge.new(
						first + link.x, first + link.y, PlanEdge.KIND_GALLERY, GALLERY_WIDTH_MIN
					)
				)
	plan.edges.append(
		PlanEdge.new(
			level_first_id[0] + EMERGENCY_SHAFT_SLOT,
			level_first_id[1] + EMERGENCY_SHAFT_SLOT,
			PlanEdge.KIND_SHAFT,
			SHAFT_WIDTH
		)
	)
	_finalize(plan, 0, false)
	return plan


## Ricostruisce un plan da `to_dict()`. Restituisce `null` se i dati sono malformati
## o il plan risultante non supera `PlanValidator`.
## I numeri possono arrivare come float (JSON): sono accettati se interi.
static func from_dict(data: Dictionary) -> WorldPlan:
	if not _header_is_valid(data):
		return null
	var plan: WorldPlan = WorldPlan.new()
	plan.world_seed = int(data["world_seed"])
	plan.attempt = int(data["attempt"])
	plan.emergency = bool(data["emergency"])
	var raw_nodes: Array = data["nodes"]
	for raw: Variant in raw_nodes:
		var node: PlanNode = _node_from_variant(raw)
		if node == null:
			return null
		plan.nodes.append(node)
	var raw_edges: Array = data["edges"]
	for raw: Variant in raw_edges:
		var edge: PlanEdge = _edge_from_variant(raw)
		if edge == null:
			return null
		plan.edges.append(edge)
	if not bool(PlanValidator.validate(plan)["valid"]):
		return null
	return plan


## Serializza in tipi base (int, bool, String, Array, Dictionary), compatibili con JSON.
func to_dict() -> Dictionary:
	var node_list: Array = []
	for node: PlanNode in nodes:
		(
			node_list
			. append(
				{
					"id": node.id,
					"level": node.level,
					"x": node.pos.x,
					"y": node.pos.y,
					"kind": node.kind,
					"radius": node.radius,
				}
			)
		)
	var edge_list: Array = []
	for edge: PlanEdge in edges:
		edge_list.append({"a": edge.a, "b": edge.b, "kind": edge.kind, "width": edge.width})
	return {
		"version": PLAN_VERSION,
		"world_seed": world_seed,
		"attempt": attempt,
		"emergency": emergency,
		"nodes": node_list,
		"edges": edge_list,
	}


## Hash a 32 bit della sola geometria (nodi: livello, posizione, tipo, raggio; archi),
## senza seed, tentativo né flag di emergenza: due seed con la stessa geometria
## collidono. Serve a verificare che seed diversi producano mondi diversi.
func geometry_hash() -> int:
	var h: int = Rng.hash2(PLAN_VERSION, nodes.size(), edges.size())
	for node: PlanNode in nodes:
		h = Rng.hash3(h, node.id, node.level, node.kind_index())
		h = Rng.hash3(h, node.pos.x, node.pos.y, node.radius)
	for edge: PlanEdge in edges:
		h = Rng.hash3(h, edge.a, edge.b, edge.kind_index())
		h = Rng.hash1(h, edge.width)
	return h


## Hash a 32 bit di tutto il contenuto, intestazione inclusa (per test golden).
func content_hash() -> int:
	return Rng.hash3(geometry_hash(), world_seed, attempt, 1 if emergency else 0)


## Nodo con id `node_id` (null se fuori intervallo).
func node_at(node_id: int) -> PlanNode:
	if node_id < 0 or node_id >= nodes.size():
		return null
	return nodes[node_id]


## Nodi del livello `level`, in ordine di id.
func nodes_of_level(level: int) -> Array[PlanNode]:
	var result: Array[PlanNode] = []
	for node: PlanNode in nodes:
		if node.level == level:
			result.append(node)
	return result


## Nodi del tipo `kind`, in ordine di id.
func nodes_of_kind(kind: String) -> Array[PlanNode]:
	var result: Array[PlanNode] = []
	for node: PlanNode in nodes:
		if node.kind == kind:
			result.append(node)
	return result


## Primo arco di tipo `shaft` (null se assente).
func shaft_edge() -> PlanEdge:
	for edge: PlanEdge in edges:
		if edge.kind == PlanEdge.KIND_SHAFT:
			return edge
	return null


static func _try_attempt(seed_value: int, attempt_index: int) -> WorldPlan:
	var plan_seed: int = Rng.hash2(seed_value, STREAM_PLAN, attempt_index)
	var plan: WorldPlan = WorldPlan.new()
	plan.world_seed = seed_value
	plan.attempt = attempt_index
	var landmarks_top: int = 1 + Rng.hash2(plan_seed, STREAM_COUNT, 2) % 2
	var landmarks: Array[int] = [landmarks_top, LANDMARK_COUNT - landmarks_top]
	var shaft_pos: Vector2i = Vector2i(-1, -1)
	for level: int in LEVEL_COUNT:
		var kinds: Array[String] = _level_kinds(plan_seed, level, landmarks[level])
		if not _place_level(plan, plan_seed, level, kinds, shaft_pos):
			return null
		if level == 0:
			shaft_pos = plan.nodes_of_kind(PlanNode.KIND_SHAFT_HEAD)[0].pos
	for level: int in LEVEL_COUNT:
		if not _link_level(plan, plan_seed, level):
			return null
	var heads: Array[PlanNode] = plan.nodes_of_kind(PlanNode.KIND_SHAFT_HEAD)
	plan.edges.append(PlanEdge.new(heads[0].id, heads[1].id, PlanEdge.KIND_SHAFT, SHAFT_WIDTH))
	_finalize(plan, plan_seed, true)
	return plan


## Tipi dei nodi di un livello, nell'ordine di piazzamento.
static func _level_kinds(plan_seed: int, level: int, landmark_count: int) -> Array[String]:
	var count: int = (
		LEVEL_NODES_MIN + Rng.hash2(plan_seed, STREAM_COUNT, level) % LEVEL_NODES_SPREAD
	)
	var kinds: Array[String] = []
	if level == 0:
		kinds.append(PlanNode.KIND_STATION)
	kinds.append(PlanNode.KIND_SHAFT_HEAD)
	for i: int in landmark_count:
		kinds.append(PlanNode.KIND_LANDMARK)
	while kinds.size() < count:
		kinds.append(PlanNode.KIND_CHAMBER)
	return kinds


## Piazza i nodi del livello (rejection sampling a distanza minima). Per i livelli
## successivi al primo la testa del pozzo riusa `shaft_pos` (stessa x, y).
static func _place_level(
	plan: WorldPlan, plan_seed: int, level: int, kinds: Array[String], shaft_pos: Vector2i
) -> bool:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var low: Vector2i = Vector2i(EDGE_MARGIN, EDGE_MARGIN)
	var high: Vector2i = Vector2i(size.x - EDGE_MARGIN, size.y - EDGE_MARGIN)
	assert(kinds.size() <= LEVEL_KEY_STRIDE, "troppi nodi per la chiave di posizione")
	for index: int in kinds.size():
		var kind: String = kinds[index]
		var pos: Vector2i = Vector2i(-1, -1)
		if kind == PlanNode.KIND_SHAFT_HEAD and level > 0:
			if not _is_free(plan, level, shaft_pos):
				return false
			pos = shaft_pos
		else:
			var area_low: Vector2i = low
			var area_high: Vector2i = high
			if kind == PlanNode.KIND_STATION:
				area_low = Vector2i(STATION_X_MIN, EDGE_MARGIN)
				area_high = Vector2i(STATION_X_MAX, EDGE_MARGIN + STATION_Y_SPREAD)
			for attempt_try: int in PLACEMENT_TRIES:
				var key: int = level * LEVEL_KEY_STRIDE + index
				var span: Vector2i = area_high - area_low + Vector2i.ONE
				var candidate: Vector2i = Vector2i(
					area_low.x + Rng.hash3(plan_seed, STREAM_POS, key, attempt_try * 2) % span.x,
					area_low.y + Rng.hash3(plan_seed, STREAM_POS, key, attempt_try * 2 + 1) % span.y
				)
				if _is_free(plan, level, candidate):
					pos = candidate
					break
			if pos.x < 0:
				return false
		plan.nodes.append(PlanNode.new(plan.nodes.size(), level, pos, kind, 1))
	return true


## Vero se `pos` rispetta la distanza minima da tutti i nodi già presenti sul livello.
static func _is_free(plan: WorldPlan, level: int, pos: Vector2i) -> bool:
	for node: PlanNode in plan.nodes:
		if node.level == level and _dist_sq(node.pos, pos) < MIN_NODE_DISTANCE * MIN_NODE_DISTANCE:
			return false
	return true


## Gallerie di un livello: MST (Prim, distanza intera al quadrato) più collegamenti extra
## corti finché la frazione di archi non-ponte entra nella finestra.
static func _link_level(plan: WorldPlan, plan_seed: int, level: int) -> bool:
	var ids: Array[int] = []
	for node: PlanNode in plan.nodes_of_level(level):
		ids.append(node.id)
	var count: int = ids.size()
	assert(count <= LINK_PAIR_BASE, "troppi nodi per la codifica delle coppie")
	var links: Array[Vector2i] = _spanning_tree(plan, ids)
	var candidates: Array[int] = _extra_candidates(plan, plan_seed, ids, links)
	var non_bridge: int = PlanValidator.count_non_bridge(count, links)
	for key: int in candidates:
		if non_bridge * 100 >= NON_BRIDGE_MIN_PCT * links.size():
			break
		var pair: int = key % (LINK_PAIR_BASE * LINK_PAIR_BASE)
		var candidate: Vector2i = Vector2i(pair / LINK_PAIR_BASE, pair % LINK_PAIR_BASE)
		if not _link_is_clean(plan, ids, links, candidate):
			continue
		links.append(candidate)
		var trial: int = PlanValidator.count_non_bridge(count, links)
		if trial * 100 <= NON_BRIDGE_MAX_PCT * links.size():
			non_bridge = trial
		else:
			links.pop_back()
	if non_bridge * 100 < NON_BRIDGE_MIN_PCT * links.size():
		return false
	for link: Vector2i in links:
		var a: int = ids[link.x]
		var b: int = ids[link.y]
		var width: int = (
			GALLERY_WIDTH_MIN + Rng.hash3(plan_seed, STREAM_WIDTH, a, b) % GALLERY_WIDTH_SPREAD
		)
		plan.edges.append(PlanEdge.new(a, b, PlanEdge.KIND_GALLERY, width))
	return true


## Vero se il collegamento `candidate` (indici locali) non incrocia gallerie esistenti
## e non passa vicino al centro di un terzo nodo (stessi controlli del validatore).
static func _link_is_clean(
	plan: WorldPlan, ids: Array[int], links: Array[Vector2i], candidate: Vector2i
) -> bool:
	var pa: Vector2i = plan.nodes[ids[candidate.x]].pos
	var pb: Vector2i = plan.nodes[ids[candidate.y]].pos
	for link: Vector2i in links:
		if link.x == candidate.x or link.x == candidate.y:
			continue
		if link.y == candidate.x or link.y == candidate.y:
			continue
		var pc: Vector2i = plan.nodes[ids[link.x]].pos
		var pd: Vector2i = plan.nodes[ids[link.y]].pos
		if PlanValidator.segments_intersect(pa, pb, pc, pd):
			return false
	for index: int in ids.size():
		if index == candidate.x or index == candidate.y:
			continue
		if PlanValidator.is_near_segment(plan.nodes[ids[index]].pos, pa, pb, GALLERY_CLEARANCE):
			return false
	return true


## Albero di copertura minimo sugli indici locali (a < b); a parità vince l'indice minore.
static func _spanning_tree(plan: WorldPlan, ids: Array[int]) -> Array[Vector2i]:
	var count: int = ids.size()
	var in_tree: PackedByteArray = PackedByteArray()
	in_tree.resize(count)
	var best_dist: PackedInt32Array = PackedInt32Array()
	best_dist.resize(count)
	best_dist.fill(0x7FFFFFFF)
	var best_from: PackedInt32Array = PackedInt32Array()
	best_from.resize(count)
	best_from.fill(-1)
	var links: Array[Vector2i] = []
	var current: int = 0
	in_tree[0] = 1
	for _step: int in range(count):
		for i: int in count:
			if in_tree[i] == 1:
				continue
			var d: int = _dist_sq(plan.nodes[ids[i]].pos, plan.nodes[ids[current]].pos)
			if d < best_dist[i]:
				best_dist[i] = d
				best_from[i] = current
		var pick: int = -1
		for i: int in count:
			if in_tree[i] == 0 and (pick == -1 or best_dist[i] < best_dist[pick]):
				pick = i
		if pick == -1:
			break
		links.append(Vector2i(mini(best_from[pick], pick), maxi(best_from[pick], pick)))
		in_tree[pick] = 1
		current = pick
	return links


## Chiavi ordinate dei collegamenti extra: (distanza² + disturbo) * BASE² + a * BASE + b.
static func _extra_candidates(
	plan: WorldPlan, plan_seed: int, ids: Array[int], links: Array[Vector2i]
) -> Array[int]:
	var keys: Array[int] = []
	var max_sq: int = MAX_EXTRA_LINK_DISTANCE * MAX_EXTRA_LINK_DISTANCE
	for a: int in ids.size():
		for b: int in range(a + 1, ids.size()):
			if links.has(Vector2i(a, b)):
				continue
			var d: int = _dist_sq(plan.nodes[ids[a]].pos, plan.nodes[ids[b]].pos)
			if d > max_sq:
				continue
			var jitter: int = Rng.hash3(plan_seed, STREAM_EDGE, ids[a], ids[b]) % EXTRA_LINK_JITTER
			keys.append((d + jitter) * LINK_PAIR_BASE * LINK_PAIR_BASE + a * LINK_PAIR_BASE + b)
	keys.sort()
	return keys


## Assegna il tipo `junction` ai nodi comuni con almeno 3 gallerie e i raggi per tipo.
## Con `seeded = false` il disturbo del raggio è fisso (piano di emergenza).
static func _finalize(plan: WorldPlan, plan_seed: int, seeded: bool) -> void:
	var degree: PackedInt32Array = PackedInt32Array()
	degree.resize(plan.nodes.size())
	for edge: PlanEdge in plan.edges:
		if edge.kind == PlanEdge.KIND_GALLERY:
			degree[edge.a] += 1
			degree[edge.b] += 1
	for node: PlanNode in plan.nodes:
		if node.kind == PlanNode.KIND_CHAMBER and degree[node.id] >= 3:
			node.kind = PlanNode.KIND_JUNCTION
		var roll: int = 1
		if seeded:
			roll = Rng.hash3(plan_seed, STREAM_RADIUS, node.id, 0)
		node.radius = _radius_for(node.kind, roll)


## Raggio indicativo per tipo; sempre in [3, RADIUS_MAX].
static func _radius_for(kind: String, roll: int) -> int:
	match kind:
		PlanNode.KIND_STATION:
			return 7
		PlanNode.KIND_LANDMARK:
			return 6 + roll % 3
		PlanNode.KIND_SHAFT_HEAD:
			return 4
		PlanNode.KIND_JUNCTION:
			return 3
	return 4 + roll % 3


static func _dist_sq(a: Vector2i, b: Vector2i) -> int:
	var d: Vector2i = a - b
	return d.x * d.x + d.y * d.y


static func _header_is_valid(data: Dictionary) -> bool:
	for key: String in ["version", "world_seed", "attempt", "emergency", "nodes", "edges"]:
		if not data.has(key):
			return false
	var ints_ok: bool = (
		_is_int_like(data["version"])
		and _is_int_like(data["world_seed"])
		and _is_int_like(data["attempt"])
	)
	if not ints_ok or int(data["version"]) != PLAN_VERSION:
		return false
	if typeof(data["emergency"]) != TYPE_BOOL:
		return false
	return typeof(data["nodes"]) == TYPE_ARRAY and typeof(data["edges"]) == TYPE_ARRAY


static func _is_int_like(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) == TYPE_FLOAT:
		var number: float = value
		return is_finite(number) and absf(number) < 1.0e15 and number == floorf(number)
	return false


static func _node_from_variant(raw: Variant) -> PlanNode:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = raw
	for key: String in ["id", "level", "x", "y", "radius"]:
		if not d.has(key) or not _is_int_like(d[key]):
			return null
	if not d.has("kind") or typeof(d["kind"]) != TYPE_STRING:
		return null
	var kind: String = d["kind"]
	if not PlanNode.KINDS.has(kind):
		return null
	return PlanNode.new(
		int(d["id"]), int(d["level"]), Vector2i(int(d["x"]), int(d["y"])), kind, int(d["radius"])
	)


static func _edge_from_variant(raw: Variant) -> PlanEdge:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = raw
	for key: String in ["a", "b", "width"]:
		if not d.has(key) or not _is_int_like(d[key]):
			return null
	if not d.has("kind") or typeof(d["kind"]) != TYPE_STRING:
		return null
	var kind: String = d["kind"]
	if not PlanEdge.KINDS.has(kind):
		return null
	return PlanEdge.new(int(d["a"]), int(d["b"]), kind, int(d["width"]))
