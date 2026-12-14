extends TestCase
## Mini-piano del mondo (TECHNICAL_DESIGN §6.3, §6.5, §7.6): determinismo e validità.

const SEED_COUNT: int = 50
## Hash golden del contenuto (si rigenerano solo cambiando PLAN_VERSION o l'algoritmo).
const GOLDEN_SEED_A: int = 20261213
const GOLDEN_HASH_A: int = 2363936744
const GOLDEN_SEED_B: int = 7
const GOLDEN_HASH_B: int = 1683278749


func test_valid_on_many_seeds_without_emergency() -> void:
	for world_seed: int in SEED_COUNT:
		var plan: WorldPlan = WorldPlan.generate(world_seed)
		var report: Dictionary = PlanValidator.validate(plan)
		assert_true(bool(report["valid"]), "seed %d: %s" % [world_seed, str(report["errors"])])
		assert_false(plan.emergency, "seed %d non deve usare il plan di emergenza" % world_seed)
		assert_true(plan.attempt < WorldPlan.MAX_ATTEMPTS, "seed %d: tentativo" % world_seed)


func test_counts_and_levels() -> void:
	for world_seed: int in SEED_COUNT:
		var plan: WorldPlan = WorldPlan.generate(world_seed)
		var total: int = plan.nodes.size()
		assert_true(
			total >= WorldPlan.NODE_COUNT_MIN and total <= WorldPlan.NODE_COUNT_MAX,
			"seed %d: %d nodi" % [world_seed, total]
		)
		assert_eq(plan.nodes_of_kind(PlanNode.KIND_STATION).size(), 1, "stazione")
		assert_eq(plan.nodes_of_kind(PlanNode.KIND_STATION)[0].level, 0, "stazione al livello 0")
		assert_eq(plan.nodes_of_kind(PlanNode.KIND_LANDMARK).size(), 3, "landmark")
		assert_eq(plan.nodes_of_kind(PlanNode.KIND_SHAFT_HEAD).size(), 2, "teste di pozzo")
		for level: int in WorldPlan.LEVEL_COUNT:
			assert_true(plan.nodes_of_level(level).size() >= 11, "nodi del livello %d" % level)
			var landmarks: int = 0
			for node: PlanNode in plan.nodes_of_level(level):
				if node.kind == PlanNode.KIND_LANDMARK:
					landmarks += 1
			assert_true(landmarks >= 1, "seed %d: landmark sul livello %d" % [world_seed, level])


func test_vertical_connector_shares_xy() -> void:
	for world_seed: int in SEED_COUNT:
		var plan: WorldPlan = WorldPlan.generate(world_seed)
		var shaft: PlanEdge = plan.shaft_edge()
		assert_true(shaft != null, "pozzo presente")
		var low: PlanNode = plan.node_at(shaft.a)
		var high: PlanNode = plan.node_at(shaft.b)
		assert_eq(low.pos, high.pos, "stessa (x, y) seed %d" % world_seed)
		assert_eq(absi(low.level - high.level), 1, "livelli adiacenti")
		var cross: int = 0
		for edge: PlanEdge in plan.edges:
			if plan.node_at(edge.a).level != plan.node_at(edge.b).level:
				cross += 1
		assert_eq(cross, 1, "solo il pozzo attraversa i livelli")


func test_nodes_inside_bounds_and_spaced() -> void:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var min_sq: int = WorldPlan.MIN_NODE_DISTANCE * WorldPlan.MIN_NODE_DISTANCE
	for world_seed: int in 20:
		var plan: WorldPlan = WorldPlan.generate(world_seed)
		for node: PlanNode in plan.nodes:
			assert_true(node.pos.x >= WorldPlan.EDGE_MARGIN, "margine sinistro")
			assert_true(node.pos.y >= WorldPlan.EDGE_MARGIN, "margine alto")
			assert_true(node.pos.x <= size.x - WorldPlan.EDGE_MARGIN, "margine destro")
			assert_true(node.pos.y <= size.y - WorldPlan.EDGE_MARGIN, "margine basso")
			assert_true(node.radius + WorldParams.BEDROCK_RING <= WorldPlan.EDGE_MARGIN, "raggio")
		for a: PlanNode in plan.nodes:
			for b: PlanNode in plan.nodes:
				if a.id < b.id and a.level == b.level:
					var d: Vector2i = a.pos - b.pos
					assert_true(d.x * d.x + d.y * d.y >= min_sq, "distanza minima")


