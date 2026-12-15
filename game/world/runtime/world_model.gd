# gdlint: disable=max-public-methods
class_name WorldModel
extends RefCounted
## Il mondo come dato puro: seed, piano, disposizione, chunk generati e modifiche.
##
## Nessun nodo: si può usare e testare headless. Le viste (`ChunkManager`) leggono
## da qui. Il terreno di una cella è `generato ⊕ delta`; i chunk si generano alla
## prima richiesta e restano in cache.
##
## gen_version 2: un solo livello (layout «legacy»). gen_version 3: due livelli costruiti
## dal `WorldPlan` (TECHNICAL_DESIGN §7.6): coordinate comuni (x, y, z), un solo livello
## attivo, pozzo sulla stessa (x, y). gen_version 4: come la 3 più moduli ambientali, temi
## e oggetti di scena (`layout_of(z).modules`, `region_of_level`). Ogni livello ha layout,
## delta e cache di chunk propri; `set_level` cambia solo il livello attivo e non rigenera
## ciò che è in cache. Tutte le interrogazioni sulle celle operano sul livello attivo.

## Emesso per ogni modifica di una cella del livello attivo.
signal cell_changed(cell: Vector2i, terrain: int)
## Un oggetto interagibile ha cambiato stato (la vista ne ridisegna gli sprite e le luci).
signal decor_changed(cell: Vector2i, code: int)
## Emesso quando cambia il livello attivo.
signal level_changed(level: int)

## Raggio (Chebyshev, celle) della zona del pozzo: il pozzo è largo 3 celle.
const SHAFT_ZONE_RADIUS: int = 1

var world_seed: int
var gen_version: int
## Piano del mondo (null in gen 2).
var plan: WorldPlan
## Livello attivo.
var level: int = 0
## Layout del livello attivo.
var layout: WorldLayout
## Delta del livello attivo.
var deltas: DeltaStore = DeltaStore.new()

var _layouts: Array[WorldLayout] = []
var _regions: Array[RegionDef] = []
var _stores: Array[DeltaStore] = []
## Cache dei chunk per livello (il livello attivo usa `_chunks`, alias dell'elemento).
var _caches: Array[Dictionary] = []
var _chunks: Dictionary = {}


## `frozen_plan` è il piano salvato con la partita (gen 3 e 4): se manca viene generato da
## `seed_value`; se ha un seed diverso è un errore e il piano viene rigenerato.
func _init(
	seed_value: int = WorldParams.DEFAULT_SEED,
	gen: int = WorldParams.GEN_VERSION,
	frozen_plan: WorldPlan = null
) -> void:
	world_seed = seed_value & Rng.MASK32
	gen_version = gen
	if not WorldParams.is_supported_gen(gen):
		push_error(
			(
				"WorldModel: gen_version %d non supportata, uso la %d"
				% [gen, WorldParams.LEGACY_GEN_VERSION]
			)
		)
		gen_version = WorldParams.LEGACY_GEN_VERSION
	if gen_version == WorldParams.LEGACY_GEN_VERSION:
		_layouts.append(WorldLayout.new(world_seed))
	else:
		plan = frozen_plan
		if plan != null and not plan_matches_seed(plan, world_seed):
			push_error(
				"WorldModel: il piano ha un seed diverso (%d), lo rigenero" % plan.world_seed
			)
			plan = null
		if plan == null:
			plan = WorldPlan.generate(world_seed)
		for z: int in WorldPlan.LEVEL_COUNT:
			_layouts.append(WorldLayout.from_plan(plan, z, gen_version))
	for z: int in _layouts.size():
		_regions.append(RegionDef.for_level(z))
		_stores.append(DeltaStore.new())
		_caches.append({})
	layout = _layouts[0]
	deltas = _stores[0]
	_chunks = _caches[0]


## True se `candidate` è il piano di `seed_value` (stesso seed a 32 bit).
static func plan_matches_seed(candidate: WorldPlan, seed_value: int) -> bool:
	return candidate != null and candidate.world_seed == (seed_value & Rng.MASK32)


## Numero di livelli: 1 (gen 2) o 2 (gen 3 e 4).
func level_count() -> int:
	return _layouts.size()


## Layout del livello `z` (null se non esiste).
func layout_of(z: int) -> WorldLayout:
	if z < 0 or z >= _layouts.size():
		return null
	return _layouts[z]


## Regione (identità visiva: id, nome, colore ambiente) del livello `z` (null se non esiste).
func region_of_level(z: int) -> RegionDef:
	if z < 0 or z >= _regions.size():
		return null
	return _regions[z]


