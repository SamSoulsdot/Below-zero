extends TestCase
## Ciclo stazione → spedizione → rientro (ciclo 4): oggetti usati e persistenti, rifugi,
## registro, pannello della stazione, nascondigli. Mondo gen 5 reale nel contenitore.

const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const SAVE_PATH: String = "user://test_saves/station_loop.bzw"
const DT: float = 1.0 / 30.0
const NO_CELL: Vector2i = Vector2i(-1, -1)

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


## Porta il giocatore sulla cella (sul livello `level`) e lascia che il mondo la carichi.
func _stand_on(cell: Vector2i, level: int = 0) -> void:
	if _world.model.level != level:
		_world._switch_level(level)
	_world.player.place_at(WorldParams.cell_center(cell))
	_world._update_map()


## Cella del primo oggetto `code` del mondo che esiste davvero (livello, cella); vuoto se nessuno.
func _find_object(code: int) -> Dictionary:
	for level: int in _world.model.level_count():
		var layout: WorldLayout = _world.model.layout_of(level)
		_world.model.set_level(level)
		for cell: Vector2i in layout.object_cells_of(code):
			if _world.model.object_at(cell) == code:
				_world.model.set_level(0)
				return {"level": level, "cell": cell}
	_world.model.set_level(0)
	return {}


func test_gen5_world_has_a_terminal_that_opens_the_station_panel() -> void:
	await _boot()
	assert_eq(_world.model.gen_version, WorldParams.GEN_VERSION)
	var terminal: Vector2i = _world.model.layout_of(0).terminal_cell()
	assert_ne(terminal, WorldLayout.NO_SHAFT, "terminale nella stazione")
	assert_eq(_world.model.object_at(terminal), ChunkData.DECOR_TERMINAL)
	_stand_on(terminal)
	assert_eq(ObjectEffects.nearest_object(_world.model, _world.player.center()), terminal)
	var panel: StationPanel = _main.get("station_panel")
	_world._use_object(terminal)
	assert_true(panel.is_open(), "il terminale apre il pannello")
	assert_eq(_main.world_root.process_mode, Node.PROCESS_MODE_DISABLED, "mondo in pausa")
	assert_true(panel.text_of(&"expedition").contains("1"))
	assert_true(panel.survey_line_count() >= 1, "cavità rilevate elencate")
	panel.close()
	assert_eq(_main.world_root.process_mode, Node.PROCESS_MODE_INHERIT, "mondo riparte")


func test_supply_crate_gives_supports_once_and_persists() -> void:
	await _boot()
	var found: Dictionary = _find_object(ChunkData.DECOR_SUPPLY_CRATE)
	assert_false(found.is_empty(), "il mondo ha almeno una cassa di rifornimenti")
	if found.is_empty():
		return
	var cell: Vector2i = found["cell"]
	_stand_on(cell, found["level"])
	_world.player.supports = 2
	_world._use_object(cell)
	assert_eq(_world.player.supports, 2 + ObjectEffects.SUPPLY_SUPPORTS)
	assert_eq(_world.model.decor_at(cell), ChunkData.used_variant(ChunkData.DECOR_SUPPLY_CRATE))
	assert_eq(
		ObjectEffects.nearest_object(_world.model, _world.player.center()), ObjectEffects.NO_OBJECT
	)
	_world._state_dirty = true
	assert_true(_world.save_now())
	_second = WorldRoot.new()
	_second.configure(_world.world_seed, SAVE_PATH)
	tree.root.add_child(_second)
	await tree.process_frame
	_second.set_process(false)
	_second.model.set_level(found["level"])
	assert_eq(
		_second.model.decor_at(cell),
		ChunkData.used_variant(ChunkData.DECOR_SUPPLY_CRATE),
		"la cassa resta aperta dopo il ricaricamento"
	)


