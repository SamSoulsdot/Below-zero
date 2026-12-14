class_name Inventory
extends RefCounted
## Zaino del giocatore: peso in kg, capienza base (B-01), rallentamento (B-02).
##
## Una sola riga per tipo; quantità 0 = riga rimossa. Oltre il 125% della capienza
## non si può raccogliere altro. Tutto a stato esplicito, nessun RNG.

const BASE_CAPACITY_KG: float = 25.0
const HARD_LIMIT_RATIO: float = 1.25
const MIN_SPEED_FACTOR: float = 0.65
## Tolleranza numerica sui confronti di peso.
const EPSILON: float = 0.000001

var capacity_kg: float = BASE_CAPACITY_KG

## item → quantità (sempre > 0)
var _items: Dictionary[int, int] = {}


## Aggiunge fino a `quantity` unità; restituisce quelle effettivamente aggiunte.
func add(item: int, quantity: int) -> int:
	if quantity <= 0 or not ItemDefs.is_valid(item):
		return 0
	var added: int = 0
	var unit: float = ItemDefs.weight_of(item)
	var limit: float = capacity_kg * HARD_LIMIT_RATIO + EPSILON
	var weight: float = total_weight()
	while added < quantity and weight + unit <= limit:
		weight += unit
		added += 1
	if added > 0:
		_items[item] = count(item) + added
	return added


## Rimuove fino a `quantity` unità; restituisce quelle effettivamente rimosse.
func remove(item: int, quantity: int) -> int:
	if quantity <= 0:
		return 0
	var have: int = count(item)
	var removed: int = mini(have, quantity)
	if removed <= 0:
		return 0
	if have - removed <= 0:
		_items.erase(item)
	else:
		_items[item] = have - removed
	return removed


func count(item: int) -> int:
	return _items.get(item, 0)


func total_weight() -> float:
	var total: float = 0.0
	for item: int in _items:
		total += ItemDefs.weight_of(item) * _items[item]
	return total


## Peso / capienza (1.0 = zaino pieno al 100%).
func weight_ratio() -> float:
	return total_weight() / capacity_kg


## Moltiplicatore della velocità: 1.0 fino al 100%, lineare fino a 0,65 al 125%.
func speed_factor() -> float:
	var ratio: float = weight_ratio()
	if ratio <= 1.0:
		return 1.0
	var t: float = clampf((ratio - 1.0) / (HARD_LIMIT_RATIO - 1.0), 0.0, 1.0)
	return maxf(MIN_SPEED_FACTOR, lerpf(1.0, MIN_SPEED_FACTOR, t))


## Vero se almeno una unità di `item` entra ancora.
func can_pick(item: int) -> bool:
	if not ItemDefs.is_valid(item):
		return false
	var limit: float = capacity_kg * HARD_LIMIT_RATIO + EPSILON
	return total_weight() + ItemDefs.weight_of(item) <= limit


func is_empty() -> bool:
	return _items.is_empty()


## Copia del contenuto (item → quantità).
func contents() -> Dictionary:
	return _items.duplicate()


## Svuota lo zaino e restituisce il contenuto (usato alla morte).
func take_all() -> Dictionary:
	var out: Dictionary = _items.duplicate()
	_items.clear()
	return out


## Prende ciò che entra rispettando il 125%; restituisce il resto (item → quantità).
func absorb(other: Dictionary) -> Dictionary:
	var rest: Dictionary = {}
	var ids: Array = other.keys()
	ids.sort()
	for item: int in ids:
		var wanted: int = other[item]
		if wanted <= 0:
			continue
		var taken: int = add(item, wanted)
		if taken < wanted:
			rest[item] = wanted - taken
	return rest


## Forma canonica: coppie (item, quantità) in ordine di id crescente.
func to_packed() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var ids: Array = _items.keys()
	ids.sort()
	for item: int in ids:
		out.append(item)
		out.append(_items[item])
	return out


## Ricostruisce da `to_packed()`; null se i dati sono incoerenti.
static func from_packed(data: PackedInt32Array) -> Inventory:
	if data.size() % 2 != 0:
		return null
	var inv: Inventory = Inventory.new()
	var weight: float = 0.0
	for i: int in range(0, data.size(), 2):
		var item: int = data[i]
		var qty: int = data[i + 1]
		if not ItemDefs.is_valid(item) or qty < 0 or inv._items.has(item):
			return null
		if qty == 0:
			continue
		weight += ItemDefs.weight_of(item) * qty
		# Sanità: il doppio del limite è già impossibile da raggiungere in gioco.
		if weight > inv.capacity_kg * HARD_LIMIT_RATIO * 2.0:
			return null
		inv._items[item] = qty
	return inv
