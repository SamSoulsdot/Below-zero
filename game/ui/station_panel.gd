class_name StationPanel
extends Control
## Pannello della stazione (GDD §5.9, hub funzionale — non un gestionale): stato, scorta di
## minerale con un solo gesto («prepara un puntello»), cavità rilevate (direzione, distanza e
## livello; il nome si legge solo dopo averle raggiunte) e registro dei luoghi e dei reperti.
## Nessun testo di storia: solo etichette fisiche neutre (`UiStrings`). Mentre è aperto il
## mondo è in pausa (lo decide `main.gd` con `visibility_toggled`).

signal visibility_toggled(open: bool)

const REFERENCE_WIDTH: float = 1080.0
const FONT_BASE: int = 34
const BUTTON_HEIGHT: float = 84.0
const MAX_SURVEY_LINES: int = 8
const COLOR_BACKDROP: Color = Color(0.015, 0.02, 0.035, 0.94)
const COLOR_TEXT: Color = Color(0.92, 0.92, 0.95)
const COLOR_DIM: Color = Color(0.62, 0.66, 0.76)
const COLOR_AMBER: Color = Color(1.0, 0.72, 0.38)
const COLOR_CYAN: Color = Color(0.45, 0.85, 0.9)
const COLOR_FILL: Color = Color(0.04, 0.05, 0.08, 1.0)
const COLOR_EDGE: Color = Color(0.4, 0.46, 0.6, 0.55)

var world: WorldRoot

var _open: bool = false
var _controls: TouchControls
var _scroll: ScrollContainer
var _column: VBoxContainer
var _craft_button: Button
var _labels: Dictionary = {}
var _survey_labels: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	_fit()
	get_viewport().size_changed.connect(_fit)


func bind(world_root: WorldRoot) -> void:
	world = world_root


## Protegge il pannello dai tocchi dei controlli di gioco mentre è aperto.
func bind_controls(controls: TouchControls) -> void:
	_controls = controls
	if controls != null:
		controls.guard(self)


func is_open() -> bool:
	return _open


func open() -> void:
	if _open or world == null:
		return
	_open = true
	visible = true
	if _controls != null:
		_controls.release_all()
	refresh()
	_scroll.scroll_vertical = 0
	visibility_toggled.emit(true)


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	visibility_toggled.emit(false)


## Riscrive tutti i testi dallo stato corrente del mondo.
func refresh() -> void:
	if world == null:
		return
	var stats: PlayerStats = world.player.stats
	var inventory: Inventory = world.player.inventory
	var journal: Journal = world.journal
	_put(
		&"expedition",
		tr(&"ui.station.expedition").format({"n": journal.expedition_no}),
	)
	_put(
		&"seed",
		tr(&"ui.station.seed").format({"seed": ExpeditionSeed.format(world.world_seed)}),
	)
	_put(
		&"status",
		tr(&"ui.station.status").format(
			{"health": ceili(stats.health), "energy": ceili(stats.energy)}
		),
	)
	_put(
		&"pack",
		(
			tr(&"ui.station.pack")
			. format(
				{
					"w": "%.1f" % inventory.total_weight(),
					"c": "%.0f" % inventory.capacity_kg,
					"s": world.player.supports,
					"sm": PlayerState.MAX_SUPPORTS,
				}
			)
		),
	)
	_put(&"stash", tr(&"ui.station.stash").format({"n": journal.stash_ore}))
	_refresh_craft(journal)
	_refresh_survey(journal)
	_put(
		&"log_places",
		tr(&"ui.station.log_places").format({"n": journal.visited_count(Journal.KIND_LANDMARK)}),
	)
	_put(
		&"log_secrets",
		tr(&"ui.station.log_secrets").format({"n": journal.visited_count(Journal.KIND_SECRET)}),
	)
	_put(&"log_finds", tr(&"ui.station.log_finds").format({"n": journal.find_count()}))
	_put(&"log_lamps", tr(&"ui.station.log_lamps").format({"n": _lit_lamp_total()}))
	_put(&"log_depth", tr(&"ui.station.log_depth").format({"n": journal.deepest_level + 1}))
	_put(&"log_returns", tr(&"ui.station.log_returns").format({"n": journal.returns}))


## Testo mostrato per la riga `key` (per i test).
func text_of(key: StringName) -> String:
	var label: Label = _labels.get(key) as Label
	return label.text if label != null else ""


## Testo del pulsante dei puntelli e se è premibile (per i test).
func craft_text() -> String:
	return _craft_button.text


func craft_enabled() -> bool:
	return not _craft_button.disabled


## Numero di righe di rilevamento mostrate (per i test).
func survey_line_count() -> int:
	var count: int = 0
	for label: Label in _survey_labels:
		if label.visible:
			count += 1
	return count


func _lit_lamp_total() -> int:
	var total: int = 0
	for level: int in world.model.level_count():
		total += world.model.lit_lamp_cells(level).size()
	return total


