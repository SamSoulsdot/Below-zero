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
	await _m2_extraction()
	await _m2_collapse()
	await _m2_creature()
	await _m2_death_and_backpack()
	await _m2_horror_and_low_energy()
	await _levels()
	await _c4_station_and_objects()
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
	var cell: Vector2i = player.aim_cell
	_check(cell != DigTargeting.NONE, "esiste una cella da scavare davanti al giocatore")
	_check(_world.marker.target_cell() == cell, "il bersaglio evidenziato è la cella scelta")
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
		if model.is_solid(cell) and player.dig.target != cell:
			_check(false, "la cella scavata coincide con quella evidenziata")
			break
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


## Mette il giocatore su `from`, rivolto verso `facing`, e porta la camera sul posto.
func _teleport(from: Vector2i, facing: Vector2) -> void:
	var feet: Vector2 = WorldParams.cell_center(from) + Vector2(0.0, 8.0)
	_world.player.place_at(feet)
	_world.player.facing = facing
	_world.player.move_axis = Vector2i.RIGHT if absf(facing.x) >= absf(facing.y) else Vector2i.DOWN
	_world.camera.follow(
		feet, Vector2.ZERO, Vector2i(_world.get_viewport().get_visible_rect().size), 0.0, true
	)
	_world.chunks.load_around(feet)


func _wait_until(done: Callable, max_frames: int) -> bool:
	for i: int in max_frames:
		if done.call():
			return true
		await _frames(1)
	return done.call()


## Estrazione: il giacimento è evidenziato, poi si estrae e lo zaino si riempie.
func _m2_extraction() -> void:
	var model: WorldModel = _world.model
	for y: int in range(4, 188):
		for x: int in range(4, 124):
			var cell: Vector2i = Vector2i(x, y)
			if not model.has_intact_deposit(cell) or Terrain.hardness(model.terrain_at(cell)) > 3:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if model.is_solid(cell + d) or model.is_solid(cell + d * 2):
					continue
				_teleport(cell + d, Vector2(-d))
				await _frames(40)
				_shot("08_deposit_highlighted")
				_check(_world.context == WorldRoot.Context.EXTRACT, "contesto: estrazione")
				_world.player.input.touch_action = true
				await _wait_until(func() -> bool: return _world.player.inventory.count(1) >= 2, 400)
				_shot("09_extracting")
				_world.player.input.touch_action = false
				_check(_world.player.inventory.count(ItemDefs.ORE) >= 1, "minerale nello zaino")
				return
	_check(false, "nessun giacimento raggiungibile per lo scenario")


## Geologia fragile: pavimento con crepe, avviso con area marcata, crollo con macerie.
func _m2_collapse() -> void:
	var model: WorldModel = _world.model
	for zy: int in range(8, 44):
		for zx: int in range(6, 28):
			var zone: Vector2i = Vector2i(zx, zy)
			var origin: Vector2i = zone * FragileZones.ZONE_SIZE
			if not model.is_fragile(origin):
				continue
			var open_cells: int = 0
			for i: int in 16:
				if not model.is_solid(origin + Vector2i(i % 4, i / 4)):
					open_cells += 1
			if open_cells < 12:
				continue
			_teleport(origin + Vector2i(1, 1), Vector2.RIGHT)
			await _frames(40)
			_shot("10_fragile_floor")
			for i: int in CollapseSystem.BASE_THRESHOLD:
				_world.collapse.on_cell_dug(origin + Vector2i(i, 0), Terrain.ROCK_H1)
			_check(_world.collapse.is_warning(zone), "avviso di crollo")
			await _frames(12)
			_shot("11_collapse_warning")
			var before: float = _world.player.stats.health
			await _wait_until(func() -> bool: return not _world.collapse.is_warning(zone), 400)
			await _frames(12)
			_shot("12_collapsed_debris")
			_check(model.terrain_at(origin) == Terrain.DEBRIS or model.is_solid(origin), "macerie")
			_check(
				_world.player.stats.health < before, "il crollo ha danneggiato chi era nell'area"
			)
			return
	_check(false, "nessuna zona fragile aperta per lo scenario")


