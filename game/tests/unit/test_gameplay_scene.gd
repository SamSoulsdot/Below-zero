extends TestCase
## Scena di gioco completa (mondo, giocatore, scavo, salvataggio) in modalità effimera.
##
## Si usa la scena principale: `WorldRoot` e `Player` dipendono dagli autoload, che
## non esistono ancora alla compilazione di uno script del runner.

const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const SAVE_PATH: String = "user://test_saves/gameplay_test.bzw"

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


func _step(count: int, delta: float = 1.0 / 60.0) -> void:
	for i: int in count:
		_world.player.advance(delta)
		_world.chunks.update_focus(_world.player.position)


func _flat_corridor() -> Vector2i:
	## Prepara un tratto orizzontale aperto con una parete H1 due celle a destra del giocatore.
	var cell: Vector2i = WorldParams.cell_of_point(_world.player.center())
	for dx: int in range(-3, 4):
		_world.model.set_terrain(cell + Vector2i(dx, 0), Terrain.OPEN)
		_world.model.set_terrain(cell + Vector2i(dx, 1), Terrain.ROCK_H3)
		_world.model.set_terrain(cell + Vector2i(dx, -1), Terrain.ROCK_H3)
	_world.model.set_terrain(cell + Vector2i(2, 0), Terrain.ROCK_H1)
	_world.model.set_terrain(cell + Vector2i(3, 0), Terrain.OPEN)
	_world.player.place_at(WorldParams.cell_center(cell) + Vector2(0.0, 8.0))
	return cell


func test_world_starts_in_expedition_with_the_ring_loaded() -> void:
	await _boot()
	assert_eq(tree.root.get_node("Game").state, 2, "stato EXPEDITION")
	assert_eq(_world.chunks.loaded_count(), 6, "anello 3×3 ritagliato dalla sezione")
	assert_false(_world.model.is_solid(WorldParams.cell_of_point(_world.player.center())))
	assert_eq(_world.model.deltas.count(), 0, "nessuna modifica all'avvio")


func test_player_walks_and_never_enters_rock() -> void:
	await _boot()
	_flat_corridor()
	var start: Vector2 = _world.player.position
	_world.player.input.touch_vector = Vector2.RIGHT
	_step(40)
	assert_true(_world.player.position.x > start.x + 10.0, "ha camminato a destra")
	var cell: Vector2i = WorldParams.cell_of_point(_world.player.center())
	assert_false(_world.model.is_solid(cell), "non è dentro la roccia")
	_world.player.input.touch_vector = Vector2.ZERO


func test_wall_blocks_and_digging_opens_the_way() -> void:
	await _boot()
	var origin: Vector2i = _flat_corridor()
	var wall: Vector2i = origin + Vector2i(2, 0)
	_world.player.input.touch_vector = Vector2.RIGHT
	_step(90)
	var blocked_x: float = _world.player.position.x
	assert_true(blocked_x < float(wall.x * 16), "fermato dalla parete")
	assert_true(_world.model.is_solid(wall))
	_world.player.input.touch_vector = Vector2.ZERO
	_step(10)
	var deltas_before: int = _world.model.deltas.count()
	_world.player.input.touch_action = true
	_step(60)
	_world.player.input.touch_action = false
	assert_false(_world.model.is_solid(wall), "la parete H1 è stata scavata")
	assert_eq(_world.model.terrain_at(wall), Terrain.RUBBLE)
	assert_eq(
		_world.model.deltas.count(),
		deltas_before,
		"la cella era già nel delta: nessuna voce in più"
	)
	_world.player.input.touch_vector = Vector2.RIGHT
	_step(90)
	assert_true(_world.player.position.x > float(wall.x * 16), "passa nel varco")
	_world.player.input.touch_vector = Vector2.ZERO


func test_hard_rock_does_not_dig_with_the_basic_pick() -> void:
	await _boot()
	var origin: Vector2i = _flat_corridor()
	var wall: Vector2i = origin + Vector2i(2, 0)
	_world.model.set_terrain(wall, Terrain.ROCK_H4)
	_world.player.input.touch_vector = Vector2.RIGHT
	_step(90)
	_world.player.input.touch_vector = Vector2.ZERO
	_world.player.input.touch_action = true
	_step(300)
	_world.player.input.touch_action = false
	assert_true(_world.model.is_solid(wall), "H4 resta intatta")
	assert_true(_world.player.dig.too_hard or _world.player.dig.progress == 0.0)


