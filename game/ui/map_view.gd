# gdlint: disable=max-public-methods
class_name MapView
extends Control
## Mappa multilivello a schermo intero (TECHNICAL_DESIGN §11.3, GDD §5.16, P-10, C-25).
##
## Overlay sopra il mondo: mostra la memoria delle celle viste (`MapMemory`) del livello
## selezionato (di default quello attivo) a piena opacità e i livelli adiacenti al 30%,
## nelle stesse coordinate (P-03). Collegamenti verticali, stazione e zaini lasciati si
## disegnano dal modello (sempre accurati), il segnalino del giocatore solo sul suo livello.
## Nessun percorso suggerito: la mappa è memoria, non navigatore.
##
## Comandi touch: pulsanti grandi per livello (su/giù e tacche), zoom a scale intere 1×–4×
## (pulsanti, pizzico e rotella), pan a trascinamento con inerzia leggera, «centra» (anche con
## doppio tap). Mentre è aperta assorbe i tocchi; il coordinatore ferma il mondo con
## `visibility_toggled`. Una `ImageTexture` per livello, aggiornata solo se la memoria cambia.

## Emesso all'apertura e alla chiusura (stesso nome del pannello delle impostazioni).
signal visibility_toggled(open: bool)

enum Action { CLOSE, ZOOM_IN, ZOOM_OUT, CENTER, LEVEL_UP, LEVEL_DOWN }

const ZOOM_MIN: int = 1
const ZOOM_MAX: int = 4
## Profondità provvisoria di un livello: z × 30 m.
const DEPTH_PER_LEVEL_M: int = 30
const ADJACENT_ALPHA: float = 0.3
const DOUBLE_TAP_MS: int = 400
const TAP_SLOP_PX: float = 24.0
const TAP_MAX_MS: int = 350
const INERTIA_DECAY: float = 5.0
const INERTIA_MIN_SPEED: float = 12.0
const INERTIA_STALE_MS: int = 90
const PINCH_STEP: float = 1.35
const REFERENCE_WIDTH: float = 1080.0

const COLOR_BACKDROP: Color = Color(0.015, 0.02, 0.035, 0.96)
const COLOR_SECTION: Color = Color(0.045, 0.055, 0.085, 1.0)
const COLOR_SECTION_EDGE: Color = Color(0.4, 0.46, 0.6, 0.55)
const COLOR_TEXT: Color = Color(0.92, 0.92, 0.95)
const COLOR_DIM: Color = Color(0.62, 0.66, 0.76)
const COLOR_AMBER: Color = Color(1.0, 0.72, 0.38)
const COLOR_CYAN: Color = Color(0.45, 0.85, 0.9)
const COLOR_BUTTON: Color = Color(0.03, 0.04, 0.07, 0.8)
const COLOR_OUTLINE: Color = Color(0.0, 0.0, 0.0, 0.9)

var model: WorldModel
var memory: MapMemory
var backpacks: BackpackStore
var player: Player
## Livello mostrato (non per forza quello in cui si trova il giocatore).
var shown_level: int = 0
var zoom: int = ZOOM_MIN

var _world_root: WorldRoot
var _controls: TouchControls
var _open: bool = false
var _center: Vector2 = Vector2.ZERO
var _textures: Array[ImageTexture] = []
var _texture_revisions: PackedInt32Array = PackedInt32Array()
var _icons: Texture2D
var _rects: Array[Rect2] = []
var _pointers: Dictionary[int, Vector2] = {}
var _starts: Dictionary[int, Vector2] = {}
var _start_ms: int = 0
var _pinch_base: float = 0.0
var _velocity: Vector2 = Vector2.ZERO
var _last_drag_ms: int = 0
var _last_tap_ms: int = -100000
var _last_tap_pos: Vector2 = Vector2.ZERO
var _text_level: String = ""
var _text_depth: String = ""
var _text_region: String = ""
var _text_here: String = ""


func _ready() -> void:
	UiStrings.install()
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	set_process(false)
	_icons = load(Hud.ICONS_PATH) as Texture2D
	_fit()
	get_viewport().size_changed.connect(_fit)


