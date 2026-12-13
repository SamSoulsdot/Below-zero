extends TestCase
## La scena principale si carica e ha l'ossatura di TECHNICAL_DESIGN §3.1.

const MAIN_SCENE: PackedScene = preload("res://main.tscn")


func test_main_scene_structure() -> void:
	var packed: PackedScene = MAIN_SCENE
	assert_true(packed != null, "main.tscn caricabile")
	if packed == null:
		return
	var main: Node = packed.instantiate()
	assert_true(main.has_node("WorldViewportContainer/WorldViewport"), "contenitore del mondo")
	assert_true(main.has_node("UILayer"), "livello UI")
	assert_true(main.has_node("Overlay"), "livello overlay")
	var container: SubViewportContainer = (
		main.get_node("WorldViewportContainer") as SubViewportContainer
	)
	assert_true(container.stretch, "il contenitore scala il viewport")
	assert_eq(
		container.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "filtro NEAREST sul mondo"
	)
	assert_eq(
		main.get_node("WorldViewportContainer/WorldViewport").size,
		Vector2i(270, 600),
		"risoluzione logica di riferimento"
	)
	main.free()


func test_main_scene_enters_tree() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	assert_true(main.is_inside_tree(), "la scena entra nell'albero")
	assert_true(main.is_node_ready(), "la scena è pronta")
	tree.root.remove_child(main)
	main.free()
