class_name Journal
extends RefCounted
## Registro della spedizione (GDD §5.19, infrastruttura investigativa non narrativa): ciò che
## il giocatore ha fatto e trovato, in forma di conteggi e luoghi visitati. Nessun testo di
## storia: i nomi dei luoghi sono etichette fisiche neutre (`UiStrings`). Solo dati.
## Si salva col mondo (campo facoltativo `journal`); un valore malformato riparte da zero.

const VERSION: int = 1
const MAX_COUNT: int = 100000
## Tipi di luogo (parte alta dell'identificativo).
const KIND_LANDMARK: int = 0
const KIND_SECRET: int = 1

## Numero della spedizione in corso (o della prossima, se si è alla stazione).
var expedition_no: int = 1
## True dopo aver lasciato la stazione, finché non si rientra o si muore.
var expedition_active: bool = false
## Minerale depositato alla stazione (scorta).
var stash_ore: int = 0
var returns: int = 0
var deepest_level: int = 0
var supports_made: int = 0
## Identificativi dei luoghi visitati (ordinati, senza duplicati).
var visited: PackedInt32Array = PackedInt32Array()
## Reperti raccolti: triple (livello, x, y).
var finds: PackedInt32Array = PackedInt32Array()


## Identificativo di un luogo: tipo, livello e indice nella lista dei luoghi del livello.
static func place_id(kind: int, level: int, index: int) -> int:
	return kind * 1000000 + level * 1000 + index


static func kind_of(place: int) -> int:
	return place / 1000000


static func level_of(place: int) -> int:
	return (place % 1000000) / 1000


## Registra il luogo come visitato. True se era nuovo.
func visit(place: int) -> bool:
	if has_visited(place):
		return false
	visited.append(place)
	visited.sort()
	return true


func has_visited(place: int) -> bool:
	return visited.has(place)


## Numero di luoghi visitati di un tipo.
func visited_count(kind: int) -> int:
	var total: int = 0
	for place: int in visited:
		if kind_of(place) == kind:
			total += 1
	return total


## Registra un reperto raccolto. True se era nuovo.
func add_find(level: int, cell: Vector2i) -> bool:
	for i: int in range(0, finds.size(), 3):
		if finds[i] == level and finds[i + 1] == cell.x and finds[i + 2] == cell.y:
			return false
	finds.append(level)
	finds.append(cell.x)
	finds.append(cell.y)
	return true


func find_count() -> int:
	return finds.size() / 3


## Cella e livello del reperto `index` (0-based).
func find_at(index: int) -> Dictionary:
	if index < 0 or index * 3 + 2 >= finds.size():
		return {}
	return {"level": finds[index * 3], "cell": Vector2i(finds[index * 3 + 1], finds[index * 3 + 2])}


## Deposita minerale nella scorta.
func bank_ore(amount: int) -> void:
	stash_ore = clampi(stash_ore + maxi(amount, 0), 0, MAX_COUNT)


## Spende minerale dalla scorta. False (nulla cambia) se non basta.
func spend_ore(amount: int) -> bool:
	if amount <= 0 or stash_ore < amount:
		return false
	stash_ore -= amount
	return true


func note_level(level: int) -> void:
	deepest_level = maxi(deepest_level, level)


## Forma serializzabile (tipi semplici).
func to_dict() -> Dictionary:
	return {
		"v": VERSION,
		"no": expedition_no,
		"active": expedition_active,
		"stash": stash_ore,
		"returns": returns,
		"deepest": deepest_level,
		"made": supports_made,
		"visited": visited,
		"finds": finds,
	}


## Ricostruisce il registro. Un dizionario assente o malformato dà un registro nuovo; singoli
## campi non validi tornano al valore iniziale (il mondo non viene mai scartato per questo).
static func from_dict(data: Dictionary) -> Journal:
	var journal: Journal = Journal.new()
	if data.is_empty() or not data.get("v") is int or int(data["v"]) != VERSION:
		return journal
	journal.expedition_no = _count(data.get("no"), 1, 1)
	journal.expedition_active = data.get("active") is bool and bool(data["active"])
	journal.stash_ore = _count(data.get("stash"), 0, 0)
	journal.returns = _count(data.get("returns"), 0, 0)
	journal.deepest_level = mini(_count(data.get("deepest"), 0, 0), 7)
	journal.supports_made = _count(data.get("made"), 0, 0)
	var places: Variant = data.get("visited")
	if places is PackedInt32Array:
		for place: int in places:
			if place >= 0 and place < 10000000:
				journal.visit(place)
	var raw_finds: Variant = data.get("finds")
	if raw_finds is PackedInt32Array and (raw_finds as PackedInt32Array).size() % 3 == 0:
		for i: int in range(0, (raw_finds as PackedInt32Array).size(), 3):
			var level: int = raw_finds[i]
			var cell: Vector2i = Vector2i(raw_finds[i + 1], raw_finds[i + 2])
			if level >= 0 and level < 8:
				journal.add_find(level, cell)
	return journal


static func _count(value: Variant, fallback: int, minimum: int) -> int:
	if value is int:
		return clampi(int(value), minimum, MAX_COUNT)
	return fallback
