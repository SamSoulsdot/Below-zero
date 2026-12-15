class_name Hud
extends Control
## HUD minima (GDD §5.26): Salute, Energia, peso, puntelli, azione contestuale. Forme e
## numeri, nessun testo (P-34, P-39): le barre hanno una tacca e una cifra; il colore non
## è l'unico segnale. Scala 80–150% (§5.24). Indicatori ai bordi per lo zaino lasciato e per
## il «suono senza fonte» (parità visiva dell'audio, C-34). Dissolvenza di morte.

const ICONS_PATH: String = "res://assets/art/hud_icons.png"
const SUPPORT_PATH: String = "res://assets/art/support.png"
const ICON_PX: int = 16
const ICON_HEALTH: int = 0
const ICON_ENERGY: int = 1
const ICON_WEIGHT: int = 2
const ICON_PICK: int = 4
const ICON_EXTRACT: int = 5
const ICON_BACKPACK: int = 6
const ICON_SOUND: int = 7
const COLOR_HEALTH: Color = Color(0.86, 0.80, 0.74)
const COLOR_ENERGY: Color = Color(0.45, 0.85, 0.9)
const COLOR_WEIGHT: Color = Color(0.85, 0.72, 0.5)
const COLOR_OVER: Color = Color(1.0, 0.6, 0.35)
const COLOR_BACK: Color = Color(0.0, 0.0, 0.0, 0.55)
const COLOR_TEXT: Color = Color(0.92, 0.92, 0.95)
const BAR_ICONS: float = 3.6
const EDGE_MARGIN: float = 0.06

var world: WorldRoot
var controls: TouchControls
var hud_scale: float = 1.0

var _icons: Texture2D
var _support: Texture2D
var _level_shown: int = -1
var _level_text: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icons = load(ICONS_PATH) as Texture2D
	_support = load(SUPPORT_PATH) as Texture2D
	_fit()
	get_viewport().size_changed.connect(_fit)


## Collega il mondo e i controlli touch (per ancorare l'icona dell'azione).
func bind(world_root: WorldRoot, touch_controls: TouchControls) -> void:
	world = world_root
	controls = touch_controls


func set_hud_scale(value: float) -> void:
	hud_scale = clampf(value, GameSettings.HUD_SCALE_MIN, GameSettings.HUD_SCALE_MAX)
	queue_redraw()


## Lato in pixel di un'icona 16×16 alla scala corrente (≥ 48 px a 1080 px di larghezza, 100%).
func icon_size() -> float:
	return float(ICON_PX) * clampf(size.x / 360.0, 2.0, 5.0) * hud_scale


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if world == null or world.player == null:
		return
	var unit: float = icon_size()
	var margin: float = unit * 0.35
	var row: float = margin
	row = _draw_bar(
		Vector2(margin, row),
		unit,
		ICON_HEALTH,
		world.player.stats.health_fraction(),
		COLOR_HEALTH,
		str(ceili(world.player.stats.health)),
		0.4
	)
	row = _draw_bar(
		Vector2(margin, row),
		unit,
		ICON_ENERGY,
		world.player.stats.energy_fraction(),
		COLOR_ENERGY,
		str(ceili(world.player.stats.energy)),
		0.25
	)
	var inventory: Inventory = world.player.inventory
	var ratio: float = inventory.weight_ratio()
	var weight_color: Color = COLOR_OVER if ratio > 1.0 else COLOR_WEIGHT
	row = _draw_bar(
		Vector2(margin, row),
		unit,
		ICON_WEIGHT,
		minf(ratio / 1.25, 1.0),
		weight_color,
		"%.1f" % inventory.total_weight(),
		1.0 / 1.25
	)
	_draw_supports(Vector2(margin, row), unit)
	_draw_level_indicator(Vector2(margin + unit * 3.0, row), unit)
	_draw_action_context(unit)
	_draw_backpack_arrow(unit)
	_draw_sound_indicator(unit)
	_draw_toast(unit)
	_draw_refuge_hint(unit)
	if world.fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, world.fade), true)


## Barra con icona, riempimento, tacca alla soglia `notch` (0..1) e cifra. Restituisce la y.
func _draw_bar(
	origin: Vector2,
	unit: float,
	icon: int,
	fraction: float,
	color: Color,
	label: String,
	notch: float,
) -> float:
	_draw_icon(icon, origin + Vector2(0.0, 0.0), unit, color)
	var bar_origin: Vector2 = origin + Vector2(unit * 1.1, unit * 0.25)
	var bar_size: Vector2 = Vector2(unit * BAR_ICONS, unit * 0.5)
	draw_rect(Rect2(bar_origin, bar_size), COLOR_BACK, true)
	draw_rect(
		Rect2(bar_origin, Vector2(bar_size.x * clampf(fraction, 0.0, 1.0), bar_size.y)), color, true
	)
	draw_rect(Rect2(bar_origin, bar_size), Color(color.r, color.g, color.b, 0.9), false, 2.0)
	var notch_x: float = bar_origin.x + bar_size.x * notch
	draw_line(
		Vector2(notch_x, bar_origin.y - 3.0),
		Vector2(notch_x, bar_origin.y + bar_size.y + 3.0),
		COLOR_TEXT,
		2.0
	)
	var font: Font = ThemeDB.fallback_font
	draw_string(
		font,
		bar_origin + Vector2(bar_size.x + unit * 0.2, bar_size.y * 0.5 + unit * 0.22),
		label,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		int(unit * 0.55),
		COLOR_TEXT
	)
	return origin.y + unit * 1.15


