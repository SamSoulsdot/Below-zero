class_name PlanValidator
extends RefCounted
## Validazione a livello di plan (TECHNICAL_DESIGN §6.5, parte strutturale di M2).
##
## Controlla intestazione (seed, tentativo), conteggi (totali e per livello), bordi,
## distanza minima, larghezze, vincolo verticale, raggiungibilità dalla stazione e
## frazione di archi non-ponte per livello. Dati puri, nessuno stato.
##
## Limiti dichiarati: la frazione non-ponte e la raggiungibilità valgono per il GRAFO,
## non per la geometria scavata. Gli unici controlli geometrici sono sul segmento
## rettilineo tra i centri dei nodi: due gallerie dello stesso livello non si incrociano
## e nessuna passa a meno di `GALLERY_CLEARANCE` celle dal centro di un terzo nodo.
## Il corridoio realmente scavato dai chunk (con jitter e larghezza) può deviare dal
## segmento: l'assenza di intersezioni nel corridoio finale non è garantita da qui.


## Valida `plan`. Restituisce `{"valid": bool, "errors": Array[String]}`.
static func validate(plan: WorldPlan) -> Dictionary:
	var errors: Array[String] = []
	if plan == null:
		errors.append("plan nullo")
		return {"valid": false, "errors": errors}
	_check_header(plan, errors)
	var nodes_ok: bool = _check_nodes(plan, errors)
	var edges_ok: bool = _check_edges(plan, nodes_ok, errors)
	if nodes_ok and edges_ok:
		_check_vertical(plan, errors)
		_check_connectivity(plan, errors)
		_check_non_bridge(plan, errors)
		_check_geometry(plan, errors)
	return {"valid": errors.is_empty(), "errors": errors}


## Segno (-1, 0, 1) del prodotto vettoriale (b - a) x (c - a), a soli interi.
static func orientation(a: Vector2i, b: Vector2i, c: Vector2i) -> int:
	return signi((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x))


## Vero se i segmenti [p1, p2] e [p3, p4] hanno almeno un punto in comune
## (incroci propri, contatti e sovrapposizioni collineari inclusi).
static func segments_intersect(p1: Vector2i, p2: Vector2i, p3: Vector2i, p4: Vector2i) -> bool:
	var o1: int = orientation(p1, p2, p3)
	var o2: int = orientation(p1, p2, p4)
	var o3: int = orientation(p3, p4, p1)
	var o4: int = orientation(p3, p4, p2)
	if o1 != o2 and o3 != o4:
		return true
	return (
		(o1 == 0 and _in_box(p1, p2, p3))
		or (o2 == 0 and _in_box(p1, p2, p4))
		or (o3 == 0 and _in_box(p3, p4, p1))
		or (o4 == 0 and _in_box(p3, p4, p2))
	)


## Vero se la distanza tra il punto `p` e il segmento [a, b] è < `clearance` (interi).
static func is_near_segment(p: Vector2i, a: Vector2i, b: Vector2i, clearance: int) -> bool:
	var limit: int = clearance * clearance
	var ab: Vector2i = b - a
	var ap: Vector2i = p - a
	var len_sq: int = ab.x * ab.x + ab.y * ab.y
	var along: int = ab.x * ap.x + ab.y * ap.y
	if len_sq == 0 or along <= 0:
		return ap.x * ap.x + ap.y * ap.y < limit
	if along >= len_sq:
		var bp: Vector2i = p - b
		return bp.x * bp.x + bp.y * bp.y < limit
	var cross: int = ab.x * ap.y - ab.y * ap.x
	return cross * cross < limit * len_sq


static func _in_box(a: Vector2i, b: Vector2i, p: Vector2i) -> bool:
	return (
		p.x >= mini(a.x, b.x)
		and p.x <= maxi(a.x, b.x)
		and p.y >= mini(a.y, b.y)
		and p.y <= maxi(a.y, b.y)
	)


