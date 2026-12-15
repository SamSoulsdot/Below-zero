class_name ModuleLibrary
extends RefCounted
## Moduli ambientali autoriali (gen_version >= 4): mappe ASCII compilate al primo uso.
##
## Tutti i moduli sono luoghi di lavoro e di roccia, neutri e fisici: nessun testo,
## nessuna scritta, nessuna implicazione sugli eventi o sul destino della spedizione
## (slot N-01…N-15 non toccati). Legenda dei glifi in `ModuleDef`. Il centro di ogni
## mappa (colonna e riga centrali) è la cella del nodo e deve restare aperto.
## I moduli con rocce interne hanno gli oggetti di scena sotto una cella `#`: la
## regola «un oggetto di scena sta addossato a una parete a nord».
##
## Per i landmark la luce distintiva è dichiarata: ambra (lampade), ciano (cristalli)
## o mista. Da chiamare dal thread principale (la compilazione usa una cache statica).
##
## Due insiemi: gen_version 4 (`MODULES_GEN_VERSION`, congelato: stesse mappe di sempre, nessun
## oggetto interagibile) e gen_version >= 5 (`uses_objects`): gli stessi id con oggetti
## interagibili (`OBJECT_PATCHES`), più otto moduli nuovi e le tasche dei nascondigli. Tutte le
## funzioni di ricerca prendono la versione di generazione (predefinita: la 4).

const DEPOSITO_CANTIERE: Array[String] = [
	"#####################",
	"#####################",
	"#####################",
	"##.CCB.K.L.BC.K.LCB##",
	"##........=........##",
	"##........=........##",
	"##...###..=..###...##",
	"##...CBC=====KCB...##",
	"##........=........##",
	"##..x.....=........##",
	"##.x......=......x.##",
	"##........=........##",
	"#####################",
	"#####################",
	"#####################",
]

const CAMERA_PUNTELLI: Array[String] = [
	"#####################",
	"#####################",
	"#####################",
	"##.L.F.P.F.F.P.F.L.##",
	"##.................##",
	"##........=........##",
	"##....#...#...#....##",
	"##....P...F...P....##",
	"##.===============.##",
	"##........=........##",
	"##....#...#...#....##",
	"##....P...F...P....##",
	"##..x...........x..##",
	"##.................##",
	"#####################",
	"#####################",
	"#####################",
]

const OFFICINA: Array[String] = [
	"#################",
	"#################",
	"#################",
	"##.KK.L.C....L.##",
	"##.~~~~~~~~~~..##",
	"##........####.##",
	"##......=.KCKB.##",
	"##......=......##",
	"##.xx..........##",
	"##...x.........##",
	"##.............##",
	"#################",
	"#################",
]

const SALA_CRISTALLI: Array[String] = [
	"#####################",
	"#####################",
	"#######.1S2.3.#######",
	"#####.3.......1S#####",
	"####2...........2####",
	"###S..............###",
	"###...............###",
	"##1...............3##",
	"##.....#...........##",
	"##.....2...........##",
	"##.......o.o.......##",
	"##........o..#.....##",
	"###..........1....###",
	"###...............###",
	"####.............####",
	"#####...........#####",
	"#######.......#######",
	"#####################",
	"#####################",
]

const BACINO_POZZANGHERE: Array[String] = [
	"#####################",
	"#####################",
	"#####################",
	"######.2.S.2.S.######",
	"###2.S.........2.S###",
	"##..........o......##",
	"#S.......oo...o....2#",
	"#....oo...o...oo....#",
	"#.....o....o........#",
	"##......o..........##",
	"###...............###",
	"######.........######",
	"#####################",
	"#####################",
	"#####################",
]

const PILASTRI_NATURALI: Array[String] = [
	"###################",
	"#########.#########",
	"######.S..1..######",
	"####1........S.####",
	"###.............###",
	"###..##.....##..###",
	"##...##.....##..1##",
	"##...S2.....LS...##",
	"##...............##",
	"#S................#",
	"##...............##",
	"##...............##",
	"##.....##..##....##",
	"###....##..##...###",
	"###....3S..1S...###",
	"####...........####",
	"######.......######",
	"#########.#########",
	"###################",
]

const BINARIO_CIECO: Array[String] = [
	"#####################",
	"#####################",
	"#####################",
	"#..L...C....1.3.S.###",
	"#.................###",
	"#.----------------T.#",
	"#........o........###",
	"#....x............###",
	"#####################",
	"#####################",
	"#####################",
]

