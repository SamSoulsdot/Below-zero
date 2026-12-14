extends TestCase
## Zaino: capienza 25 kg (B-01), rallentamento 100%-125% (B-02).

var _inv: Inventory


func before_each() -> void:
	_inv = Inventory.new()


func test_capacity_and_weights() -> void:
	assert_eq(_inv.capacity_kg, 25.0)
	assert_eq(_inv.add(ItemDefs.ORE, 10), 10)
	assert_almost_eq(_inv.total_weight(), 5.0)
	assert_eq(_inv.add(ItemDefs.SUPPORT, 2), 2)
	assert_almost_eq(_inv.total_weight(), 7.0)
	assert_almost_eq(_inv.weight_ratio(), 0.28)


func test_speed_factor_is_one_up_to_100_percent() -> void:
	_inv.add(ItemDefs.ORE, 50)
	assert_almost_eq(_inv.weight_ratio(), 1.0)
	assert_eq(_inv.speed_factor(), 1.0)


func test_speed_factor_linear_between_100_and_125_percent() -> void:
	_inv.add(ItemDefs.ORE, 56)
	assert_almost_eq(_inv.weight_ratio(), 1.12)
	assert_almost_eq(_inv.speed_factor(), 1.0 - 0.35 * 0.48, 0.0001)
	var other: Inventory = Inventory.new()
	other.add(ItemDefs.ORE, 50)
	other.add(ItemDefs.SUPPORT, 3)
	other.remove(ItemDefs.SUPPORT, 1)
	assert_almost_eq(other.weight_ratio(), 1.08)
	assert_almost_eq(other.speed_factor(), 1.0 - 0.35 * 0.32, 0.0001)


func test_speed_factor_at_hard_limit_is_0_65_and_never_below() -> void:
	var added: int = _inv.add(ItemDefs.ORE, 1000)
	assert_eq(added, 62, "31 kg = 124%: la 63ª unità sforerebbe il 125%")
	var other: Inventory = Inventory.new()
	other.add(ItemDefs.ORE, 60)
	other.add(ItemDefs.SUPPORT, 1)
	assert_almost_eq(other.total_weight(), 31.0)
	assert_almost_eq(other.speed_factor(), 0.65 + 0.35 * 0.04, 0.0001)
	var tight: Inventory = Inventory.new()
	tight.capacity_kg = 24.0
	tight.add(ItemDefs.ORE, 54)
	assert_almost_eq(tight.weight_ratio(), 1.125)
	assert_almost_eq(tight.speed_factor(), 0.825, 0.0001, "112,5%")
	tight.add(ItemDefs.ORE, 6)
	assert_almost_eq(tight.weight_ratio(), 1.25)
	assert_almost_eq(tight.speed_factor(), 0.65, 0.0001, "125%")
	var beyond: Inventory = Inventory.from_packed(PackedInt32Array([ItemDefs.SUPPORT, 40]))
	assert_eq(beyond.speed_factor(), 0.65, "valore minimo anche oltre il limite")


func test_exactly_125_percent_is_allowed_and_beyond_is_not() -> void:
	_inv.capacity_kg = 24.0
	assert_eq(_inv.add(ItemDefs.SUPPORT, 100), 30, "30 kg = 125% esatto")
	assert_eq(_inv.add(ItemDefs.ORE, 1), 0, "30,5 kg > 125%")
	assert_false(_inv.can_pick(ItemDefs.ORE))
	_inv.remove(ItemDefs.SUPPORT, 1)
	assert_true(_inv.can_pick(ItemDefs.ORE))
	assert_eq(_inv.add(ItemDefs.ORE, 5), 2, "29 + 0,5 + 0,5 = 30; il terzo no")
	assert_eq(_inv.add(ItemDefs.ORE, 1), 0)


func test_invalid_items_and_quantities() -> void:
	assert_eq(_inv.add(99, 5), 0)
	assert_eq(_inv.add(ItemDefs.ORE, 0), 0)
	assert_eq(_inv.add(ItemDefs.ORE, -3), 0)
	assert_eq(_inv.remove(ItemDefs.ORE, 3), 0)
	assert_false(_inv.can_pick(99))
	assert_true(_inv.is_empty())