## Legge modello, memoria, zaini e giocatore dal mondo. La memoria è `world_root.map_memory`
## (se assente o non ancora creata ne usa una vuota). Rilegge le fonti a ogni apertura.
func bind(world_root: WorldRoot) -> void:
	_world_root = world_root
	_sync_sources()


## Collega direttamente le fonti (senza `WorldRoot`): usato dai test e dalle anteprime.
func bind_sources(
	world_model: WorldModel, map_memory: MapMemory, store: BackpackStore, hero: Player
) -> void:
	model = world_model
	backpacks = store
	player = hero
	memory = map_memory
	if memory == null and model != null:
		memory = MapMemory.new(model.level_count())
	_textures.clear()
	_texture_revisions.clear()
	if memory != null:
		for _z: int in memory.level_count():
			_textures.append(null)
			_texture_revisions.append(-1)
	shown_level = clampi(model.level, 0, _level_count() - 1) if model != null else 0
	if not _rects.is_empty():
		_layout()


## Collega i controlli touch: la vista li protegge dai tocchi mentre è aperta e rilascia
## stick e pulsanti all'apertura.
func bind_controls(controls: TouchControls) -> void:
	_controls = controls
	if controls != null:
		controls.guard(self)


func is_open() -> bool:
	return _open


## Apre la mappa sul livello attivo, zoom 1× (tutta la sezione visibile).
func open() -> void:
	if _open or model == null:
		return
	_sync_sources()
	_layout()
	_open = true
	visible = true
	set_process(true)
	zoom = ZOOM_MIN
	_center = Vector2(WorldParams.SECTION_CELLS) * 0.5
	shown_level = clampi(model.level, 0, _level_count() - 1)
	_velocity = Vector2.ZERO
	_pointers.clear()
	_starts.clear()
	if _controls != null:
		_controls.release_all()
	_refresh_texts()
	_refresh_textures()
	queue_redraw()
	visibility_toggled.emit(true)


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	set_process(false)
	_pointers.clear()
	_starts.clear()
	visibility_toggled.emit(false)


func toggle() -> void:
	if _open:
		close()
	else:
		open()


## Mostra il livello `level` (limitato ai livelli esistenti).
func select_level(level: int) -> void:
	shown_level = clampi(level, 0, _level_count() - 1)
	_refresh_texts()
	queue_redraw()


## Sposta il livello mostrato di `steps` (positivo = più in profondità).
func step_level(steps: int) -> void:
	select_level(shown_level + steps)


## Imposta lo zoom a scala intera (1×–4×) mantenendo il centro.
func set_zoom(value: int) -> void:
	zoom = clampi(value, ZOOM_MIN, ZOOM_MAX)
	queue_redraw()


## Zoom di `steps` scale intere rispetto a quello attuale.
func zoom_by(steps: int) -> void:
	set_zoom(zoom + steps)


## Centra la mappa sul giocatore e mostra il suo livello.
func center_on_player() -> void:
	if player == null or model == null:
		return
	_center = Vector2(WorldParams.cell_of_point(player.center())) + Vector2(0.5, 0.5)
	_clamp_center()
	select_level(model.level)


## Sposta la vista di `pixels` sullo schermo (trascinamento).
func pan_by(pixels: Vector2) -> void:
	_center -= pixels / pixels_per_cell()
	_clamp_center()
	queue_redraw()


## Punto dello schermo in cui sta il centro della vista (un po' sopra la metà, per lasciare
## spazio ai comandi in basso).
func _anchor() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.44)


## Lato di una cella in pixel schermo alla scala corrente.
func pixels_per_cell() -> float:
	return float(maxi(2, floori(size.x / 130.0)) * zoom)


## Posizione sullo schermo del centro della cella (può cadere fuori dallo schermo).
func cell_to_screen(cell: Vector2i) -> Vector2:
	var ppc: float = pixels_per_cell()
	return _anchor() + (Vector2(cell) + Vector2(0.5, 0.5) - _center) * ppc


## Centro della vista, in coordinate di cella.
func view_center() -> Vector2:
	return _center


## Riquadro di un pulsante (`Action`), in coordinate schermo.
func button_rect(action: int) -> Rect2:
	return _rects[action]


## Riquadro della tacca del livello `level` nel selettore.
func notch_rect(level: int) -> Rect2:
	var up: Rect2 = _rects[Action.LEVEL_UP]
	var step: float = up.size.y
	return Rect2(up.position.x, up.end.y + step * float(level), step * 2.8, step)