func test_non_bridge_fraction_in_window() -> void:
	for world_seed: int in SEED_COUNT:
		var plan: WorldPlan = WorldPlan.generate(world_seed)
		for level: int in WorldPlan.LEVEL_COUNT:
			var links: Array[Vector2i] = []
			for edge: PlanEdge in plan.edges:
				if edge.kind == PlanEdge.KIND_GALLERY and plan.node_at(edge.a).level == level:
					links.append(Vector2i(edge.a, edge.b))
			var non_bridge: int = PlanValidator.count_non_bridge(plan.nodes.size(), links)
			assert_true(non_bridge * 100 >= 25 * links.size(), "almeno 25%% seed %d" % world_seed)
			assert_true(non_bridge * 100 <= 35 * links.size(), "al più 35%% seed %d" % world_seed)


func test_from_dict_rejects_malformed() -> void:
	var good: Dictionary = WorldPlan.generate(5).to_dict()
	assert_true(WorldPlan.from_dict({}) == null, "vuoto")
	for key: String in ["version", "world_seed", "attempt", "emergency", "nodes", "edges"]:
		var missing: Dictionary = good.duplicate(true)
		missing.erase(key)
		assert_true(WorldPlan.from_dict(missing) == null, "manca %s" % key)
	var bad_version: Dictionary = good.duplicate(true)
	bad_version["version"] = 999
	assert_true(WorldPlan.from_dict(bad_version) == null, "versione sconosciuta")
	var bad_type: Dictionary = good.duplicate(true)
	bad_type["nodes"] = "no"
	assert_true(WorldPlan.from_dict(bad_type) == null, "nodes non array")
	var bad_kind: Dictionary = good.duplicate(true)
	bad_kind["nodes"][0]["kind"] = "boh"
	assert_true(WorldPlan.from_dict(bad_kind) == null, "tipo nodo sconosciuto")
	var bad_field: Dictionary = good.duplicate(true)
	bad_field["nodes"][1]["x"] = "12"
	assert_true(WorldPlan.from_dict(bad_field) == null, "campo non numerico")
	var fractional: Dictionary = good.duplicate(true)
	fractional["nodes"][1]["x"] = 20.5
	assert_true(WorldPlan.from_dict(fractional) == null, "numero non intero")
	_assert_from_dict_rejects(good, "world_seed", -1, "seed negativo")
	_assert_from_dict_rejects(good, "world_seed", Rng.MASK32 + 1, "seed oltre 32 bit")
	_assert_from_dict_rejects(good, "attempt", -1, "tentativo negativo")
	_assert_from_dict_rejects(
		good, "attempt", WorldPlan.MAX_ATTEMPTS + 1, "tentativo oltre il massimo"
	)
	_assert_from_dict_rejects(good, "emergency", true, "emergency incoerente con il tentativo")
	var huge_float: Dictionary = good.duplicate(true)
	huge_float["edges"][0]["width"] = 100000000000000.0
	assert_true(WorldPlan.from_dict(huge_float) == null, "larghezza 1e14")
	var huge_int: Dictionary = good.duplicate(true)
	huge_int["edges"][0]["width"] = 1 << 62
	assert_true(WorldPlan.from_dict(huge_int) == null, "larghezza 2^62")
	var no_edge: Dictionary = good.duplicate(true)
	no_edge["edges"].pop_back()
	assert_true(WorldPlan.from_dict(no_edge) == null, "senza pozzo: plan non valido")
	var bad_ref: Dictionary = good.duplicate(true)
	bad_ref["edges"][0]["b"] = 9999
	assert_true(WorldPlan.from_dict(bad_ref) == null, "riferimento a nodo inesistente")


func test_golden_hashes() -> void:
	assert_eq(WorldPlan.generate(GOLDEN_SEED_A).content_hash(), GOLDEN_HASH_A, "golden A")
	assert_eq(WorldPlan.generate(GOLDEN_SEED_B).content_hash(), GOLDEN_HASH_B, "golden B")


