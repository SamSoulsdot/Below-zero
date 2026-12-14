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

static var _all: Array[ModuleDef] = []
static var _by_id: Dictionary[StringName, ModuleDef] = {}


## Tutti i moduli, compilati al primo uso.
static func all() -> Array[ModuleDef]:
	_ensure_loaded()
	return _all


## Il modulo con identificatore `module_id` (`null` se non esiste).
static func get_def(module_id: StringName) -> ModuleDef:
	_ensure_loaded()
	return _by_id.get(module_id)


## I moduli con il ruolo `role` (`ModuleDef.ROLE_*`), nell'ordine di definizione.
static func with_role(role: int) -> Array[ModuleDef]:
	_ensure_loaded()
	var result: Array[ModuleDef] = []
	for def: ModuleDef in _all:
		if def.role == role:
			result.append(def)
	return result


## I landmark con la luce `light` (`ModuleDef.LIGHT_*`), nell'ordine di definizione.
static func landmarks_with_light(light: StringName) -> Array[ModuleDef]:
	_ensure_loaded()
	var result: Array[ModuleDef] = []
	for def: ModuleDef in _all:
		if def.role == ModuleDef.ROLE_LANDMARK and def.light == light:
			result.append(def)
	return result


## I moduli minori del tema `theme` (`AreaTheme.*`), nell'ordine di definizione.
static func minors_with_theme(theme: int) -> Array[ModuleDef]:
	_ensure_loaded()
	var result: Array[ModuleDef] = []
	for def: ModuleDef in _all:
		if def.role == ModuleDef.ROLE_MINOR and def.theme == theme:
			result.append(def)
	return result


static func _ensure_loaded() -> void:
	if not _all.is_empty():
		return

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
