class_name SettingsPanel
extends Control
## Pannello delle impostazioni di accessibilità (GDD §5.24): effetti ridotti e scala HUD
## 80–150%. Un pulsante a tre barre in alto a destra lo apre; mentre è aperto il mondo è
## in pausa. Le etichette sono chiavi di localizzazione (`UiStrings`). Salva in `GameSettings`.

signal settings_changed(settings: GameSettings)
signal visibility_toggled(open: bool)
## Emesso al secondo tocco del pulsante «nuova spedizione» (il pannello non ha logica di gioco).
signal new_expedition_requested

const MIN_TARGET_DP: float = 48.0
## Chiavi delle etichette dei cursori: generale, musica, effetti (stesso ordine dei cursori).
const VOLUME_KEYS: Array[StringName] = [
	&"ui.settings.volume_master",
	&"ui.settings.volume_music",
	&"ui.settings.volume_effects",
]

var settings: GameSettings = GameSettings.new()
var save_path: String = ""
## Se true il pulsante non risponde (la mappa a schermo intero è aperta).
var blocked: bool = false

var _button_rect: Rect2 = Rect2()
var _box: PanelContainer
var _effects: CheckButton
var _scale: HSlider
var _scale_label: Label
var _volume_sliders: Array[HSlider] = []
var _volume_labels: Array[Label] = []
var _new_expedition: Button
var _seed_label: Label
var _expedition_seed: int = ExpeditionSeed.AUTO
var _confirming: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_fit()
	get_viewport().size_changed.connect(_fit)


func is_open() -> bool:
	return _box != null and _box.visible


func toggle() -> void:
	_set_confirming(false)
	_box.visible = not _box.visible
	visibility_toggled.emit(_box.visible)
	queue_redraw()


## Allinea i controlli ai valori di `settings` senza emettere segnali.
func load_values(new_settings: GameSettings) -> void:
	settings = new_settings
	_effects.set_pressed_no_signal(settings.reduced_effects)
	_scale.set_value_no_signal(settings.hud_scale * 100.0)
	_update_scale_label()
	_volume_sliders[0].set_value_no_signal(settings.master_volume * 100.0)
	_volume_sliders[1].set_value_no_signal(settings.music_volume * 100.0)
	_volume_sliders[2].set_value_no_signal(settings.effects_volume * 100.0)
	_update_volume_labels()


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
	for key: StringName in VOLUME_KEYS:
		var label: Label = Label.new()
		column.add_child(label)
		_volume_labels.append(label)
		var slider: HSlider = HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 5.0
		slider.value = 100.0
		slider.custom_minimum_size = Vector2(0.0, 48.0)
		slider.value_changed.connect(_on_volume_changed)
		column.add_child(slider)
		_volume_sliders.append(slider)
	_seed_label = Label.new()
	column.add_child(_seed_label)
	_new_expedition = Button.new()
	_new_expedition.custom_minimum_size = Vector2(0.0, 56.0)
	_new_expedition.pressed.connect(_on_new_expedition_pressed)
	column.add_child(_new_expedition)
	var close: Button = Button.new()
	close.text = tr(&"ui.settings.close")
	close.custom_minimum_size = Vector2(0.0, 56.0)
	close.pressed.connect(toggle)
	column.add_child(close)
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_box)
	_update_scale_label()
	_update_volume_labels()
	_update_seed_label()
	_set_confirming(false)


## Mostra il seed della spedizione in corso (riproducibile: stesso seed, stesso mondo).
func set_expedition_seed(world_seed: int) -> void:
	_expedition_seed = world_seed
	_update_seed_label()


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
	if point.x >= 0.0 and not blocked and _button_rect.has_point(point):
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


func _on_volume_changed(_value: float) -> void:
	settings.set_master_volume(_volume_sliders[0].value / 100.0)
	settings.set_music_volume(_volume_sliders[1].value / 100.0)
	settings.set_effects_volume(_volume_sliders[2].value / 100.0)
	_update_volume_labels()
	_commit()


func _update_volume_labels() -> void:
	var values: Array[float] = [
		settings.master_volume, settings.music_volume, settings.effects_volume
	]
	for i: int in VOLUME_KEYS.size():
		_volume_labels[i].text = "%s %d%%" % [tr(VOLUME_KEYS[i]), roundi(values[i] * 100.0)]


func _update_seed_label() -> void:
	if _seed_label == null:
		return
	var shown: String = (
		"-" if _expedition_seed == ExpeditionSeed.AUTO else ExpeditionSeed.format(_expedition_seed)
	)
	_seed_label.text = "%s %s" % [tr(&"ui.settings.expedition_seed"), shown]


func _on_new_expedition_pressed() -> void:
	if _confirming:
		_set_confirming(false)
		new_expedition_requested.emit()
	else:
		_set_confirming(true)


func _set_confirming(value: bool) -> void:
	_confirming = value
	if _new_expedition != null:
		_new_expedition.text = tr(
			&"ui.settings.new_expedition_confirm" if value else &"ui.settings.new_expedition"
		)


func _update_scale_label() -> void:
	_scale_label.text = (
		"%s %d%%" % [tr(&"ui.settings.hud_scale"), roundi(settings.hud_scale * 100.0)]
	)


func _commit() -> void:
	if save_path != "":
		settings.save_to(save_path)
	settings_changed.emit(settings)
