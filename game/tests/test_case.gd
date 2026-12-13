class_name TestCase
extends RefCounted
## Classe base dei test del progetto (runner interno, nessuna dipendenza esterna).
##
## Un file di test estende `TestCase`, si chiama `test_*.gd` e contiene metodi
## `test_*`. I metodi possono usare `await`. Le asserzioni non interrompono il
## test: registrano l'errore e proseguono; il runner riporta tutti i fallimenti.

## Il SceneTree in esecuzione, iniettato dal runner (per test che usano nodi).
var tree: SceneTree

var _failures: Array[String] = []
var _assertion_count: int = 0


## Chiamato prima di ogni metodo di test.
func before_each() -> void:
	pass


## Chiamato dopo ogni metodo di test.
func after_each() -> void:
	pass


## Azzera contatori e fallimenti (usato dal runner tra un test e l'altro).
func reset_results() -> void:
	_failures.clear()
	_assertion_count = 0


## Messaggi dei fallimenti registrati dall'ultimo `reset_results()`.
func get_failures() -> Array[String]:
	return _failures


## Numero di asserzioni eseguite dall'ultimo `reset_results()`.
func get_assertion_count() -> int:
	return _assertion_count


## Registra un fallimento esplicito.
func fail(message: String) -> void:
	_assertion_count += 1
	_failures.append(_where() + message)


## Fallisce se `condition` non è vera.
func assert_true(condition: bool, message: String = "atteso true") -> void:
	_assertion_count += 1
	if not condition:
		_failures.append(_where() + message)


## Fallisce se `condition` non è falsa.
func assert_false(condition: bool, message: String = "atteso false") -> void:
	_assertion_count += 1
	if condition:
		_failures.append(_where() + message)


## Fallisce se `actual != expected` (confronto per valore e per tipo).
func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	_assertion_count += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		_failures.append(
			_where() + "%s atteso %s, ottenuto %s" % [message, str(expected), str(actual)]
		)


## Fallisce se `actual == expected`.
func assert_ne(actual: Variant, expected: Variant, message: String = "") -> void:
	_assertion_count += 1
	if typeof(actual) == typeof(expected) and actual == expected:
		_failures.append(_where() + "%s atteso valore diverso da %s" % [message, str(expected)])


## Fallisce se i due float differiscono più di `epsilon`.
func assert_almost_eq(
	actual: float, expected: float, epsilon: float = 0.0001, message: String = ""
) -> void:
	_assertion_count += 1
	if absf(actual - expected) > epsilon:
		_failures.append(
			_where() + "%s atteso %s ± %s, ottenuto %s" % [message, expected, epsilon, actual]
		)


## Fallisce se i due vettori differiscono più di `epsilon` su una componente.
func assert_vec2_almost_eq(
	actual: Vector2, expected: Vector2, epsilon: float = 0.0001, message: String = ""
) -> void:
	_assertion_count += 1
	if absf(actual.x - expected.x) > epsilon or absf(actual.y - expected.y) > epsilon:
		_failures.append(
			_where() + "%s atteso %s ± %s, ottenuto %s" % [message, expected, epsilon, actual]
		)


func _where() -> String:
	var stack: Array = get_stack()
	# stack[0] è questa funzione, stack[1] l'asserzione, stack[2] il chiamante.
	if stack.size() > 2:
		var frame: Dictionary = stack[2]
		return "%s:%d: " % [str(frame.get("source", "?")).get_file(), int(frame.get("line", 0))]
	return ""