func test_lamp_becomes_a_refuge_and_survives_a_reload() -> void:
	await _boot()
	var found: Dictionary = _find_object(ChunkData.DECOR_SERVICE_LAMP)
	if found.is_empty():
		# Circa un livello su quattro non ha lampade (generazione): il test non ha oggetto.
		return
	var cell: Vector2i = found["cell"]
	_stand_on(cell, found["level"])
	_world._use_object(cell)
	assert_true(_world.lit_lamps().has(cell))
	_world._update_world_systems(DT)
	assert_true(_world.in_refuge, "accanto alla lampada accesa si è in rifugio")
	assert_true(_world.threats.player_in_refuge(), "la minaccia lo sa")
	_world._state_dirty = true
	assert_true(_world.save_now())
	_second = WorldRoot.new()
	_second.configure(_world.world_seed, SAVE_PATH)
	tree.root.add_child(_second)
	await tree.process_frame
	_second.set_process(false)
	assert_eq(_second.model.level, found["level"])
	assert_true(_second.lit_lamps().has(cell), "lampada ancora accesa dopo il ricaricamento")


func test_expedition_starts_leaving_the_station_and_return_banks_the_ore() -> void:
	await _boot()
	_world._update_expedition()
	assert_false(_world.journal.expedition_active, "alla partenza si è in stazione")
	_world.player.place_at(
		_world.model.station_position() + Vector2(WorldRoot.STATION_RADIUS_PX * 2.0, 0.0)
	)
	_world._update_expedition()
	assert_true(_world.journal.expedition_active, "uscire dalla stazione apre la spedizione")
	_world.player.inventory.add(ItemDefs.ORE, 6)
	_world.player.stats.health = 30.0
	_world.player.place_at(_world.model.station_position())
	_world._update_expedition()
	assert_false(_world.journal.expedition_active)
	assert_eq(_world.journal.stash_ore, 6)
	assert_eq(_world.player.inventory.count(ItemDefs.ORE), 0)
	assert_eq(_world.player.stats.health, PlayerStats.MAX_HEALTH, "ripristino alla stazione")
	assert_eq(_world.journal.returns, 1)
	assert_true(_world.toast_left > 0.0, "messaggio di rientro")
	var supports: int = _world.player.supports
	assert_true(_world.craft_support(), "il banco prepara un puntello dalla scorta")
	assert_eq(_world.player.supports, supports + 1)
	assert_eq(_world.journal.stash_ore, 6 - ObjectEffects.ORE_PER_SUPPORT)
	_world._state_dirty = true
	assert_true(_world.save_now())
	_second = WorldRoot.new()
	_second.configure(_world.world_seed, SAVE_PATH)
	tree.root.add_child(_second)
	await tree.process_frame
	_second.set_process(false)
	assert_eq(_second.journal.stash_ore, _world.journal.stash_ore, "scorta salvata")
	assert_eq(_second.journal.returns, 1)


func test_secret_pocket_is_recorded_when_entered() -> void:
	await _boot()
	for level: int in _world.model.level_count():
		var layout: WorldLayout = _world.model.layout_of(level)
		if layout.secrets.is_empty():
			continue
		var site: SecretSite = layout.secrets[0]
		_stand_on(site.interior_cells[0], level)
		assert_eq(_world.journal.visited_count(Journal.KIND_SECRET), 1)
		return
	fail("nessun nascondiglio nel mondo di prova")


func test_landmarks_are_recorded_when_reached_and_named_in_the_survey() -> void:
	await _boot()
	var places: Array[Dictionary] = Survey.landmarks(_world.model, 0)
	assert_false(places.is_empty(), "il livello 0 ha luoghi di riferimento")
	var place: Dictionary = places[0]
	_stand_on(place["center"] as Vector2i)
	assert_true(_world.journal.has_visited(place["id"] as int))
	for entry: Dictionary in Survey.entries(_world.model, _world.journal):
		assert_true(
			UiStrings.ITALIAN.has(entry["name_key"] as StringName), "nome %s" % entry["name_key"]
		)


