extends TestCase
## Vertical slice M2 nella scena completa: estrazione, peso, puntelli, morte e zaino,
## recupero, salvataggio dello stato, creatura ed evento orrorifico.

const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const SAVE_PATH: String = "user://test_saves/m2_test.bzw"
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
	var steps: int = int(seconds / STEP)
	for i: int in steps:
		_world._process(STEP)


## Corridoio orizzontale aperto con roccia H2 a destra del giocatore.
func _corridor(deposit_hits: int) -> Vector2i:
	var cell: Vector2i = WorldParams.cell_of_point(_world.player.center())
	for dx: int in range(-3, 4):
		_world.model.set_terrain(cell + Vector2i(dx, 0), Terrain.OPEN)
		_world.model.set_terrain(cell + Vector2i(dx, 1), Terrain.ROCK_H3)
		_world.model.set_terrain(cell + Vector2i(dx, -1), Terrain.ROCK_H3)
	_world.model.set_terrain(cell + Vector2i(2, 0), Terrain.ROCK_H2)
	if deposit_hits > 0:
		_world.model.set_deposit(cell + Vector2i(2, 0), deposit_hits)
	_world.player.place_at(WorldParams.cell_center(cell) + Vector2(0.0, 8.0))
	_world.player.facing = Vector2.RIGHT
	_world.player.move_axis = Vector2i.RIGHT
	return cell


func test_holding_action_on_a_deposit_extracts_instead_of_digging() -> void:
	await _boot()
	var origin: Vector2i = _corridor(6)
	var target: Vector2i = origin + Vector2i(2, 0)
	_world.player.input.touch_vector = Vector2.RIGHT
	_run(0.6)
	_world.player.input.touch_vector = Vector2.ZERO
	_run(0.2)
	_world.player.input.touch_action = true
	_run(0.1)
	assert_eq(_world.context, 2, "contesto: estrazione")
	_run(3.0)
	_world.player.input.touch_action = false
	assert_true(_world.player.inventory.count(ItemDefs.ORE) >= 1, "ha estratto minerale")
	assert_true(_world.model.is_solid(target), "la parete del giacimento non è stata scavata")
	assert_true(_world.model.deposit_at(target) < 6, "colpi consumati")


func test_exhausting_the_deposit_leaves_sterile_rock_that_can_then_be_dug() -> void:
	await _boot()
	var origin: Vector2i = _corridor(1)
	var target: Vector2i = origin + Vector2i(2, 0)
	_world.player.input.touch_vector = Vector2.RIGHT
	_run(0.6)
	_world.player.input.touch_vector = Vector2.ZERO
	_run(0.2)
	_world.player.input.touch_action = true
	_run(3.5)
	assert_eq(_world.model.deposit_at(target), ChunkData.DEPOSIT_EXHAUSTED, "esaurito")
	assert_false(_world.model.is_solid(target), "poi la roccia sterile viene scavata")
	_world.player.input.touch_action = false


func test_overload_slows_the_player_and_blocks_pickup_beyond_125_percent() -> void:
	await _boot()
	_corridor(0)
	var inventory: Inventory = _world.player.inventory
	assert_eq(inventory.speed_factor(), 1.0)
	inventory.add(ItemDefs.ORE, 60)
	assert_true(inventory.weight_ratio() > 1.0, "oltre la capienza base")
	assert_true(inventory.speed_factor() < 1.0, "rallentato")
	inventory.add(ItemDefs.ORE, 200)
	assert_false(inventory.can_pick(ItemDefs.ORE), "oltre il 125% non si raccoglie")
	assert_true(
		inventory.speed_factor() >= 0.65 and inventory.speed_factor() < 0.67,
		"≈0,65 al 125%, mai sotto"
	)
	var start: float = _world.player.position.x
	_world.player.input.touch_vector = Vector2.RIGHT
	_run(0.5)
	var slow: float = _world.player.position.x - start
	_world.player.input.touch_vector = Vector2.ZERO
	_world.player.inventory.take_all()
	_run(0.5)
	_corridor(0)
	start = _world.player.position.x
	_world.player.input.touch_vector = Vector2.RIGHT
	_run(0.5)
	var fast: float = _world.player.position.x - start
	_world.player.input.touch_vector = Vector2.ZERO
	assert_true(
		slow < fast * 0.85, "cammina più lentamente da sovraccarico (%.1f vs %.1f)" % [slow, fast]
	)


