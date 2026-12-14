extends TestCase
## Zaini lasciati (C-18) e collocazione sicura.

const ORE: int = ItemDefs.ORE
const SUPPORT: int = ItemDefs.SUPPORT

var _store: BackpackStore


func before_each() -> void:
	_store = BackpackStore.new()


func test_drops_are_never_merged() -> void:
	var cell: Vector2i = Vector2i(10, 10)
	var a: int = _store.drop(cell, {ORE: 3})
	var b: int = _store.drop(cell, {ORE: 4})
	assert_ne(a, b)
	assert_eq(_store.count(), 2, "due morti, due zaini nella stessa cella")
	assert_eq(_store.get_contents(a), {ORE: 3})
	assert_eq(_store.get_contents(b), {ORE: 4})
	assert_eq(_store.order_of(b), _store.order_of(a) + 1, "numero d'ordine di morte")
	assert_eq(_store.at(cell), a, "at restituisce il più vecchio")


func test_at_remove_and_ids() -> void:
	var a: int = _store.drop(Vector2i(1, 2), {ORE: 1})
	var b: int = _store.drop(Vector2i(5, 6), {SUPPORT: 2})
	assert_eq(_store.at(Vector2i(5, 6)), b)
	assert_eq(_store.at(Vector2i(9, 9)), -1)
	assert_eq(_store.cell_of(a), Vector2i(1, 2))
	assert_eq(_store.ids(), [a, b] as Array[int])
	_store.remove(a)
	assert_eq(_store.at(Vector2i(1, 2)), -1)
	assert_eq(_store.ids(), [b] as Array[int])
	var c: int = _store.drop(Vector2i(1, 2), {ORE: 1})
	assert_true(c > b, "gli id non si riusano")


func test_empty_contents_remove_the_backpack() -> void:
	assert_eq(_store.drop(Vector2i(3, 3), {}), -1, "nessuno zaino vuoto")
	assert_eq(_store.drop(Vector2i(3, 3), {ORE: 0}), -1)
	var id: int = _store.drop(Vector2i(3, 3), {ORE: 5, SUPPORT: 1})
	_store.set_contents(id, {ORE: 2})
	assert_eq(_store.get_contents(id), {ORE: 2})
	_store.set_contents(id, {})
	assert_eq(_store.count(), 0, "contenuto vuoto: zaino rimosso")
	assert_eq(_store.get_contents(id), {})


func test_dirty_flag() -> void:
	assert_false(_store.is_dirty())
	var id: int = _store.drop(Vector2i(0, 0), {ORE: 1})
	assert_true(_store.is_dirty())
	_store.mark_clean()
	_store.remove(999)
	assert_false(_store.is_dirty(), "rimuovere un id inesistente non sporca")
	_store.remove(id)
	assert_true(_store.is_dirty())


func test_packed_round_trip_is_canonical() -> void:
	var a: int = _store.drop(Vector2i(4, 8), {SUPPORT: 2, ORE: 9})
	_store.drop(Vector2i(70, 150), {ORE: 1})
	_store.remove(a)
	_store.drop(Vector2i(4, 8), {ORE: 7})
	var packed: PackedInt32Array = _store.to_packed()
	var copy: BackpackStore = BackpackStore.from_packed(packed)
	assert_ne(copy, null)
	assert_eq(copy.to_packed(), packed)
	assert_eq(copy.ids(), _store.ids())
	for id: int in _store.ids():
		assert_eq(copy.get_contents(id), _store.get_contents(id))
		assert_eq(copy.cell_of(id), _store.cell_of(id))
		assert_eq(copy.order_of(id), _store.order_of(id))
	var next_a: int = _store.drop(Vector2i(0, 0), {ORE: 1})
	var next_b: int = copy.drop(Vector2i(0, 0), {ORE: 1})
	assert_eq(next_a, next_b, "i contatori sopravvivono al salvataggio")
	var empty: BackpackStore = BackpackStore.from_packed(BackpackStore.new().to_packed())
	assert_eq(empty.count(), 0)


