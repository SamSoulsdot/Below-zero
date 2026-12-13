extends TestCase
## Autoload di M0: `Game` (macchina a stati) ed `EventBus` (segnali dichiarati).

const GAME_SCRIPT: GDScript = preload("res://core/game.gd")
const EXPECTED_SIGNALS: Array[StringName] = [
	&"cell_dug", &"chunk_loaded", &"chunk_unloaded", &"level_changed", &"setting_changed"
]

var _events: Array[Array] = []


func test_autoloads_are_available_in_the_tree() -> void:
	assert_true(tree.root.has_node("Game"), "autoload Game presente")
	assert_true(tree.root.has_node("EventBus"), "autoload EventBus presente")


func test_game_starts_in_boot_state() -> void:
	var game: Node = GAME_SCRIPT.new()
	assert_eq(game.state, game.State.BOOT, "stato iniziale")
	game.free()


func test_change_state_emits_once_and_ignores_repeats() -> void:
	var game: Node = GAME_SCRIPT.new()
	_events.clear()
	game.state_changed.connect(_on_state_changed)
	game.change_state(game.State.MENU)
	game.change_state(game.State.MENU)
	assert_eq(_events.size(), 1, "un solo segnale per un cambio reale")
	assert_eq(_events[0], [game.State.BOOT, game.State.MENU] as Array, "vecchio e nuovo stato")
	assert_eq(game.state, game.State.MENU, "stato aggiornato")
	game.free()


func test_event_bus_declares_expected_signals() -> void:
	var bus: Node = tree.root.get_node("EventBus")
	for signal_name: StringName in EXPECTED_SIGNALS:
		assert_true(bus.has_signal(signal_name), "segnale mancante: %s" % signal_name)


func _on_state_changed(old_state: int, new_state: int) -> void:
	_events.append([old_state, new_state])