## Numero di archi non-ponte (appartenenti ad almeno un ciclo) del grafo non orientato
## con nodi 0..node_count-1 e archi `links` (indici validi, nessun arco doppio).
static func count_non_bridge(node_count: int, links: Array[Vector2i]) -> int:
	var adjacency: Array[PackedInt32Array] = []
	for _i: int in node_count:
		adjacency.append(PackedInt32Array())
	for e: int in links.size():
		adjacency[links[e].x].append(e)
		adjacency[links[e].y].append(e)
	var result: int = 0
	for e: int in links.size():
		if _connected_without(node_count, links, adjacency, e):
			result += 1
	return result


## Vero se gli estremi dell'arco `skipped` restano collegati senza usarlo.
static func _connected_without(
	node_count: int, links: Array[Vector2i], adjacency: Array[PackedInt32Array], skipped: int
) -> bool:
	var target: int = links[skipped].y
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(node_count)
	var queue: Array[int] = [links[skipped].x]
	seen[links[skipped].x] = 1
	var head: int = 0
	while head < queue.size():
		var current: int = queue[head]
		head += 1
		if current == target:
			return true
		for e: int in adjacency[current]:
			if e == skipped:
				continue
			var link: Vector2i = links[e]
			var next: int = link.y if link.x == current else link.x
			if seen[next] == 0:
				seen[next] = 1
				queue.append(next)
	return false


static func _check_header(plan: WorldPlan, errors: Array[String]) -> void:
	if plan.world_seed < 0 or plan.world_seed > Rng.MASK32:
		errors.append("seed fuori intervallo: %d" % plan.world_seed)
	if plan.attempt < 0 or plan.attempt > WorldPlan.MAX_ATTEMPTS:
		errors.append("tentativo fuori intervallo: %d" % plan.attempt)
	elif plan.emergency != (plan.attempt == WorldPlan.MAX_ATTEMPTS):
		errors.append("emergenza incoerente con il tentativo %d" % plan.attempt)


static func _check_nodes(plan: WorldPlan, errors: Array[String]) -> bool:
	var start_errors: int = errors.size()
	var size: Vector2i = WorldParams.SECTION_CELLS
	var total: int = plan.nodes.size()
	if total < WorldPlan.NODE_COUNT_MIN or total > WorldPlan.NODE_COUNT_MAX:
		errors.append("numero di nodi fuori finestra: %d" % total)
	var stations: int = 0
	var landmarks: Array[int] = [0, 0]
	var heads: Array[int] = [0, 0]
	var per_level: Array[int] = [0, 0]
	for index: int in total:
		var node: PlanNode = plan.nodes[index]
		if node == null or node.id != index:
			errors.append("id del nodo %d non coincide con l'indice" % index)
			continue
		if node.level < 0 or node.level >= WorldPlan.LEVEL_COUNT:
			errors.append("nodo %d: livello %d non valido" % [index, node.level])
			continue
		per_level[node.level] += 1
		if not PlanNode.KINDS.has(node.kind):
			errors.append("nodo %d: tipo sconosciuto" % index)
			continue
		if node.radius < 1 or node.radius > WorldPlan.RADIUS_MAX:
			errors.append("nodo %d: raggio %d fuori limiti" % [index, node.radius])
		var margin: int = WorldPlan.EDGE_MARGIN
		if (
			node.pos.x < margin
			or node.pos.y < margin
			or node.pos.x > size.x - margin
			or node.pos.y > size.y - margin
		):
			errors.append("nodo %d fuori dai bordi: %s" % [index, str(node.pos)])
		if node.kind == PlanNode.KIND_STATION:
			stations += 1
			if node.level != 0:
				errors.append("la stazione deve stare al livello 0")
		elif node.kind == PlanNode.KIND_LANDMARK:
			landmarks[node.level] += 1
		elif node.kind == PlanNode.KIND_SHAFT_HEAD:
			heads[node.level] += 1
	var level_max: int = WorldPlan.LEVEL_NODES_MIN + WorldPlan.LEVEL_NODES_SPREAD - 1
	for level: int in WorldPlan.LEVEL_COUNT:
		if per_level[level] < WorldPlan.LEVEL_NODES_MIN or per_level[level] > level_max:
			errors.append("nodi sul livello %d: %d fuori finestra" % [level, per_level[level]])
	if stations != 1:
		errors.append("stazioni: %d (attesa 1)" % stations)
	if landmarks[0] + landmarks[1] != WorldPlan.LANDMARK_COUNT:
		var found: int = landmarks[0] + landmarks[1]
		errors.append("landmark: %d (attesi %d)" % [found, WorldPlan.LANDMARK_COUNT])
	if landmarks[0] < 1 or landmarks[1] < 1:
		errors.append("serve almeno un landmark per livello")
	if heads[0] != 1 or heads[1] != 1:
		errors.append("serve esattamente una testa di pozzo per livello")
	_check_min_distance(plan, errors)
	return errors.size() == start_errors