const STAZIONE: Array[String] = [
	"###############",
	"#######L#######",
	"####.C...B.####",
	"###C.......C###",
	"##...........##",
	"#K...........K#",
	"#.............#",
	"#.............#",
	".....=====.....",
	"_............._",
	"_............._",
	"_............._",
	"__...........__",
	"___.........___",
	"____.......____",
	"_______._______",
	"_______________",
]

const ANTICAMERA_POZZO: Array[String] = [
	"###############",
	"###############",
	"###############",
	"__.P=L=F=L=P.__",
	"__.=========.__",
	"__.==.....==.__",
	"__.==.....==.__",
	"__.==.....==.__",
	"__.==.....==.__",
	"__.==.....==.__",
	"__.=========.__",
	"__.=========.__",
	"_______________",
	"_______________",
	"_______________",
]

const SOSTA_LAMPADA: Array[String] = [
	"###########",
	"###########",
	"_.CB.L.CB._",
	"_..=====.._",
	"_........._",
	"_........._",
	"_........._",
	"___________",
	"___________",
]

const SCAFFALE_CASSE: Array[String] = [
	"###########",
	"###########",
	"_KCC...BKC_",
	"_..##.##.._",
	"_..BC.CB.._",
	"_........._",
	"_........._",
	"___________",
	"___________",
]

const TAVOLATO: Array[String] = [
	"#############",
	"#############",
	"_.P.L.F...P._",
	"_.=========._",
	"_.=========._",
	"_.=========._",
	"_..........._",
	"_____________",
	"_____________",
]

const CUMULO_CROLLO: Array[String] = [
	"_____________",
	"____...______",
	"__....._##___",
	"__.....####__",
	"_.......###__",
	"_.......P###_",
	"_........S##_",
	"__......x.x__",
	"__.........__",
	"____.....____",
	"_____________",
]

const STALAGMITI: Array[String] = [
	"###########",
	"###########",
	"___.S.S.___",
	"_........._",
	"_........._",
	"_........._",
	"___.....___",
	"___________",
	"___________",
]

const POZZE: Array[String] = [
	"###########",
	"###########",
	"___.S...___",
	"_...oo...._",
	"_..oo..o.._",
	"_....oo..._",
	"___.....___",
	"___________",
	"___________",
]

const NICCHIA_CRISTALLI: Array[String] = [
	"#########",
	"####2####",
	"##31.31##",
	"##.....##",
	"_2.....2_",
	"__.....__",
	"__.....__",
	"____.____",
	"_________",
]

const GEODE_PICCOLO: Array[String] = [
	"#####.#####",
	"###3S..2###",
	"##......S##",
	"##.......##",
	"_2.......3_",
	"__.......__",
	"__.......__",
	"___.....___",
	"_____._____",
]

const SERPENTINA: Array[String] = [
	"#################",
	"#################",
	"#..S....o...1..S#",
	"###############.#",
	"#..1.....S....1.#",
	"#.###############",
	"#..S...o...S....#",
	"#################",
	"#################",
]

const PETTINE: Array[String] = [
	"_______________",
	"###############",
	"###P###L###Y###",
	"###.###.###.###",
	"###.###.###.###",
	"#.............#",
	"###############",
	"_______________",
	"_______________",
]

const POZZA_PROFONDA: Array[String] = [
	"#############",
	"#############",
	"___.S...S.___",
	"_..ooooooo.._",
	"_.ooooooooo._",
	"_..ooooooo.._",
	"___.......___",
	"_____________",
	"_____________",
]

const GROTTA_PRISMI: Array[String] = [
	"###########",
	"###1.G.3###",
	"##.......##",
	"_2.......2_",
	"_....x...._",
	"__.......__",
	"__.......__",
	"___.....___",
	"_____._____",
]

const SALA_TRAVI: Array[String] = [
	"###############",
	"###############",
	"_.Y.W.F.L.W.P._",
	"_.===========._",
	"_............._",
	"_............._",
	"_............._",
	"_______________",
	"_______________",
]

const SALA_MACCHINE: Array[String] = [
	"###################",
	"###################",
	"##YK.A.L.D.L.A.KR##",
	"##...............##",
	"##.####.....####.##",
	"##.BCT-------EQK.##",
	"##...............##",
	"##.x.....o.....x.##",
	"##...............##",
	"###################",
	"###################",
]

