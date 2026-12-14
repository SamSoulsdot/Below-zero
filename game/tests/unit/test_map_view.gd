extends TestCase
## Mappa multilivello: apertura/chiusura, livelli, collegamenti verticali, comandi touch,
## protezione dei tocchi del mondo e pulsante della mappa (TECHNICAL_DESIGN §11.3).

const VIEW_SIZE: Vector2 = Vector2(1080.0, 2400.0)

var _model: WorldModel
var _memory: MapMemory
var _store: BackpackStore
var _player: Player
var _view: MapView
var _extra: Array[Node] = []
var _opened: Array[bool] = []


func before_each() -> void:
	_model = WorldModel.new()
	_memory = MapMemory.new(_model.level_count())
	_store = BackpackStore.new()
	_player = Player.new()
	_player.place_at(WorldParams.cell_center(_model.layout.spawn_cell))
	_view = MapView.new()
	tree.root.add_child(_view)
	_view.size = VIEW_SIZE
	_view._layout()
	_view.bind_sources(_model, _memory, _store, _player)
	_opened.clear()
	_view.visibility_toggled.connect(func(open: bool) -> void: _opened.append(open))


func after_each() -> void:
	tree.root.remove_child(_view)
	_view.free()
	_player.free()
	for node: Node in _extra:
		tree.root.remove_child(node)
		node.free()
	_extra.clear()


func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	_view._input(event)


func _drag(index: int, point: Vector2, relative: Vector2, speed: Vector2 = Vector2.ZERO) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = point
	event.relative = relative
	event.velocity = speed
	_view._input(event)


func _tap(point: Vector2) -> void:
	_touch(0, point, true)
	_touch(0, point, false)


func test_opens_and_closes_with_an_empty_map_and_draws_without_errors() -> void:
	assert_false(_view.is_open())
	_view.open()
	assert_true(_view.is_open())
	assert_true(_view.visible)
	assert_eq(_view.shown_level, _model.level, "di default il livello attivo")
	await tree.process_frame
	await tree.process_frame
	_view.toggle()
	assert_false(_view.is_open())
	assert_false(_view.visible)
	_view.toggle()
	assert_true(_view.is_open())
	_view.close()
	assert_eq(_opened, [true, false, true, false], "segnale a ogni apertura e chiusura")
	_view.close()
	assert_eq(_opened.size(), 4, "chiudere due volte non emette di nuovo")


func test_a_map_bound_without_a_memory_creates_an_empty_one() -> void:
	_view.bind_sources(_model, null, null, null)
	_view.open()
	assert_true(_view.memory != null)
	assert_eq(_view.link_cells().size(), 0)
	assert_eq(_view.backpacks_shown().size(), 0)
	assert_false(_view.player_marker_visible())
	await tree.process_frame
	_view.close()


func test_level_selection_is_clamped() -> void:
	_view.open()
	_view.select_level(1)
	assert_eq(_view.shown_level, 1)
	_view.select_level(9)
	assert_eq(_view.shown_level, 1, "non oltre l'ultimo livello")
	_view.step_level(-5)
	assert_eq(_view.shown_level, 0, "non sopra il primo")
	_view.step_level(1)
	assert_eq(_view.shown_level, 1)
	assert_eq(MapView.depth_meters(1), 30, "quota provvisoria z × 30 m")
	_view.close()


func test_vertical_links_appear_only_when_the_shaft_is_known() -> void:
	_view.open()
	assert_eq(_view.link_cells().size(), 0, "mappa vuota: nessun collegamento")
	await tree.process_frame
	# Il pozzo noto solo sul livello 1: il collegamento compare anche sul livello 0 mostrato.
	_model.set_level(1)
	_memory.reveal(_model, _model.shaft_cell(), 6)
	_view.select_level(0)
	assert_eq(_view.link_cells(), [_model.layout_of(0).shaft_cell] as Array[Vector2i], "livello 0")
	_view.select_level(1)
	assert_eq(_view.link_cells(), [_model.shaft_cell()] as Array[Vector2i], "livello 1")
	await tree.process_frame
	_memory.clear()
	assert_eq(_view.link_cells().size(), 0, "dimenticato: nessun collegamento")
	# Una zona vista lontano dal pozzo non basta.
	_memory.reveal(_model, _model.shaft_cell() + Vector2i(20, 0), 4)
	assert_eq(_view.link_cells().size(), 0, "il pozzo non è stato visto")
	_view.close()


func test_backpacks_and_player_marker_show_only_on_their_level() -> void:
	var near: int = _store.drop(Vector2i(40, 40), {ItemDefs.ORE: 1}, 0)
	var deep: int = _store.drop(Vector2i(50, 60), {ItemDefs.ORE: 2}, 1)
	_view.open()
	assert_eq(_view.backpacks_shown(), [near] as Array[int], "livello 0")
	assert_true(_view.player_marker_visible(), "il giocatore è sul livello 0")
	_view.select_level(1)
	assert_eq(_view.backpacks_shown(), [deep] as Array[int], "livello 1")
	assert_false(_view.player_marker_visible(), "non il segnalino su un altro livello")
	await tree.process_frame
	_view.close()