func test_place_support_consumes_one_and_marks_the_cell() -> void:
	await _boot()
	var origin: Vector2i = _corridor(0)
	assert_eq(_world.player.supports, PlayerState.START_SUPPORTS)
	_world.player.input.touch_place = true
	_run(0.1)
	assert_eq(_world.player.supports, PlayerState.START_SUPPORTS - 1)
	assert_eq(
		_world.model.terrain_at(origin + Vector2i(1, 0)), Terrain.SUPPORT, "davanti al giocatore"
	)
	assert_false(_world.model.is_solid(origin + Vector2i(1, 0)), "percorribile")
	_world.player.supports = 0
	_world.player.input.touch_place = true
	_run(0.1)
	assert_eq(_world.model.terrain_at(origin + Vector2i(1, 0)), Terrain.SUPPORT)
	assert_eq(_world.player.supports, 0, "senza puntelli non si posa")


func test_death_returns_to_base_and_leaves_the_backpack_behind() -> void:
	await _boot()
	var spawn: Vector2 = _world.model.spawn_position()
	_corridor(0)
	_world.player.inventory.add(ItemDefs.ORE, 20)
	_world.player.supports = 1
	var death_cell: Vector2i = WorldParams.cell_of_point(_world.player.center())
	_world.player.stats.damage(1000.0, &"test")
	assert_true(_world.player.stats.is_dead())
	_run(1.6)
	assert_eq(_world.deaths, 1)
	assert_vec2_almost_eq(_world.player.position, spawn, 0.5, "di nuovo alla base")
	assert_true(_world.player.inventory.is_empty(), "zaino svuotato")
	assert_eq(_world.backpacks.count(), 1, "zaino lasciato sul posto")
	var id: int = _world.backpacks.ids()[0]
	assert_eq(_world.backpacks.get_contents(id).get(ItemDefs.ORE), 20, "contenuto intatto")
	var left_at: Vector2i = _world.backpacks.cell_of(id)
	assert_false(_world.model.is_solid(left_at), "in una cella percorribile")
	assert_true(left_at.distance_to(Vector2(death_cell)) <= 6.0, "vicino al punto della morte")
	assert_almost_eq(_world.player.stats.health, 100.0, 0.01, "salute ripristinata")
	assert_true(_world.player.stats.energy > PlayerStats.MAX_ENERGY - 2.0, "ricarica alla base")
	assert_eq(_world.player.supports, PlayerState.START_SUPPORTS, "equipaggiamento rifornito")
	assert_almost_eq(_world.fade, 0.0, 0.001, "transizione conclusa")


func test_recovering_the_backpack_needs_a_hold_and_restores_the_contents() -> void:
	await _boot()
	_corridor(0)
	_world.player.inventory.add(ItemDefs.ORE, 20)
	_world.player.stats.damage(1000.0, &"test")
	_run(1.6)
	var id: int = _world.backpacks.ids()[0]
	var cell: Vector2i = _world.backpacks.cell_of(id)
	_world.player.place_at(WorldParams.cell_center(cell) + Vector2(0.0, 3.0))
	_run(0.2)
	assert_eq(_world.context, 3, "contesto: zaino")
	_world.player.input.touch_action = true
	_run(0.3)
	assert_eq(_world.backpacks.count(), 1, "una pressione breve non basta")
	assert_true(_world.recover_fraction > 0.0, "avanza l'anello di recupero")
	_run(0.5)
	_world.player.input.touch_action = false
	assert_eq(_world.backpacks.count(), 0, "zaino recuperato")
	assert_eq(_world.player.inventory.count(ItemDefs.ORE), 20, "contenuto di nuovo con sé")


func test_recovery_takes_only_what_fits_when_overloaded() -> void:
	await _boot()
	_corridor(0)
	_world.player.inventory.add(ItemDefs.ORE, 80)
	_world.player.stats.damage(1000.0, &"test")
	_run(1.6)
	_world.player.inventory.add(ItemDefs.ORE, 40)
	var id: int = _world.backpacks.ids()[0]
	_world.player.place_at(
		WorldParams.cell_center(_world.backpacks.cell_of(id)) + Vector2(0.0, 3.0)
	)
	_run(0.2)
	_world.player.input.touch_action = true
	_run(1.0)
	_world.player.input.touch_action = false
	assert_true(_world.player.inventory.weight_ratio() <= 1.25 + 0.0001, "mai oltre il 125%")
	assert_true(_world.backpacks.count() == 1, "il resto resta nello zaino lasciato")
	assert_true(_world.backpacks.get_contents(id).get(ItemDefs.ORE, 0) > 0)


