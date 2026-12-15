class_name ModuleAssigner
extends RefCounted
## Assegnazione dei moduli ambientali ai nodi del piano (gen_version >= 4).
##
## Funzione pura di `(seed, plan)`: usa solo `Rng` a interi, nessun float né tempo. Il
## `WorldPlan` non cambia e non salva nulla: moduli e temi si derivano ogni volta.
##
## Regole: ogni nodo `landmark` riceve un modulo distinto, con luce distintiva diversa
## (ambra, ciano, mista); `station` e `shaft_head` ricevono i moduli dedicati; circa il
## `MINOR_PERCENT`% delle camere ordinarie riceve un modulo minore scelto per tema. Gli
## ingombri non si sovrappongono mai (e restano dentro la sezione): se due nodi sono così
## vicini che i moduli si toccherebbero, quello assegnato dopo si ritaglia (`ModulePlacement.area`)
## lasciando intatto il proprio centro; i moduli minori invece si saltano.
##
## Il parametro `gen` sceglie l'insieme di moduli (`ModuleLibrary`): con 4 (predefinito) il
## risultato è quello congelato di gen 4; con >= 5 il pool comprende i moduli nuovi, gli oggetti
## interagibili e una quota maggiore di moduli minori (`MINOR_PERCENT_OBJECTS`).

const MINOR_PERCENT: int = 40
## Gen_version >= 5: più moduli minori per livello (e più varietà nel pool).
const MINOR_PERCENT_OBJECTS: int = 55
## Gen_version >= 5: camere ordinarie che restano senza modulo per ogni livello, così i
## nascondigli (`SecretPlanner`) hanno dove attaccare il cunicolo.
const SECRET_RESERVE: int = 3
const SALT_LIGHT_ORDER: int = 0x2201
const SALT_LANDMARK: int = 0x2202
const SALT_MIRROR: int = 0x2203
const SALT_MINOR: int = 0x2204
const SALT_MINOR_PICK: int = 0x2205


## Esito dell'assegnazione di tutto il piano.
class Result:
	extends RefCounted
	## Tutte le collocazioni (tutti i livelli), in ordine di assegnazione.
	var placements: Array[ModulePlacement] = []
	## Tema (`AreaTheme`) di ogni nodo, per id.
	var node_themes: Dictionary[int, int] = {}
	## Nodi landmark rimasti senza modulo (nessun ingombro libero): deve restare vuoto.
	var unplaced_landmarks: Array[int] = []

	## Collocazioni di un livello.
	func of_level(plan: WorldPlan, level: int) -> Array[ModulePlacement]:
		var result: Array[ModulePlacement] = []
		for placement: ModulePlacement in placements:
			var node: PlanNode = plan.node_at(placement.node_id)
			if node != null and node.level == level:
				result.append(placement)
		return result


## Assegna moduli e temi a tutti i nodi del piano.
static func assign_plan(plan: WorldPlan, gen: int = WorldParams.MODULES_GEN_VERSION) -> Result:
	var result: Result = Result.new()
	var preferred: Dictionary[int, ModuleDef] = preferred_landmarks(plan, gen)
	for node: PlanNode in plan.nodes:
		result.node_themes[node.id] = _base_theme(plan, node, preferred)
	var used: Dictionary[StringName, bool] = {}
	for level: int in WorldPlan.LEVEL_COUNT:
		var nodes: Array[PlanNode] = plan.nodes_of_level(level)
		var on_level: Array[ModulePlacement] = []
		_place_fixed(plan, nodes, on_level, gen)
		_place_landmarks(plan, nodes, preferred, used, on_level, result, gen)
		_place_minors(plan, nodes, on_level, result, gen)
		result.placements.append_array(on_level)
	return result