func test_zoom_uses_integer_scales() -> void:
	assert_eq(_view.pixels_per_cell(), 8.0, "1× = 8 px per cella a 1080 px")
	_view.set_zoom(3)
	assert_eq(_view.pixels_per_cell(), 24.0)
	_view.set_zoom(99)
	assert_eq(_view.zoom, MapView.ZOOM_MAX)
	_view.set_zoom(-4)
	assert_eq(_view.zoom, MapView.ZOOM_MIN)
	_view.zoom_by(2)
	assert_eq(_view.zoom, 3)


func test_buttons_are_large_inside_the_screen_and_clear_of_the_settings_button() -> void:
	var screen: Rect2 = Rect2(Vector2.ZERO, VIEW_SIZE)
	for action: int in MapView.Action.size():
		var rect: Rect2 = _view.button_rect(action)
		assert_true(rect.size.x >= 96.0 and rect.size.y >= 96.0, "azione %d ≥ 96 px" % action)
		assert_true(screen.encloses(rect), "azione %d dentro lo schermo" % action)
	var panel: SettingsPanel = SettingsPanel.new()
	tree.root.add_child(panel)
	_extra.append(panel)
	var settings: Rect2 = panel._button_rect
	var map_button: Rect2 = MapButton.rect_for(panel.size)
	assert_false(settings.intersects(map_button), "il pulsante mappa non copre le impostazioni")
	assert_false(settings.intersects(_view.button_rect(MapView.Action.CLOSE)))
	assert_true(map_button.position.y > settings.end.y, "sta sotto il pulsante impostazioni")
	assert_eq(map_button.size.x, MapButton.side_for(panel.size.x))
	# Le tacche del selettore (una per livello) sono bersagli grandi e non coprono i pulsanti.
	for level: int in _model.level_count():
		var notch: Rect2 = _view.notch_rect(level)
		assert_true(notch.size.y >= 96.0 and screen.encloses(notch), "tacca %d" % level)
		assert_false(notch.intersects(_view.button_rect(MapView.Action.LEVEL_UP)))
		assert_false(notch.intersects(_view.button_rect(MapView.Action.LEVEL_DOWN)))


func test_touch_on_buttons_changes_level_zoom_and_closes() -> void:
	_view.open()
	_tap(_view.button_rect(MapView.Action.LEVEL_DOWN).get_center())
	assert_eq(_view.shown_level, 1, "giù = livello più profondo")
	_tap(_view.button_rect(MapView.Action.LEVEL_UP).get_center())
	assert_eq(_view.shown_level, 0)
	_tap(_view.notch_rect(1).get_center())
	assert_eq(_view.shown_level, 1, "tocco sulla tacca")
	_tap(_view.button_rect(MapView.Action.ZOOM_IN).get_center())
	assert_eq(_view.zoom, 2)
	_tap(_view.button_rect(MapView.Action.ZOOM_OUT).get_center())
	assert_eq(_view.zoom, 1)
	_tap(_view.button_rect(MapView.Action.CLOSE).get_center())
	assert_false(_view.is_open())
	assert_eq(_opened, [true, false])


func test_drag_pans_and_a_fast_release_keeps_a_little_inertia() -> void:
	_view.open()
	_view.set_zoom(2)
	var start: Vector2 = _view.view_center()
	var from: Vector2 = Vector2(540.0, 1200.0)
	_touch(0, from, true)
	_drag(0, from + Vector2(-80.0, 0.0), Vector2(-80.0, 0.0), Vector2(-900.0, 0.0))
	var dragged: Vector2 = _view.view_center()
	assert_true(dragged.x > start.x + 4.0, "trascinare a sinistra sposta la vista a destra")
	assert_almost_eq(dragged.y, start.y, 0.001)
	_touch(0, from + Vector2(-80.0, 0.0), false)
	_view._process(0.05)
	assert_true(_view.view_center().x > dragged.x, "inerzia dopo il rilascio")
	for i: int in 120:
		_view._process(0.05)
	var rest: float = _view.view_center().x
	_view._process(0.05)
	assert_almost_eq(_view.view_center().x, rest, 0.0001, "l'inerzia si esaurisce")
	_view.pan_by(Vector2(-100000.0, -100000.0))
	assert_true(
		_view.view_center().x <= WorldParams.SECTION_CELLS.x, "centro limitato alla sezione"
	)
	_view.close()