static func _check_min_distance(plan: WorldPlan, errors: Array[String]) -> void:
	var min_sq: int = WorldPlan.MIN_NODE_DISTANCE * WorldPlan.MIN_NODE_DISTANCE
	for i: int in plan.nodes.size():
		for j: int in range(i + 1, plan.nodes.size()):
			var a: PlanNode = plan.nodes[i]
			var b: PlanNode = plan.nodes[j]
			if a == null or b == null or a.level != b.level:
				continue
			var d: Vector2i = a.pos - b.pos
			if d.x * d.x + d.y * d.y < min_sq:
				errors.append("nodi %d e %d troppo vicini" % [i, j])


static func _check_edges(plan: WorldPlan, nodes_ok: bool, errors: Array[String]) -> bool:
	var start_errors: int = errors.size()
	var seen: Dictionary = {}
	var shafts: int = 0
	var total: int = plan.nodes.size()
	for index: int in plan.edges.size():
		var edge: PlanEdge = plan.edges[index]
		if edge == null:
			errors.append("arco %d nullo" % index)
			continue
		if edge.a < 0 or edge.b < 0 or edge.a >= total or edge.b >= total or edge.a == edge.b:
			errors.append("arco %d: estremi non validi" % index)
			continue
		var pair: Vector2i = Vector2i(mini(edge.a, edge.b), maxi(edge.a, edge.b))
		if seen.has(pair):
			errors.append("arco %d duplicato" % index)
		seen[pair] = true
		if not PlanEdge.KINDS.has(edge.kind):
			errors.append("arco %d: tipo sconosciuto" % index)
			continue
		if edge.kind == PlanEdge.KIND_SHAFT:
			shafts += 1
		if not _width_is_valid(edge):
			errors.append("arco %d: larghezza %d non valida" % [index, edge.width])
		if not nodes_ok:
			continue
		var level_a: int = plan.nodes[edge.a].level
		var level_b: int = plan.nodes[edge.b].level
		if edge.kind == PlanEdge.KIND_GALLERY and level_a != level_b:
			errors.append("arco %d: galleria tra livelli diversi" % index)
		elif edge.kind == PlanEdge.KIND_SHAFT:
			if absi(level_a - level_b) != 1:
				errors.append("arco %d: pozzo non tra livelli adiacenti" % index)
			if (
				plan.nodes[edge.a].kind != PlanNode.KIND_SHAFT_HEAD
				or plan.nodes[edge.b].kind != PlanNode.KIND_SHAFT_HEAD
			):
				errors.append("arco %d: il pozzo collega solo teste di pozzo" % index)
	if shafts != 1:
		errors.append("connettori verticali: %d (atteso 1)" % shafts)
	return errors.size() == start_errors


static func _width_is_valid(edge: PlanEdge) -> bool:
	if edge.kind == PlanEdge.KIND_SHAFT:
		return edge.width == WorldPlan.SHAFT_WIDTH
	var low: int = WorldPlan.GALLERY_WIDTH_MIN
	return edge.width >= low and edge.width < low + WorldPlan.GALLERY_WIDTH_SPREAD


