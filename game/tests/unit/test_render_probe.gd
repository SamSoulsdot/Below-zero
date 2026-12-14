extends TestCase
## Sonda di rendering (`RenderProbe.evaluate`) su immagini sintetiche: i guasti noti
## (elemento illuminato non disegnato, luce non applicata, grigio di pulizia) falliscono.
## La sonda reale richiede un driver che disegna: è eseguita da check_game (passo 9) e
## dalle build di debug su emulatore/dispositivo.

const S: int = RenderProbe.SIZE


func _image(fill: Color) -> Image:
	var image: Image = Image.create(S, S, false, Image.FORMAT_RGBA8)
	image.fill(fill)
	return image


func _healthy() -> Image:
	var image: Image = _image(Color.BLACK)
	var half: int = RenderProbe.LIGHT_SIZE / 2
	for y: int in range(S / 2 - half, S / 2 + half):
		for x: int in range(S / 2 - half, S / 2 + half):
			image.set_pixel(x, y, RenderProbe.LIGHT_COLOR)
	return image


func test_healthy_render_passes() -> void:
	var result: Dictionary = RenderProbe.evaluate(_healthy())
	assert_true(result["ok"], RenderProbe.format(result))
	assert_true(RenderProbe.format(result).begins_with("RENDER_CHECK ok=true"))


func test_lit_item_not_drawn_shows_sentinel_and_fails() -> void:
	var result: Dictionary = RenderProbe.evaluate(_image(RenderProbe.SENTINEL))
	assert_false(result["ok"])
	assert_eq(result["sentinel_pixels"], S * S)


func test_partial_sentinel_fails() -> void:
	var image: Image = _healthy()
	image.set_pixel(0, 0, RenderProbe.SENTINEL)
	assert_false(RenderProbe.evaluate(image)["ok"])


func test_light_not_applied_fails() -> void:
	assert_false(RenderProbe.evaluate(_image(Color.BLACK))["ok"])
	assert_false(RenderProbe.evaluate(_image(Color.WHITE))["ok"], "bianco: luce non modulata")


func test_clear_grey_fails() -> void:
	var result: Dictionary = RenderProbe.evaluate(_image(Color(0.3, 0.3, 0.3)))
	assert_false(result["ok"], RenderProbe.format(result))


func test_missing_image_is_skipped_not_ok() -> void:
	var result: Dictionary = RenderProbe.evaluate(null)
	assert_false(result["ok"])
	assert_true(result["skipped"])
	assert_true(RenderProbe.format(result).contains("skipped"))
	assert_false(RenderProbe.evaluate(Image.create(4, 4, false, Image.FORMAT_RGBA8))["ok"])