func test_remove_and_one_row_per_type() -> void:
	_inv.add(ItemDefs.ORE, 4)
	_inv.add(ItemDefs.ORE, 3)
	assert_eq(_inv.contents().size(), 1, "una sola riga")
	assert_eq(_inv.count(ItemDefs.ORE), 7)
	assert_eq(_inv.remove(ItemDefs.ORE, 100), 7, "rimuove al massimo ciò che c'è")
	assert_true(_inv.is_empty())
	assert_eq(_inv.contents().size(), 0, "quantità 0: riga rimossa")


func test_contents_is_a_copy() -> void:
	_inv.add(ItemDefs.ORE, 2)
	var copy: Dictionary = _inv.contents()
	copy[ItemDefs.ORE] = 99
	assert_eq(_inv.count(ItemDefs.ORE), 2)


func test_take_all_empties_the_backpack() -> void:
	_inv.add(ItemDefs.ORE, 6)
	_inv.add(ItemDefs.SUPPORT, 2)
	var taken: Dictionary = _inv.take_all()
	assert_eq(taken, {ItemDefs.ORE: 6, ItemDefs.SUPPORT: 2})
	assert_true(_inv.is_empty())
	assert_eq(_inv.total_weight(), 0.0)


func test_absorb_takes_what_fits_and_returns_the_rest() -> void:
	_inv.add(ItemDefs.SUPPORT, 28)
	var rest: Dictionary = _inv.absorb({ItemDefs.ORE: 10, ItemDefs.SUPPORT: 5})
	assert_eq(_inv.count(ItemDefs.ORE), 6, "28 kg + 3 kg = 31 kg (ore per primo, per id)")
	assert_eq(rest.get(ItemDefs.ORE, 0), 4)
	assert_eq(rest.get(ItemDefs.SUPPORT, 0), 5)
	assert_eq(_inv.count(ItemDefs.SUPPORT), 28)
	assert_true(_inv.total_weight() <= 31.25 + 0.0001)
	var empty_inv: Inventory = Inventory.new()
	assert_eq(empty_inv.absorb({ItemDefs.ORE: 4}), {}, "tutto assorbito: resto vuoto")
	assert_eq(empty_inv.count(ItemDefs.ORE), 4)


func test_packed_round_trip_and_canonical_order() -> void:
	_inv.add(ItemDefs.SUPPORT, 3)
	_inv.add(ItemDefs.ORE, 7)
	var packed: PackedInt32Array = _inv.to_packed()
	assert_eq(packed, PackedInt32Array([ItemDefs.ORE, 7, ItemDefs.SUPPORT, 3]), "ordine per id")
	var copy: Inventory = Inventory.from_packed(packed)
	assert_ne(copy, null)
	assert_eq(copy.to_packed(), packed)
	assert_eq(copy.count(ItemDefs.ORE), 7)
	assert_eq(Inventory.from_packed(PackedInt32Array()).is_empty(), true)


func test_from_packed_rejects_inconsistent_data() -> void:
	assert_eq(Inventory.from_packed(PackedInt32Array([1])), null, "lunghezza dispari")
	assert_eq(Inventory.from_packed(PackedInt32Array([77, 3])), null, "item sconosciuto")
	assert_eq(Inventory.from_packed(PackedInt32Array([1, -2])), null, "quantità negativa")
	assert_eq(Inventory.from_packed(PackedInt32Array([1, 2, 1, 3])), null, "riga duplicata")
	assert_eq(Inventory.from_packed(PackedInt32Array([1, 1000])), null, "peso assurdo")
	var zero: Inventory = Inventory.from_packed(PackedInt32Array([1, 0]))
	assert_true(zero.is_empty(), "quantità 0: riga assente")


func test_item_defs() -> void:
	assert_true(ItemDefs.is_valid(ItemDefs.ORE))
	assert_false(ItemDefs.is_valid(0))
	assert_eq(ItemDefs.name_key(ItemDefs.ORE), &"item.ore")
	assert_true(ItemDefs.is_material(ItemDefs.ORE))
	assert_false(ItemDefs.is_material(ItemDefs.SUPPORT), "il puntello è consumabile")
	assert_eq(ItemDefs.weight_of(ItemDefs.ORE), 0.5)
	assert_eq(ItemDefs.weight_of(ItemDefs.SUPPORT), 1.0)
