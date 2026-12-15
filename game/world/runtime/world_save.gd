class_name WorldSave
extends RefCounted
## Salvataggio atomico del mondo modificato (TECHNICAL_DESIGN §16).
##
## Procedura: scrive `path.tmp`, sposta l'eventuale `path` in `path.bak`, rinomina
## `path.tmp` in `path`. Un file con checksum errato o troncato non viene usato:
## il caricamento ricade su `path.bak`. Nessuna dipendenza da nodi o dalla rete.

const MAGIC: String = "BZW1"
## Formato corrente (multi-livello, gen 3 e 4).
const FORMAT_VERSION: int = 3
## Formato a un livello (gen 2), ancora leggibile e scrivibile da `save`.
const LEGACY_FORMAT_VERSION: int = 2
## Generatori: 2 = mondo a un livello, 3 = due livelli dal WorldPlan, 4 = come il 3 con
## moduli autoriali, temi e oggetti di scena. Per il salvataggio 3 e 4 sono identici
## (piano congelato + livelli): cambia solo il generatore dei chunk.
const GEN_LEGACY: int = 2
const GEN_LEVELS: int = 3
const CHECKSUM_BYTES: int = 32
const PREV_SUFFIX: String = ".prev"
## Numero massimo di archivi di spedizioni precedenti (mai sovrascritti).
const MAX_ARCHIVES: int = 99
const _SUFFIXES: Array[String] = ["", ".bak", ".tmp"]


## Scrive il salvataggio a un livello: ESATTAMENTE il formato 2 / gen 2.
## Restituisce `OK` o l'errore di Godot.
static func save(
	path: String,
	world_seed: int,
	deltas: DeltaStore,
	player_position: Vector2,
	state: PlayerState = null,
	creature_state: Dictionary = {},
) -> Error:
	var snapshot: PlayerState = state if state != null else PlayerState.new()
	var payload: Dictionary = {
		"magic": MAGIC,
		"format": LEGACY_FORMAT_VERSION,
		"gen_version": GEN_LEGACY,
		"seed": world_seed,
		"delta": deltas.to_packed(),
		"deposits": deltas.deposits_to_packed(),
		"player": player_position,
		"stats": snapshot.stats.to_dict(),
		"inventory": snapshot.inventory.to_packed(),
		"backpacks": snapshot.backpacks.to_packed(),
		"supports": snapshot.supports,
		# Facoltativo (aggiunto senza cambiare formato): assente nei salvataggi precedenti.
		"creature": creature_state,
	}
	return _write_atomic(path, payload)


## Scrive il salvataggio multi-livello (formato 3). `stores` ha un DeltaStore per livello
## (1 per gen 2, 2 per gen 3), `level` è il livello attivo e `plan` il piano congelato
## (obbligatorio in gen 3, ignorato in gen 2). `extras` porta i campi facoltativi `map`
## (memoria della mappa, Array) e `journal` (registro, Dictionary).
## `ERR_INVALID_PARAMETER` se incoerenti.
static func save_levels(
	path: String,
	world_seed: int,
	gen_version: int,
	plan: WorldPlan,
	level: int,
	stores: Array[DeltaStore],
	player_position: Vector2,
	state: PlayerState = null,
	creature_state: Dictionary = {},
	extras: Dictionary = {},
) -> Error:
	var expected: int = _expected_levels(gen_version)
	if expected == 0 or stores.size() != expected or level < 0 or level >= expected:
		return ERR_INVALID_PARAMETER
	if _has_plan(gen_version) and plan == null:
		return ERR_INVALID_PARAMETER
	var snapshot: PlayerState = state if state != null else PlayerState.new()
	var level_list: Array = []
	for store: DeltaStore in stores:
		(
			level_list
			. append(
				{
					"delta": store.to_packed(),
					"deposits": store.deposits_to_packed(),
					# Facoltativo: stato degli oggetti usati (assente nei salvataggi precedenti).
					"decor": store.decor_to_packed(),
				}
			)
		)
	var payload: Dictionary = {
		"magic": MAGIC,
		"format": FORMAT_VERSION,
		"gen_version": gen_version,
		"seed": world_seed,
		"level": level,
		"plan": plan.to_dict() if plan != null and _has_plan(gen_version) else {},
		"levels": level_list,
		"player": player_position,
		"stats": snapshot.stats.to_dict(),
		"inventory": snapshot.inventory.to_packed(),
		"backpacks": snapshot.backpacks.to_packed(true),
		"supports": snapshot.supports,
		"creature": creature_state,
		# Facoltativo: memoria della mappa per livello (assente nei salvataggi precedenti).
		"map": extras.get("map", []),
		# Facoltativo: registro della spedizione (assente nei salvataggi precedenti).
		"journal": extras.get("journal", {}),
	}
	return _write_atomic(path, payload)