## Celle dei collegamenti verticali disegnati sul livello mostrato: vuoto finché la zona del
## pozzo non è nota su almeno un livello.
func link_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if model == null or memory == null or not _link_known():
		return out
	var layout: WorldLayout = model.layout_of(shown_level)
	if layout != null and layout.has_shaft() and not _link_directions(shown_level).is_empty():
		out.append(layout.shaft_cell)
	return out


## Id degli zaini lasciati sul livello mostrato (gli altri non si disegnano).
func backpacks_shown() -> Array[int]:
	var out: Array[int] = []
	if backpacks == null:
		return out
	for id: int in backpacks.ids():
		if backpacks.level_of(id) == shown_level:
			out.append(id)
	return out


## True se il segnalino del giocatore si disegna: solo sul livello in cui si trova.
func player_marker_visible() -> bool:
	return player != null and model != null and model.level == shown_level


## Profondità provvisoria del livello, in metri.
static func depth_meters(level: int) -> int:
	return level * DEPTH_PER_LEVEL_M


func _level_count() -> int:
	if model == null or memory == null:
		return 1
	return maxi(1, mini(model.level_count(), memory.level_count()))


func _sync_sources() -> void:
	if _world_root == null:
		return
	var from_root: MapMemory = _world_root.get("map_memory") as MapMemory
	var new_memory: bool = from_root != null and from_root != memory
	if _world_root.model != model or memory == null or new_memory:
		bind_sources(_world_root.model, from_root, _world_root.backpacks, _world_root.player)
	else:
		backpacks = _world_root.backpacks
		player = _world_root.player


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	_layout()
	queue_redraw()


## Riquadri dei pulsanti: chiusura sotto il pulsante delle impostazioni (dove sta il pulsante
## della mappa), zoom e «centra» in basso a destra, selettore del livello in basso a sinistra.
func _layout() -> void:
	var side: float = MapButton.side_for(size.x)
	var margin: float = side * 0.3
	var gap: float = side * 0.18
	var bottom: float = size.y - margin * 2.0
	_rects.clear()
	_rects.resize(Action.size())
	_rects[Action.CLOSE] = MapButton.rect_for(size)
	var right: float = size.x - margin - side
	_rects[Action.CENTER] = Rect2(right, bottom - side, side, side)
	_rects[Action.ZOOM_OUT] = Rect2(right, bottom - side * 2.0 - gap, side, side)
	_rects[Action.ZOOM_IN] = Rect2(right, bottom - side * 3.0 - gap * 2.0, side, side)
	_rects[Action.LEVEL_DOWN] = Rect2(margin, bottom - side, side, side)
	var track: float = side * float(_level_count())
	_rects[Action.LEVEL_UP] = Rect2(margin, bottom - side * 2.0 - track, side, side)