func test_validator_enforces_edge_widths() -> void:
	var cases: Array[int] = [
		0, -1, 2, WorldPlan.GALLERY_WIDTH_MIN + WorldPlan.GALLERY_WIDTH_SPREAD, 100000000000000
	]
	for width: int in cases:
		var plan: WorldPlan = WorldPlan.generate(22)
		_first_gallery(plan).width = width
		_assert_error(plan, "larghezza", "galleria larga %d" % width)
	for width: int in [0, WorldPlan.SHAFT_WIDTH - 1, WorldPlan.SHAFT_WIDTH + 1, 1 << 62]:
		var plan: WorldPlan = WorldPlan.generate(22)
		plan.shaft_edge().width = width
		_assert_error(plan, "larghezza", "pozzo largo %d" % width)
	var low: WorldPlan = WorldPlan.generate(22)
	_first_gallery(low).width = WorldPlan.GALLERY_WIDTH_MIN
	assert_true(bool(PlanValidator.validate(low)["valid"]), "larghezza minima ammessa")


func test_validator_checks_header() -> void:
	var seeds: Array[int] = [-1, Rng.MASK32 + 1]
	for bad_seed: int in seeds:
		var plan: WorldPlan = WorldPlan.generate(23)
		plan.world_seed = bad_seed
		_assert_error(plan, "seed fuori intervallo", "seed %d" % bad_seed)
	var attempts: Array[int] = [-1, WorldPlan.MAX_ATTEMPTS + 1]
	for bad_attempt: int in attempts:
		var plan: WorldPlan = WorldPlan.generate(23)
		plan.attempt = bad_attempt
		_assert_error(plan, "tentativo fuori intervallo", "tentativo %d" % bad_attempt)
	var flagged: WorldPlan = WorldPlan.generate(23)
	flagged.emergency = true
	_assert_error(flagged, "emergenza incoerente", "emergency senza tentativo massimo")
	var unflagged: WorldPlan = WorldPlan.build_emergency(23)
	unflagged.emergency = false
	_assert_error(unflagged, "emergenza incoerente", "tentativo massimo senza emergency")


func test_validator_detects_level_composition() -> void:
	var plan: WorldPlan = WorldPlan.generate(24)
	# Sposta tre nodi comuni dal livello 1 al livello 0: 17/9 o simili, fuori finestra.
	for _i: int in 3:
		_chamber_of_level(plan, 1).level = 0
	_assert_error(plan, "nodi sul livello", "composizione per livello")


func test_validator_detects_non_bridge_out_of_window() -> void:
	var plan: WorldPlan = WorldPlan.generate(15)
	# Collega tra loro tutti i nodi del livello 0: troppi cicli, oltre la finestra.
	var level_nodes: Array[PlanNode] = plan.nodes_of_level(0)
	for i: int in level_nodes.size():
		for j: int in range(i + 1, level_nodes.size()):
			var a: int = level_nodes[i].id
			var b: int = level_nodes[j].id
			var exists: bool = false
			for edge: PlanEdge in plan.edges:
				if edge.a == a and edge.b == b:
					exists = true
			if not exists:
				plan.edges.append(PlanEdge.new(a, b, PlanEdge.KIND_GALLERY, 3))
	_assert_error(plan, "archi non-ponte", "frazione non-ponte fuori finestra")


func test_validator_detects_crossing_and_near_node_galleries() -> void:
	# Plan di emergenza: griglia, slot 0 (24,20) 1 (64,20) 3 (24,56) 4 (64,56).
	var crossing: WorldPlan = WorldPlan.build_emergency(1)
	crossing.edges.append(PlanEdge.new(0, 4, PlanEdge.KIND_GALLERY, 3))
	crossing.edges.append(PlanEdge.new(1, 3, PlanEdge.KIND_GALLERY, 3))
	_assert_error(crossing, "si incrociano", "gallerie che si incrociano")
	var near: WorldPlan = WorldPlan.build_emergency(1)
	near.edges.append(PlanEdge.new(0, 2, PlanEdge.KIND_GALLERY, 3))
	_assert_error(near, "troppo vicina al nodo 1", "galleria che attraversa un terzo nodo")


func test_emergency_plan_is_valid_and_deterministic() -> void:
	var plan: WorldPlan = WorldPlan.build_emergency(99)
	var report: Dictionary = PlanValidator.validate(plan)
	assert_true(bool(report["valid"]), str(report["errors"]))
	assert_true(plan.emergency, "campo emergency")
	assert_eq(plan.nodes.size(), 25, "25 nodi")
	assert_eq(plan.content_hash(), WorldPlan.build_emergency(99).content_hash(), "deterministico")
	assert_true(WorldPlan.from_dict(plan.to_dict()) != null, "round-trip del plan di emergenza")