const CATTEDRALE_COLONNE: Array[String] = [
	"#####################",
	"#####################",
	"######.2GQS.R3..1####",
	"####23...........####",
	"###1.............1###",
	"##3..##.......##..2##",
	"#....##.......##....#",
	"#....##.......##....#",
	"#....3S.......S2....#",
	"##.................##",
	"###.....o.o.o.....###",
	"####.............####",
	"######.........######",
	"#####################",
	"#####################",
]

const PONTE_FOSSA: Array[String] = [
	"#####################",
	"#####################",
	"##.P.L.R.1...3..L.P##",
	"##.................##",
	"#########===#########",
	"#########===#########",
	"#########===#########",
	"##.K.C.B.===.BE.Q.K##",
	"##.................##",
	"##.x.............x.##",
	"###...............###",
	"#####################",
	"#####################",
]

const TASCA_A: Array[String] = [
	"#######",
	"#.Q.R.#",
	"#.....#",
	"#.....#",
	"#######",
]

const TASCA_B: Array[String] = [
	"#########",
	"#.Q.E.R.#",
	"#.......#",
	"#.......#",
	"#########",
]

const TASCA_C: Array[String] = [
	"#####",
	"#QR.#",
	"#...#",
	"#...#",
	"#####",
]

const TASCA_D: Array[String] = [
	"#########",
	"#.1.Q.R.#",
	"#.......#",
	"#.......#",
	"#.......#",
	"#.......#",
	"#########",
]

## Modifiche gen_version >= 5 alle mappe esistenti: `"x,y,glifo"` sostituisce la cella `(x, y)`
## della mappa di gen 4 con un oggetto interagibile (la regola «parete solida a nord» vale
## come per gli altri oggetti di scena ed è verificata dai test).
const OBJECT_PATCHES: Dictionary[StringName, Array] = {
	&"deposito_cantiere": ["2,3,Q", "17,3,Q", "6,3,E", "8,3,R"],
	&"camera_puntelli": ["4,3,Q", "8,3,R", "12,3,Y", "16,3,M"],
	&"officina": ["5,3,E", "9,3,R", "11,3,E", "11,6,Q"],
	&"sala_cristalli": ["7,2,Q", "13,2,R"],
	&"bacino_pozzanghere": ["10,3,R", "4,4,Q"],
	&"pilastri_naturali": ["11,2,R", "14,3,Q"],
	&"binario_cieco": ["5,3,Q", "9,3,Y", "17,3,R"],
	&"stazione": ["6,2,N", "8,2,L"],
	&"sosta_lampada": ["1,2,M", "5,2,Y"],
	&"scaffale_casse": ["5,2,Q"],
	&"nicchia_cristalli": ["3,2,R"],
}

static var _all: Array[ModuleDef] = []
static var _by_id: Dictionary[StringName, ModuleDef] = {}
static var _all_objects: Array[ModuleDef] = []
static var _by_id_objects: Dictionary[StringName, ModuleDef] = {}


## Tutti i moduli della versione di generazione `gen`, compilati al primo uso.
static func all(gen: int = WorldParams.MODULES_GEN_VERSION) -> Array[ModuleDef]:
	_ensure_loaded()
	return _set_of(gen)


## Il modulo con identificatore `module_id` per la versione `gen` (`null` se non esiste).
static func get_def(module_id: StringName, gen: int = WorldParams.MODULES_GEN_VERSION) -> ModuleDef:
	_ensure_loaded()
	if WorldParams.uses_objects(gen):
		return _by_id_objects.get(module_id)
	return _by_id.get(module_id)


## Gli identificatori di tutti i moduli della versione `gen`, nell'ordine di definizione.
static func ids(gen: int = WorldParams.MODULES_GEN_VERSION) -> Array[StringName]:
	_ensure_loaded()
	var result: Array[StringName] = []
	for def: ModuleDef in _set_of(gen):
		result.append(def.id)
	return result


## I moduli con il ruolo `role` (`ModuleDef.ROLE_*`), nell'ordine di definizione.
static func with_role(role: int, gen: int = WorldParams.MODULES_GEN_VERSION) -> Array[ModuleDef]:
	_ensure_loaded()
	var result: Array[ModuleDef] = []
	for def: ModuleDef in _set_of(gen):
		if def.role == role:
			result.append(def)
	return result


## I landmark con la luce `light` (`ModuleDef.LIGHT_*`), nell'ordine di definizione.
static func landmarks_with_light(
	light: StringName, gen: int = WorldParams.MODULES_GEN_VERSION
) -> Array[ModuleDef]:
	_ensure_loaded()
	var result: Array[ModuleDef] = []
	for def: ModuleDef in _set_of(gen):
		if def.role == ModuleDef.ROLE_LANDMARK and def.light == light:
			result.append(def)
	return result


