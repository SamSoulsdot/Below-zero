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
