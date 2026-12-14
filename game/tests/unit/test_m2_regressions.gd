extends TestCase
## Regressioni dai difetti trovati dalla revisione indipendente di M2 (C1, C2, I1–I6, M1).

const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const SAVE_PATH: String = "user://test_saves/m2_regression.bzw"
const STEP: float = 1.0 / 30.0

var _main: Node
var _world: Node


func _boot() -> void:
	_main = MAIN_SCENE.instantiate()
	tree.root.add_child(_main)
	await tree.process_frame
	_world = _main.get("world_root")
	_world.set_process(false)


func after_each() -> void:
	WorldSave.delete(SAVE_PATH)
	if _main != null:
		tree.root.remove_child(_main)
		_main.free()
		_main = null


func _run(seconds: float) -> void:
	for i: int in int(seconds / STEP):
		_world._process(STEP)


func _read_state() -> Dictionary:
	return WorldSave.load_world(SAVE_PATH)


func test_c1_stats_stay_valid_for_the_save_after_a_long_calm() -> void:
	var stats: PlayerStats = PlayerStats.new()
	for i: int in 600:
		stats.update(0.1, true, false)
	assert_true(
		PlayerStats.from_dict(stats.to_dict()) != null, "to_dict resta rileggibile dopo 60 s"
	)


func test_c1_the_game_can_still_save_after_a_minute_without_danger() -> void:
	await _boot()
	_world.save_path = SAVE_PATH
	_world.model.set_terrain(Vector2i(60, 60), Terrain.RUBBLE)
	_run(60.0)
	assert_true(_world.save_now(), "il salvataggio riesce")
	assert_true(_read_state()["ok"], "il file è valido")


func test_c2_no_save_is_written_while_the_player_is_dying() -> void:
	await _boot()
	_world.save_path = SAVE_PATH
	_world.player.inventory.add(ItemDefs.ORE, 10)
	_world.player.stats.damage(1000.0, &"test")
	_world._state_dirty = true
	assert_false(_world.save_now(), "nessuna scrittura con Salute 0 e zaino ancora pieno")
	assert_false(WorldSave.exists(SAVE_PATH))
	_run(2.0)
	assert_eq(_world.deaths, 1)
	assert_true(
		_world.save_now() or WorldSave.exists(SAVE_PATH), "dopo il ritorno alla base si salva"
	)


func test_c2_a_dead_player_found_in_a_save_completes_the_death_instead_of_staying_dead() -> void:
	await _boot()
	var state: PlayerState = PlayerState.new()
	state.stats.health = 0.0
	state.inventory.add(ItemDefs.ORE, 10)
	_world._apply_state(state)
	assert_true(_world._dying, "la morte si completa")
	_run(2.0)
	assert_eq(_world.deaths, 0, "nessun doppio conteggio: la morte è già in corso")
	assert_false(_world.player.stats.is_dead(), "vivo dopo il ritorno alla base")
	assert_eq(_world.backpacks.count(), 1, "zaino lasciato con il contenuto")
	assert_true(_world.player.inventory.is_empty())


func test_i1_pause_saves_even_when_only_position_and_energy_changed() -> void:
	await _boot()
	_world.save_path = SAVE_PATH
	_world.model.set_terrain(Vector2i(60, 60), Terrain.RUBBLE)
	assert_true(_world.save_now())
	_world.player.place_at(_world.player.position + Vector2(48.0, 0.0))
	_world.player.stats.energy = 123.0
	_world.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var loaded: Dictionary = _read_state()
	assert_true(loaded["ok"])
	assert_vec2_almost_eq(loaded["player"], _world.player.position, 0.01, "posizione salvata")
	var state: PlayerState = loaded["state"]
	assert_almost_eq(state.stats.energy, 123.0, 0.01, "Energia salvata")


func test_i2_a_nearby_backpack_that_cannot_be_taken_does_not_block_digging() -> void:
	await _boot()
	var cell: Vector2i = WorldParams.cell_of_point(_world.player.center())
	_world.backpacks.drop(cell, {ItemDefs.ORE: 10})
	_world.player.inventory.add(ItemDefs.ORE, 1000)
	assert_false(_world.player.inventory.can_pick(ItemDefs.ORE))
	_run(0.3)
	assert_ne(_world.context, 3, "contesto zaino solo se si può raccogliere qualcosa")
	assert_false(_world.player.action_suppressed, "lo scavo non è bloccato")
	_world.player.inventory.take_all()
	_run(0.3)
	assert_eq(_world.context, 3, "con spazio libero il contesto zaino torna")


func test_i3_the_emergency_light_is_not_a_weapon_against_the_creature() -> void:
	await _boot()
	var creature: CreatureActor = _world.creature
	var player_at: Vector2 = creature.position + Vector2(-16.0, 0.0)
	_world.model.set_terrain(creature.lair_cell() + Vector2i(-1, 0), Terrain.OPEN)
	var emergency: float = PlayerStats.LAMP_FACTORS[3]
	assert_eq(creature.light_on_creature(player_at, emergency, Vector2.RIGHT), 0.0, "P-14")
	assert_true(
		creature.light_on_creature(player_at, 1.0, Vector2.RIGHT) > 0.5, "la lampada piena sì"
	)