func _process(delta: float) -> void:
	_refresh_textures()
	if _pointers.is_empty() and _velocity.length() > INERTIA_MIN_SPEED:
		pan_by(_velocity * delta)
		_velocity *= exp(-INERTIA_DECAY * delta)
	elif _pointers.is_empty():
		_velocity = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_press(touch.index, touch.position)
			get_viewport().set_input_as_handled()
		else:
			_release(touch.index, touch.position)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		_drag(drag.index, drag.position, drag.relative, drag.velocity)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		_mouse_button(event)
	elif event is InputEventMouseMotion and not Input.is_emulating_touch_from_mouse():
		var motion: InputEventMouseMotion = event
		if (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_drag(0, motion.position, motion.relative, motion.velocity)
		get_viewport().set_input_as_handled()


func _mouse_button(click: InputEventMouseButton) -> void:
	if click.pressed and click.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom_by(1)
	elif click.pressed and click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom_by(-1)
	elif click.button_index == MOUSE_BUTTON_LEFT and not Input.is_emulating_touch_from_mouse():
		if click.pressed:
			_press(0, click.position)
		else:
			_release(0, click.position)
	get_viewport().set_input_as_handled()


func _press(index: int, point: Vector2) -> void:
	for action: int in _rects.size():
		if _rects[action].has_point(point):
			_activate(action)
			return
	for level: int in _level_count():
		if notch_rect(level).has_point(point):
			select_level(level)
			return
	_pointers[index] = point
	_starts[index] = point
	_velocity = Vector2.ZERO
	if _pointers.size() == 1:
		_start_ms = Time.get_ticks_msec()
	elif _pointers.size() == 2:
		_pinch_base = _pinch_distance()


func _drag(index: int, point: Vector2, relative: Vector2, speed: Vector2) -> void:
	if not _pointers.has(index):
		return
	_pointers[index] = point
	if _pointers.size() == 1:
		pan_by(relative)
		_velocity = speed
		_last_drag_ms = Time.get_ticks_msec()
	elif _pointers.size() == 2 and _pinch_base > 1.0:
		var ratio: float = _pinch_distance() / _pinch_base
		if ratio >= PINCH_STEP:
			zoom_by(1)
			_pinch_base = _pinch_distance()
		elif ratio <= 1.0 / PINCH_STEP:
			zoom_by(-1)
			_pinch_base = _pinch_distance()


func _release(index: int, point: Vector2) -> void:
	if not _pointers.has(index):
		return
	var alone: bool = _pointers.size() == 1
	var start: Vector2 = _starts.get(index, point)
	_pointers.erase(index)
	_starts.erase(index)
	if not alone:
		_velocity = Vector2.ZERO
		return
	var now: int = Time.get_ticks_msec()
	if point.distance_to(start) <= TAP_SLOP_PX and now - _start_ms <= TAP_MAX_MS:
		_velocity = Vector2.ZERO
		if (
			now - _last_tap_ms <= DOUBLE_TAP_MS
			and point.distance_to(_last_tap_pos) <= TAP_SLOP_PX * 2.0
		):
			center_on_player()
			_last_tap_ms = -100000
		else:
			_last_tap_ms = now
			_last_tap_pos = point
	elif now - _last_drag_ms > INERTIA_STALE_MS:
		_velocity = Vector2.ZERO


func _pinch_distance() -> float:
	var points: Array[Vector2] = []
	for index: int in _pointers:
		points.append(_pointers[index])
	if points.size() < 2:
		return 0.0
	return points[0].distance_to(points[1])


func _activate(action: int) -> void:
	match action:
		Action.CLOSE:
			close()
		Action.ZOOM_IN:
			zoom_by(1)
		Action.ZOOM_OUT:
			zoom_by(-1)
		Action.CENTER:
			center_on_player()
		Action.LEVEL_UP:
			step_level(-1)
		Action.LEVEL_DOWN:
			step_level(1)


func _clamp_center() -> void:
	var cells: Vector2 = Vector2(WorldParams.SECTION_CELLS)
	_center = Vector2(clampf(_center.x, 0.0, cells.x), clampf(_center.y, 0.0, cells.y))


func _refresh_texts() -> void:
	_text_region = tr(&"ui.map.region_crosta")
	_text_here = tr(&"ui.map.here")
	_text_level = tr(&"ui.map.level").format({"n": shown_level + 1, "total": _level_count()})
	_text_depth = tr(&"ui.map.depth").format({"m": depth_meters(shown_level)})


## Carica o aggiorna la texture di ogni livello solo se la sua memoria è cambiata.
func _refresh_textures() -> void:
	if memory == null:
		return
	var redraw: bool = false
	for level: int in mini(_textures.size(), memory.level_count()):
		var revision: int = memory.revision(level)
		if _textures[level] != null and _texture_revisions[level] == revision:
			continue
		var image: Image = memory.level_image(level)
		if _textures[level] == null:
			_textures[level] = ImageTexture.create_from_image(image)
		else:
			_textures[level].update(image)
		_texture_revisions[level] = revision
		redraw = true
	if redraw:
		queue_redraw()


func _link_known() -> bool:
	for level: int in _level_count():
		var layout: WorldLayout = model.layout_of(level)
		if layout == null or not layout.has_shaft():
			continue
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var cell: Vector2i = layout.shaft_cell + Vector2i(dx, dy)
				if memory.category_at(level, cell) != MapMemory.UNKNOWN:
					return true
	return false


## Direzioni dei collegamenti del livello: -1 verso il livello sopra, +1 verso quello sotto.
func _link_directions(level: int) -> Array[int]:
	var out: Array[int] = []
	var layout: WorldLayout = model.layout_of(level)
	if layout == null or not layout.has_shaft():
		return out
	for step: int in [-1, 1]:
		var other: WorldLayout = model.layout_of(level + step)
		if other != null and other.has_shaft() and other.shaft_cell == layout.shaft_cell:
			out.append(step)
	return out


# --- disegno ---


func _draw() -> void:
	if not _open or model == null or memory == null:
		return
	var k: float = size.x / REFERENCE_WIDTH
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BACKDROP, true)
	var ppc: float = pixels_per_cell()
	var origin: Vector2 = _anchor() - _center * ppc
	var section: Rect2 = Rect2(origin, Vector2(WorldParams.SECTION_CELLS) * ppc)
	draw_rect(section, COLOR_SECTION, true)
	draw_rect(section, COLOR_SECTION_EDGE, false, maxf(2.0, 2.0 * k))
	for step: int in [-1, 1]:
		_draw_level_texture(shown_level + step, section, ADJACENT_ALPHA)
	_draw_level_texture(shown_level, section, 1.0)
	_draw_links(k)
	_draw_station(k)
	_draw_places(k)
	_draw_backpacks(k)
	_draw_player(k)
	_draw_header(k)
	_draw_selector(k)
	_draw_buttons(k)


