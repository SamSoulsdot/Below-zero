extends Node
## Bus globale di segnali tipizzati (TECHNICAL_DESIGN §2.4).
##
## I sistemi comunicano tra loro tramite questi segnali, mai con riferimenti
## incrociati diretti. In M0 sono dichiarati solo i segnali già previsti dal
## documento che servono ai prossimi prototipi; non contiene logica.

@warning_ignore("unused_signal")
signal cell_dug(level: int, cell: Vector2i)
@warning_ignore("unused_signal")
signal chunk_loaded(key: Vector3i)
@warning_ignore("unused_signal")
signal chunk_unloaded(key: Vector3i)
@warning_ignore("unused_signal")
signal level_changed(old_level: int, new_level: int)
@warning_ignore("unused_signal")
signal setting_changed(key: StringName)
