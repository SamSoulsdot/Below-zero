extends TestCase
## Controllo dell'immagine del mondo (`RenderCheck`): regressione del «mondo grigio».

const BACKDROP: Color = Color(0.0274510, 0.0313725, 0.0470588, 1)


func _image(fill: Color) -> Image:
	var image: Image = Image.create(270, 600, false, Image.FORMAT_RGBA8)
	image.fill(fill)
	return image


func _light_center(image: Image, radius: int, color: Color) -> void:
	var center: Vector2i = image.get_size() / 2
	for y: int in range(center.y - radius, center.y + radius):
		for x: int in range(center.x - radius, center.x + radius):
			if Vector2i(x, y).distance_to(center) <= radius:
				image.set_pixel(x, y, color)


func test_only_backdrop_fails() -> void:
	var result: Dictionary = RenderCheck.evaluate(_image(BACKDROP))
	assert_false(result["ok"], "solo sfondo: il mondo illuminato non è stato disegnato")
	assert_almost_eq(result["lit_fraction"], 0.0, 0.0001)


func test_lit_area_around_player_passes() -> void:
	var image: Image = _image(BACKDROP)
	_light_center(image, 40, Color(0.47, 0.39, 0.25))
	var result: Dictionary = RenderCheck.evaluate(image)
	assert_true(result["ok"], RenderCheck.format(result))


func test_unlit_sprites_off_center_do_not_pass() -> void:
	# Caso dell'emulatore: solo oggetti non illuminati (cristalli) lontani dal centro.
	var image: Image = _image(BACKDROP)
	for y: int in range(20, 40):
		for x: int in range(180, 190):
			image.set_pixel(x, y, Color(0.2, 0.9, 0.9))
	assert_false(RenderCheck.evaluate(image)["ok"])


func test_tiny_image_fails_safely() -> void:
	assert_false(RenderCheck.evaluate(_image(Color.WHITE).get_region(Rect2i(0, 0, 2, 2)))["ok"])


func test_format_has_marker() -> void:
	var line: String = RenderCheck.format(RenderCheck.evaluate(_image(BACKDROP)))
	assert_true(line.begins_with("WORLD_CHECK ok=false"), line)


func test_uniform_clear_grey_fails() -> void:
	# Guasto reale su emulatore: niente di illuminato, resta il grigio di pulizia (0,3).
	var result: Dictionary = RenderCheck.evaluate(_image(Color(0.3, 0.3, 0.3)))
	assert_false(result["ok"], RenderCheck.format(result))
	assert_almost_eq(result["stddev"], 0.0, 0.001)


func test_uniform_bright_image_fails() -> void:
	assert_false(RenderCheck.evaluate(_image(Color(0.8, 0.7, 0.5)))["ok"])
