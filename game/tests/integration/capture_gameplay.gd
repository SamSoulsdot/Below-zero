extends Node
## Scenario di gioco automatico con screenshot (verifica visiva, richiede un display).
##
## Uso: godot --path game --rendering-driver opengl3 \
##        res://tests/integration/capture_gameplay.tscn -- --ephemeral --outdir=/percorso
## (è una scena e non uno script `--script`: gli autoload devono esistere alla compilazione).
##
## Esegue: partenza, cammino, scavo (metà e fine), cristalli. Stampa metriche di
## frame del rendering SOFTWARE (llvmpipe): non sono misure di prestazione su dispositivo.

const WARMUP_FRAMES: int = 25
const MAX_WALK_FRAMES: int = 400

var _out_dir: String = ""
var _main: Node
var _world: WorldRoot
var _failures: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--outdir="):
			_out_dir = arg.trim_prefix("--outdir=")
	_run.call_deferred()


func _run() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(_main)
	_world = _main.world_root
	_check(_world != null, "WorldRoot istanziato")
	if _world == null:
		get_tree().quit(1)
		return
	print(
		(
			"CAPTURE adapter=%s window=%s"
			% [RenderingServer.get_video_adapter_name(), get_tree().root.size]
		)
	)
	await _frames(WARMUP_FRAMES)
	_shot("01_spawn")
	await _walk_and_dig()
	await _crystals()
	print("SCENARIO %s" % ("OK" if _failures == 0 else "FALLITO (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _walk_and_dig() -> void:
	var player: Player = _world.player
	var model: WorldModel = _world.model
	# Cammina verso destra finché non incontra una parete.
	player.input.touch_vector = Vector2.RIGHT
	var walked: int = 0
	while walked < MAX_WALK_FRAMES and not _blocked(player, model):
		await _frames(1)
		walked += 1
	_shot("02_wall_ahead")
	player.input.touch_vector = Vector2.ZERO
	await _frames(10)
	# Scava la cella davanti: crepe a metà, poi fine.
	var cell: Vector2i = DigTargeting.pick(
		model, WorldParams.cell_of_point(player.center()), Vector2.RIGHT
	)
	_check(cell != DigTargeting.NONE, "esiste una cella da scavare davanti al giocatore")
	if cell == DigTargeting.NONE:
		return
	var terrain: int = model.terrain_at(cell)
	_shot("03_before_dig")
	player.input.touch_action = true
	var frames: int = 0
	var half_done: bool = false
	while model.is_solid(cell) and frames < 600:
		await _frames(1)
		frames += 1
		if not half_done and player.dig.fraction(model) >= 0.5:
			half_done = true
			_shot("04_cracks")
	_shot("05_after_dig")
	player.input.touch_action = false
	_check(not model.is_solid(cell), "la cella è stata scavata (terreno %d)" % terrain)
	_check(model.deltas.count() >= 1, "lo scavo è registrato come delta")
	# Entra nel varco.
	player.input.touch_vector = Vector2.RIGHT
	await _frames(40)
	player.input.touch_vector = Vector2.ZERO
	await _frames(20)
	_shot("06_in_the_gap")
	await _debug_save_key()


func _crystals() -> void:
	var layout: WorldLayout = _world.model.layout
	for k: int in layout.waypoints.size():
		if layout.crystal_chamber[k] == 1 and k > 0:
			var feet: Vector2 = WorldParams.cell_center(layout.waypoints[k]) + Vector2(0.0, 8.0)
			_world.player.place_at(feet)
			_world.camera.follow(
				feet,
				Vector2.ZERO,
				Vector2i(_world.get_viewport().get_visible_rect().size),
				0.0,
				true
			)
			await _frames(40)
			_shot("07_crystal_chamber")
			return


func _blocked(player: Player, model: WorldModel) -> bool:
	var cell: Vector2i = WorldParams.cell_of_point(player.center()) + Vector2i.RIGHT
	return (
		model.is_solid(cell)
		and player.velocity.length() < 0.5
		and player.center().x > 0.0
		and (player.center().x - float(cell.x * 16)) > -6.5
	)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _shot(label: String) -> void:
	if _out_dir == "":
		return
	var image: Image = get_tree().root.get_texture().get_image()
	var path: String = "%s/%s.png" % [_out_dir, label]
	var error: Error = image.save_png(path)
	print("SHOT %s %s" % [label, "OK" if error == OK else "ERRORE"])


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("CHECK_FAIL %s" % message)


## Il tasto F5 (solo build di debug) deve raggiungere WorldRoot attraverso il SubViewport.
func _debug_save_key() -> void:
	var path: String = "user://capture_save_probe.bzw"
	WorldSave.delete(path)
	_world.save_path = path
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_F5
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(3)
	_check(WorldSave.exists(path), "F5 salva il mondo (evento tastiera instradato nel SubViewport)")
	WorldSave.delete(path)
	_world.save_path = ""
