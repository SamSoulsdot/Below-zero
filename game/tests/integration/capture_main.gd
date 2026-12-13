extends SceneTree
## Cattura uno screenshot della scena principale (verifica visiva, richiede un display).
##
## Uso (vedi tools/check_game.py --visual):
##   godot --path game --rendering-driver opengl3 \
##     --script res://tests/integration/capture_main.gd -- --out=/percorso/file.png
##
## Non gira con `--headless` (il driver headless non disegna). Stampa la GPU usata:
## con Xvfb/Mesa è rendering software, con un PC dotato di GPU è l'hardware reale.

const FRAMES_TO_WAIT: int = 5


func _initialize() -> void:
	var out_path: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i: int in FRAMES_TO_WAIT:
		await process_frame
	var image: Image = root.get_texture().get_image()
	print(
		"CAPTURE adapter=%s size=%s" % [RenderingServer.get_video_adapter_name(), image.get_size()]
	)
	if out_path == "" or image.save_png(out_path) != OK:
		print("CAPTURE_ERROR salvataggio non riuscito")
		quit(1)
		return
	print("CAPTURE_OK %s" % out_path)
	quit(0)