## Legge il salvataggio. Restituisce `{ok, source, seed, gen_version, plan, level, levels,
## delta, player, state, creature, map, journal}` (`map` è l'array grezzo della memoria della mappa,
## `[]` se assente o di forma errata: lo valida `MapMemory.from_packed`; `plan` è `null` in
## gen 2; `levels` ha un DeltaStore per livello; `delta` è `levels[0]`; `creature` è `{}` se
## assente o non valido: non invalida il mondo) oppure `{ok: false, reason}` con `reason` =
## `missing` (nessun file), `version` (formato o `gen_version` non supportati) o `corrupt`.
## Ordine: principale, temporaneo
## completo e valido (interruzione tra rotazione e rinomina), backup.
static func load_world(path: String) -> Dictionary:
	var reason: String = "missing"
	for source: String in ["main", "temporary", "backup"]:
		var candidate: String = path
		if source == "temporary":
			candidate = path + ".tmp"
		elif source == "backup":
			candidate = path + ".bak"
		if not FileAccess.file_exists(candidate):
			continue
		var parsed: Dictionary = _read(candidate)
		if parsed["ok"]:
			parsed["source"] = source
			return parsed
		if reason != "version":
			reason = parsed.get("reason", "corrupt")
	return {"ok": false, "reason": reason}


## Mette da parte un salvataggio non caricabile (`*.unreadable*`) senza cancellarlo.
static func quarantine(path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var source: String = path + suffix
		if not FileAccess.file_exists(source):
			continue
		var target: String = path + ".unreadable" + suffix
		if FileAccess.file_exists(target):
			DirAccess.remove_absolute(target)
		DirAccess.rename_absolute(source, target)


## True se esiste un file principale, un backup o un temporaneo.
static func exists(path: String) -> bool:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			return true
	return false


## Elimina salvataggio, backup e temporaneo.
static func delete(path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


## Sposta principale, backup e temporaneo in un archivio NUOVO (nuova spedizione): il primo
## libero tra `path.prev`, `path.prev2`, … `path.prev<MAX_ARCHIVES>`. Un archivio esistente
## non viene mai sovrascritto né cancellato. Dopo, `exists(path)` è false.
## `ERR_ALREADY_EXISTS` se tutti gli archivi sono occupati (nulla viene spostato).
static func archive(path: String) -> Error:
	if not exists(path):
		return OK
	var target: String = archive_path(path)
	if target == "":
		return ERR_ALREADY_EXISTS
	var result: Error = OK
	for suffix: String in _SUFFIXES:
		var source: String = path + suffix
		if not FileAccess.file_exists(source):
			continue
		var error: Error = DirAccess.rename_absolute(source, target + suffix)
		if error != OK and result == OK:
			result = error
	return result


## Primo percorso d'archivio libero per `path` (senza principale, backup né temporaneo);
## vuoto se sono tutti occupati.
static func archive_path(path: String) -> String:
	for index: int in range(1, MAX_ARCHIVES + 1):
		var candidate: String = path + PREV_SUFFIX + ("" if index == 1 else str(index))
		var taken: bool = false
		for suffix: String in _SUFFIXES:
			taken = taken or FileAccess.file_exists(candidate + suffix)
		if not taken:
			return candidate
	return ""


## Scrittura atomica: temporaneo verificato rileggendolo, rotazione in backup, rinomina.
static func _write_atomic(path: String, payload: Dictionary) -> Error:
	var body: PackedByteArray = var_to_bytes(payload)
	var blob: PackedByteArray = _checksum(body)
	blob.append_array(body)
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if dir_error != OK:
		return dir_error
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored: bool = file.store_buffer(blob)
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	# Il temporaneo si verifica rileggendolo PRIMA di toccare file buoni (TD §16.2).
	if not stored or write_error != OK or not _read(tmp_path)["ok"]:
		DirAccess.remove_absolute(tmp_path)
		return ERR_FILE_CORRUPT if write_error == OK else write_error
	if FileAccess.file_exists(path):
		if _read(path)["ok"]:
			# Solo un principale valido diventa backup; uno corrotto non rimpiazza un backup buono.
			var backup_path: String = path + ".bak"
			if FileAccess.file_exists(backup_path):
				DirAccess.remove_absolute(backup_path)
			var backup_error: Error = DirAccess.rename_absolute(path, backup_path)
			if backup_error != OK:
				return backup_error
		else:
			DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp_path, path)


## Numero di livelli di una generazione supportata (0 se sconosciuta).
static func _expected_levels(gen_version: int) -> int:
	if gen_version == GEN_LEGACY:
		return 1
	if _has_plan(gen_version):
		return 2
	return 0


## True per le generazioni costruite dal WorldPlan (3 e 4): il piano si salva congelato.
static func _has_plan(gen_version: int) -> bool:
	return gen_version >= GEN_LEVELS and WorldParams.is_supported_gen(gen_version)


## Memoria della mappa: solo un array con una voce `PackedByteArray` per livello; altrimenti
## `[]` (la mappa riparte vuota, il mondo non viene scartato).
static func _clean_map(raw: Variant, level_count: int) -> Array:
	if not raw is Array or (raw as Array).size() != level_count:
		return []
	for entry: Variant in raw:
		if not entry is PackedByteArray:
			return []
	return raw


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "reason": "missing"}
	var blob: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if blob.size() <= CHECKSUM_BYTES:
		return {"ok": false, "reason": "corrupt"}
	var body: PackedByteArray = blob.slice(CHECKSUM_BYTES)
	if blob.slice(0, CHECKSUM_BYTES) != _checksum(body):
		return {"ok": false, "reason": "corrupt"}
	return _parse(body)