func test_i4_edge_indicators_stay_inside_the_screen_in_every_direction() -> void:
	await _boot()
	var hud: Hud = _main.get("hud")
	for screen: Vector2 in [Vector2(540.0, 1200.0), Vector2(1080.0, 2400.0)]:
		hud.size = screen
		for scale: float in [0.8, 1.0, 1.5]:
			hud.set_hud_scale(scale)
			var half: float = hud.icon_size() * 0.5
			for k: int in 24:
				var point: Vector2 = hud.edge_point(Vector2.from_angle(float(k) / 24.0 * TAU))
				assert_true(
					point.x - half >= 0.0 and point.y - half >= 0.0,
					"dentro (sopra/sinistra) %s" % point
				)
				assert_true(
					point.x + half <= screen.x and point.y + half <= screen.y,
					"dentro (sotto/destra) %s" % point
				)


func test_i5_a_creature_without_a_path_home_never_walks_through_rock() -> void:
	await _boot()
	var creature: CreatureActor = _world.creature
	var rock_cell: Vector2i = creature.lair_cell() + Vector2i(40, 0)
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			_world.model.set_terrain(rock_cell + Vector2i(dx, dy), Terrain.ROCK_H3)
	var start: Vector2 = WorldParams.cell_center(rock_cell)
	creature.position = start
	creature.state = CreatureBrain.State.RETREAT
	creature._last_output = {"move_target_cell": creature.lair_cell(), "speed_cells_per_s": 4.5}
	creature._last_player_distance = 50.0
	creature._move(1.0)
	assert_vec2_almost_eq(
		creature.position, start, 0.001, "ferma: nessuna linea retta nella roccia"
	)
	creature._last_player_distance = CreatureActor.UNSEEN_DISTANCE_PX + 10.0
	creature._move(1.0)
	assert_vec2_almost_eq(
		creature.position,
		WorldParams.cell_center(creature.lair_cell()),
		0.001,
		"rientra se non vista"
	)


func test_i6_the_collider_can_cover_four_cells_and_a_collapse_leaves_all_of_them_free() -> void:
	await _boot()
	var cell: Vector2i = Vector2i(60, 60)
	# Centro del collider esattamente su un angolo tra quattro celle (i piedi 3 px più in basso).
	_world.player.place_at(Vector2(61.0 * 16.0, 61.0 * 16.0 + Player.COLLIDER_LIFT))
	var covered: Array[Vector2i] = _world.player.covered_cells()
	assert_true(covered.size() >= 4, "a cavallo di quattro celle: %d" % covered.size())
	var zone: Vector2i = FragileZones.zone_of(cell)
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	for i: int in 16:
		_world.model.set_terrain(origin + Vector2i(i % 4, i / 4), Terrain.OPEN)
	var system: CollapseSystem = CollapseSystem.new(_world.model)
	for i: int in 3:
		system.on_cell_dug(origin, Terrain.ROCK_H1)
	# L'area di avviso è la zona 4×4 di `cell`, ma il test forza lo stato di fragilità indipendente.
	system._warnings[zone] = 0.01
	system.update(0.1, covered)
	for c: Vector2i in covered:
		assert_false(_world.model.is_solid(c), "cella coperta dal collider libera: %s" % c)


func test_m1_a_hit_that_does_not_fit_is_not_consumed_and_nothing_is_lost() -> void:
	var model: WorldModel = WorldModel.new(20261213)
	var cell: Vector2i = Vector2i(-1, -1)
	for y: int in range(4, 188):
		for x: int in range(4, 124):
			var candidate: Vector2i = Vector2i(x, y)
			if cell != Vector2i(-1, -1) or not model.has_intact_deposit(candidate):
				continue
			var hits: int = model.deposit_at(candidate)
			var yield_ok: bool = ExtractSystem.units_for_hit(model.world_seed, candidate, hits) >= 2
			if Terrain.hardness(model.terrain_at(candidate)) <= 3 and yield_ok:
				cell = candidate
	assert_ne(cell, Vector2i(-1, -1), "esiste un giacimento che rende almeno 2 unità")
	var inventory: Inventory = Inventory.new()
	inventory.add(ItemDefs.ORE, 61)
	assert_true(inventory.can_pick(ItemDefs.ORE), "resta posto per una sola unità")
	var before_hits: int = model.deposit_at(cell)
	var extract: ExtractSystem = ExtractSystem.new()
	for i: int in 200:
		extract.step(model, inventory, 4, 0.05, true, cell)
	assert_eq(inventory.count(ItemDefs.ORE), 61, "nessuna unità aggiunta o persa")
	assert_eq(model.deposit_at(cell), before_hits, "il colpo non si consuma")
	assert_true(extract.blocked)