func test_state_round_trips_through_the_save_file() -> void:
	await _boot()
	_world.save_path = SAVE_PATH
	_corridor(0)
	_world.player.inventory.add(ItemDefs.ORE, 12)
	_world.player.supports = 2
	_world.player.stats.damage(30.0, &"test")
	_world.player.stats.energy = 321.0
	_world.model.set_deposit(Vector2i(10, 10), ChunkData.DEPOSIT_EXHAUSTED)
	_world.backpacks.drop(Vector2i(20, 30), {ItemDefs.ORE: 5})
	_world._state_dirty = true
	assert_true(_world.save_now(), "scrive")
	var loaded: Dictionary = WorldSave.load_world(SAVE_PATH)
	assert_true(loaded["ok"], "rilegge")
	var state: PlayerState = loaded["state"]
	assert_eq(state.inventory.count(ItemDefs.ORE), 12)
	assert_eq(state.supports, 2)
	assert_almost_eq(state.stats.health, 70.0, 0.01)
	assert_almost_eq(state.stats.energy, 321.0, 0.01)
	assert_eq(state.backpacks.count(), 1)
	var model: WorldModel = WorldModel.new(WorldParams.DEFAULT_SEED)
	model.load_deltas(loaded["delta"])
	assert_eq(model.deposit_at(Vector2i(10, 10)), ChunkData.DEPOSIT_EXHAUSTED)


func test_corrupt_state_makes_the_save_unreadable_instead_of_loading_garbage() -> void:
	var payload: Dictionary = {
		"magic": WorldSave.MAGIC,
		"format": WorldSave.LEGACY_FORMAT_VERSION,
		"gen_version": WorldParams.LEGACY_GEN_VERSION,
		"seed": 1,
		"delta": PackedInt32Array(),
		"deposits": PackedInt32Array(),
		"player": Vector2.ZERO,
		"stats": {"health": -5.0},
		"inventory": PackedInt32Array(),
		"backpacks": PackedInt32Array([1, 1, 0]),
		"supports": 3,
	}
	var parsed: Dictionary = WorldSave._parse(var_to_bytes(payload))
	assert_false(parsed["ok"])
	assert_eq(parsed["reason"], "corrupt")


func test_creature_sleeps_at_its_lair_and_never_acts_without_a_stimulus() -> void:
	await _boot()
	var creature: CreatureActor = _world.creature
	var lair: Vector2 = WorldParams.cell_center(creature.lair_cell())
	assert_vec2_almost_eq(creature.position, lair, 0.01, "nel nascondiglio")
	_run(5.0)
	assert_eq(creature.state, CreatureBrain.State.DORMANT, "dormiente senza stimoli")
	assert_vec2_almost_eq(creature.position, lair, 0.01, "non si muove")
	var distance: float = Vector2(creature.lair_cell() - _world.model.layout.spawn_cell).length()
	assert_true(distance >= CreatureActor.MIN_LAIR_DISTANCE, "lontana dalla partenza")
	assert_false(_world.model.is_solid(creature.lair_cell()))


## Camera aperta attorno alla tana; il giocatore sta a 5 celle, fermo, lampada quasi scarica.
func _arena() -> Vector2i:
	var lair: Vector2i = _world.creature.lair_cell()
	for dy: int in range(-6, 7):
		for dx: int in range(-9, 10):
			_world.model.set_terrain(lair + Vector2i(dx, dy), Terrain.OPEN)
	_world.player.place_at(WorldParams.cell_center(lair + Vector2i(-5, 0)))
	return lair


## Esegue la scena tenendo il giocatore fermo nel punto con lo sguardo dato; raccoglie gli eventi.
func _hold_position(
	lair: Vector2i, facing: Vector2, seconds: float, events: Array[StringName]
) -> float:
	var spot: Vector2 = WorldParams.cell_center(lair + Vector2i(-5, 0))
	_world.creature.event_raised.connect(func(e: StringName) -> void: events.append(e))
	var elapsed: float = 0.0
	var telegraph_at: float = -1.0
	while elapsed < seconds and not events.has(&"attack_hit"):
		_world.player.facing = facing
		_world._process(STEP)
		_world.player.place_at(spot)
		elapsed += STEP
		if telegraph_at < 0.0 and events.has(&"telegraph_started"):
			telegraph_at = elapsed
	return elapsed - telegraph_at


