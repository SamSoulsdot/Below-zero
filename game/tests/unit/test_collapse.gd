extends TestCase
## Geologia fragile e crolli (GDD §5.10, P-20, B-12): avviso, puntelli, macerie.

const SEED: int = 20261213

var _model: WorldModel
var _system: CollapseSystem


func before_each() -> void:
	_model = WorldModel.new(SEED)
	_system = CollapseSystem.new(_model)


## Prima zona fragile le cui 16 celle sono tutte dentro la sezione; la apre per intero.
func _open_fragile_zone() -> Vector2i:
	for zy: int in range(6, 44):
		for zx: int in range(6, 28):
			var zone: Vector2i = Vector2i(zx, zy)
			if _model.is_fragile(zone * FragileZones.ZONE_SIZE):
				var origin: Vector2i = zone * FragileZones.ZONE_SIZE
				for dy: int in FragileZones.ZONE_SIZE:
					for dx: int in FragileZones.ZONE_SIZE:
						_model.set_terrain(origin + Vector2i(dx, dy), Terrain.ROCK_H1)
				return zone
	return Vector2i(-1, -1)


func _dig_cells(zone: Vector2i, count: int) -> void:
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	for i: int in count:
		var cell: Vector2i = origin + Vector2i(i % 4, i / 4)
		_system.on_cell_dug(cell, Terrain.ROCK_H1)
		_model.set_terrain(cell, Terrain.RUBBLE)


func test_fragile_zones_are_a_minority_and_never_near_the_start() -> void:
	for world_seed: int in [SEED, 1, 4000000000]:
		var model: WorldModel = WorldModel.new(world_seed)
		var fragile: int = 0
		var total: int = 0
		for y: int in range(0, 192, 4):
			for x: int in range(0, 128, 4):
				total += 1
				if model.is_fragile(Vector2i(x, y)):
					fragile += 1
		assert_true(
			fragile * 100 >= total * 8 and fragile * 100 <= total * 45,
			"quota %d/%d" % [fragile, total]
		)
		var spawn: Vector2i = model.layout.spawn_cell
		# Il raggio sicuro è misurato dal centro della zona (fino a ~2 celle dalla cella).
		for dy: int in range(-10, 11):
			for dx: int in range(-10, 11):
				if dx * dx + dy * dy <= 100:
					assert_false(
						model.is_fragile(spawn + Vector2i(dx, dy)), "zona di partenza sicura"
					)


func test_zone_membership_is_a_4_by_4_block() -> void:
	assert_eq(FragileZones.zone_of(Vector2i(0, 0)), Vector2i(0, 0))
	assert_eq(FragileZones.zone_of(Vector2i(3, 3)), Vector2i(0, 0))
	assert_eq(FragileZones.zone_of(Vector2i(4, 0)), Vector2i(1, 0))
	assert_eq(FragileZones.zone_of(Vector2i(-1, -1)), Vector2i(-1, -1))
	var zone: Vector2i = _open_fragile_zone()
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	for i: int in 16:
		var cell: Vector2i = origin + Vector2i(i % 4, i / 4)
		assert_true(_model.is_fragile(cell), "tutte le 16 celle condividono lo stato")


func test_digging_in_stable_geology_never_warns() -> void:
	var stable: Vector2i = _model.layout.spawn_cell
	var warned: Array[Vector2i] = []
	_system.warning_started.connect(
		func(z: Vector2i, _c: Array[Vector2i]) -> void: warned.append(z)
	)
	for i: int in 10:
		_system.on_cell_dug(stable + Vector2i(i, 0), Terrain.ROCK_H1)
	assert_true(warned.is_empty())


func test_warning_after_threshold_and_collapse_after_at_least_2_5_seconds() -> void:
	var zone: Vector2i = _open_fragile_zone()
	assert_true(zone.x >= 0, "esiste una zona fragile interna")
	var collapsed: Array[Vector2i] = []
	_system.collapsed.connect(func(z: Vector2i, _c: Array[Vector2i]) -> void: collapsed.append(z))
	_dig_cells(zone, CollapseSystem.BASE_THRESHOLD - 1)
	assert_false(_system.is_warning(zone), "sotto soglia: nessun avviso")
	_dig_cells(zone, CollapseSystem.BASE_THRESHOLD)
	assert_true(_system.is_warning(zone), "soglia raggiunta: avviso")
	assert_true(CollapseSystem.WARNING_SECONDS >= 2.5, "avviso ≥ 2,5 s (B-12)")
	var elapsed: float = 0.0
	while collapsed.is_empty() and elapsed < 10.0:
		_system.update(0.1, [])
		elapsed += 0.1
	assert_eq(collapsed, [zone], "crollo della sola zona")
	assert_true(elapsed >= 2.5, "mai prima di 2,5 s: %.1f" % elapsed)
	assert_false(_system.is_warning(zone))
	assert_eq(_system.stress_of(zone), 0, "tensione azzerata dopo il crollo")