func test_no_narrative_text_in_dict() -> void:
	var data: Dictionary = WorldPlan.generate(1).to_dict()
	var allowed: Array[String] = ["station", "chamber", "junction", "landmark", "shaft_head"]
	allowed.append_array(["gallery", "shaft"])
	var raw_nodes: Array = data["nodes"]
	for node: Dictionary in raw_nodes:
		assert_true(allowed.has(str(node["kind"])), "solo tipi tecnici")


func test_determinism_and_hashes() -> void:
	_check_same_seed_same_plan()
	_check_different_seeds_different_geometry()
	_check_geometry_hash_ignores_header_content_hash_does_not()


func test_helpers_and_limits() -> void:
	_check_encoding_limits_hold()
	_check_count_non_bridge_known_graphs()
	_check_segment_helpers()


func test_round_trips() -> void:
	_check_round_trip_dict()
	_check_round_trip_through_json_floats()


func test_validator_detects_graph_and_count_errors() -> void:
	_check_validator_detects_isolated_node()
	_check_validator_detects_misaligned_shaft()
	_check_validator_detects_out_of_bounds_and_close_nodes()
	_check_validator_detects_wrong_counts()


func test_validator_detects_structure_errors() -> void:
	_check_validator_detects_two_stations_and_station_on_level_one()
	_check_validator_detects_duplicate_loop_and_cross_level_edges()
	_check_validator_detects_two_shafts()
	_check_validator_no_spurious_shaft_error_when_nodes_invalid()
	_check_validator_survives_null_nodes()


func _assert_from_dict_rejects(
	good: Dictionary, key: String, value: Variant, label: String
) -> void:
	var data: Dictionary = good.duplicate(true)
	data[key] = value
	assert_true(WorldPlan.from_dict(data) == null, label)


func _errors_of(plan: WorldPlan) -> Array[String]:
	var errors: Array[String] = []
	errors.assign(PlanValidator.validate(plan)["errors"])
	return errors


## Verifica che il validatore segnali un errore che contiene `fragment`.
func _assert_error(plan: WorldPlan, fragment: String, label: String) -> void:
	var errors: Array[String] = _errors_of(plan)
	var found: bool = false
	for message: String in errors:
		if message.contains(fragment):
			found = true
	assert_true(found, "%s: atteso '%s' in %s" % [label, fragment, str(errors)])


func _first_gallery(plan: WorldPlan) -> PlanEdge:
	for edge: PlanEdge in plan.edges:
		if edge.kind == PlanEdge.KIND_GALLERY:
			return edge
	return null


func _chamber_of_level(plan: WorldPlan, level: int) -> PlanNode:
	for node: PlanNode in plan.nodes_of_level(level):
		if node.kind == PlanNode.KIND_CHAMBER:
			return node
	return null


func _check_same_seed_same_plan() -> void:
	for world_seed: int in [0, 1, 20261213, 123456789]:
		var first: WorldPlan = WorldPlan.generate(world_seed)
		var second: WorldPlan = WorldPlan.generate(world_seed)
		assert_eq(first.content_hash(), second.content_hash(), "hash seed %d" % world_seed)
		assert_true(first.to_dict() == second.to_dict(), "to_dict seed %d" % world_seed)


func _check_different_seeds_different_geometry() -> void:
	# geometry_hash esclude seed e tentativo: seed diversi devono dare mondi diversi.
	var hashes: Dictionary = {}
	for world_seed: int in SEED_COUNT:
		hashes[WorldPlan.generate(world_seed).geometry_hash()] = true
	assert_eq(hashes.size(), SEED_COUNT, "geometrie tutte distinte su %d seed" % SEED_COUNT)


func _check_geometry_hash_ignores_header_content_hash_does_not() -> void:
	var plan: WorldPlan = WorldPlan.generate(21)
	var content: int = plan.content_hash()
	var geometry: int = plan.geometry_hash()
	plan.world_seed += 1
	assert_eq(plan.geometry_hash(), geometry, "geometria invariata dal seed")
	assert_ne(plan.content_hash(), content, "il content_hash dipende dal seed")
	plan.world_seed -= 1
	plan.node_at(0).radius += 1
	assert_ne(plan.geometry_hash(), geometry, "la geometria cambia con il raggio")


