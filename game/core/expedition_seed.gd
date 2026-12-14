class_name ExpeditionSeed
extends RefCounted
## Seed delle spedizioni (nuove partite).
##
## Il mondo è funzione pura del seed (determinismo, TECHNICAL_DESIGN §6.2): qui si sceglie
## soltanto il seed di una NUOVA spedizione, usando entropia del dispositivo (orologio e
## contatore di avvio). L'entropia non entra mai nella generazione: finisce nel salvataggio
## come intero e da lì il mondo è riproducibile. Un seed si mostra come due gruppi esadecimali
## (`A3F2-91C4`) e si può rigiocare passandolo a `--seed=` (debug) o, in futuro, da interfaccia.

## Seed richiesto «automatico»: usa quello del salvataggio, oppure ne sceglie uno nuovo.
const AUTO: int = -1
## Tentativi massimi per trovare un seed diverso da quelli da evitare (la probabilità di
## una collisione è ~2^-32 a tentativo: il limite serve solo a garantire la terminazione).
const MAX_TRIES: int = 16

## Seed da non riproporre alla prossima scelta (la spedizione appena archiviata): imposto da
## `request_new_after` prima di ricaricare la scena, consumato da `take_pending_avoid`.
static var _avoid: int = AUTO
static var _counter: int = 0


## Seed nuovo a 32 bit (1..2^32-1), diverso da ogni valore di `avoid`. `entropy` sostituisce
## l'orologio (solo test, per risultati ripetibili); -1 = orologio di sistema.
static func fresh(avoid: Array[int] = [], entropy: int = -1) -> int:
	var base: int = entropy
	if base < 0:
		base = int(Time.get_unix_time_from_system() * 1000.0) ^ Time.get_ticks_usec()
	var candidate: int = 0
	for i: int in MAX_TRIES:
		_counter += 1
		candidate = Rng.hash2(Rng.mix32(base), _counter, i) & Rng.MASK32
		if candidate != 0 and not avoid.has(candidate):
			return candidate
	return (candidate % (Rng.MASK32 - 1)) + 1


## Annota che la prossima spedizione non deve ripetere `previous` (poi si ricarica la scena).
static func request_new_after(previous: int) -> void:
	_avoid = previous & Rng.MASK32


## Seed da evitare richiesto con `request_new_after` (`AUTO` se nessuno); si consuma.
static func take_pending_avoid() -> int:
	var value: int = _avoid
	_avoid = AUTO
	return value


## Testo del seed: otto cifre esadecimali in due gruppi, es. `A3F2-91C4`.
static func format(world_seed: int) -> String:
	var hex: String = "%08X" % (world_seed & Rng.MASK32)
	return "%s-%s" % [hex.substr(0, 4), hex.substr(4, 4)]


## Seed da un testo (esadecimale con o senza trattino, o decimale prefissato da `#`);
## `AUTO` se il testo non è valido.
static func parse(text: String) -> int:
	var trimmed: String = text.strip_edges()
	if trimmed.begins_with("#"):
		var digits: String = trimmed.trim_prefix("#")
		if digits.is_empty() or not digits.is_valid_int():
			return AUTO
		var number: int = digits.to_int()
		return number & Rng.MASK32 if number >= 0 else AUTO
	var clean: String = trimmed.replace("-", "").replace(" ", "")
	if clean.is_empty() or clean.length() > 8 or not clean.is_valid_hex_number():
		return AUTO
	return clean.hex_to_int() & Rng.MASK32