func test_pinch_changes_zoom_by_whole_steps() -> void:
	_view.open()
	_touch(0, Vector2(500.0, 1200.0), true)
	_touch(1, Vector2(600.0, 1200.0), true)
	_drag(1, Vector2(800.0, 1200.0), Vector2(200.0, 0.0))
	assert_eq(_view.zoom, 2, "dita che si allargano: zoom avanti")
	_drag(1, Vector2(620.0, 1200.0), Vector2(-180.0, 0.0))
	assert_eq(_view.zoom, 1, "dita che si stringono: zoom indietro")
	_touch(1, Vector2(620.0, 1200.0), false)
	_touch(0, Vector2(500.0, 1200.0), false)
	_view.close()


func test_double_tap_centers_on_the_player_and_selects_its_level() -> void:
	var cell: Vector2i = Vector2i(30, 50)
	_player.place_at(WorldParams.cell_center(cell))
	_view.open()
	_view.set_zoom(3)
	_view.select_level(1)
	var spot: Vector2 = Vector2(400.0, 900.0)
	_tap(spot)
	assert_eq(_view.shown_level, 1, "un solo tap non fa nulla")
	_tap(spot)
	assert_eq(_view.shown_level, _model.level, "doppio tap: livello del giocatore")
	assert_vec2_almost_eq(_view.view_center(), Vector2(cell) + Vector2(0.5, 0.5), 0.6)
	_view.select_level(1)
	_view.pan_by(Vector2(300.0, 300.0))
	_tap(_view.button_rect(MapView.Action.CENTER).get_center())
	assert_eq(_view.shown_level, _model.level, "anche il pulsante «centra»")
	_view.close()


func test_open_map_and_map_button_absorb_world_touches() -> void:
	var controls: TouchControls = TouchControls.new()
	tree.root.add_child(controls)
	_extra.append(controls)
	controls.size = VIEW_SIZE
	var input: PlayerInput = PlayerInput.new()
	controls.bind(input)
	var button: MapButton = MapButton.new()
	tree.root.add_child(button)
	_extra.append(button)
	button.position = Vector2(100.0, 1500.0)
	button.size = Vector2(110.0, 110.0)
	controls.guard(button)
	_view.bind_controls(controls)
	var stick: InputEventScreenTouch = InputEventScreenTouch.new()
	stick.index = 5
	stick.position = Vector2(300.0, 1700.0)
	stick.pressed = true
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.index = 5
	drag.position = Vector2(300.0 + controls.stick_radius(), 1700.0)
	# Mappa chiusa: il joystick funziona.
	controls._input(stick)
	controls._input(drag)
	assert_vec2_almost_eq(input.touch_vector, Vector2.RIGHT, 0.001, "mappa chiusa: movimento")
	# Aprendo la mappa con un dito appoggiato, stick e pulsanti vengono rilasciati.
	_view.open()
	assert_vec2_almost_eq(input.touch_vector, Vector2.ZERO, 0.001, "rilascio all'apertura")
	controls._input(stick)
	controls._input(drag)
	assert_vec2_almost_eq(input.touch_vector, Vector2.ZERO, 0.001, "mappa aperta: nessun movimento")
	var action: InputEventScreenTouch = InputEventScreenTouch.new()
	action.index = 6
	action.position = controls.action_center()
	action.pressed = true
	controls._input(action)
	assert_false(input.touch_action, "mappa aperta: nessuna azione")
	_view.close()
	# Il pulsante della mappa, da solo, protegge la propria area dal joystick.
	var on_button: InputEventScreenTouch = InputEventScreenTouch.new()
	on_button.index = 7
	on_button.position = button.get_global_rect().get_center()
	on_button.pressed = true
	controls._input(on_button)
	var drag_button: InputEventScreenDrag = InputEventScreenDrag.new()
	drag_button.index = 7
	drag_button.position = on_button.position + Vector2(controls.stick_radius(), 0.0)
	controls._input(drag_button)
	assert_vec2_almost_eq(input.touch_vector, Vector2.ZERO, 0.001, "tocco sul pulsante mappa")
	# Fuori dal pulsante il joystick torna a funzionare.
	controls._input(stick)
	controls._input(drag)
	assert_vec2_almost_eq(input.touch_vector, Vector2.RIGHT, 0.001, "fuori dal pulsante")


func test_map_button_emits_pressed_only_inside_its_rect() -> void:
	var button: MapButton = MapButton.new()
	tree.root.add_child(button)
	_extra.append(button)
	var count: Array[int] = [0]
	button.pressed.connect(func() -> void: count[0] += 1)
	button.position = Vector2(500.0, 500.0)
	button.size = Vector2(108.0, 108.0)
	var outside: InputEventScreenTouch = InputEventScreenTouch.new()
	outside.position = Vector2(100.0, 100.0)
	outside.pressed = true
	button._input(outside)
	assert_eq(count[0], 0, "fuori dal riquadro")
	var inside: InputEventScreenTouch = InputEventScreenTouch.new()
	inside.position = Vector2(550.0, 550.0)
	inside.pressed = true
	button._input(inside)
	assert_eq(count[0], 1, "dentro il riquadro")
	inside.pressed = false
	button._input(inside)
	assert_eq(count[0], 1, "il rilascio non emette")
