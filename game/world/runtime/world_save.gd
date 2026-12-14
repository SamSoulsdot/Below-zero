class_name WorldSave
extends RefCounted
## Salvataggio atomico del mondo modificato (TECHNICAL_DESIGN §16).
##
## Procedura: scrive `path.tmp`, sposta l'eventuale `path` in `path.bak`, rinomina
## `path.tmp` in `path`. Un file con checksum errato o troncato non viene usato:
## il caricamento ricade su `path.bak`. Nessuna dipendenza da nodi o dalla rete.

const MAGIC: String = "BZW1"
const FORMAT_VERSION: int = 2
const CHECKSUM_BYTES: int = 32


## Scrive il salvataggio. Restituisce `OK` o l'errore di Godot.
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
		"format": FORMAT_VERSION,
		"gen_version": WorldParams.GEN_VERSION,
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


## Legge il salvataggio. Restituisce `{ok, source, seed, delta, player, state, creature}`
## (`creature` è `{}` se assente o non valido: non invalida il mondo) oppure
## `{ok: false, reason}` con `reason` = `missing` (nessun file), `version` (formato o
## `gen_version` diversi) o `corrupt`. Ordine: principale, temporaneo completo e valido
## (interruzione tra rotazione e rinomina), backup.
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
	if payload.get("magic") != MAGIC:
		return {"ok": false, "reason": "corrupt"}
	var header_ok: bool = (
		payload.get("format") == FORMAT_VERSION
		and payload.get("gen_version") == WorldParams.GEN_VERSION
	)
	var packed: Variant = payload.get("delta")
	var player: Variant = payload.get("player")
	var types_ok: bool = (
		packed is PackedInt32Array
		and player is Vector2
		and payload.get("seed") is int
		and _position_valid(player)
	)
	if not header_ok:
		return {"ok": false, "reason": "version"}
	if not types_ok:
		return {"ok": false, "reason": "corrupt"}
	return _build_result(payload)


## Mondo modificato e stato del giocatore; `corrupt` se qualcosa non è coerente.
static func _build_result(payload: Dictionary) -> Dictionary:
	var corrupt: Dictionary = {"ok": false, "reason": "corrupt"}
	var store: DeltaStore = DeltaStore.from_packed(payload.get("delta"))
	var deposits: Variant = payload.get("deposits")
	if store == null or not deposits is PackedInt32Array or not store.load_deposits(deposits):
		return corrupt
	var state: PlayerState = _parse_state(payload)
	if state == null:
		return corrupt
	# La creatura non è essenziale: un valore non valido non scarta il mondo del giocatore.
	var creature: Variant = payload.get("creature", {})
	return {
		"ok": true,
		"seed": payload["seed"],
		"delta": store,
		"player": payload["player"],
		"state": state,
		"creature": creature if creature is Dictionary else {},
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


## Ricostruisce lo stato del giocatore; null se un campo manca o non è valido.
static func _parse_state(payload: Dictionary) -> PlayerState:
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
	state.backpacks = BackpackStore.from_packed(backpacks_raw)
	state.supports = supports
	if state.stats == null or state.inventory == null or state.backpacks == null:
		return null
	return state


static func _checksum(body: PackedByteArray) -> PackedByteArray:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(body)
	return ctx.finish()