static func _parse(body: PackedByteArray) -> Dictionary:
	var decoded: Variant = bytes_to_var(body)
	if not decoded is Dictionary:
		return {"ok": false, "reason": "corrupt"}
	var payload: Dictionary = decoded
	var reason: String = _header_error(payload)
	if not reason.is_empty():
		return {"ok": false, "reason": reason}
	var format: int = payload["format"]
	var gen: int = payload["gen_version"]
	if format == LEGACY_FORMAT_VERSION:
		return _build_legacy(payload)
	return _build_levels(payload, gen)


## Motivo per cui l'intestazione non è accettabile ("corrupt", "version"); "" se valida.
## Tipi controllati prima di confrontare: in Godot 4 il confronto tra Variant di tipo
## diverso è un errore di script, non `false` (file con checksum valido ma ostile).
static func _header_error(payload: Dictionary) -> String:
	var magic: Variant = payload.get("magic")
	if not magic is String or magic != MAGIC:
		return "corrupt"
	var format: Variant = payload.get("format")
	var gen: Variant = payload.get("gen_version")
	if not format is int or not gen is int:
		return "version"
	var supported: bool = (
		(format == LEGACY_FORMAT_VERSION and gen == GEN_LEGACY)
		or (format == FORMAT_VERSION and (gen == GEN_LEGACY or _has_plan(gen)))
	)
	if not supported:
		return "version"
	var player: Variant = payload.get("player")
	var types_ok: bool = (
		player is Vector2 and payload.get("seed") is int and _position_valid(player)
	)
	return "" if types_ok else "corrupt"


## Formato 2: un solo livello, nessun plan, zaini senza livello (livello 0).
static func _build_legacy(payload: Dictionary) -> Dictionary:
	var store: DeltaStore = _parse_level(payload)
	var state: PlayerState = _parse_state(payload, false, 1)
	if store == null or state == null:
		return {"ok": false, "reason": "corrupt"}
	return _result(payload, GEN_LEGACY, null, 0, [store], state)