## Delta del livello `z` (null se non esiste).
func deltas_of(z: int) -> DeltaStore:
	if z < 0 or z >= _stores.size():
		return null
	if z == level:
		return deltas
	return _stores[z]


## Cambia il livello attivo: i dati dell'altro livello restano in cache. Emette
## `level_changed` solo se il livello cambia davvero.
func set_level(z: int) -> void:
	if z < 0 or z >= _layouts.size():
		push_warning("WorldModel.set_level: livello %d inesistente, ignorato" % z)
		return
	if z == level:
		return
	_stores[level] = deltas
	_caches[level] = _chunks
	level = z
	layout = _layouts[z]
	deltas = _stores[z]
	_chunks = _caches[z]
	level_changed.emit(z)


## True se il livello attivo ha un pozzo.
func has_shaft() -> bool:
	return layout.has_shaft()


## Cella del pozzo sul livello attivo (`WorldLayout.NO_SHAFT` se assente).
func shaft_cell() -> Vector2i:
	return layout.shaft_cell


## Centro della cella del pozzo, in pixel (`Vector2.ZERO` se assente).
func shaft_position() -> Vector2:
	if not layout.has_shaft():
		return Vector2.ZERO
	return WorldParams.cell_center(layout.shaft_cell)


## Livello raggiunto dal pozzo del livello attivo (-1 se nessuno).
func other_level() -> int:
	if plan == null or not layout.has_shaft():
		return -1
	var edge: PlanEdge = plan.shaft_edge()
	if edge == null:
		return -1
	var a: PlanNode = plan.node_at(edge.a)
	var b: PlanNode = plan.node_at(edge.b)
	if a == null or b == null:
		return -1
	if a.level == level:
		return b.level
	if b.level == level:
		return a.level
	return -1


## True se la cella è entro `SHAFT_ZONE_RADIUS` (Chebyshev) dal pozzo del livello attivo.
func is_shaft_zone(cell: Vector2i) -> bool:
	if not layout.has_shaft():
		return false
	var d: Vector2i = cell - layout.shaft_cell
	return maxi(absi(d.x), absi(d.y)) <= SHAFT_ZONE_RADIUS


## Partenza del livello 0 (la stazione), qualunque sia il livello attivo: punto di respawn.
func station_position() -> Vector2:
	return WorldParams.cell_center(_layouts[0].spawn_cell)


## Sostituisce i delta di tutti i livelli (uno per livello) e svuota le cache. False, senza
## modificare nulla, se il numero di store non coincide con `level_count()`.
func load_level_deltas(stores: Array[DeltaStore]) -> bool:
	if stores.size() != _layouts.size():
		return false
	for store: DeltaStore in stores:
		if store == null:
			return false
	_stores.clear()
	for store: DeltaStore in stores:
		_stores.append(store)
	deltas = _stores[level]
	for z: int in _caches.size():
		_caches[z] = {}
	_chunks = _caches[level]
	return true


## True se un qualunque livello ha modifiche non salvate.
func is_dirty() -> bool:
	for z: int in _stores.size():
		if deltas_of(z).is_dirty():
			return true
	return false


## Segna come salvate le modifiche di tutti i livelli.
func mark_clean() -> void:
	for z: int in _stores.size():
		deltas_of(z).mark_clean()


## Chunk `key` con le modifiche applicate (generato e messo in cache se serve).
func get_chunk(key: Vector2i) -> ChunkData:
	if _chunks.has(key):
		return _chunks[key]
	var data: ChunkData = ChunkGenerator.generate(layout, key)
	var changes: Dictionary = deltas.changes_for(key)
	for index: int in changes:
		data.terrain[index] = changes[index]
	var deposit_changes: Dictionary = deltas.deposit_changes_for(key)
	for index: int in deposit_changes:
		data.deposit[index] = deposit_changes[index]
	var decor_changes: Dictionary = deltas.decor_changes_for(key)
	for index: int in decor_changes:
		# Solo un oggetto generato può passare alla sua variante usata (difesa da salvataggi
		# alterati: un codice qualsiasi non crea lampade-rifugio in celle arbitrarie).
		var base: int = data.decor[index]
		if ChunkData.is_object(base) and int(decor_changes[index]) == ChunkData.used_variant(base):
			data.decor[index] = decor_changes[index]
	_chunks[key] = data
	return data


