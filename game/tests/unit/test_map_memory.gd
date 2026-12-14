extends TestCase
## Memoria della mappa (TECHNICAL_DESIGN §11, P-10): linea di vista, snapshot, isolamento dei
## livelli, serializzazione a 2 bit e robustezza ai dati ostili.

const ARENA_HALF: int = 10


## Mondo con un'arena aperta attorno alla partenza e un muro a x = c + 3.
func _arena() -> WorldModel:
	var model: WorldModel = WorldModel.new()
	var c: Vector2i = model.layout.spawn_cell
	for dy: int in range(-ARENA_HALF, ARENA_HALF + 1):
		for dx: int in range(-ARENA_HALF, ARENA_HALF + 1):
			model.set_terrain(c + Vector2i(dx, dy), Terrain.OPEN)
	for dy: int in range(-6, 7):
		model.set_terrain(c + Vector2i(3, dy), Terrain.BEDROCK)
	return model


func test_reveal_marks_cells_in_line_of_sight_and_respects_walls() -> void:
	var model: WorldModel = _arena()
	var c: Vector2i = model.layout.spawn_cell
	var memory: MapMemory = MapMemory.new(model.level_count())
	var added: int = memory.reveal(model, c, 9)
	assert_true(added > 50, "celle nuove: %d" % added)
	assert_eq(memory.known_count(0), added, "il conteggio coincide con le celle nuove")
	assert_eq(memory.category_at(0, c + Vector2i(-2, 0)), MapMemory.OPEN, "aperto in vista")
	assert_eq(memory.category_at(0, c + Vector2i(3, 0)), MapMemory.WALL, "il muro si vede")
	assert_eq(memory.category_at(0, c + Vector2i(5, 0)), MapMemory.UNKNOWN, "dietro il muro: no")
	assert_eq(memory.category_at(0, c + Vector2i(6, 2)), MapMemory.UNKNOWN, "dietro il muro: no")
	assert_eq(memory.category_at(0, c + Vector2i(-10, 0)), MapMemory.UNKNOWN, "oltre il raggio")
	assert_eq(memory.category_at(0, c), MapMemory.SPECIAL, "la stazione è una cella speciale")
	assert_eq(memory.reveal(model, c, 9), 0, "rivedere le stesse celle non ne aggiunge")


func test_shaft_zone_is_special() -> void:
	var model: WorldModel = WorldModel.new()
	var memory: MapMemory = MapMemory.new(model.level_count())
	var shaft: Vector2i = model.shaft_cell()
	memory.reveal(model, shaft, 5)
	assert_eq(memory.category_at(0, shaft), MapMemory.SPECIAL)
	assert_eq(memory.category_at(0, shaft + Vector2i(1, 1)), MapMemory.SPECIAL)
	assert_eq(memory.category_at(0, shaft + Vector2i(3, 0)), MapMemory.OPEN)


func test_reveal_only_touches_the_active_level() -> void:
	var model: WorldModel = WorldModel.new()
	var memory: MapMemory = MapMemory.new(model.level_count())
	memory.reveal(model, model.layout.spawn_cell, 9)
	var level0: int = memory.known_count(0)
	assert_true(level0 > 0)
	assert_eq(memory.known_count(1), 0, "il livello 1 non è stato visto")
	model.set_level(1)
	memory.reveal(model, model.layout.spawn_cell, 9)
	assert_eq(memory.known_count(0), level0, "il livello 0 non cambia")
	assert_true(memory.known_count(1) > 0)
	assert_eq(memory.category_at(5, Vector2i.ZERO), MapMemory.UNKNOWN, "livello inesistente")


func test_cells_changed_after_being_seen_keep_the_snapshot_until_seen_again() -> void:
	var model: WorldModel = _arena()
	var c: Vector2i = model.layout.spawn_cell
	var memory: MapMemory = MapMemory.new(model.level_count())
	memory.reveal(model, c, 9)
	var wall: Vector2i = c + Vector2i(3, 0)
	assert_eq(memory.category_at(0, wall), MapMemory.WALL)
	model.set_terrain(wall, Terrain.OPEN)
	assert_eq(memory.category_at(0, wall), MapMemory.WALL, "snapshot: la mappa non sa del cambio")
	memory.reveal(model, c, 9)
	assert_eq(memory.category_at(0, wall), MapMemory.OPEN, "rivista: si aggiorna")


func test_packed_round_trip_is_identical() -> void:
	var model: WorldModel = _arena()
	var c: Vector2i = model.layout.spawn_cell
	var memory: MapMemory = MapMemory.new(model.level_count())
	memory.reveal(model, c, 9)
	memory.reveal(model, c + Vector2i(-4, 3), 9)
	model.set_level(1)
	memory.reveal(model, model.layout.spawn_cell, 9)
	var packed: Array[PackedByteArray] = memory.to_packed()
	assert_eq(packed.size(), 2, "una voce per livello")
	assert_eq(packed[0].size(), WorldParams.SECTION_CELLS.x * WorldParams.SECTION_CELLS.y / 4)
	var copy: MapMemory = MapMemory.from_packed(packed, 2)
	assert_true(copy != null)
	for z: int in 2:
		assert_eq(copy.known_count(z), memory.known_count(z), "celle note, livello %d" % z)
		assert_eq(
			copy.level_image(z).get_data(),
			memory.level_image(z).get_data(),
			"stessa immagine, livello %d" % z
		)
	assert_eq(copy.to_packed(), packed, "ri-serializzazione identica")
	# La stessa forma passa anche come Array non tipizzato (come arriva da un salvataggio).
	var untyped: Array = []
	untyped.assign(packed)
	assert_true(MapMemory.from_packed(untyped, 2) != null)