func _check_encoding_limits_hold() -> void:
	var level_max: int = WorldPlan.LEVEL_NODES_MIN + WorldPlan.LEVEL_NODES_SPREAD - 1
	assert_true(level_max <= WorldPlan.LINK_PAIR_BASE, "indici locali dentro la base delle coppie")
	assert_true(level_max < WorldPlan.LEVEL_KEY_STRIDE, "indici dentro lo stride delle chiavi")
	assert_eq(WorldPlan.NODE_COUNT_MIN, 22, "finestra totale minima")
	assert_eq(WorldPlan.NODE_COUNT_MAX, 26, "finestra totale massima")


func _check_count_non_bridge_known_graphs() -> void:
	var tree: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)]
	assert_eq(PlanValidator.count_non_bridge(4, tree), 0, "albero: tutti ponti")
	var triangle_tail: Array[Vector2i] = [
		Vector2i(0, 1), Vector2i(1, 2), Vector2i(0, 2), Vector2i(2, 3)
	]
	assert_eq(PlanValidator.count_non_bridge(4, triangle_tail), 3, "triangolo con coda")


func _check_segment_helpers() -> void:
	var o: Vector2i = Vector2i(0, 0)
	assert_true(
		PlanValidator.segments_intersect(o, Vector2i(10, 10), Vector2i(0, 10), Vector2i(10, 0)),
		"incrocio proprio"
	)
	assert_false(
		PlanValidator.segments_intersect(o, Vector2i(10, 0), Vector2i(0, 5), Vector2i(10, 5)),
		"paralleli"
	)
	assert_true(
		PlanValidator.segments_intersect(o, Vector2i(10, 0), Vector2i(5, 0), Vector2i(20, 0)),
		"sovrapposizione collineare"
	)
	assert_false(
		PlanValidator.segments_intersect(o, Vector2i(10, 0), Vector2i(11, 0), Vector2i(20, 0)),
		"collineari disgiunti"
	)
	assert_true(PlanValidator.is_near_segment(Vector2i(5, 3), o, Vector2i(10, 0), 4), "vicino")
	assert_false(PlanValidator.is_near_segment(Vector2i(5, 4), o, Vector2i(10, 0), 4), "a distanza")
	assert_true(
		PlanValidator.is_near_segment(Vector2i(12, 0), o, Vector2i(10, 0), 3), "oltre l'estremo"
	)
	assert_false(PlanValidator.is_near_segment(Vector2i(14, 0), o, Vector2i(10, 0), 4), "lontano")


func _check_round_trip_dict() -> void:
	for world_seed: int in 10:
		var plan: WorldPlan = WorldPlan.generate(world_seed)
		var copy: WorldPlan = WorldPlan.from_dict(plan.to_dict())
		assert_true(copy != null, "from_dict valido")
		assert_eq(copy.content_hash(), plan.content_hash(), "hash dopo il round-trip")
		assert_true(copy.to_dict() == plan.to_dict(), "dict dopo il round-trip")


func _check_round_trip_through_json_floats() -> void:
	var plan: WorldPlan = WorldPlan.generate(3)
	var parsed: Variant = JSON.parse_string(JSON.stringify(plan.to_dict()))
	assert_true(typeof(parsed) == TYPE_DICTIONARY, "JSON valido")
	var copy: WorldPlan = WorldPlan.from_dict(parsed)
	assert_true(copy != null, "from_dict accetta i numeri interi di JSON (float)")
	assert_eq(copy.content_hash(), plan.content_hash(), "hash dopo JSON")


func _check_validator_detects_isolated_node() -> void:
	var plan: WorldPlan = WorldPlan.generate(11)
	var kept: Array[PlanEdge] = []
	var victim: int = _chamber_of_level(plan, 1).id
	for edge: PlanEdge in plan.edges:
		if edge.a != victim and edge.b != victim:
			kept.append(edge)
	plan.edges = kept
	_assert_error(plan, "non raggiungibile dalla stazione", "nodo isolato")


func _check_validator_detects_misaligned_shaft() -> void:
	var plan: WorldPlan = WorldPlan.generate(12)
	plan.node_at(plan.shaft_edge().b).pos += Vector2i(1, 0)
	_assert_error(plan, "pozzo disallineato", "pozzo disallineato")


