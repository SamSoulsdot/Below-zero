extends SceneTree
## Runner di test interno (nessuna dipendenza esterna).
##
## Uso:
##   godot --headless --path game --script res://tests/run_tests.gd -- [opzioni]
##
## Opzioni (dopo `--`):
##   --dir=res://percorso   cartella da scandire (default res://tests/unit)
##   --filter=testo         esegue solo i test il cui nome «file::metodo» contiene testo
##   --json=percorso        scrive anche un report JSON (percorso assoluto di file)
##
## Codice di uscita: 0 se tutti i test passano, 1 se qualcosa fallisce, non viene
## trovato alcun test o un file di test non si carica. Un test senza asserzioni è
## considerato fallito (di solito segnala un errore di script a metà del test).

const DEFAULT_DIR: String = "res://tests/unit"
const TEST_FILE_PREFIX: String = "test_"
const TEST_METHOD_PREFIX: String = "test_"


func _initialize() -> void:
	var opts: Dictionary = _parse_args(OS.get_cmdline_user_args())
	var dir: String = opts.get("dir", DEFAULT_DIR)
	var filter: String = opts.get("filter", "")
	var results: Array[Dictionary] = await _run_directory(dir, filter)
	var code: int = _report(results, opts.get("json", ""))
	quit(code)


func _parse_args(args: PackedStringArray) -> Dictionary:
	var opts: Dictionary = {}
	for arg: String in args:
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			opts[parts[0]] = parts[1]
	return opts


func _run_directory(dir_path: String, filter: String) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		results.append(_error_result(dir_path, "cartella dei test non apribile"))
		return results
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for file_name: String in files:
		if not (file_name.begins_with(TEST_FILE_PREFIX) and file_name.ends_with(".gd")):
			continue
		var path: String = dir_path.path_join(file_name)
		var file_results: Array[Dictionary] = await _run_file(path, file_name, filter)
		results.append_array(file_results)
	return results


func _run_file(path: String, file_name: String, filter: String) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var script: GDScript = load(path) as GDScript
	if script == null or not script.can_instantiate():
		results.append(_error_result(file_name, "script non caricabile (errore di sintassi?)"))
		return results
	var instance: Variant = script.new()
	if not instance is TestCase:
		results.append(_error_result(file_name, "il file di test non estende TestCase"))
		return results
	var case: TestCase = instance
	case.tree = self
	var methods: Array[String] = []
	for entry: Dictionary in script.get_script_method_list():
		var method_name: String = entry["name"]
		if method_name.begins_with(TEST_METHOD_PREFIX):
			methods.append(method_name)
	methods.sort()
	for method_name: String in methods:
		var full_name: String = "%s::%s" % [file_name, method_name]
		if filter != "" and not full_name.contains(filter):
			continue
		case.reset_results()
		case.before_each()
		var started: int = Time.get_ticks_usec()
		await case.call(method_name)
		var elapsed_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		case.after_each()
		var failures: Array[String] = case.get_failures().duplicate()
		var asserts: int = case.get_assertion_count()
		if asserts == 0:
			failures.append("nessuna asserzione eseguita (test interrotto o vuoto)")
		(
			results
			. append(
				{
					"name": full_name,
					"passed": failures.is_empty(),
					"assertions": asserts,
					"ms": elapsed_ms,
					"failures": failures,
				},
			)
		)
	return results


func _error_result(name: String, message: String) -> Dictionary:
	return {"name": name, "passed": false, "assertions": 0, "ms": 0.0, "failures": [message]}


func _report(results: Array[Dictionary], json_path: String) -> int:
	var passed: int = 0
	var assertions: int = 0
	for r: Dictionary in results:
		assertions += int(r["assertions"])
		if r["passed"]:
			passed += 1
			print("[PASS] %s (%d asserzioni, %.1f ms)" % [r["name"], r["assertions"], r["ms"]])
		else:
			print("[FAIL] %s" % r["name"])
			for message: String in r["failures"]:
				print("       - %s" % message)
	var failed: int = results.size() - passed
	print(
		(
			"RESULT: %d test, %d superati, %d falliti, %d asserzioni"
			% [results.size(), passed, failed, assertions]
		)
	)
	if json_path != "":
		var out: FileAccess = FileAccess.open(json_path, FileAccess.WRITE)
		if out != null:
			(
				out
				. store_string(
					JSON.stringify(
						{
							"total": results.size(),
							"passed": passed,
							"failed": failed,
							"assertions": assertions,
							"results": results
						},
						"\t"
					),
				)
			)
	if results.is_empty():
		print("ERRORE: nessun test trovato")
		return 1
	return 0 if failed == 0 else 1