func test_hostile_data_is_rejected_without_errors() -> void:
	var good: Array[PackedByteArray] = MapMemory.new(2).to_packed()
	assert_eq(MapMemory.from_packed(null, 2), null, "null")
	assert_eq(MapMemory.from_packed(5, 2), null, "intero")
	assert_eq(MapMemory.from_packed("mappa", 2), null, "stringa")
	assert_eq(MapMemory.from_packed({"a": 1}, 2), null, "dizionario")
	assert_eq(MapMemory.from_packed([], 2), null, "vuoto")
	assert_eq(MapMemory.from_packed([good[0]], 2), null, "livelli mancanti")
	assert_eq(MapMemory.from_packed([good[0], good[1], good[0]], 2), null, "livelli in più")
	assert_eq(MapMemory.from_packed([good[0], "x"], 2), null, "voce di tipo errato")
	assert_eq(MapMemory.from_packed([good[0], [1, 2, 3]], 2), null, "array al posto dei byte")
	assert_eq(MapMemory.from_packed([good[0], PackedByteArray([1, 2])], 2), null, "troppo corto")
	assert_eq(
		MapMemory.from_packed([good[0], PackedInt32Array([1])], 2), null, "tipo packed errato"
	)
	var long: PackedByteArray = good[1].duplicate()
	long.append(0)
	assert_eq(MapMemory.from_packed([good[0], long], 2), null, "troppo lungo")
	assert_eq(MapMemory.from_packed(good, 0), null, "zero livelli")
	assert_eq(MapMemory.from_packed(good, 99), null, "troppi livelli")
	assert_true(MapMemory.from_packed(good, 2) != null, "la forma giusta passa")


func test_level_image_colors_reuse_and_incremental_update() -> void:
	var model: WorldModel = _arena()
	var c: Vector2i = model.layout.spawn_cell
	var memory: MapMemory = MapMemory.new(model.level_count())
	var image: Image = memory.level_image(0)
	assert_eq(image.get_size(), WorldParams.SECTION_CELLS, "un pixel per cella")
	assert_eq(image.get_format(), Image.FORMAT_RGBA8)
	assert_eq(image.get_pixel(c.x, c.y).a, 0.0, "sconosciuto trasparente")
	var before: int = memory.revision(0)
	memory.reveal(model, c, 9)
	assert_true(memory.revision(0) > before, "la revisione cresce")
	var again: Image = memory.level_image(0)
	assert_true(again == image, "la stessa Image viene riusata")
	assert_true(_close(again.get_pixel(c.x + 3, c.y), MapMemory.COLOR_WALL), "parete")
	assert_true(_close(again.get_pixel(c.x - 2, c.y), MapMemory.COLOR_OPEN), "aperto")
	assert_true(_close(again.get_pixel(c.x, c.y), MapMemory.COLOR_SPECIAL), "speciale")
	assert_eq(again.get_pixel(c.x + 5, c.y).a, 0.0, "dietro il muro resta trasparente")
	# Bordo tratteggiato: celle ignote accanto a una aperta, un pixel sì e uno no.
	var frontier: int = 0
	var adjacent: int = 0
	for y: int in range(c.y - 12, c.y + 13):
		for x: int in range(c.x - 12, c.x + 13):
			if _close(again.get_pixel(x, y), MapMemory.COLOR_FRONTIER):
				frontier += 1
				if _close(again.get_pixel(x + 1, y), MapMemory.COLOR_FRONTIER):
					adjacent += 1
	assert_true(frontier >= 5, "bordo tratteggiato presente: %d" % frontier)
	assert_eq(adjacent, 0, "mai due pixel di bordo contigui")
	memory.clear()
	assert_eq(memory.known_count(0), 0)
	assert_eq(memory.level_image(0).get_pixel(c.x - 2, c.y).a, 0.0, "clear svuota l'immagine")


func test_reveal_cost_is_small() -> void:
	var model: WorldModel = WorldModel.new()
	for key_y: int in WorldParams.SECTION_CHUNKS.y:
		for key_x: int in WorldParams.SECTION_CHUNKS.x:
			model.get_chunk(Vector2i(key_x, key_y))
	var memory: MapMemory = MapMemory.new(model.level_count())
	var c: Vector2i = model.layout.spawn_cell
	var total: int = 0
	var worst: int = 0
	var calls: int = 120
	for i: int in calls:
		var start: int = Time.get_ticks_usec()
		memory.reveal(model, c + Vector2i(i % 40 - 20, i / 40 * 3), MapMemory.DEFAULT_RADIUS)
		var elapsed: int = Time.get_ticks_usec() - start
		total += elapsed
		worst = maxi(worst, elapsed)
	print(
		(
			"MAP_REVEAL_COST media=%d us peggiore=%d us (raggio 9, %d chiamate)"
			% [total / calls, worst, calls]
		)
	)
	assert_true(total / calls < 4000, "costo medio %d us" % (total / calls))


func _close(a: Color, b: Color) -> bool:
	return (
		absf(a.r - b.r) < 0.01
		and absf(a.g - b.g) < 0.01
		and absf(a.b - b.b) < 0.01
		and absf(a.a - b.a) < 0.01
	)