func _draw_supports(origin: Vector2, unit: float) -> void:
	var count: int = world.player.supports
	draw_texture_rect(
		_support,
		Rect2(origin + Vector2(unit * 0.15, -unit * 0.2), Vector2(unit * 0.75, unit * 1.12)),
		false
	)
	draw_string(
		ThemeDB.fallback_font,
		origin + Vector2(unit * 1.1, unit * 0.62),
		"x%d" % count,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		int(unit * 0.55),
		COLOR_TEXT
	)


## Indicatore del livello corrente («L1», «L2»): riquadro con numero accanto ai puntelli.
func _draw_level_indicator(origin: Vector2, unit: float) -> void:
	var level: int = world.model.level
	if level != _level_shown:
		_level_shown = level
		_level_text = tr(&"ui.hud.level").format({"n": level + 1})
	var box: Rect2 = Rect2(origin + Vector2(0.0, unit * 0.02), Vector2(unit * 1.25, unit * 0.78))
	draw_rect(box, COLOR_BACK, true)
	draw_rect(box, Color(COLOR_WEIGHT.r, COLOR_WEIGHT.g, COLOR_WEIGHT.b, 0.9), false, 2.0)
	draw_string(
		ThemeDB.fallback_font,
		box.position + Vector2(unit * 0.12, unit * 0.58),
		_level_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		box.size.x - unit * 0.24,
		int(unit * 0.55),
		COLOR_TEXT
	)


## Icona del contesto (piccone/estrazione/zaino) sul pulsante d'azione e anello di recupero.
func _draw_action_context(unit: float) -> void:
	if controls == null:
		return
	var center: Vector2 = controls.action_center()
	var icon: int = -1
	match world.context:
		WorldRoot.Context.DIG:
			icon = ICON_PICK
		WorldRoot.Context.EXTRACT:
			icon = ICON_EXTRACT
		WorldRoot.Context.BACKPACK:
			icon = ICON_BACKPACK
		WorldRoot.Context.SHAFT:
			_draw_shaft_icon(center, unit, world.model.other_level() > world.model.level)
		WorldRoot.Context.USE:
			_draw_use_icon(center, unit)
	if icon >= 0:
		var side: float = unit * 0.9
		_draw_icon(icon, center - Vector2(side, side) * 0.5, side, COLOR_TEXT)
	if world.recover_fraction > 0.0:
		var radius: float = controls.button_diameter() * 0.62
		draw_arc(
			center, radius, -PI * 0.5, -PI * 0.5 + TAU * world.recover_fraction, 48, COLOR_TEXT, 6.0
		)


## Icona del pozzo disegnata da codice (segnaposto): scala e freccia verso il basso o l'alto.
func _draw_shaft_icon(center: Vector2, unit: float, down: bool) -> void:
	var half: float = unit * 0.32
	var top: float = center.y - unit * 0.42
	var bottom: float = center.y + unit * 0.42
	draw_line(Vector2(center.x - half, top), Vector2(center.x - half, bottom), COLOR_TEXT, 3.0)
	draw_line(Vector2(center.x + half, top), Vector2(center.x + half, bottom), COLOR_TEXT, 3.0)
	for i: int in 4:
		var y: float = top + (bottom - top) * (float(i) + 0.5) / 4.0
		draw_line(Vector2(center.x - half, y), Vector2(center.x + half, y), COLOR_TEXT, 2.0)
	var tip: float = bottom + unit * 0.3 if down else top - unit * 0.3
	var base: float = bottom + unit * 0.05 if down else top - unit * 0.05
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(center.x - half * 1.4, base),
				Vector2(center.x + half * 1.4, base),
				Vector2(center.x, tip),
			]
		),
		COLOR_ENERGY
	)


## Icona di «usa» disegnata da codice: mirino con punto centrale.
func _draw_use_icon(center: Vector2, unit: float) -> void:
	var radius: float = unit * 0.36
	draw_arc(center, radius, 0.0, TAU, 24, COLOR_TEXT, 3.0)
	draw_circle(center, unit * 0.1, COLOR_WEIGHT)
	for i: int in 4:
		var direction: Vector2 = Vector2.from_angle(float(i) * PI * 0.5)
		draw_line(
			center + direction * radius * 0.8, center + direction * radius * 1.45, COLOR_TEXT, 3.0
		)