## Creatura: sveglia, telegraph visibile, poi la luce diretta la fa ritirare.
func _m2_creature() -> void:
	var lair: Vector2i = _world.creature.lair_cell()
	var model: WorldModel = _world.model
	for dy: int in range(-6, 7):
		for dx: int in range(-9, 10):
			model.set_terrain(lair + Vector2i(dx, dy), Terrain.OPEN)
	_world.player.stats.restore_at_base()
	_world.player.stats.energy = PlayerStats.MAX_ENERGY
	_world.creature.reset()
	_teleport(lair + Vector2i(-5, 0), Vector2.LEFT)
	var reached: bool = await _wait_until(
		func() -> bool: return _world.creature.state == CreatureBrain.State.TELEGRAPH, 600
	)
	_shot("13_creature_telegraph")
	_check(reached, "la creatura annuncia l'attacco")
	_check(_world.creature.telegraph_progress >= 0.0, "telegraph in corso")
	_world.player.facing = Vector2.RIGHT
	var retreated: bool = await _wait_until(
		func() -> bool: return _world.creature.state == CreatureBrain.State.RETREAT, 300
	)
	_shot("14_creature_retreats_from_light")
	_check(retreated or _world.player.stats.health < 100.0, "ritirata o colpo (uno dei due)")


## Morte: ritorno alla base, zaino lasciato con segnalino, recupero a pressione tenuta.
func _m2_death_and_backpack() -> void:
	_world.player.inventory.add(ItemDefs.ORE, 18)
	var carried: int = _world.player.inventory.count(ItemDefs.ORE)
	_world.creature.reset()
	var death_cell: Vector2i = WorldParams.cell_of_point(_world.player.center())
	_world.player.stats.damage(1000.0, &"scenario")
	await _wait_until(func() -> bool: return _world.fade >= 0.5, 200)
	_shot("15_death_fade")
	await _wait_until(
		func() -> bool: return _world.backpacks.count() > 0 and _world.fade <= 0.0, 300
	)
	_check(_world.backpacks.count() == 1, "zaino lasciato")
	_shot("16_back_at_base_hud")
	var id: int = _world.backpacks.ids()[0]
	var spot: Vector2i = _world.backpacks.cell_of(id)
	_check(spot.distance_to(Vector2(death_cell)) <= 6.0, "zaino vicino al punto della morte")
	_teleport(spot + Vector2i(-3, 0), Vector2.RIGHT)
	await _frames(30)
	_shot("17_backpack_marker")
	_teleport(spot, Vector2.DOWN)
	await _frames(10)
	_world.player.input.touch_action = true
	await _wait_until(func() -> bool: return _world.recover_fraction > 0.4, 200)
	_shot("18_recovering_backpack")
	await _wait_until(func() -> bool: return _world.backpacks.count() == 0, 300)
	_world.player.input.touch_action = false
	_check(_world.player.inventory.count(ItemDefs.ORE) == carried, "contenuto recuperato")


## Evento orrorifico (sagoma al bordo della luce + indicatore) ed Energia bassa.
func _m2_horror_and_low_energy() -> void:
	_world.player.stats.energy = PlayerStats.MAX_ENERGY * 0.08
	_world.director.fire()
	await _frames(70)
	_shot("19_horror_event_low_energy")
	_check(_world.sound_left > 0.0 or _world._shades.size() > 0, "evento orrorifico attivo")
	_world.player.stats.energy = 0.0
	await _frames(40)
	_shot("20_emergency_light")
	_world.player.stats.energy = PlayerStats.MAX_ENERGY


## Ciclo 2: pozzo, discesa al livello 1, una camera del livello 1, risalita.
func _levels() -> void:
	var model: WorldModel = _world.model
	_check(model.level_count() == 2 and model.has_shaft(), "mondo a due livelli con pozzo")
	if not model.has_shaft():
		return
	_teleport(model.shaft_cell() + Vector2i(0, 2), Vector2.UP)
	await _frames(30)
	_shot("21_shaft_top")
	_check(_world.begin_shaft_travel(), "discesa animata dal pozzo")
	await _frames(14)
	_shot("22a_shaft_travel_out")
	_check(
		_world.is_traveling() and _world.player.frozen,
		"durante l'animazione il personaggio è bloccato"
	)
	await _wait_until(func() -> bool: return not _world.is_traveling(), 240)
	await _frames(6)
	_shot("22_level1_arrival")
	_check(model.level == 1, "livello 1 attivo")
	_check(not _world.player.frozen, "controlli restituiti all'arrivo")
	_check(_world.threats.actor_for_level(1) != null, "una creatura anche al livello 1")
	await _landmarks(model, "23")
	_teleport(model.shaft_cell(), Vector2.DOWN)
	await _frames(10)
	_check(_world.begin_shaft_travel(), "risalita animata dal pozzo")
	await _wait_until(func() -> bool: return not _world.is_traveling(), 240)
	await _frames(6)
	_shot("24_back_on_level0")
	_check(model.level == 0, "di nuovo al livello 0")
	await _landmarks(model, "25")
	await _map_view()