func test_from_packed_rejects_inconsistent_data() -> void:
	_store.drop(Vector2i(4, 8), {ORE: 3, SUPPORT: 1})
	_store.drop(Vector2i(5, 9), {ORE: 1})
	var good: PackedInt32Array = _store.to_packed()
	assert_ne(BackpackStore.from_packed(good), null)
	assert_eq(BackpackStore.from_packed(PackedInt32Array()), null, "vuoto")
	assert_eq(BackpackStore.from_packed(good.slice(0, good.size() - 1)), null, "troncato")
	var extra: PackedInt32Array = good.duplicate()
	extra.append(0)
	assert_eq(BackpackStore.from_packed(extra), null, "dati in eccesso")
	var bad_item: PackedInt32Array = good.duplicate()
	bad_item[8] = 77
	assert_eq(BackpackStore.from_packed(bad_item), null, "item sconosciuto")
	var bad_qty: PackedInt32Array = good.duplicate()
	bad_qty[9] = 0
	assert_eq(BackpackStore.from_packed(bad_qty), null, "quantità zero")
	var bad_count: PackedInt32Array = good.duplicate()
	bad_count[2] = 3
	assert_eq(BackpackStore.from_packed(bad_count), null, "numero di zaini errato")
	var dup_id: PackedInt32Array = good.duplicate()
	dup_id[12] = 1
	assert_eq(BackpackStore.from_packed(dup_id), null, "id duplicato o non crescente")
	var bad_next: PackedInt32Array = good.duplicate()
	bad_next[0] = 1
	assert_eq(BackpackStore.from_packed(bad_next), null, "contatore incoerente")


func test_nearest_safe_cell_is_always_open_and_reachable() -> void:
	var world: WorldModel = WorldModel.new(WorldParams.DEFAULT_SEED)
	var mask: PackedByteArray = BackpackPlacer.reachable_from_spawn(world)
	var width: int = WorldParams.SECTION_CELLS.x
	var height: int = WorldParams.SECTION_CELLS.y
	assert_eq(mask[world.layout.spawn_cell.y * width + world.layout.spawn_cell.x], 1)
	var solid_inputs: int = 0
	var fallbacks: int = 0
	var spawn: Vector2i = world.layout.spawn_cell
	var first_results: Array[Vector2i] = []
	for i: int in 1000:
		var cell: Vector2i = Vector2i(Rng.hash2(4242, i, 1) % width, Rng.hash2(4242, i, 2) % height)
		if i % 10 == 0:
			cell = Vector2i(0 if i % 20 == 0 else width - 1, cell.y)  # bordo
		if world.is_solid(cell):
			solid_inputs += 1
		var result: Vector2i = BackpackPlacer.nearest_safe_cell(world, cell, 24, mask)
		if result == spawn:
			fallbacks += 1
		var in_section: bool = result.x >= 0 and result.y >= 0 and result.x < width
		in_section = in_section and result.y < height
		var open: bool = in_section and not world.is_solid(result)
		var linked: bool = in_section and mask[result.y * width + result.x] == 1
		if not (open and linked):
			fail(
				(
					"cella %s -> %s non sicura (aperta=%s, raggiungibile=%s)"
					% [cell, result, open, linked]
				)
			)
			return
		if i < 40:
			first_results.append(result)
	assert_true(solid_inputs > 100, "il campione include molte celle in roccia")
	assert_true(fallbacks < 1000, "non sempre il ripiego")
	for i: int in 40:
		var cell: Vector2i = Vector2i(Rng.hash2(4242, i, 1) % width, Rng.hash2(4242, i, 2) % height)
		if i % 10 == 0:
			cell = Vector2i(0 if i % 20 == 0 else width - 1, cell.y)
		assert_eq(BackpackPlacer.nearest_safe_cell(world, cell, 24, mask), first_results[i])


func test_open_cell_returns_itself_and_rock_returns_nearest() -> void:
	var world: WorldModel = WorldModel.new(WorldParams.DEFAULT_SEED)
	var spawn: Vector2i = world.layout.spawn_cell
	assert_eq(BackpackPlacer.nearest_safe_cell(world, spawn), spawn, "senza maschera passata")
	var mask: PackedByteArray = BackpackPlacer.reachable_from_spawn(world)
	assert_eq(BackpackPlacer.nearest_safe_cell(world, Vector2i(0, 0), 24, mask), spawn, "ripiego")
	assert_eq(BackpackPlacer.nearest_safe_cell(world, Vector2i(-50, -50), 3, mask), spawn)
	var rock: Vector2i = spawn + Vector2i(0, 40)
	var found: Vector2i = BackpackPlacer.nearest_safe_cell(world, rock, 60, mask)
	assert_false(world.is_solid(found))
	var dist: int = absi(found.x - rock.x) + absi(found.y - rock.y)
	for d: int in dist:
		for dy: int in range(-d, d + 1):
			var rest: int = d - absi(dy)
			for dx: int in [-rest, rest]:
				var c: Vector2i = rock + Vector2i(dx, dy)
				var ok: bool = c.x >= 0 and c.y >= 0 and c.x < 128 and c.y < 192
				if ok and mask[c.y * 128 + c.x] == 1:
					fail("esiste una cella più vicina: %s" % c)
					return
	assert_true(dist <= 60)