func test_creature_wakes_telegraphs_then_hits_when_the_light_is_not_on_it() -> void:
	await _boot()
	var lair: Vector2i = _arena()
	var events: Array[StringName] = []
	# Giocatore girato di spalle rispetto alla tana: la luce non la raggiunge.
	var gap: float = _hold_position(lair, Vector2.LEFT, 12.0, events)
	assert_true(events.has(&"alerted"), "preavviso")
	assert_true(events.has(&"chase_started"), "inseguimento")
	assert_true(events.has(&"telegraph_started"), "annuncio dell'attacco")
	assert_true(events.has(&"attack_hit"), "colpo a segno")
	assert_true(gap >= 0.5 - STEP, "telegraph ≥ 0,5 s prima del colpo: %.2f" % gap)
	assert_true(_world.player.stats.health < 100.0, "danno applicato alla Salute")
	assert_true(
		_world.player.stats.health >= 100.0 - float(CreatureDef.ambusher().attack_damage) - 0.1
	)


func test_pointing_the_lamp_at_the_creature_makes_it_retreat_without_hitting() -> void:
	await _boot()
	var lair: Vector2i = _arena()
	var events: Array[StringName] = []
	_hold_position(lair, Vector2.RIGHT, 10.0, events)
	assert_true(events.has(&"chase_started"), "si sveglia e insegue")
	assert_true(events.has(&"retreat_started"), "la luce diretta la fa ritirare")
	assert_false(events.has(&"attack_hit"), "nessun colpo con la luce addosso")
	assert_eq(_world.player.stats.health, 100.0, "nessun danno")


func test_horror_event_spawns_a_harmless_shade_with_a_visual_sound_indicator() -> void:
	await _boot()
	var start_health: float = _world.player.stats.health
	assert_false(_world.director.can_fire() and _world.director.seconds_since_event < 90.0)
	_world.director.fire()
	assert_true(_world.sound_left > 0.0, "indicatore visivo del suono senza fonte")
	assert_true(_world.sound_direction.length() > 0.9)
	assert_eq(_world._shades.size(), 1, "una sagoma ai bordi della luce")
	var shade: Node2D = _world._shades[0]
	var distance: float = shade.position.distance_to(_world.player.center())
	assert_true(distance > CreatureActor.LAMP_RADIUS_PX * 0.5, "al bordo della luce, non addosso")
	_run(8.0)
	assert_eq(_world._shades.size(), 0, "svanisce da sola")
	assert_eq(_world.player.stats.health, start_health, "nessun danno")


func test_horror_events_respect_the_90_second_guardrail_and_reduced_effects() -> void:
	var director: TensionDirector = TensionDirector.new()
	director.world_seed = 5
	var fired: Array[float] = []
	var clock: Array[float] = [0.0]
	director.event_requested.connect(func(_a: int, _i: float) -> void: fired.append(clock[0]))
	for i: int in 6000:
		clock[0] += 0.1
		director.update(0.1, true, false)
	assert_true(fired.size() >= 3, "gli eventi avvengono (%d)" % fired.size())
	assert_true(fired[0] >= TensionDirector.MIN_GAP_S, "mai prima di 90 s dall'inizio")
	for i: int in range(1, fired.size()):
		assert_true(
			fired[i] - fired[i - 1] >= TensionDirector.MIN_GAP_S - 0.11, "≥ 90 s tra eventi"
		)
	var danger: TensionDirector = TensionDirector.new()
	var count: Array[int] = [0]
	danger.event_requested.connect(func(_a: int, _i: float) -> void: count[0] += 1)
	for i: int in 6000:
		danger.update(0.1, true, true)
	assert_eq(count[0], 0, "nessun evento mentre c'è pericolo")
	var reduced: TensionDirector = TensionDirector.new()
	reduced.reduced_effects = true
	var intensity: Array[float] = [1.0]
	reduced.event_requested.connect(func(_a: int, i: float) -> void: intensity[0] = i)
	reduced.fire()
	assert_true(intensity[0] < 1.0, "intensità ridotta con gli effetti ridotti")


func test_tension_director_is_deterministic_for_a_seed() -> void:
	var angles: Array[Array] = [[], []]
	for run: int in 2:
		var director: TensionDirector = TensionDirector.new()
		director.world_seed = 77
		var sink: Array = angles[run]
		director.event_requested.connect(func(a: int, _i: float) -> void: sink.append(a))
		for i: int in 5:
			director.fire()
	assert_eq(angles[0], angles[1])
	assert_eq(angles[0].size(), 5)