func _draw_level_texture(level: int, section: Rect2, alpha: float) -> void:
	if level < 0 or level >= _textures.size() or _textures[level] == null:
		return
	if memory.known_count(level) == 0:
		return
	draw_texture_rect(_textures[level], section, false, Color(1.0, 1.0, 1.0, alpha))


func _draw_links(k: float) -> void:
	for cell: Vector2i in link_cells():
		var at: Vector2 = cell_to_screen(cell)
		var radius: float = 26.0 * k
		draw_circle(at, radius, Color(0.0, 0.05, 0.08, 0.85))
		draw_arc(at, radius, 0.0, TAU, 40, COLOR_CYAN, 4.0 * k)
		var directions: Array[int] = _link_directions(shown_level)
		for i: int in directions.size():
			var direction: int = directions[i]
			var sign_y: float = float(direction)
			var spread: float = (float(i) - float(directions.size() - 1) * 0.5) * radius * 0.9
			_draw_arrow(at + Vector2(spread, 0.0), direction > 0, radius * 0.75, COLOR_CYAN)
			var other: int = shown_level + direction
			if memory.known_count(other) > 0:
				var end: Vector2 = at + Vector2(spread, sign_y * (radius + 62.0 * k))
				draw_dashed_line(
					at + Vector2(spread, sign_y * radius), end, COLOR_CYAN, 3.0 * k, 9.0 * k
				)
				var label: String = tr(&"ui.map.level_short").format({"n": other + 1})
				_text(end + Vector2(radius * 0.4, sign_y * 12.0 * k), label, 30.0 * k, COLOR_CYAN)


func _draw_station(k: float) -> void:
	if shown_level != 0:
		return
	var layout: WorldLayout = model.layout_of(0)
	if layout == null or memory.category_at(0, layout.spawn_cell) == MapMemory.UNKNOWN:
		return
	var at: Vector2 = cell_to_screen(layout.spawn_cell)
	var half: float = 15.0 * k
	draw_rect(Rect2(at - Vector2(half, half * 0.6), Vector2(half * 2.0, half * 1.6)), COLOR_AMBER)
	draw_colored_polygon(
		PackedVector2Array(
			[
				at + Vector2(-half * 1.25, -half * 0.6),
				at + Vector2(0.0, -half * 1.7),
				at + Vector2(half * 1.25, -half * 0.6)
			]
		),
		COLOR_AMBER
	)
	draw_rect(
		Rect2(at + Vector2(-half * 0.3, half * 0.1), Vector2(half * 0.6, half * 0.9)), COLOR_OUTLINE
	)