## Regressione (revisione ciclo 4): dopo il pozzo i rifugi vanno reimpostati nella minaccia.
func test_refuges_survive_a_shaft_round_trip_and_match_the_hud() -> void:
	await _boot()
	var lamps: Array[Vector2i] = _world.model.layout_of(0).object_cells_of(
		ChunkData.DECOR_SERVICE_LAMP
	)
	var cell: Vector2i = NO_CELL
	for candidate: Vector2i in lamps:
		if _world.model.object_at(candidate) == ChunkData.DECOR_SERVICE_LAMP:
			cell = candidate
			break
	if cell == NO_CELL:
		return
	_stand_on(cell)
	_world._use_object(cell)
	assert_true(_world.travel_through_shaft(), "discesa")
	assert_true(_world.travel_through_shaft(), "risalita")
	_stand_on(cell, 0)
	_world._update_world_systems(DT)
	assert_true(_world.lit_lamps().has(cell))
	assert_true(_world.threats.player_in_refuge(), "dopo il viaggio la minaccia conosce il rifugio")
	assert_eq(_world.in_refuge, _world.threats.player_in_refuge(), "HUD e minaccia concordano")
	# Sull'angolo del riquadro (5,5) la distanza reale supera il raggio: niente «Rifugio».
	_stand_on(cell + Vector2i(5, 5), 0)
	_world._update_world_systems(DT)
	assert_eq(_world.in_refuge, _world.threats.player_in_refuge(), "HUD e minaccia concordano")


func test_object_without_a_north_wall_is_not_usable() -> void:
	await _boot()
	var found: Dictionary = _find_object(ChunkData.DECOR_SUPPLY_CRATE)
	if found.is_empty():
		return
	var cell: Vector2i = found["cell"]
	_stand_on(cell, found["level"])
	assert_eq(ObjectEffects.nearest_object(_world.model, _world.player.center()), cell)
	_world.model.set_terrain(cell + Vector2i.UP, Terrain.RUBBLE)
	assert_eq(
		ObjectEffects.nearest_object(_world.model, _world.player.center()),
		ObjectEffects.NO_OBJECT,
		"senza parete a nord lo sprite sparisce e l'oggetto non si usa"
	)


## Regressione: la pressione tenuta dopo un uso non deve passare allo scavo.
func test_holding_after_a_use_does_not_start_digging() -> void:
	await _boot()
	var found: Dictionary = _find_object(ChunkData.DECOR_AID_LOCKER)
	if found.is_empty():
		return
	var cell: Vector2i = found["cell"]
	_stand_on(cell, found["level"])
	_world.player.stats.health = PlayerStats.MAX_HEALTH
	_world._use_object(cell)
	assert_eq(_world.toast_key, &"ui.use.aid_full", "Salute piena: l'armadietto non si consuma")
	assert_eq(_world.model.object_at(cell), ChunkData.DECOR_AID_LOCKER)
	_world.player.input.touch_action = true
	_world._update_context(DT)
	assert_eq(_world.context, WorldRoot.Context.NONE, "tenere premuto non scava")
	assert_true(_world.player.action_suppressed)
	_world.player.input.touch_action = false
	_world._update_context(DT)
	_world.player.input.touch_action = true
	_world._update_context(DT)
	assert_ne(_world.context, WorldRoot.Context.USE, "un oggetto inutile non blocca lo scavo")


## Regressione: un salvataggio alterato non crea lampade-rifugio in celle qualsiasi.
func test_tampered_decor_cannot_create_a_refuge() -> void:
	await _boot()
	var plain: Vector2i = _world.model.layout_of(0).spawn_cell + Vector2i(0, 2)
	var store: DeltaStore = _world.model.deltas
	store.record_decor(plain, ChunkData.used_variant(ChunkData.DECOR_SERVICE_LAMP))
	_world.model.load_deltas(store)
	assert_eq(_world.model.decor_at(plain), ChunkData.DECOR_NONE)
	assert_false(_world.model.lit_lamp_cells(0).has(plain))