func _check_validator_detects_out_of_bounds_and_close_nodes() -> void:
	var plan: WorldPlan = WorldPlan.generate(13)
	plan.node_at(0).pos = Vector2i(0, 0)
	_assert_error(plan, "fuori dai bordi", "nodo fuori bordo")
	var close: WorldPlan = WorldPlan.generate(13)
	var level_nodes: Array[PlanNode] = close.nodes_of_level(0)
	level_nodes[0].pos = level_nodes[1].pos + Vector2i(1, 0)
	_assert_error(close, "troppo vicini", "nodi troppo vicini")


func _check_validator_detects_wrong_counts() -> void:
	var plan: WorldPlan = WorldPlan.generate(14)
	plan.nodes_of_kind(PlanNode.KIND_LANDMARK)[0].kind = PlanNode.KIND_CHAMBER
	_assert_error(plan, "landmark: 2", "landmark mancante")
	_assert_error(null, "plan nullo", "plan nullo")


func _check_validator_detects_two_stations_and_station_on_level_one() -> void:
	var two: WorldPlan = WorldPlan.generate(16)
	_chamber_of_level(two, 0).kind = PlanNode.KIND_STATION
	_assert_error(two, "stazioni: 2", "due stazioni")
	var upstairs: WorldPlan = WorldPlan.generate(16)
	upstairs.nodes_of_kind(PlanNode.KIND_STATION)[0].kind = PlanNode.KIND_CHAMBER
	_chamber_of_level(upstairs, 1).kind = PlanNode.KIND_STATION
	_assert_error(upstairs, "la stazione deve stare al livello 0", "stazione al livello 1")


func _check_validator_detects_duplicate_loop_and_cross_level_edges() -> void:
	var plan: WorldPlan = WorldPlan.generate(17)
	var edge: PlanEdge = _first_gallery(plan)
	plan.edges.append(PlanEdge.new(edge.a, edge.b, PlanEdge.KIND_GALLERY, edge.width))
	_assert_error(plan, "duplicato", "arco duplicato")
	var reversed: WorldPlan = WorldPlan.generate(17)
	edge = _first_gallery(reversed)
	reversed.edges.append(PlanEdge.new(edge.b, edge.a, PlanEdge.KIND_GALLERY, edge.width))
	_assert_error(reversed, "duplicato", "arco duplicato invertito")
	var ring: WorldPlan = WorldPlan.generate(17)
	ring.edges.append(PlanEdge.new(3, 3, PlanEdge.KIND_GALLERY, 3))
	_assert_error(ring, "estremi non validi", "anello")
	var cross: WorldPlan = WorldPlan.generate(17)
	var low: PlanNode = _chamber_of_level(cross, 0)
	var high: PlanNode = _chamber_of_level(cross, 1)
	cross.edges.append(PlanEdge.new(low.id, high.id, PlanEdge.KIND_GALLERY, 3))
	_assert_error(cross, "galleria tra livelli diversi", "galleria tra livelli")


func _check_validator_detects_two_shafts() -> void:
	var plan: WorldPlan = WorldPlan.generate(18)
	var shaft: PlanEdge = plan.shaft_edge()
	plan.edges.append(PlanEdge.new(shaft.b, shaft.a, PlanEdge.KIND_SHAFT, WorldPlan.SHAFT_WIDTH))
	_assert_error(plan, "connettori verticali: 2", "due pozzi")
	var none: WorldPlan = WorldPlan.generate(18)
	none.edges.erase(none.shaft_edge())
	_assert_error(none, "connettori verticali: 0", "nessun pozzo")


func _check_validator_no_spurious_shaft_error_when_nodes_invalid() -> void:
	var plan: WorldPlan = WorldPlan.generate(19)
	plan.node_at(3).kind = "sconosciuto"
	_assert_error(plan, "tipo sconosciuto", "tipo nodo")
	for message: String in _errors_of(plan):
		assert_false(message.contains("connettori verticali"), "errore spurio: %s" % message)


func _check_validator_survives_null_nodes() -> void:
	var plan: WorldPlan = WorldPlan.generate(20)
	plan.nodes[3] = null
	_assert_error(plan, "id del nodo 3", "nodo nullo")