func test_collapse_fills_walkable_cells_with_diggable_debris() -> void:
	var zone: Vector2i = _open_fragile_zone()
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	for i: int in 16:
		_model.set_terrain(origin + Vector2i(i % 4, i / 4), Terrain.OPEN)
	var cells: Array[Vector2i] = _system.area_cells(zone)
	assert_eq(cells.size(), 16, "area marcata = celle percorribili della zona")
	_system.on_cell_dug(origin, Terrain.ROCK_H1)
	_system.on_cell_dug(origin, Terrain.ROCK_H1)
	_system.on_cell_dug(origin, Terrain.ROCK_H1)
	_system.update(CollapseSystem.WARNING_SECONDS + 0.1, [])
	for cell: Vector2i in cells:
		assert_eq(_model.terrain_at(cell), Terrain.DEBRIS, "macerie")
		assert_true(Terrain.is_solid(Terrain.DEBRIS) and Terrain.is_diggable(Terrain.DEBRIS))
	assert_eq(Terrain.hardness(Terrain.DEBRIS), 1, "scavabili col piccone base")
	assert_true(_model.dig(origin), "le macerie si scavano")
	assert_eq(_model.terrain_at(origin), Terrain.RUBBLE)


func test_the_player_cell_is_never_filled_so_nobody_is_trapped() -> void:
	var zone: Vector2i = _open_fragile_zone()
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	for i: int in 16:
		_model.set_terrain(origin + Vector2i(i % 4, i / 4), Terrain.OPEN)
	var player_cell: Vector2i = origin + Vector2i(1, 1)
	for i: int in 3:
		_system.on_cell_dug(origin, Terrain.ROCK_H1)
	var fallen: Array[Vector2i] = _system.update(
		CollapseSystem.WARNING_SECONDS + 0.1, [player_cell]
	)
	assert_eq(fallen, [zone])
	assert_false(_model.is_solid(player_cell), "la cella del giocatore resta libera")
	assert_eq(_model.terrain_at(origin), Terrain.DEBRIS)


func test_a_support_raises_the_threshold_and_cancels_a_running_warning() -> void:
	var zone: Vector2i = _open_fragile_zone()
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	var cancelled: Array[Vector2i] = []
	_system.warning_cancelled.connect(func(z: Vector2i) -> void: cancelled.append(z))
	_dig_cells(zone, CollapseSystem.BASE_THRESHOLD)
	assert_true(_system.is_warning(zone))
	var support_cell: Vector2i = FragileZones.zone_center(zone)
	_model.set_terrain(support_cell, Terrain.SUPPORT)
	_system.on_support_placed(support_cell)
	assert_eq(cancelled, [zone], "il puntello annulla l'avviso")
	assert_false(_system.is_warning(zone))
	assert_eq(
		_system.threshold_of(zone), CollapseSystem.BASE_THRESHOLD + CollapseSystem.SUPPORT_BONUS
	)
	_system.update(5.0, [])
	assert_eq(_model.terrain_at(origin), Terrain.RUBBLE, "nessun crollo")


func test_a_support_outside_the_radius_does_not_count() -> void:
	var zone: Vector2i = _open_fragile_zone()
	var far: Vector2i = (
		FragileZones.zone_center(zone) + Vector2i(CollapseSystem.SUPPORT_RADIUS + 2, 0)
	)
	_model.set_terrain(far, Terrain.SUPPORT)
	assert_eq(_system.supports_near(zone), 0)


func test_digging_debris_does_not_add_stress() -> void:
	var zone: Vector2i = _open_fragile_zone()
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	for i: int in 5:
		_system.on_cell_dug(origin, Terrain.DEBRIS)
	assert_eq(_system.stress_of(zone), 0)
	assert_false(_system.is_warning(zone))


func test_debris_and_support_survive_a_save_round_trip() -> void:
	var zone: Vector2i = _open_fragile_zone()
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	_model.set_terrain(origin, Terrain.DEBRIS)
	_model.set_terrain(origin + Vector2i(1, 0), Terrain.SUPPORT)
	var packed: PackedInt32Array = _model.deltas.to_packed()
	var restored: DeltaStore = DeltaStore.from_packed(packed)
	assert_true(restored != null, "terreni nuovi ammessi dalla validazione")
	var fresh: WorldModel = WorldModel.new(SEED)
	fresh.load_deltas(restored)
	assert_eq(fresh.terrain_at(origin), Terrain.DEBRIS)
	assert_eq(fresh.terrain_at(origin + Vector2i(1, 0)), Terrain.SUPPORT)
	assert_false(fresh.is_solid(origin + Vector2i(1, 0)), "il puntello non blocca il passaggio")
	assert_true(DeltaStore.from_packed(PackedInt32Array([0, 0, 3, Terrain.LAST + 1])) == null)


## Cambio di livello (revisione ciclo 2): un avviso in corso crolla subito, non si annulla.
func test_flush_collapses_running_warnings_instead_of_cancelling_them() -> void:
	var zone: Vector2i = _open_fragile_zone()
	assert_true(zone.x >= 0)
	_dig_cells(zone, CollapseSystem.BASE_THRESHOLD)
	assert_true(_system.is_warning(zone))
	var fallen: Array[Vector2i] = _system.flush([])
	assert_eq(fallen, [zone], "la zona in avviso crolla")
	assert_false(_system.is_warning(zone))
	assert_eq(_system.stress_of(zone), 0)
	var origin: Vector2i = zone * FragileZones.ZONE_SIZE
	var debris: int = 0
	for dy: int in FragileZones.ZONE_SIZE:
		for dx: int in FragileZones.ZONE_SIZE:
			if _model.terrain_at(origin + Vector2i(dx, dy)) == Terrain.DEBRIS:
				debris += 1
	assert_true(debris > 0, "macerie dopo il crollo")
