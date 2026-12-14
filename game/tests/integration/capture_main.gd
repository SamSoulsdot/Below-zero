extends SceneTree
## Cattura uno screenshot della scena principale (verifica visiva, richiede un display).
##
## Uso (vedi tools/check_game.py --visual):
##   godot --path game --rendering-driver opengl3 \
##     --script res://tests/integration/capture_main.gd -- --ephemeral --out=/percorso/file.png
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
	# Regressione «mondo grigio» (Android, 2026-12-14). Due controlli:
	# 1. sonda: il driver disegna gli elementi 2D illuminati (indipendente dallo stato);
	# 2. immagine del mondo: tessere illuminate attorno al giocatore, con variazione
	#    (stato noto solo con `--ephemeral`: Energia piena, nessun salvataggio locale).
	var check: Dictionary = RenderCheck.evaluate(main.call("world_image") as Image)
	print(RenderCheck.format(check))
	var probe: RenderProbe = RenderProbe.new()
	root.add_child(probe)
	var probe_result: Dictionary = await probe.run()
	print(RenderProbe.format(probe_result))
	quit(0 if check["ok"] and probe_result["ok"] else 1)