## Luoghi raggiunti (rombo) e lampade accese (punto con anello): solo ciò che il giocatore ha
## fatto, mai ciò che ancora ignora. Se il giocatore non li ha visitati non compaiono.
func _draw_places(k: float) -> void:
	if _world_root == null or _world_root.journal == null or shown_level >= model.level_count():
		return
	var journal: Journal = _world_root.journal
	for place: Dictionary in Survey.landmarks(model, shown_level):
		if not journal.has_visited(place["id"] as int):
			continue
		var at: Vector2 = cell_to_screen(place["center"] as Vector2i)
		var half: float = 12.0 * k
		draw_colored_polygon(
			PackedVector2Array(
				[
					at + Vector2(0.0, -half),
					at + Vector2(half, 0.0),
					at + Vector2(0.0, half),
					at + Vector2(-half, 0.0),
				]
			),
			COLOR_AMBER
		)
	for cell: Vector2i in model.lit_lamp_cells(shown_level):
		var at: Vector2 = cell_to_screen(cell)
		draw_circle(at, 7.0 * k, COLOR_AMBER)
		draw_arc(at, 13.0 * k, 0.0, TAU, 24, COLOR_AMBER, 2.0 * k)


func _draw_backpacks(k: float) -> void:
	if backpacks == null or _icons == null:
		return
	var side: float = 38.0 * k
	var source: Rect2 = Rect2(
		Vector2(
			float(Hud.ICON_BACKPACK % 4) * Hud.ICON_PX, float(Hud.ICON_BACKPACK / 4) * Hud.ICON_PX
		),
		Vector2(Hud.ICON_PX, Hud.ICON_PX)
	)
	for id: int in backpacks_shown():
		var at: Vector2 = cell_to_screen(backpacks.cell_of(id))
		draw_circle(at, side * 0.62, Color(0.0, 0.0, 0.0, 0.75))
		draw_texture_rect_region(
			_icons,
			Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)),
			source,
			Color(0.95, 0.8, 0.5)
		)


func _draw_player(k: float) -> void:
	if not player_marker_visible():
		return
	var cell: Vector2i = WorldParams.cell_of_point(player.center())
	var at: Vector2 = cell_to_screen(cell)
	var angle: float = player.facing.angle() if player.facing != Vector2.ZERO else PI * 0.5
	var radius: float = 20.0 * k
	var points: PackedVector2Array = PackedVector2Array(
		[
			at + Vector2.RIGHT.rotated(angle) * radius,
			at + Vector2.RIGHT.rotated(angle + 2.5) * radius * 0.85,
			at + Vector2.RIGHT.rotated(angle + PI) * radius * 0.35,
			at + Vector2.RIGHT.rotated(angle - 2.5) * radius * 0.85,
		]
	)
	draw_circle(at, radius * 1.55, Color(0.0, 0.0, 0.0, 0.55))
	draw_arc(at, radius * 1.55, 0.0, TAU, 40, COLOR_AMBER, 3.0 * k)
	draw_colored_polygon(points, COLOR_AMBER)
	points.append(points[0])
	draw_polyline(points, COLOR_OUTLINE, 2.0 * k)
	_text(at + Vector2(-radius, -radius * 2.0), _text_here, 30.0 * k, COLOR_AMBER)


func _draw_header(k: float) -> void:
	var margin: float = MapButton.side_for(size.x) * 0.3
	_text(Vector2(margin, margin + 52.0 * k), _text_region, 56.0 * k, COLOR_TEXT)
	_text(Vector2(margin, margin + 52.0 * k + 48.0 * k), _text_level, 40.0 * k, COLOR_AMBER)
	_text(Vector2(margin, margin + 52.0 * k + 90.0 * k), _text_depth, 32.0 * k, COLOR_DIM)
	if model.level == shown_level:
		_text(Vector2(margin, margin + 52.0 * k + 130.0 * k), _text_here, 32.0 * k, COLOR_AMBER)


