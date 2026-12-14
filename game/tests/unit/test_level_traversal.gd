extends TestCase
## Esplorazione verticale GIOCATA (ciclo 2): il giocatore si muove davvero, con la
## collisione sulla griglia, lungo un percorso calcolato sul terreno reale dei chunk:
## stazione → pozzo, discesa con l'azione tenuta, esplorazione del livello 1, ritorno al
## pozzo, risalita, salvataggio e ricaricamento. Non basta il grafo: si cammina.

const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const SAVE_PATH: String = "user://test_saves/level_traversal.bzw"
const DT: float = 1.0 / 30.0
## Passi massimi senza avvicinarsi al punto successivo prima di dichiarare il blocco.
const STUCK_STEPS: int = 90
## Limite alla ricerca del percorso (celle visitate).
const SEARCH_LIMIT: int = 40000

var _main: Node
var _world: WorldRoot
var _second: WorldRoot


func _boot() -> void:
	_main = MAIN_SCENE.instantiate()
	tree.root.add_child(_main)
	await tree.process_frame
	_world = _main.get("world_root")
	_world.set_process(false)
	_world.save_path = SAVE_PATH


func after_each() -> void:
	WorldSave.delete(SAVE_PATH)
	if _second != null:
		tree.root.remove_child(_second)
		_second.free()
		_second = null
	if _main != null:
		tree.root.remove_child(_main)
		_main.free()
		_main = null