## Un landmark del livello attivo: si va al suo centro e si scatta (identità di area).
func _landmarks(model: WorldModel, prefix: String) -> void:
	var layout: WorldLayout = model.layout_of(model.level)
	_check(layout != null and not layout.modules.is_empty(), "il livello ha moduli collocati")
	if layout == null or layout.modules.is_empty():
		return
	var count: int = 0
	for placement: ModulePlacement in layout.modules:
		if placement.def.role != ModuleDef.ROLE_LANDMARK:
			continue
		_teleport(placement.center_cell() + Vector2i(0, 3), Vector2.UP)
		await _frames(30)
		_shot("%s_landmark_%s_L%d" % [prefix, placement.module_id, model.level])
		count += 1
		if count >= 2:
			break
	_check(count > 0, "almeno un landmark visitato sul livello %d" % model.level)


## La mappa multilivello si apre, mette in pausa il mondo e mostra l'esplorato.
func _map_view() -> void:
	var view: MapView = _main.map_view
	_check(view != null, "MapView istanziata")
	if view == null:
		return
	view.open()
	await _frames(8)
	_shot("26_map_open")
	_check(
		view.is_open() and _world.process_mode == Node.PROCESS_MODE_DISABLED,
		"mappa aperta, mondo in pausa"
	)
	_check(_world.map_memory.known_count(0) > 0, "il livello 0 ha celle note")
	view.close()
	await _frames(4)
	_check(_world.process_mode != Node.PROCESS_MODE_DISABLED, "mondo ripreso alla chiusura")


## Ciclo 4: terminale e pannello della stazione, oggetti usati, rifugio, nascondiglio.
func _c4_station_and_objects() -> void:
	var model: WorldModel = _world.model
	if model.level != 0:
		_world._switch_level(0)
	var terminal: Vector2i = model.layout_of(0).terminal_cell()
	_check(terminal != WorldLayout.NO_SHAFT, "la stazione ha un terminale")
	_teleport(terminal + Vector2i(0, 1), Vector2.UP)
	await _frames(30)
	_shot("27_station_terminal")
	_world.player.stats.health = PlayerStats.MAX_HEALTH
	_world._use_object(terminal)
	await _frames(6)
	var panel: StationPanel = _main.station_panel
	_check(panel.is_open(), "il terminale apre il pannello della stazione")
	_shot("28_station_panel")
	panel.close()
	await _frames(4)
	for entry: Array in [
		[ChunkData.DECOR_SUPPLY_CRATE, "29_supply_crate"],
		[ChunkData.DECOR_AID_LOCKER, "30_aid_locker"],
		[ChunkData.DECOR_CELL_RACK, "31_cell_rack"],
		[ChunkData.DECOR_SERVICE_LAMP, "32_service_lamp"],
	]:
		await _use_first_object(entry[0] as int, entry[1] as String)
	await _secret_pocket()


## Prima copia esistente dell'oggetto `code` (sui due livelli): prima e dopo l'uso.
func _use_first_object(code: int, label: String) -> void:
	var model: WorldModel = _world.model
	for level: int in model.level_count():
		var layout: WorldLayout = model.layout_of(level)
		if model.level != level:
			_world._switch_level(level)
		for cell: Vector2i in layout.object_cells_of(code):
			if model.object_at(cell) != code:
				continue
			_teleport(cell + Vector2i(0, 1), Vector2.UP)
			_world.player.stats.health = 40.0
			_world.player.stats.energy = 200.0
			await _frames(24)
			_shot("%s_before" % label)
			_world._use_object(cell)
			await _frames(18)
			_shot("%s_after" % label)
			_check(model.decor_at(cell) == ChunkData.used_variant(code), "oggetto %d usato" % code)
			if code == ChunkData.DECOR_SERVICE_LAMP:
				_check(_world.in_refuge, "accanto alla lampada accesa si è in rifugio")
			return
	print("INFO nessun oggetto %d nel mondo del seed di prova" % code)


## Nascondiglio: la fine del cunicolo cieco, poi l'interno (raggiunto senza scavare: scatto).
func _secret_pocket() -> void:
	var model: WorldModel = _world.model
	for level: int in model.level_count():
		var layout: WorldLayout = model.layout_of(level)
		if layout.secrets.is_empty():
			continue
		if model.level != level:
			_world._switch_level(level)
		var site: SecretSite = layout.secrets[0]
		_teleport(site.tunnel_end, Vector2.UP)
		await _frames(30)
		_shot("33_secret_tunnel_end")
		_teleport(site.interior_cells[0], Vector2.UP)
		await _frames(30)
		_shot("34_secret_pocket")
		_check(_world.journal.visited_count(Journal.KIND_SECRET) >= 1, "nascondiglio registrato")
		return
	_check(false, "nessun nascondiglio nel mondo del seed di prova")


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
