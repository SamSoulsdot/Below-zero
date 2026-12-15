class_name UiStrings
extends RefCounted
## Testi dell'interfaccia (solo etichette dei comandi). Nessun testo narrativo nel gioco:
## le stringhe di storia, quando esisteranno, avranno chiavi proprie (TD §15, N-slot).

const ITALIAN: Dictionary[StringName, String] = {
	&"ui.settings.reduce_effects": "Riduci effetti (sfarfallio, impulsi)",
	&"ui.settings.hud_scale": "Scala HUD",
	&"ui.settings.close": "Chiudi",
	&"ui.settings.volume_master": "Volume generale",
	&"ui.settings.volume_music": "Musica",
	&"ui.settings.volume_effects": "Effetti",
	&"ui.settings.new_expedition": "Nuova spedizione",
	&"ui.settings.new_expedition_confirm": "Conferma: il mondo attuale viene archiviato",
	# --- mappa ---
	&"ui.map.region_crosta": "Crosta",
	&"ui.map.level": "Livello {n}/{total}",
	&"ui.map.level_short": "L{n}",
	&"ui.map.depth": "Profondità {m} m",
	&"ui.map.here": "QUI",
	&"ui.hud.level": "L{n}",
	&"ui.settings.expedition_seed": "Seme della spedizione:",
	# --- stazione ---
	&"ui.station.title": "Stazione",
	&"ui.station.expedition": "Spedizione n. {n}",
	&"ui.station.seed": "Seme {seed}",
	&"ui.station.status": "Salute {health}   Energia {energy}",
	&"ui.station.pack": "Zaino {w}/{c} kg   Puntelli {s}/{sm}",
	&"ui.station.stash": "Scorta di minerale: {n}",
	&"ui.station.craft": "Prepara un puntello (-{cost} minerale)",
	&"ui.station.craft_full": "Puntelli al massimo",
	&"ui.station.craft_poor": "Servono {cost} minerale",
	&"ui.station.survey": "Cavità rilevate",
	&"ui.station.survey_line": "{name}: {dir}, {m} m, livello {level}",
	&"ui.station.survey_unknown": "Cavità ignota: {dir}, {m} m, livello {level}",
	&"ui.station.survey_none": "Nessuna cavità rilevata",
	&"ui.station.log": "Registro",
	&"ui.station.log_places": "Luoghi raggiunti: {n}",
	&"ui.station.log_secrets": "Nascondigli trovati: {n}",
	&"ui.station.log_finds": "Reperti raccolti: {n}",
	&"ui.station.log_lamps": "Lampade accese: {n}",
	&"ui.station.log_depth": "Livello più profondo: {n}",
	&"ui.station.log_returns": "Rientri: {n}",
	&"ui.station.close": "Chiudi",
	&"ui.dir.0": "N",
	&"ui.dir.1": "NE",
	&"ui.dir.2": "E",
	&"ui.dir.3": "SE",
	&"ui.dir.4": "S",
	&"ui.dir.5": "SO",
	&"ui.dir.6": "O",
	&"ui.dir.7": "NO",
	# --- luoghi (nomi neutri, nessun significato narrativo) ---
	&"poi.generic": "Cavità",
	&"poi.deposito_cantiere": "Deposito di cantiere",
	&"poi.camera_puntelli": "Camera dei puntelli",
	&"poi.officina": "Officina",
	&"poi.sala_cristalli": "Sala di cristalli",
	&"poi.bacino_pozzanghere": "Bacino di pozze",
	&"poi.pilastri_naturali": "Pilastri naturali",
	&"poi.binario_cieco": "Binario cieco",
	&"poi.sala_macchine": "Sala macchine",
	&"poi.cattedrale_colonne": "Sala a colonne",
	&"poi.ponte_fossa": "Passerella sulla fossa",
	# --- oggetti e avvisi ---
	&"ui.use.crate": "Cassa aperta: +{n} puntelli",
	&"ui.use.crate_full": "Hai già tutti i puntelli",
	&"ui.use.cell": "Colonnina: Energia ricaricata",
	&"ui.use.cell_full": "Energia già piena",
	&"ui.use.aid": "Armadietto: Salute ripristinata",
	&"ui.use.aid_full": "Salute già piena",
	&"ui.use.lamp": "Lampada accesa: rifugio",
	&"ui.use.find": "Reperto raccolto",
	&"ui.toast.place": "Luogo raggiunto: {name}",
	&"ui.toast.secret": "Nascondiglio trovato",
	&"ui.toast.return": "Rientro: {n} minerale depositato",
	&"ui.toast.return_none": "Rientro alla stazione",
	&"ui.toast.support": "Puntello preparato",
	&"ui.hud.refuge": "Rifugio",
}

static var _installed: bool = false


## Registra le traduzioni italiane (idempotente).
static func install() -> void:
	if _installed:
		return
	_installed = true
	var translation: Translation = Translation.new()
	translation.locale = "it"
	for key: StringName in ITALIAN:
		translation.add_message(key, ITALIAN[key])
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale("it")