## I moduli minori del tema `theme` (`AreaTheme.*`), nell'ordine di definizione.
static func minors_with_theme(
	theme: int, gen: int = WorldParams.MODULES_GEN_VERSION
) -> Array[ModuleDef]:
	_ensure_loaded()
	var result: Array[ModuleDef] = []
	for def: ModuleDef in _set_of(gen):
		if def.role == ModuleDef.ROLE_MINOR and def.theme == theme:
			result.append(def)
	return result


static func _set_of(gen: int) -> Array[ModuleDef]:
	return _all_objects if WorldParams.uses_objects(gen) else _all


static func _ensure_loaded() -> void:
	if not _all.is_empty():
		return
	_load_base()
	_load_objects()


## Insieme di gen_version 4: le mappe di sempre, senza oggetti interagibili.
static func _load_base() -> void:
	_add(
		&"deposito_cantiere",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_AMBER,
		false,
		DEPOSITO_CANTIERE
	)
	_add(
		&"camera_puntelli",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_AMBER,
		false,
		CAMERA_PUNTELLI
	)
	_add(
		&"officina",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_AMBER,
		true,
		OFFICINA
	)
	_add(
		&"sala_cristalli",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.CRYSTAL,
		ModuleDef.LIGHT_CYAN,
		false,
		SALA_CRISTALLI
	)
	_add(
		&"bacino_pozzanghere",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.NATURAL,
		ModuleDef.LIGHT_CYAN,
		false,
		BACINO_POZZANGHERE
	)
	_add(
		&"pilastri_naturali",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.NATURAL,
		ModuleDef.LIGHT_MIXED,
		false,
		PILASTRI_NATURALI
	)
	_add(
		&"binario_cieco",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_MIXED,
		false,
		BINARIO_CIECO
	)
	_add(
		&"stazione",
		ModuleDef.ROLE_STATION,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_AMBER,
		false,
		STAZIONE
	)
	_add(
		&"anticamera_pozzo",
		ModuleDef.ROLE_SHAFT,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_AMBER,
		false,
		ANTICAMERA_POZZO
	)
	_add(
		&"sosta_lampada",
		ModuleDef.ROLE_MINOR,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_AMBER,
		false,
		SOSTA_LAMPADA
	)
	_add(
		&"scaffale_casse",
		ModuleDef.ROLE_MINOR,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_AMBER,
		false,
		SCAFFALE_CASSE
	)
	_add(
		&"tavolato", ModuleDef.ROLE_MINOR, AreaTheme.SERVICE, ModuleDef.LIGHT_AMBER, false, TAVOLATO
	)
	_add(
		&"cumulo_crollo",
		ModuleDef.ROLE_MINOR,
		AreaTheme.NATURAL,
		ModuleDef.LIGHT_NONE,
		false,
		CUMULO_CROLLO
	)
	_add(
		&"stalagmiti",
		ModuleDef.ROLE_MINOR,
		AreaTheme.NATURAL,
		ModuleDef.LIGHT_NONE,
		false,
		STALAGMITI
	)
	_add(&"pozze", ModuleDef.ROLE_MINOR, AreaTheme.NATURAL, ModuleDef.LIGHT_NONE, false, POZZE)
	_add(
		&"nicchia_cristalli",
		ModuleDef.ROLE_MINOR,
		AreaTheme.CRYSTAL,
		ModuleDef.LIGHT_NONE,
		false,
		NICCHIA_CRISTALLI
	)
	_add(
		&"geode_piccolo",
		ModuleDef.ROLE_MINOR,
		AreaTheme.CRYSTAL,
		ModuleDef.LIGHT_NONE,
		false,
		GEODE_PICCOLO
	)


static func _add(
	module_id: StringName,
	role: int,
	theme: int,
	light: StringName,
	no_mirror: bool,
	rows: Array[String]
) -> void:
	var def: ModuleDef = ModuleDef.compile(module_id, role, theme, light, no_mirror, rows)
	if def == null:
		return
	_all.append(def)
	_by_id[module_id] = def