## Formato 3: livelli, plan congelato (gen 3), livello attivo, zaini con livello.
static func _build_levels(payload: Dictionary, gen: int) -> Dictionary:
	var corrupt: Dictionary = {"ok": false, "reason": "corrupt"}
	var expected: int = _expected_levels(gen)
	var level: Variant = payload.get("level")
	var raw_plan: Variant = payload.get("plan")
	if not level is int or level < 0 or level >= expected or not raw_plan is Dictionary:
		return corrupt
	var plan_data: Dictionary = raw_plan
	var plan: WorldPlan = null
	if _has_plan(gen):
		plan = WorldPlan.from_dict(plan_data)
		if plan == null or plan.world_seed != payload["seed"]:
			return corrupt
	elif not plan_data.is_empty():
		return corrupt
	var stores: Array[DeltaStore] = _parse_levels(payload.get("levels"), expected)
	var state: PlayerState = _parse_state(payload, true, expected)
	if stores.is_empty() or state == null:
		return corrupt
	return _result(payload, gen, plan, level, stores, state)


## I delta di tutti i livelli; array vuoto se mancano, sono di numero errato o non validi.
static func _parse_levels(raw: Variant, expected: int) -> Array[DeltaStore]:
	var stores: Array[DeltaStore] = []
	if not raw is Array or (raw as Array).size() != expected:
		return stores
	for entry: Variant in raw:
		var store: DeltaStore = null
		if entry is Dictionary:
			store = _parse_level(entry)
		if store == null:
			stores.clear()
			return stores
		stores.append(store)
	return stores


## Un livello `{delta, deposits}`; null se incoerente.
static func _parse_level(data: Dictionary) -> DeltaStore:
	var packed: Variant = data.get("delta")
	var deposits: Variant = data.get("deposits")
	if not packed is PackedInt32Array or not deposits is PackedInt32Array:
		return null
	var store: DeltaStore = DeltaStore.from_packed(packed)
	if store == null or not store.load_deposits(deposits):
		return null
	# Facoltativo e tollerante: uno stato degli oggetti malformato non scarta il mondo.
	var decor: Variant = data.get("decor")
	if decor is PackedInt32Array and not store.load_decor(decor):
		push_warning("Stato degli oggetti non valido: gli oggetti ripartono intatti.")
	return store


static func _result(
	payload: Dictionary,
	gen: int,
	plan: WorldPlan,
	level: int,
	stores: Array[DeltaStore],
	state: PlayerState,
) -> Dictionary:
	# La creatura non è essenziale: un valore non valido non scarta il mondo del giocatore.
	var creature: Variant = payload.get("creature", {})
	var map_raw: Variant = payload.get("map", [])
	var journal: Variant = payload.get("journal", {})
	return {
		"ok": true,
		"seed": payload["seed"],
		"gen_version": gen,
		"plan": plan,
		"level": level,
		"levels": stores,
		"delta": stores[0],
		"player": payload["player"],
		"state": state,
		"creature": creature if creature is Dictionary else {},
		"map": _clean_map(map_raw, stores.size()),
		"journal": journal if journal is Dictionary else {},
	}


## True se la posizione è finita e dentro la sezione.
static func _position_valid(point: Vector2) -> bool:
	var limit: Vector2 = Vector2(WorldParams.SECTION_CELLS * WorldParams.CELL_PX)
	return (
		is_finite(point.x)
		and is_finite(point.y)
		and point.x >= 0.0
		and point.y >= 0.0
		and point.x < limit.x
		and point.y < limit.y
	)


## Ricostruisce lo stato del giocatore; null se un campo manca o non è valido, o se uno
## zaino sta su un livello oltre `level_count`.
static func _parse_state(payload: Dictionary, with_levels: bool, level_count: int) -> PlayerState:
	var stats_raw: Variant = payload.get("stats")
	var inventory_raw: Variant = payload.get("inventory")
	var backpacks_raw: Variant = payload.get("backpacks")
	var supports: Variant = payload.get("supports")
	if not stats_raw is Dictionary or not inventory_raw is PackedInt32Array:
		return null
	if not backpacks_raw is PackedInt32Array or not supports is int:
		return null
	if supports < 0 or supports > PlayerState.MAX_SUPPORTS:
		return null
	var state: PlayerState = PlayerState.new()
	state.stats = PlayerStats.from_dict(stats_raw)
	state.inventory = Inventory.from_packed(inventory_raw)
	state.backpacks = BackpackStore.from_packed(backpacks_raw, with_levels)
	state.supports = supports
	if state.stats == null or state.inventory == null or state.backpacks == null:
		return null
	if state.backpacks.max_level() >= level_count:
		return null
	return state


static func _checksum(body: PackedByteArray) -> PackedByteArray:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(body)
	return ctx.finish()
