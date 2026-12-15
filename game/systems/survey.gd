class_name Survey
extends RefCounted
## Rilevamenti dalla stazione e luoghi del mondo (infrastruttura di esplorazione, GDD §3.2):
## per ogni cavità «rilevata» la direzione e la distanza dalla stazione e il livello; cosa
## contenga resta ignoto finché non la si raggiunge. Funzioni pure sui dati del modello.

## Raggio (celle, Chebyshev) dal centro di un luogo entro cui lo si considera raggiunto.
const REACH_CELLS: int = 4
const DIRECTIONS: int = 8


## Luoghi (landmark) del livello `level`: `[{id, level, center, module_id}]`, in ordine stabile.
static func landmarks(model: WorldModel, level: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var layout: WorldLayout = model.layout_of(level)
	if layout == null:
		return out
	var index: int = 0
	for placement: ModulePlacement in layout.modules:
		if placement.def.role == ModuleDef.ROLE_LANDMARK:
			(
				out
				. append(
					{
						"id": Journal.place_id(Journal.KIND_LANDMARK, level, index),
						"level": level,
						"center": placement.center_cell(),
						"module_id": placement.module_id,
					}
				)
			)
		index += 1
	return out


## Tutte le cavità rilevate, ordinate per livello e distanza dalla stazione.
## Ogni voce: `{id, level, bearing (0 = nord, senso orario, 0..7), meters, name_key, visited}`.
static func entries(model: WorldModel, journal: Journal) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var station: Vector2i = model.layout_of(0).spawn_cell
	for z: int in model.level_count():
		for place: Dictionary in landmarks(model, z):
			var delta: Vector2i = (place["center"] as Vector2i) - station
			(
				out
				. append(
					{
						"id": place["id"],
						"level": z,
						"bearing": bearing_of(delta),
						"meters": roundi(float(delta.length()) / 10.0) * 10,
						"name_key": StringName("poi." + String(place["module_id"])),
						"visited": journal.has_visited(place["id"] as int),
					}
				)
			)
	out.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			if a["level"] != b["level"]:
				return a["level"] < b["level"]
			return a["meters"] < b["meters"]
	)
	return out


## Direzione (0 = nord, 2 = est, 4 = sud, 6 = ovest; senso orario) di uno spostamento in celle.
static func bearing_of(delta: Vector2i) -> int:
	var angle: float = atan2(float(delta.x), -float(delta.y))
	return posmod(roundi(angle / (TAU / float(DIRECTIONS))), DIRECTIONS)


## Il luogo del livello attivo in cui si trova `cell` (vuoto se in nessuno).
static func place_at(model: WorldModel, cell: Vector2i) -> Dictionary:
	for place: Dictionary in landmarks(model, model.level):
		var center: Vector2i = place["center"]
		if maxi(absi(cell.x - center.x), absi(cell.y - center.y)) <= REACH_CELLS:
			return place
	return {}


## Il nascondiglio del livello attivo la cui tasca contiene `cell` (identificativo e centro;
## vuoto se la cella non è in una tasca). Si trova scavando: non compare nei rilevamenti.
static func secret_at(model: WorldModel, cell: Vector2i) -> Dictionary:
	var layout: WorldLayout = model.layout_of(model.level)
	if layout == null:
		return {}
	for index: int in layout.secrets.size():
		var site: SecretSite = layout.secrets[index]
		if site.has_interior_cell(cell):
			return {
				"id": Journal.place_id(Journal.KIND_SECRET, model.level, index),
				"center": site.center(),
			}
	return {}