func _build() -> void:
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_scroll)
	_column = VBoxContainer.new()
	_column.mouse_filter = Control.MOUSE_FILTER_PASS
	_column.add_theme_constant_override("separation", 14)
	_scroll.add_child(_column)
	var title: Label = _add_label(&"title", COLOR_AMBER, 1.5)
	title.text = tr(&"ui.station.title")
	_add_label(&"expedition", COLOR_TEXT)
	_add_label(&"seed", COLOR_DIM, 0.8)
	_add_label(&"status", COLOR_TEXT)
	_add_label(&"pack", COLOR_TEXT)
	_add_label(&"stash", COLOR_AMBER)
	_craft_button = _add_button(_on_craft_pressed)
	_add_heading(&"survey")
	for i: int in MAX_SURVEY_LINES:
		_survey_labels.append(_add_label(StringName("survey_%d" % i), COLOR_CYAN, 0.85))
	_add_heading(&"log")
	for key: StringName in [
		&"log_places", &"log_secrets", &"log_finds", &"log_lamps", &"log_depth", &"log_returns"
	]:
		_add_label(key, COLOR_TEXT, 0.9)
	var close_button: Button = _add_button(close)
	close_button.text = tr(&"ui.station.close")


func _add_heading(key: StringName) -> void:
	var label: Label = _add_label(StringName("h_" + String(key)), COLOR_AMBER, 1.1)
	label.text = tr(StringName("ui.station." + String(key)))


func _add_label(key: StringName, color: Color, factor: float = 1.0) -> Label:
	var label: Label = Label.new()
	label.name = String(key)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.set_meta(&"factor", factor)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", FONT_BASE)
	_column.add_child(label)
	_labels[key] = label
	return label


func _add_button(callback: Callable) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	button.add_theme_font_size_override("font_size", FONT_BASE)
	button.pressed.connect(callback)
	_column.add_child(button)
	return button


func _put(key: StringName, text: String) -> void:
	var label: Label = _labels.get(key) as Label
	if label != null:
		label.text = text


func _refresh_craft(journal: Journal) -> void:
	var full: bool = world.player.supports >= PlayerState.MAX_SUPPORTS
	var poor: bool = journal.stash_ore < ObjectEffects.ORE_PER_SUPPORT
	var args: Dictionary = {"cost": ObjectEffects.ORE_PER_SUPPORT}
	if full:
		_craft_button.text = tr(&"ui.station.craft_full")
	elif poor:
		_craft_button.text = tr(&"ui.station.craft_poor").format(args)
	else:
		_craft_button.text = tr(&"ui.station.craft").format(args)
	_craft_button.disabled = full or poor


func _refresh_survey(journal: Journal) -> void:
	var entries: Array[Dictionary] = Survey.entries(world.model, journal)
	var shown: int = 0
	if entries.is_empty():
		_survey_labels[0].text = tr(&"ui.station.survey_none")
		_survey_labels[0].visible = true
		shown = 1
	else:
		for entry: Dictionary in entries:
			if shown >= MAX_SURVEY_LINES:
				break
			var visited: bool = entry["visited"] as bool
			var key: StringName = (
				&"ui.station.survey_line" if visited else &"ui.station.survey_unknown"
			)
			var args: Dictionary = {
				"name": tr(entry["name_key"] as StringName),
				"dir": tr(StringName("ui.dir.%d" % (entry["bearing"] as int))),
				"m": entry["meters"],
				"level": (entry["level"] as int) + 1,
			}
			_survey_labels[shown].text = tr(key).format(args)
			_survey_labels[shown].visible = true
			shown += 1
	for i: int in range(shown, MAX_SURVEY_LINES):
		_survey_labels[i].visible = false


func _on_craft_pressed() -> void:
	if world != null and world.craft_support():
		world.show_toast(&"ui.toast.support")
	refresh()


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	var factor: float = clampf(size.x / REFERENCE_WIDTH, 0.5, 2.0)
	var margin: float = size.x * 0.06
	_scroll.position = Vector2(margin, margin * 1.4)
	_scroll.size = Vector2(size.x - margin * 2.0, size.y - margin * 2.8)
	_column.custom_minimum_size = Vector2(_scroll.size.x - 12.0, 0.0)
	for label: Label in _labels.values():
		var scale_factor: float = label.get_meta(&"factor", 1.0) as float
		label.add_theme_font_size_override("font_size", roundi(FONT_BASE * factor * scale_factor))
	for node: Node in _column.get_children():
		if node is Button:
			(node as Button).add_theme_font_size_override("font_size", roundi(FONT_BASE * factor))
			(node as Button).custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT * factor)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BACKDROP, true)
	var margin: float = size.x * 0.03
	draw_rect(Rect2(Vector2.ONE * margin, size - Vector2.ONE * margin * 2.0), COLOR_FILL, true)
	draw_rect(
		Rect2(Vector2.ONE * margin, size - Vector2.ONE * margin * 2.0), COLOR_EDGE, false, 2.0
	)