## Insieme di gen_version >= 5: gli stessi id con gli oggetti (`OBJECT_PATCHES`), poi i moduli
## nuovi e le tasche dei nascondigli.
static func _load_objects() -> void:
	for base: ModuleDef in _all:
		var rows: Array[String] = _rows_of(base.id)
		_add_objects(
			base.id, base.role, base.theme, base.light, base.no_mirror, _patched(base.id, rows)
		)
	_add_objects(
		&"serpentina",
		ModuleDef.ROLE_MINOR,
		AreaTheme.NATURAL,
		ModuleDef.LIGHT_NONE,
		false,
		SERPENTINA
	)
	_add_objects(
		&"pettine", ModuleDef.ROLE_MINOR, AreaTheme.SERVICE, ModuleDef.LIGHT_AMBER, false, PETTINE
	)
	_add_objects(
		&"pozza_profonda",
		ModuleDef.ROLE_MINOR,
		AreaTheme.NATURAL,
		ModuleDef.LIGHT_NONE,
		false,
		POZZA_PROFONDA
	)
	_add_objects(
		&"grotta_prismi",
		ModuleDef.ROLE_MINOR,
		AreaTheme.CRYSTAL,
		ModuleDef.LIGHT_NONE,
		false,
		GROTTA_PRISMI
	)
	_add_objects(
		&"sala_travi",
		ModuleDef.ROLE_MINOR,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_AMBER,
		false,
		SALA_TRAVI
	)
	_add_objects(
		&"sala_macchine",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_AMBER,
		false,
		SALA_MACCHINE
	)
	_add_objects(
		&"cattedrale_colonne",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.NATURAL,
		ModuleDef.LIGHT_CYAN,
		false,
		CATTEDRALE_COLONNE
	)
	_add_objects(
		&"ponte_fossa",
		ModuleDef.ROLE_LANDMARK,
		AreaTheme.SERVICE,
		ModuleDef.LIGHT_MIXED,
		false,
		PONTE_FOSSA
	)
	_add_objects(
		&"tasca_a", ModuleDef.ROLE_SECRET, AreaTheme.NATURAL, ModuleDef.LIGHT_NONE, true, TASCA_A
	)
	_add_objects(
		&"tasca_b", ModuleDef.ROLE_SECRET, AreaTheme.NATURAL, ModuleDef.LIGHT_NONE, true, TASCA_B
	)
	_add_objects(
		&"tasca_c", ModuleDef.ROLE_SECRET, AreaTheme.NATURAL, ModuleDef.LIGHT_NONE, true, TASCA_C
	)
	_add_objects(
		&"tasca_d", ModuleDef.ROLE_SECRET, AreaTheme.NATURAL, ModuleDef.LIGHT_NONE, true, TASCA_D
	)


static func _add_objects(
	module_id: StringName,
	role: int,
	theme: int,
	light: StringName,
	no_mirror: bool,
	rows: Array[String]
) -> void:
	var def: ModuleDef = ModuleDef.compile(module_id, role, theme, light, no_mirror, rows, true)
	if def == null:
		return
	_all_objects.append(def)
	_by_id_objects[module_id] = def


## Mappa ASCII di gen 4 del modulo `module_id` (le costanti, in maiuscolo).
static func _rows_of(module_id: StringName) -> Array[String]:
	var table: Dictionary[StringName, Array] = {
		&"deposito_cantiere": DEPOSITO_CANTIERE,
		&"camera_puntelli": CAMERA_PUNTELLI,
		&"officina": OFFICINA,
		&"sala_cristalli": SALA_CRISTALLI,
		&"bacino_pozzanghere": BACINO_POZZANGHERE,
		&"pilastri_naturali": PILASTRI_NATURALI,
		&"binario_cieco": BINARIO_CIECO,
		&"stazione": STAZIONE,
		&"anticamera_pozzo": ANTICAMERA_POZZO,
		&"sosta_lampada": SOSTA_LAMPADA,
		&"scaffale_casse": SCAFFALE_CASSE,
		&"tavolato": TAVOLATO,
		&"cumulo_crollo": CUMULO_CROLLO,
		&"stalagmiti": STALAGMITI,
		&"pozze": POZZE,
		&"nicchia_cristalli": NICCHIA_CRISTALLI,
		&"geode_piccolo": GEODE_PICCOLO,
	}
	var rows: Array[String] = []
	rows.assign(table[module_id])
	return rows


## `rows` con le sostituzioni di `OBJECT_PATCHES` per `module_id`.
static func _patched(module_id: StringName, rows: Array[String]) -> Array[String]:
	var result: Array[String] = rows.duplicate()
	var patches: Array = OBJECT_PATCHES.get(module_id, [])
	for patch: String in patches:
		var parts: PackedStringArray = patch.split(",")
		var x: int = parts[0].to_int()
		var y: int = parts[1].to_int()
		var line: String = result[y]
		result[y] = line.substr(0, x) + parts[2] + line.substr(x + 1)
	return result