## Modulo preferito di ogni landmark (per id del nodo), senza considerare gli ingombri:
## i primi tre landmark ricevono luci diverse in un ordine deciso dall'hash del seed.
static func preferred_landmarks(
	plan: WorldPlan, gen: int = WorldParams.MODULES_GEN_VERSION
) -> Dictionary[int, ModuleDef]:
	var lights: Array[StringName] = [
		ModuleDef.LIGHT_AMBER, ModuleDef.LIGHT_CYAN, ModuleDef.LIGHT_MIXED
	]
	for i: int in range(lights.size() - 1, 0, -1):
		var j: int = Rng.hash2(plan.world_seed, SALT_LIGHT_ORDER, i) % (i + 1)
		var swap: StringName = lights[i]
		lights[i] = lights[j]
		lights[j] = swap
	var result: Dictionary[int, ModuleDef] = {}
	var taken: Dictionary[StringName, bool] = {}
	var index: int = 0
	for node: PlanNode in plan.nodes_of_kind(PlanNode.KIND_LANDMARK):
		var pool: Array[ModuleDef] = []
		if index < lights.size():
			pool = ModuleLibrary.landmarks_with_light(lights[index], gen)
		else:
			pool = ModuleLibrary.with_role(ModuleDef.ROLE_LANDMARK, gen)
		var start: int = Rng.hash2(plan.world_seed, node.id, SALT_LANDMARK)
		for k: int in pool.size():
			var def: ModuleDef = pool[(start + k) % pool.size()]
			if not taken.has(def.id):
				taken[def.id] = true
				result[node.id] = def
				break
		index += 1
	return result


## True se `rect` sta dentro la sezione (fuori dall'anello di roccia di confine) e non
## si sovrappone a nessuno degli ingombri già assegnati.
static func fits(rect: Rect2i, placed: Array[ModulePlacement]) -> bool:
	var ring: int = WorldParams.BEDROCK_RING
	var inner: Rect2i = Rect2i(
		Vector2i(ring, ring), WorldParams.SECTION_CELLS - Vector2i(ring * 2, ring * 2)
	)
	if not inner.encloses(rect):
		return false
	for other: ModulePlacement in placed:
		if other.area.intersects(rect):
			return false
	return true


## Ritaglia `area` finché non si sovrappone a nessun ingombro già assegnato, tenendo sempre
## la cella `center`. Per ogni sovrapposizione si tiene la parte più ampia su un lato di quella
## esistente. Restituisce un rettangolo vuoto se il centro cade dentro un altro ingombro.
static func clip_area(area: Rect2i, center: Vector2i, placed: Array[ModulePlacement]) -> Rect2i:
	var current: Rect2i = area
	for other: ModulePlacement in placed:
		var o: Rect2i = other.area
		if not current.intersects(o):
			continue
		var best: Rect2i = Rect2i()
		var options: Array[Rect2i] = []
		if center.x < o.position.x:
			options.append(
				Rect2i(
					current.position, Vector2i(o.position.x - current.position.x, current.size.y)
				)
			)
		if center.x >= o.end.x:
			options.append(
				Rect2i(
					Vector2i(o.end.x, current.position.y),
					Vector2i(current.end.x - o.end.x, current.size.y)
				)
			)
		if center.y < o.position.y:
			options.append(
				Rect2i(
					current.position, Vector2i(current.size.x, o.position.y - current.position.y)
				)
			)
		if center.y >= o.end.y:
			options.append(
				Rect2i(
					Vector2i(current.position.x, o.end.y),
					Vector2i(current.size.x, current.end.y - o.end.y)
				)
			)
		for option: Rect2i in options:
			if option.get_area() > best.get_area():
				best = option
		if best.get_area() <= 0:
			return Rect2i()
		current = best
	return current


static func _base_theme(
	plan: WorldPlan, node: PlanNode, preferred: Dictionary[int, ModuleDef]
) -> int:
	match node.kind:
		PlanNode.KIND_STATION, PlanNode.KIND_SHAFT_HEAD:
			return AreaTheme.SERVICE
		PlanNode.KIND_LANDMARK:
			if preferred.has(node.id):
				return preferred[node.id].theme
			return AreaTheme.NATURAL
	return AreaTheme.pick_node_theme(plan.world_seed, node.id, RegionDef.for_level(node.level))


static func _mirror_of(plan: WorldPlan, node: PlanNode) -> bool:
	return Rng.hash2(plan.world_seed, node.id, SALT_MIRROR) % 2 == 1


static func _place_fixed(
	plan: WorldPlan, nodes: Array[PlanNode], on_level: Array[ModulePlacement], gen: int
) -> void:
	for node: PlanNode in nodes:
		var role: int = -1
		if node.kind == PlanNode.KIND_STATION:
			role = ModuleDef.ROLE_STATION
		elif node.kind == PlanNode.KIND_SHAFT_HEAD:
			role = ModuleDef.ROLE_SHAFT
		if role < 0:
			continue
		var pool: Array[ModuleDef] = ModuleLibrary.with_role(role, gen)
		if not pool.is_empty():
			_place_clipped(pool[0], node, _mirror_of(plan, node), on_level)