func _draw_selector(k: float) -> void:
	var up: Rect2 = _rects[Action.LEVEL_UP]
	var down: Rect2 = _rects[Action.LEVEL_DOWN]
	var line_x: float = up.position.x + up.size.x * 0.5
	draw_line(
		Vector2(line_x, up.end.y), Vector2(line_x, down.position.y), Color(COLOR_DIM, 0.6), 3.0 * k
	)
	for level: int in _level_count():
		var rect: Rect2 = notch_rect(level)
		var at: Vector2 = Vector2(line_x, rect.get_center().y)
		var selected: bool = level == shown_level
		draw_circle(at, 17.0 * k, COLOR_AMBER if selected else Color(0.1, 0.12, 0.18))
		draw_arc(at, 17.0 * k, 0.0, TAU, 28, COLOR_AMBER if selected else COLOR_DIM, 3.0 * k)
		if level == model.level:
			draw_arc(at, 29.0 * k, 0.0, TAU, 36, COLOR_AMBER, 3.0 * k)
		var label: String = tr(&"ui.map.level_short").format({"n": level + 1})
		var color: Color = COLOR_TEXT if selected else COLOR_DIM
		_text(at + Vector2(rect.size.y * 0.5, -2.0 * k), label, 38.0 * k, color)
		_text(
			at + Vector2(rect.size.y * 0.5, 30.0 * k),
			"%d m" % depth_meters(level),
			28.0 * k,
			COLOR_DIM
		)
		if level == model.level:
			_text(at + Vector2(rect.size.y * 1.3, -2.0 * k), _text_here, 28.0 * k, COLOR_AMBER)


func _draw_buttons(k: float) -> void:
	var count: int = _level_count()
	for action: int in _rects.size():
		var enabled: bool = true
		match action:
			Action.ZOOM_IN:
				enabled = zoom < ZOOM_MAX
			Action.ZOOM_OUT:
				enabled = zoom > ZOOM_MIN
			Action.LEVEL_UP:
				enabled = shown_level > 0
			Action.LEVEL_DOWN:
				enabled = shown_level < count - 1
		var rect: Rect2 = _rects[action]
		var tint: Color = COLOR_TEXT if enabled else Color(COLOR_DIM, 0.35)
		draw_rect(rect, COLOR_BUTTON, true)
		draw_rect(rect, Color(tint, 0.85), false, 2.5 * k)
		_draw_glyph(action, rect.get_center(), rect.size.x * 0.5, tint, k)
	var zoom_rect: Rect2 = _rects[Action.ZOOM_IN]
	_text(
		Vector2(zoom_rect.position.x + 8.0 * k, zoom_rect.position.y - 14.0 * k),
		"%d×" % zoom,
		36.0 * k,
		COLOR_AMBER
	)


func _draw_glyph(action: int, c: Vector2, half: float, tint: Color, k: float) -> void:
	var w: float = 5.0 * k
	var r: float = half * 0.45
	match action:
		Action.CLOSE:
			draw_line(c + Vector2(-r, -r), c + Vector2(r, r), tint, w)
			draw_line(c + Vector2(-r, r), c + Vector2(r, -r), tint, w)
		Action.ZOOM_IN:
			draw_line(c + Vector2(-r, 0.0), c + Vector2(r, 0.0), tint, w)
			draw_line(c + Vector2(0.0, -r), c + Vector2(0.0, r), tint, w)
		Action.ZOOM_OUT:
			draw_line(c + Vector2(-r, 0.0), c + Vector2(r, 0.0), tint, w)
		Action.CENTER:
			draw_arc(c, r, 0.0, TAU, 28, tint, w)
			draw_circle(c, r * 0.3, tint)
			for angle: float in [0.0, PI * 0.5, PI, PI * 1.5]:
				var dir: Vector2 = Vector2.RIGHT.rotated(angle)
				draw_line(c + dir * r, c + dir * r * 1.45, tint, w)
		Action.LEVEL_UP:
			_draw_arrow(c, false, r * 1.4, tint)
		Action.LEVEL_DOWN:
			_draw_arrow(c, true, r * 1.4, tint)


## Freccia piena verso l'alto o il basso centrata in `c`; `size_px` è la sua altezza.
func _draw_arrow(c: Vector2, down: bool, size_px: float, color: Color) -> void:
	var s: float = 1.0 if down else -1.0
	draw_colored_polygon(
		PackedVector2Array(
			[
				c + Vector2(-size_px * 0.6, -s * size_px * 0.45),
				c + Vector2(size_px * 0.6, -s * size_px * 0.45),
				c + Vector2(0.0, s * size_px * 0.55),
			]
		),
		color
	)


func _text(at: Vector2, text: String, font_size: float, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var px: int = int(font_size)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, 5, COLOR_OUTLINE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, color)