## Terreno della cella (roccia di confine fuori dalla sezione).
func terrain_at(cell: Vector2i) -> int:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return Terrain.BEDROCK
	return get_chunk(key).terrain[WorldParams.local_index(cell)]


func is_solid(cell: Vector2i) -> bool:
	return Terrain.is_solid(terrain_at(cell))


## Decorazione della cella del livello attivo (0 se nessuna). Il chunk si genera se serve.
func decor_at(cell: Vector2i) -> int:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return ChunkData.DECOR_NONE
	return get_chunk(key).decor[WorldParams.local_index(cell)]


## Oggetto interagibile non ancora usato nella cella (0 se nessuno).
func object_at(cell: Vector2i) -> int:
	var code: int = decor_at(cell)
	return code if ChunkData.is_object(code) else ChunkData.DECOR_NONE


## Segna come usato l'oggetto della cella: il codice diventa la variante «usata» (persistente
## nel delta del livello attivo). False se la cella non contiene un oggetto.
func use_object(cell: Vector2i) -> bool:
	var code: int = object_at(cell)
	if code == ChunkData.DECOR_NONE or code == ChunkData.DECOR_TERMINAL:
		return false
	var used: int = ChunkData.used_variant(code)
	get_chunk(WorldParams.chunk_of(cell)).decor[WorldParams.local_index(cell)] = used
	deltas.record_decor(cell, used)
	decor_changed.emit(cell, used)
	return true


## Celle del livello attivo con una lampada di servizio accesa (rifugi) nei chunk caricati.
## Le lampade accese sono quelle con codice `DECOR_SERVICE_LAMP` usato.
func lit_lamp_cells(level_index: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lit: int = ChunkData.used_variant(ChunkData.DECOR_SERVICE_LAMP)
	var store: DeltaStore = deltas_of(level_index)
	for key: Vector2i in store.decor_chunks():
		var changes: Dictionary = store.decor_changes_for(key)
		for index: int in changes:
			if int(changes[index]) != lit:
				continue
			var cell: Vector2i = WorldParams.cell_from_chunk_index(key, index)
			# Sul livello attivo conta solo ciò che il chunk mostra davvero (dati alterati scartati).
			if level_index == level and decor_at(cell) != lit:
				continue
			out.append(cell)
	return out


## Giacimento della cella: 0 nessuno, colpi rimasti, o `ChunkData.DEPOSIT_EXHAUSTED`.
func deposit_at(cell: Vector2i) -> int:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return ChunkData.DEPOSIT_NONE
	return get_chunk(key).deposit[WorldParams.local_index(cell)]


## True se la cella contiene un giacimento ancora sfruttabile (non esaurito).
func has_intact_deposit(cell: Vector2i) -> bool:
	var value: int = deposit_at(cell)
	return value > ChunkData.DEPOSIT_NONE and value <= ChunkData.DEPOSIT_MAX_HITS


## Imposta lo stato del giacimento (colpi rimasti o esaurito) e lo registra nel delta.
func set_deposit(cell: Vector2i, value: int) -> void:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return
	get_chunk(key).deposit[WorldParams.local_index(cell)] = value
	deltas.record_deposit(cell, value)
	cell_changed.emit(cell, terrain_at(cell))


## True se la cella è in geologia fragile (rischio di crollo).
func is_fragile(cell: Vector2i) -> bool:
	return FragileZones.is_fragile(layout, cell)


## Scava una cella di roccia diggabile: diventa detriti, registra il delta. False se non scavabile.
func dig(cell: Vector2i) -> bool:
	if not Terrain.is_diggable(terrain_at(cell)):
		return false
	set_terrain(cell, Terrain.RUBBLE)
	return true


## Imposta il terreno di una cella e registra la differenza (per salvataggi e viste).
func set_terrain(cell: Vector2i, terrain: int) -> void:
	var key: Vector2i = WorldParams.chunk_of(cell)
	if not WorldParams.chunk_in_section(key):
		return
	get_chunk(key).terrain[WorldParams.local_index(cell)] = terrain
	deltas.record(cell, terrain)
	cell_changed.emit(cell, terrain)


## Sostituisce lo store delle modifiche del livello attivo (caricamento) e ne scarta i
## chunk in cache.
func load_deltas(store: DeltaStore) -> void:
	deltas = store
	_stores[level] = store
	_chunks.clear()


## Posizione di partenza del livello attivo (piedi), in pixel.
func spawn_position() -> Vector2:
	return WorldParams.cell_center(layout.spawn_cell)