## Riga di testo breve (esito di un'azione, luogo raggiunto) con dissolvenza.
func _draw_toast(unit: float) -> void:
	if world.toast_left <= 0.0 or world.toast_key == &"":
		return
	var alpha: float = clampf(world.toast_left / 0.6, 0.0, 1.0)
	var text: String = tr(world.toast_key).format(world.toast_args)
	var font: Font = ThemeDB.fallback_font
	var font_size: int = int(unit * 0.62)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var box: Rect2 = Rect2(
		Vector2((size.x - width) * 0.5 - unit * 0.5, size.y * 0.2),
		Vector2(width + unit, unit * 1.0)
	)
	draw_rect(box, Color(0.0, 0.0, 0.0, 0.6 * alpha), true)
	draw_string(
		font,
		box.position + Vector2(unit * 0.5, unit * 0.72),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		Color(COLOR_TEXT.r, COLOR_TEXT.g, COLOR_TEXT.b, alpha)
	)


## Indicazione discreta quando il giocatore sta in un rifugio (lampada accesa).
func _draw_refuge_hint(unit: float) -> void:
	if not world.in_refuge:
		return
	var text: String = tr(&"ui.hud.refuge")
	var font: Font = ThemeDB.fallback_font
	var font_size: int = int(unit * 0.5)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var at: Vector2 = Vector2((size.x - width) * 0.5, size.y * 0.2 + unit * 1.8)
	draw_string(
		font,
		at,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		Color(COLOR_WEIGHT.r, COLOR_WEIGHT.g, COLOR_WEIGHT.b, 0.85)
	)


func _draw_backpack_arrow(unit: float) -> void:
	var closest: int = -1
	var closest_distance: float = INF
	for id: int in world.backpacks.ids():
		# Solo gli zaini del livello attivo: una freccia verso un altro livello ingannerebbe.
		if world.backpacks.level_of(id) != world.model.level:
			continue
		var distance: float = WorldParams.cell_center(world.backpacks.cell_of(id)).distance_to(
			world.player.center()
		)
		if distance < closest_distance:
			closest_distance = distance
			closest = id
	# Visibile solo se lo zaino è fuori dal raggio della lampada.
	if closest == -1 or closest_distance < CreatureActor.LAMP_RADIUS_PX * 0.5:
		return
	var direction: Vector2 = (
		(WorldParams.cell_center(world.backpacks.cell_of(closest)) - world.player.center())
		. normalized()
	)
	_draw_edge_icon(ICON_BACKPACK, direction, unit, COLOR_WEIGHT)


func _draw_sound_indicator(unit: float) -> void:
	if world.sound_left <= 0.0:
		return
	_draw_edge_icon(ICON_SOUND, world.sound_direction, unit, COLOR_TEXT)


## Punto (px schermo) in cui si disegna un indicatore di bordo nella direzione data.
func edge_point(direction: Vector2) -> Vector2:
	var unit: float = icon_size()
	var from: Vector2 = Vector2(size.x * 0.5, size.y * 0.4)
	var margin: float = unit * 1.4
	var room_x: float = size.x * 0.5 - margin
	var room_y: float = (from.y - margin) if direction.y < 0.0 else (size.y - from.y - margin)
	var scale_x: float = room_x / maxf(absf(direction.x), 0.001)
	var scale_y: float = room_y / maxf(absf(direction.y), 0.001)
	return from + direction * minf(scale_x, scale_y)


## Icona sul bordo dello schermo nella direzione indicata, ruotata verso di essa.
func _draw_edge_icon(icon: int, direction: Vector2, unit: float, color: Color) -> void:
	var from: Vector2 = Vector2(size.x * 0.5, size.y * 0.4)
	var margin: float = unit * 1.4
	var room_x: float = size.x * 0.5 - margin
	# Il giocatore sta al 40% dall'alto: verso l'alto c'è meno spazio che verso il basso.
	var room_y: float = (from.y - margin) if direction.y < 0.0 else (size.y - from.y - margin)
	var scale_x: float = room_x / maxf(absf(direction.x), 0.001)
	var scale_y: float = room_y / maxf(absf(direction.y), 0.001)
	var at: Vector2 = from + direction * minf(scale_x, scale_y)
	draw_set_transform(at, direction.angle(), Vector2.ONE)
	_draw_icon(icon, Vector2(-unit * 0.5, -unit * 0.5), unit, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_icon(index: int, at: Vector2, side: float, tint: Color) -> void:
	var source: Rect2 = Rect2(
		Vector2(float(index % 4) * ICON_PX, float(index / 4) * ICON_PX), Vector2(ICON_PX, ICON_PX)
	)
	draw_texture_rect_region(_icons, Rect2(at, Vector2(side, side)), source, tint)