func test_save_now_writes_a_valid_file_with_the_dig_and_the_position() -> void:
	await _boot()
	var origin: Vector2i = _flat_corridor()
	_world.save_path = SAVE_PATH
	_world.player.input.touch_vector = Vector2.RIGHT
	_step(90)
	_world.player.input.touch_vector = Vector2.ZERO
	_world.player.input.touch_action = true
	_step(60)
	_world.player.input.touch_action = false
	var wall: Vector2i = origin + Vector2i(2, 0)
	assert_eq(_world.model.terrain_at(wall), Terrain.RUBBLE)
	assert_true(_world.save_now(), "scrive perché ci sono modifiche")
	assert_false(_world.save_now(), "niente da salvare subito dopo")
	var loaded: Dictionary = WorldSave.load_world(SAVE_PATH)
	assert_true(loaded["ok"], "il file si rilegge")
	var changes: Dictionary = (loaded["delta"] as DeltaStore).changes_for(
		WorldParams.chunk_of(wall)
	)
	assert_true(changes.size() >= 1, "lo scavo è nel salvataggio")
	var fresh: WorldModel = WorldModel.new(loaded["seed"])
	fresh.load_deltas(loaded["delta"])
	assert_eq(
		fresh.terrain_at(wall), Terrain.RUBBLE, "un mondo nuovo + delta ricostruisce lo scavo"
	)
	assert_vec2_almost_eq(loaded["player"], _world.player.position, 0.01)


func test_ephemeral_world_never_writes() -> void:
	await _boot()
	assert_eq(_world.save_path, "", "in modalità headless il salvataggio è disattivato")
	assert_false(_world.save_now())


func test_camera_keeps_the_player_inside_the_view() -> void:
	await _boot()
	_world.camera.follow(_world.player.position, Vector2.ZERO, Vector2i(270, 600), 0.0, true)
	var view: Vector2 = Vector2(270.0, 600.0)
	var top_left: Vector2 = _world.camera.position + _world.camera.offset - view * 0.5
	var screen: Vector2 = _world.player.position - top_left
	assert_true(screen.x > 0.0 and screen.x < view.x)
	assert_almost_eq(screen.y / view.y, CameraMath.PLAYER_SCREEN_FRACTION, 0.01, "al 40% dall'alto")
	assert_eq(_world.camera.position, _world.camera.position.round(), "posizione intera")


func test_reloading_a_saved_world_restores_dig_and_position() -> void:
	await _boot()
	var origin: Vector2i = _flat_corridor()
	var wall: Vector2i = origin + Vector2i(2, 0)
	_world.save_path = SAVE_PATH
	_world.player.input.touch_vector = Vector2.RIGHT
	_step(90)
	_world.player.input.touch_vector = Vector2.ZERO
	_world.player.input.touch_action = true
	_step(60)
	_world.player.input.touch_action = false
	var saved_position: Vector2 = _world.player.position
	assert_true(_world.save_now())
	var second: WorldRoot = WorldRoot.new()
	second.configure(WorldParams.DEFAULT_SEED, SAVE_PATH)
	tree.root.add_child(second)
	await tree.process_frame
	assert_eq(second.model.terrain_at(wall), Terrain.RUBBLE, "lo scavo è stato ripristinato")
	assert_vec2_almost_eq(second.player.position, saved_position, 0.01, "posizione ripristinata")
	assert_false(second.model.deltas.is_dirty(), "appena caricato non è da salvare")
	tree.root.remove_child(second)
	second.free()