static func _check_vertical(plan: WorldPlan, errors: Array[String]) -> void:
	var shaft: PlanEdge = plan.shaft_edge()
	if shaft == null:
		return
	if plan.nodes[shaft.a].pos != plan.nodes[shaft.b].pos:
		errors.append("pozzo disallineato: le teste devono avere la stessa (x, y)")


static func _check_connectivity(plan: WorldPlan, errors: Array[String]) -> void:
	var stations: Array[PlanNode] = plan.nodes_of_kind(PlanNode.KIND_STATION)
	if stations.size() != 1:
		return
	var adjacency: Array[PackedInt32Array] = []
	for _i: int in plan.nodes.size():
		adjacency.append(PackedInt32Array())
	for edge: PlanEdge in plan.edges:
		adjacency[edge.a].append(edge.b)
		adjacency[edge.b].append(edge.a)
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(plan.nodes.size())
	var queue: Array[int] = [stations[0].id]
	seen[stations[0].id] = 1
	var head: int = 0
	while head < queue.size():
		var current: int = queue[head]
		head += 1
		for next: int in adjacency[current]:
			if seen[next] == 0:
				seen[next] = 1
				queue.append(next)
	for index: int in plan.nodes.size():
		if seen[index] == 0:
			errors.append("nodo %d non raggiungibile dalla stazione" % index)


static func _check_non_bridge(plan: WorldPlan, errors: Array[String]) -> void:
	for level: int in WorldPlan.LEVEL_COUNT:
		var links: Array[Vector2i] = []
		for edge: PlanEdge in plan.edges:
			if edge.kind == PlanEdge.KIND_GALLERY and plan.nodes[edge.a].level == level:
				links.append(Vector2i(edge.a, edge.b))
		if links.is_empty():
			errors.append("livello %d senza gallerie" % level)
			continue
		var non_bridge: int = count_non_bridge(plan.nodes.size(), links)
		var low: bool = non_bridge * 100 < WorldPlan.NON_BRIDGE_MIN_PCT * links.size()
		var high: bool = non_bridge * 100 > WorldPlan.NON_BRIDGE_MAX_PCT * links.size()
		if low or high:
			errors.append(
				(
					"livello %d: archi non-ponte %d su %d fuori finestra"
					% [level, non_bridge, links.size()]
				)
			)


## Incroci tra gallerie e gallerie troppo vicine a un terzo nodo (stesso livello).
static func _check_geometry(plan: WorldPlan, errors: Array[String]) -> void:
	var galleries: Array[int] = []
	for index: int in plan.edges.size():
		if plan.edges[index].kind == PlanEdge.KIND_GALLERY:
			galleries.append(index)
	for i: int in galleries.size():
		var first: PlanEdge = plan.edges[galleries[i]]
		var a1: Vector2i = plan.nodes[first.a].pos
		var b1: Vector2i = plan.nodes[first.b].pos
		for node: PlanNode in plan.nodes_of_level(plan.nodes[first.a].level):
			if node.id == first.a or node.id == first.b:
				continue
			if is_near_segment(node.pos, a1, b1, WorldPlan.GALLERY_CLEARANCE):
				errors.append("galleria %d troppo vicina al nodo %d" % [galleries[i], node.id])
		for j: int in range(i + 1, galleries.size()):
			var second: PlanEdge = plan.edges[galleries[j]]
			if plan.nodes[first.a].level != plan.nodes[second.a].level:
				continue
			if _shares_endpoint(first, second):
				continue
			var a2: Vector2i = plan.nodes[second.a].pos
			var b2: Vector2i = plan.nodes[second.b].pos
			if segments_intersect(a1, b1, a2, b2):
				errors.append("gallerie %d e %d si incrociano" % [galleries[i], galleries[j]])


static func _shares_endpoint(first: PlanEdge, second: PlanEdge) -> bool:
	return first.a == second.a or first.a == second.b or first.b == second.a or first.b == second.b