## Percorso a 4 vicini sulle celle non solide del livello attivo (vuoto se non esiste).
func _path(world: WorldRoot, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var came: Dictionary[Vector2i, Vector2i] = {from: from}
	var frontier: Array[Vector2i] = [from]
	var head: int = 0
	var dirs: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
	while head < frontier.size() and head < SEARCH_LIMIT:
		var cell: Vector2i = frontier[head]
		head += 1
		if cell == to:
			break
		for d: Vector2i in dirs:
			var next: Vector2i = cell + d
			if not came.has(next) and not world.model.is_solid(next):
				came[next] = cell
				frontier.append(next)
	var out: Array[Vector2i] = []
	if not came.has(to):
		return out
	var cursor: Vector2i = to
	while cursor != from:
		out.push_front(cursor)
		cursor = came[cursor]
	return out


## Un passo di gioco completo (WorldRoot._process) con il giocatore protetto: la prova
## riguarda il percorso, non la sopravvivenza (creatura e crolli restano attivi).
func _tick(world: WorldRoot) -> void:
	world.player.stats.health = PlayerStats.MAX_HEALTH
	world.player.stats.energy = PlayerStats.MAX_ENERGY
	world._process(DT)


## Cammina fino alla cella `target` seguendo il percorso; true se arrivato.
func _walk_to(world: WorldRoot, target: Vector2i) -> bool:
	var start: Vector2i = WorldParams.cell_of_point(world.player.center())
	var path: Array[Vector2i] = _path(world, start, target)
	if path.is_empty() and start != target:
		push_error("nessun percorso da %s a %s (livello %d)" % [start, target, world.model.level])
		return false
	for cell: Vector2i in path:
		var goal: Vector2 = WorldParams.cell_center(cell)
		var best: float = INF
		var idle: int = 0
		while world.player.center().distance_to(goal) > 3.0:
			world.player.input.touch_vector = (goal - world.player.center()).normalized()
			_tick(world)
			var distance: float = world.player.center().distance_to(goal)
			if distance < best - 0.05:
				best = distance
				idle = 0
			else:
				idle += 1
			if idle > STUCK_STEPS:
				world.player.input.touch_vector = Vector2.ZERO
				push_error("bloccato verso %s a %s" % [cell, world.player.center()])
				return false
	world.player.input.touch_vector = Vector2.ZERO
	for i: int in 10:
		_tick(world)
	return true


## Tiene premuta l'azione finché il livello cambia (al massimo 2 s di gioco).
func _hold_action_until_level_change(world: WorldRoot) -> bool:
	var before: int = world.model.level
	world.player.input.touch_action = true
	for i: int in int(2.0 / DT):
		_tick(world)
		if world.model.level != before:
			break
	world.player.input.touch_action = false
	for i: int in int(0.8 / DT):
		_tick(world)
	return world.model.level != before


## Nodo del plan più lontano (in linea d'aria) dal pozzo, sul livello `level`.
func _far_node(world: WorldRoot, level: int) -> Vector2i:
	var best: Vector2i = world.model.shaft_cell()
	var best_d: int = -1
	for node: PlanNode in world.model.plan.nodes_of_level(level):
		var d: int = (node.pos - world.model.shaft_cell()).length_squared()
		if d > best_d:
			best_d = d
			best = node.pos
	return best


func test_new_world_has_two_levels_and_a_shaft() -> void:
	await _boot()
	assert_eq(_world.model.gen_version, WorldParams.GEN_VERSION, "mondo nuovo: versione attuale")
	assert_eq(_world.model.level_count(), 2)
	assert_eq(_world.model.level, 0, "si parte dalla stazione del livello 0")
	assert_true(_world.model.has_shaft())
	assert_eq(_world.model.other_level(), 1)
	assert_false(_world.model.is_solid(_world.model.shaft_cell()), "pozzo aperto")


func test_walk_down_explore_and_come_back_up() -> void:
	await _boot()
	var shaft: Vector2i = _world.model.shaft_cell()
	assert_true(_walk_to(_world, shaft), "livello 0: dalla stazione al pozzo camminando")
	assert_true(_world.near_shaft(), "il pozzo è a portata")
	assert_eq(_world.context, WorldRoot.Context.SHAFT, "azione contestuale: pozzo")
	assert_true(_hold_action_until_level_change(_world), "discesa con l'azione tenuta")
	assert_eq(_world.model.level, 1)
	assert_eq(WorldParams.cell_of_point(_world.player.center()), shaft, "stessa (x, y)")
	assert_true(_world.chunks.loaded_count() > 0, "viste del livello 1 caricate")
	var far: Vector2i = _far_node(_world, 1)
	assert_true(_walk_to(_world, far), "livello 1: dal pozzo al nodo più lontano %s" % far)
	assert_true(_walk_to(_world, shaft), "livello 1: ritorno al pozzo")
	assert_true(_hold_action_until_level_change(_world), "risalita con l'azione tenuta")
	assert_eq(_world.model.level, 0)
	assert_eq(WorldParams.cell_of_point(_world.player.center()), shaft, "stessa (x, y)")
	assert_true(_walk_to(_world, _world.model.layout.spawn_cell), "ritorno alla stazione")
	assert_eq(_world.level_changes, 2)


func test_action_away_from_the_shaft_does_not_change_level() -> void:
	await _boot()
	assert_false(_world.near_shaft(), "alla stazione il pozzo è lontano")
	assert_false(_hold_action_until_level_change(_world))
	assert_eq(_world.model.level, 0)


## Celle scavabili vicine al pozzo (una per livello), scavate davvero dal modello.
func _dig_near_shaft(world: WorldRoot) -> Vector2i:
	var shaft: Vector2i = world.model.shaft_cell()
	for radius: int in range(4, 24):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var cell: Vector2i = shaft + Vector2i(dx, dy)
				if Terrain.is_diggable(world.model.terrain_at(cell)) and world.model.dig(cell):
					return cell
	return Vector2i(-1, -1)


func test_changes_on_both_levels_survive_save_and_reload() -> void:
	await _boot()
	var dug_top: Vector2i = _dig_near_shaft(_world)
	assert_true(dug_top.x >= 0, "scavo al livello 0")
	assert_true(_walk_to(_world, _world.model.shaft_cell()))
	assert_true(_hold_action_until_level_change(_world))
	var dug_bottom: Vector2i = _dig_near_shaft(_world)
	assert_true(dug_bottom.x >= 0, "scavo al livello 1")
	var at: Vector2 = _world.player.position
	_world._state_dirty = true
	assert_true(_world.save_now(), "salvataggio scritto")
	_second = WorldRoot.new()
	_second.configure(_world.world_seed, SAVE_PATH)
	tree.root.add_child(_second)
	_second.set_process(false)
	assert_eq(_second.model.level, 1, "livello ripristinato")
	assert_vec2_almost_eq(_second.player.position, at, 0.01, "posizione ripristinata")
	assert_eq(_second.model.terrain_at(dug_bottom), Terrain.RUBBLE, "scavo del livello 1")
	assert_eq(_second.model.deltas_of(0).count(), _world.model.deltas_of(0).count())
	assert_true(_second.travel_through_shaft(), "risalita dal mondo ricaricato")
	assert_eq(_second.model.level, 0)
	assert_eq(_second.model.terrain_at(dug_top), Terrain.RUBBLE, "scavo del livello 0")


func test_legacy_single_level_save_still_loads() -> void:
	await _boot()
	var store: DeltaStore = DeltaStore.new()
	var legacy: WorldModel = WorldModel.new(_world.world_seed, WorldParams.LEGACY_GEN_VERSION)
	var cell: Vector2i = legacy.layout.spawn_cell + Vector2i(0, legacy.layout.radius_of(0) + 2)
	store.record(cell, Terrain.RUBBLE)
	var at: Vector2 = legacy.spawn_position()
	assert_eq(WorldSave.save(SAVE_PATH, _world.world_seed, store, at), OK, "salvataggio vecchio")
	_second = WorldRoot.new()
	_second.configure(_world.world_seed, SAVE_PATH)
	tree.root.add_child(_second)
	_second.set_process(false)
	assert_eq(_second.model.gen_version, WorldParams.LEGACY_GEN_VERSION, "resta gen 2 (Q-19)")
	assert_eq(_second.model.level_count(), 1)
	assert_eq(_second.model.terrain_at(cell), Terrain.RUBBLE, "modifica conservata")
	assert_vec2_almost_eq(_second.player.position, at, 0.01)
	assert_false(_second.near_shaft(), "nessun pozzo nel mondo a un livello")
	assert_false(_second.travel_through_shaft())


func test_death_on_the_lower_level_returns_to_the_station() -> void:
	await _boot()
	assert_true(_world.travel_through_shaft(), "discesa diretta")
	assert_eq(_world.model.level, 1)
	_world.player.inventory.absorb({ItemDefs.ORE: 3})
	_world.player.stats.damage(PlayerStats.MAX_HEALTH * 2.0, &"test")
	for i: int in int(2.0 / DT):
		_world._process(DT)
	assert_eq(_world.model.level, 0, "ritorno al livello 0")
	assert_eq(_world.backpacks.count(), 1, "zaino lasciato")
	var id: int = _world.backpacks.ids()[0]
	assert_eq(_world.backpacks.level_of(id), 1, "lo zaino resta sul livello 1")
	assert_eq(_world.context == WorldRoot.Context.BACKPACK, false, "non recuperabile da qui")


## Stessa prova camminata su altri seed: stazione → pozzo → discesa → nodo più lontano del
## livello 1 → pozzo → risalita (mondo effimero, senza salvataggio).
func test_walked_traversal_on_several_seeds() -> void:
	await _boot()
	for seed_value: int in [7, 1234, 99991, 314159]:
		var world: WorldRoot = WorldRoot.new()
		world.configure(seed_value, "")
		tree.root.add_child(world)
		world.set_process(false)
		var shaft: Vector2i = world.model.shaft_cell()
		assert_true(_walk_to(world, shaft), "seed %d: stazione → pozzo" % seed_value)
		assert_true(_hold_action_until_level_change(world), "seed %d: discesa" % seed_value)
		assert_eq(world.model.level, 1, "seed %d" % seed_value)
		var far: Vector2i = _far_node(world, 1)
		assert_true(_walk_to(world, far), "seed %d: livello 1 → %s" % [seed_value, far])
		assert_true(_walk_to(world, shaft), "seed %d: ritorno al pozzo" % seed_value)
		assert_true(_hold_action_until_level_change(world), "seed %d: risalita" % seed_value)
		assert_eq(world.model.level, 0, "seed %d" % seed_value)
		tree.root.remove_child(world)
		world.free()


## Revisione ciclo 2: tenendo premuta l'azione sul pozzo si rimbalzava tra i livelli. Ora un
## viaggio per pressione: per ripartire bisogna rilasciare e premere di nuovo.
func test_holding_the_action_travels_once_until_released() -> void:
	await _boot()
	assert_true(_walk_to(_world, _world.model.shaft_cell()))
	_world.player.input.touch_action = true
	for i: int in int(3.0 / DT):
		_tick(_world)
	assert_eq(_world.level_changes, 1, "una sola discesa tenendo premuto 3 s")
	assert_eq(_world.model.level, 1)
	assert_eq(_world.recover_fraction, 0.0, "nessun anello di carica finché non si rilascia")
	_world.player.input.touch_action = false
	_tick(_world)
	assert_true(_hold_action_until_level_change(_world), "dopo il rilascio si risale")
	assert_eq(_world.level_changes, 2)
	assert_eq(_world.model.level, 0)


## Animazione del pozzo (ciclo 3): la figura scende, lo schermo si oscura, si cambia livello
## a schermo nero e si arriva con i comandi restituiti in meno di un secondo.
func test_shaft_animation_runs_out_commits_in_the_dark_and_hands_back_control() -> void:
	await _boot()
	assert_true(_walk_to(_world, _world.model.shaft_cell()))
	assert_true(_world.begin_shaft_travel())
	assert_false(_world.begin_shaft_travel(), "una sola animazione alla volta")
	assert_true(_world.is_traveling())
	assert_true(_world.player.frozen, "figura ferma durante la discesa")
	var dark_when_switched: float = -1.0
	var elapsed: float = 0.0
	while _world.is_traveling() and elapsed < 2.0:
		var before: int = _world.model.level
		_tick(_world)
		elapsed += DT
		if before != _world.model.level and dark_when_switched < 0.0:
			dark_when_switched = _world.fade
	assert_false(_world.is_traveling(), "animazione conclusa")
	assert_true(elapsed < WorldRoot.SHAFT_OUT_S + WorldRoot.SHAFT_IN_S + 0.2, "breve (< 1 s)")
	assert_eq(_world.model.level, 1, "sceso al livello 1")
	assert_true(dark_when_switched > 0.9, "il cambio avviene a schermo quasi nero")
	assert_false(_world.player.frozen, "comandi restituiti")
	assert_eq(_world.fade, 0.0, "schermo di nuovo chiaro")
	assert_eq(_world.level_changes, 1)
	assert_true(_world.player.center().distance_to(_world.model.shaft_position()) < 48.0)
