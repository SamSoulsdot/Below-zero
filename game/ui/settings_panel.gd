class_name SettingsPanel
extends Control
## Pannello delle impostazioni di accessibilità (GDD §5.24): effetti ridotti e scala HUD
## 80–150%. Un pulsante a tre barre in alto a destra lo apre; mentre è aperto il mondo è
## in pausa. Le etichette sono chiavi di localizzazione (`UiStrings`). Salva in `GameSettings`.

signal settings_changed(settings: GameSettings)
signal visibility_toggled(open: bool)

const MIN_TARGET_DP: float = 48.0

var settings: GameSettings = GameSettings.new()
var save_path: String = ""

var _button_rect: Rect2 = Rect2()
var _box: PanelContainer
var _effects: CheckButton
var _scale: HSlider
var _scale_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_fit()
	get_viewport().size_changed.connect(_fit)


func is_open() -> bool:
	return _box != null and _box.visible


func toggle() -> void:
	_box.visible = not _box.visible
	visibility_toggled.emit(_box.visible)
	queue_redraw()


## Allinea i controlli ai valori di `settings` senza emettere segnali.
func load_values(new_settings: GameSettings) -> void:
	settings = new_settings
	_effects.set_pressed_no_signal(settings.reduced_effects)
	_scale.set_value_no_signal(settings.hud_scale * 100.0)
	_update_scale_label()


func _build() -> void:
	_box = PanelContainer.new()
	_box.visible = false
	var column: VBoxContainer = VBoxContainer.new()
	_box.add_child(column)
	_effects = CheckButton.new()
	_effects.text = tr(&"ui.settings.reduce_effects")
	_effects.toggled.connect(_on_effects_toggled)
	column.add_child(_effects)
	_scale_label = Label.new()
	column.add_child(_scale_label)
	_scale = HSlider.new()
	_scale.min_value = GameSettings.HUD_SCALE_MIN * 100.0
	_scale.max_value = GameSettings.HUD_SCALE_MAX * 100.0
	_scale.step = 5.0
	_scale.value = 100.0
	_scale.custom_minimum_size = Vector2(0.0, 48.0)
	_scale.value_changed.connect(_on_scale_changed)
	column.add_child(_scale)
	var close: Button = Button.new()
	close.text = tr(&"ui.settings.close")
	close.custom_minimum_size = Vector2(0.0, 56.0)
	close.pressed.connect(toggle)
	column.add_child(close)
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_box)
	_update_scale_label()


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	var side: float = maxf(size.x * 0.1, 56.0)
	_button_rect = Rect2(Vector2(size.x - side * 1.2, side * 0.2), Vector2(side, side))
	_box.size = Vector2(size.x * 0.8, 0.0)
	_box.position = Vector2(size.x * 0.1, size.y * 0.2)
	queue_redraw()


func _input(event: InputEvent) -> void:
	var point: Vector2 = Vector2(-1.0, -1.0)
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		point = (event as InputEventScreenTouch).position
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		point = (event as InputEventMouseButton).position
	if point.x >= 0.0 and _button_rect.has_point(point):
		toggle()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var color: Color = Color(0.9, 0.92, 1.0, 0.55)
	draw_rect(_button_rect, Color(0.0, 0.0, 0.0, 0.35), true)
	draw_rect(_button_rect, color, false, 2.0)
	for i: int in 3:
		var y: float = _button_rect.position.y + _button_rect.size.y * (0.3 + 0.2 * float(i))
		draw_line(
			Vector2(_button_rect.position.x + _button_rect.size.x * 0.22, y),
			Vector2(_button_rect.end.x - _button_rect.size.x * 0.22, y),
			color,
			3.0
		)


func _on_effects_toggled(pressed: bool) -> void:
	settings.reduced_effects = pressed
	_commit()


func _on_scale_changed(value: float) -> void:
	settings.set_hud_scale(value / 100.0)
	_update_scale_label()
	_commit()


func _update_scale_label() -> void:
	_scale_label.text = (
		"%s %d%%" % [tr(&"ui.settings.hud_scale"), roundi(settings.hud_scale * 100.0)]
	)


func _commit() -> void:
	if save_path != "":
		settings.save_to(save_path)
	settings_changed.emit(settings)