func test_releasing_dig_keeps_the_target_and_progress_decays() -> void:
	await _boot()
	var origin: Vector2i = _flat_corridor()
	var wall: Vector2i = origin + Vector2i(2, 0)
	_world.model.set_terrain(wall, Terrain.ROCK_H3)
	_world.player.input.touch_vector = Vector2.RIGHT
	_step(90)
	_world.player.input.touch_vector = Vector2.ZERO
	_world.player.input.touch_action = true
	_step(40)
	var held: float = _world.player.dig.progress
	assert_true(held > 0.4, "avanzamento mentre si tiene premuto")
	_world.player.input.touch_action = false
	_step(6)
	var after: float = _world.player.dig.progress
	assert_true(
		after > 0.0 and after < held,
		"decade invece di azzerarsi di colpo (%f → %f)" % [held, after]
	)
	_step(80)
	assert_almost_eq(_world.player.dig.progress, 0.0, 0.001, "azzerato entro circa 1 s")
	assert_true(_world.model.is_solid(wall), "la parete non è stata scavata")


func test_an_unreadable_save_is_quarantined_not_overwritten() -> void:
	await _boot()
	var path: String = "user://test_saves/unreadable.bzw"
	WorldSave.delete(path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(PackedByteArray([1, 2, 3, 4, 5]))
	file.close()
	var second: WorldRoot = WorldRoot.new()
	second.configure(WorldParams.DEFAULT_SEED, path)
	tree.root.add_child(second)
	await tree.process_frame
	var fresh: Dictionary = WorldSave.load_world(path)
	assert_true(
		bool(fresh.get("ok", false)),
		"al percorso c'è ora un salvataggio valido, non i byte illeggibili"
	)
	assert_true(FileAccess.file_exists(path + ".unreadable"), "ma è conservato")
	tree.root.remove_child(second)
	second.free()
	WorldSave.delete(path)
	DirAccess.remove_absolute(path + ".unreadable")


func test_seeds_outside_32_bits_still_reload() -> void:
	await _boot()
	var path: String = "user://test_saves/negative_seed.bzw"
	WorldSave.delete(path)
	var first: WorldRoot = WorldRoot.new()
	first.configure(-5, path)
	tree.root.add_child(first)
	await tree.process_frame
	first.model.set_terrain(first.model.layout.spawn_cell + Vector2i(1, 0), Terrain.RUBBLE)
	assert_true(first.save_now())
	var second: WorldRoot = WorldRoot.new()
	second.configure(-5, path)
	tree.root.add_child(second)
	await tree.process_frame
	assert_eq(
		second.model.deltas.count(), first.model.deltas.count(), "il salvataggio è stato ricaricato"
	)
	assert_false(FileAccess.file_exists(path + ".unreadable"), "non è stato messo da parte")
	for node: Node in [first, second]:
		tree.root.remove_child(node)
		node.free()
	WorldSave.delete(path)


func test_highlighted_cell_is_the_one_that_gets_dug() -> void:
	await _boot()
	var origin: Vector2i = _flat_corridor()
	var wall: Vector2i = origin + Vector2i(2, 0)
	_world.player.input.touch_vector = Vector2.RIGHT
	_step(90)
	_world.player.input.touch_vector = Vector2.ZERO
	_step(2)
	_world.marker.show_target(_world.player.aim_cell, false)
	assert_eq(_world.player.aim_cell, wall, "il giocatore mira alla parete davanti")
	assert_eq(_world.marker.target_cell(), wall, "il marcatore la evidenzia")
	_world.player.input.touch_action = true
	_step(3)
	assert_eq(
		_world.player.dig.target, _world.marker.target_cell(), "si scava ciò che è evidenziato"
	)
	_step(60)
	_world.player.input.touch_action = false
	assert_eq(
		_world.model.terrain_at(wall), Terrain.RUBBLE, "e proprio quella cella è stata scavata"
	)


func test_last_movement_axis_follows_the_dominant_input_component() -> void:
	await _boot()
	_world.player.input.touch_vector = Vector2(0.2, 1.0)
	_step(2)
	assert_eq(_world.player.move_axis, Vector2i.DOWN)
	_world.player.input.touch_vector = Vector2(1.0, 0.2)
	_step(2)
	assert_eq(_world.player.move_axis, Vector2i.RIGHT)
	_world.player.input.touch_vector = Vector2(1.0, 1.0)
	_step(2)
	assert_eq(_world.player.move_axis, Vector2i.RIGHT, "una diagonale pura non cambia l'asse")
	_world.player.input.touch_vector = Vector2.ZERO