## Colloca `def` sul nodo ritagliandolo se serve. False se non c'è posto.
static func _place_clipped(
	def: ModuleDef, node: PlanNode, mirrored: bool, on_level: Array[ModulePlacement]
) -> bool:
	var placement: ModulePlacement = ModulePlacement.centered(def, node.pos, node.id, mirrored)
	if not fits(placement.area, on_level):
		var clipped: Rect2i = clip_area(placement.area, node.pos, on_level)
		var ring: int = WorldParams.BEDROCK_RING
		var inner: Rect2i = Rect2i(
			Vector2i(ring, ring), WorldParams.SECTION_CELLS - Vector2i(ring * 2, ring * 2)
		)
		if clipped.get_area() <= 0 or not inner.encloses(clipped):
			return false
		placement.area = clipped
	on_level.append(placement)
	return true


static func _place_landmarks(
	plan: WorldPlan,
	nodes: Array[PlanNode],
	preferred: Dictionary[int, ModuleDef],
	used: Dictionary[StringName, bool],
	on_level: Array[ModulePlacement],
	result: Result,
	gen: int
) -> void:
	for node: PlanNode in nodes:
		if node.kind != PlanNode.KIND_LANDMARK or not preferred.has(node.id):
			continue
		var mirrored: bool = _mirror_of(plan, node)
		var candidates: Array[ModuleDef] = _landmark_candidates(preferred[node.id], used, gen)
		var chosen: ModuleDef = null
		for def: ModuleDef in candidates:
			if def.light != preferred[node.id].light:
				break
			var probe: ModulePlacement = ModulePlacement.centered(def, node.pos, node.id, mirrored)
			if fits(probe.area, on_level):
				chosen = def
				break
		if chosen == null and not candidates.is_empty():
			chosen = candidates[0]
		if chosen == null or not _place_clipped(chosen, node, mirrored, on_level):
			result.unplaced_landmarks.append(node.id)
			continue
		used[chosen.id] = true
		result.node_themes[node.id] = chosen.theme


## Il preferito, poi gli altri landmark con la stessa luce, poi tutti gli altri (ordine di
## definizione), esclusi quelli già usati: la luce distintiva resta quella assegnata finché
## c'è un'alternativa con la stessa luce.
static func _landmark_candidates(
	favourite: ModuleDef, used: Dictionary[StringName, bool], gen: int
) -> Array[ModuleDef]:
	var candidates: Array[ModuleDef] = []
	if not used.has(favourite.id):
		candidates.append(favourite)
	for def: ModuleDef in ModuleLibrary.landmarks_with_light(favourite.light, gen):
		if def != favourite and not used.has(def.id):
			candidates.append(def)
	for def: ModuleDef in ModuleLibrary.with_role(ModuleDef.ROLE_LANDMARK, gen):
		if def.light != favourite.light and not used.has(def.id):
			candidates.append(def)
	return candidates


static func _place_minors(
	plan: WorldPlan,
	nodes: Array[PlanNode],
	on_level: Array[ModulePlacement],
	result: Result,
	gen: int
) -> void:
	var objects: bool = WorldParams.uses_objects(gen)
	var percent: int = MINOR_PERCENT_OBJECTS if objects else MINOR_PERCENT
	var free: int = 0
	for node: PlanNode in nodes:
		if node.kind == PlanNode.KIND_CHAMBER or node.kind == PlanNode.KIND_JUNCTION:
			free += 1
	for node: PlanNode in nodes:
		if node.kind != PlanNode.KIND_CHAMBER and node.kind != PlanNode.KIND_JUNCTION:
			continue
		if Rng.hash2(plan.world_seed, node.id, SALT_MINOR) % 100 >= percent:
			continue
		if objects and free <= SECRET_RESERVE:
			continue
		var pool: Array[ModuleDef] = ModuleLibrary.minors_with_theme(
			result.node_themes[node.id], gen
		)
		if pool.is_empty():
			continue
		var start: int = Rng.hash2(plan.world_seed, node.id, SALT_MINOR_PICK)
		for k: int in pool.size():
			var placement: ModulePlacement = ModulePlacement.centered(
				pool[(start + k) % pool.size()], node.pos, node.id, _mirror_of(plan, node)
			)
			if fits(placement.area, on_level):
				on_level.append(placement)
				free -= 1
				break
