class_name DecorPainter
extends RefCounted
## Oggetti di scena e decalcomanie di una cella in base al tema d'area (gen_version 4).
##
## Funzione pura di `(layout, cella, parete a nord)`: usa solo `Rng` e `ValueNoise` a interi.
## Usa SOLO i codici di `ChunkData`: 1..3 cristalli, 4..11 oggetti di scena (validi solo con
## la cella a nord solida), 32..37 decalcomanie (valide su ogni cella aperta). Una cella ha
## un solo valore di `decor`. Solo ambiente fisico neutro.
##
## Lavorato (`SERVICE`): telai ogni 6–8 celle lungo le pareti a nord, una lampada ogni ~14,
## qualche cassa o barile, cavi e rotaie. Naturale: stalagmiti e pozzanghere. Cristallo:
## cristalli fitti. Frattura (zone fragili): puntelli e telai e fuliggine.
##
## Con gen_version >= 5 (`WorldParams.uses_objects`) si aggiunge qualche pezzo di scenografia
## (codici `DECOR_SCENERY_FIRST..LAST`, solo visivi): grappolo grande di cristalli nelle zone a
## cristallo, colonna di roccia nelle naturali, pila di travi nelle fratture, serbatoio, argano,
## tubature e pila di travi nelle lavorate. Le probabilità stanno sotto il 5% per cella con parete
## a nord; le gen 4 non cambiano.

## Spaziatura dei telai: segmenti di `FRAME_SPAN` celle con un telaio in una delle prime due.
const FRAME_SPAN: int = 7
## Spaziatura media delle lampade: un segmento di `LAMP_SPAN` celle con una lampada.
const LAMP_SPAN: int = 14
const LAMP_OFFSET: int = 3
const LAMP_JITTER: int = 8
## Un telaio su `FRAME_POST_ONE_IN` è un palo singolo.
const FRAME_POST_ONE_IN: int = 4
## Probabilità (per mille) di oggetti di scena sulle celle con parete a nord.
const SERVICE_CRATE_PERMILLE: int = 8
const SERVICE_BARREL_PERMILLE: int = 6
const NATURAL_STALAGMITE_PERMILLE: int = 40
const CRYSTAL_STALAGMITE_PERMILLE: int = 18
const FRACTURE_POST_PERMILLE: int = 40
const FRACTURE_FRAME_PERMILLE: int = 22
## Probabilità di base dei cristalli (per mille) fuori dalle camere a cristalli, per tema.
const SERVICE_CRYSTAL_PERMILLE: int = 3
const NATURAL_CRYSTAL_PERMILLE: int = 22
const CRYSTAL_CRYSTAL_PERMILLE: int = 60
const FRACTURE_CRYSTAL_PERMILLE: int = 5
## Cavi: tratti di `CABLE_SPAN` celle lungo la parete, lunghi `CABLE_RUN`, su `CABLE_PERCENT`%.
const CABLE_SPAN: int = 24
const CABLE_RUN: int = 18
const CABLE_PERCENT: int = 35
## Pozzanghere: rumore a grappoli (soglia) più una probabilità per cella.
const PUDDLE_SCALE: int = 7
const NATURAL_PUDDLE_NOISE: int = 204
const NATURAL_PUDDLE_PERCENT: int = 28
const CRYSTAL_PUDDLE_NOISE: int = 218
const CRYSTAL_PUDDLE_PERCENT: int = 25
const FRACTURE_SOOT_PERMILLE: int = 90
## Raggio (Chebyshev) attorno al pozzo senza decorazioni di tema.
const SHAFT_CLEAR_RADIUS: int = 2

const SALT_FRAME: int = 0x2301
const SALT_LAMP: int = 0x2302
const SALT_PROP: int = 0x2303
const SALT_CABLE: int = 0x2304
const SALT_PUDDLE: int = 0x2305
const SALT_SOOT: int = 0x2306
const SALT_SCENERY: int = 0x2307
## Probabilità (per mille) di scenografia (gen >= 5) sulle celle con parete a nord, per tema.
const SERVICE_SCENERY_PERMILLE: int = 40
const NATURAL_SCENERY_PERMILLE: int = 25
const CRYSTAL_SCENERY_PERMILLE: int = 50
const FRACTURE_SCENERY_PERMILLE: int = 30


## Decorazione di tema della cella aperta `(x, y)`; `north_solid` dice se la cella a nord è
## solida. 0 = nessuna.
static func decor_at(layout: WorldLayout, x: int, y: int, north_solid: bool) -> int:
	if layout.has_shaft():
		var d: Vector2i = Vector2i(x, y) - layout.shaft_cell
		if maxi(absi(d.x), absi(d.y)) <= SHAFT_CLEAR_RADIUS:
			return ChunkData.DECOR_NONE
	var index: int = y * WorldParams.SECTION_CELLS.x + x
	var theme: int = layout.theme_map[index]
	if north_solid:
		var prop: int = _wall_prop(layout, x, y, theme)
		if prop != ChunkData.DECOR_NONE:
			return prop
		var crystal: int = ChunkGenerator.crystal_at(layout, x, y, _crystal_permille(theme))
		if crystal != ChunkData.DECOR_NONE:
			return crystal
		if theme == AreaTheme.SERVICE and _on_cable_run(layout, x, y):
			return ChunkData.DECOR_CABLE_H
	var track: int = layout.track_map[index]
	if track != ChunkData.DECOR_NONE:
		return track
	return _floor_decal(layout, x, y, theme)


## Filtra il codice di decorazione di un modulo: un oggetto di scena o un cristallo vale solo
## con la parete a nord solida; le decalcomanie valgono su ogni cella aperta.
static func valid_code(code: int, north_solid: bool) -> int:
	if code == ChunkData.DECOR_NONE:
		return code
	if code >= ChunkData.DECOR_FLOOR_FIRST:
		return code
	return code if north_solid else ChunkData.DECOR_NONE


## Scenografia (gen >= 5) della cella con parete a nord: 0 se nessuna. Il tipo dipende dal tema
## (codici `ChunkData.DECOR_SCENERY_FIRST + 0..5`: 0 grappolo di cristalli, 1 colonna di roccia,
## 2 pila di travi, 3 serbatoio, 4 argano, 5 tubature).
static func _scenery(world_seed: int, x: int, y: int, theme: int) -> int:
	var roll: int = Rng.hash3(world_seed, x, y, SALT_SCENERY)
	var pick: int = (roll >> 12) % 4
	var permille: int = NATURAL_SCENERY_PERMILLE
	var kind: int = 1
	match theme:
		AreaTheme.SERVICE:
			permille = SERVICE_SCENERY_PERMILLE
			kind = 2 + pick
		AreaTheme.CRYSTAL:
			permille = CRYSTAL_SCENERY_PERMILLE
			kind = 0
		AreaTheme.FRACTURE:
			permille = FRACTURE_SCENERY_PERMILLE
			kind = 2
	if roll % 1000 >= permille:
		return ChunkData.DECOR_NONE
	return ChunkData.DECOR_SCENERY_FIRST + kind


static func _crystal_permille(theme: int) -> int:
	match theme:
		AreaTheme.SERVICE:
			return SERVICE_CRYSTAL_PERMILLE
		AreaTheme.CRYSTAL:
			return CRYSTAL_CRYSTAL_PERMILLE
		AreaTheme.FRACTURE:
			return FRACTURE_CRYSTAL_PERMILLE
	return NATURAL_CRYSTAL_PERMILLE


static func _wall_prop(layout: WorldLayout, x: int, y: int, theme: int) -> int:
	var roll: int = Rng.hash3(layout.world_seed, x, y, SALT_PROP) % 1000
	var code: int = ChunkData.DECOR_NONE
	match theme:
		AreaTheme.SERVICE:
			code = _service_prop(layout.world_seed, x, y, roll)
		AreaTheme.FRACTURE:
			if roll < FRACTURE_POST_PERMILLE:
				code = ChunkData.DECOR_TIMBER_POST
			elif roll < FRACTURE_POST_PERMILLE + FRACTURE_FRAME_PERMILLE:
				code = ChunkData.DECOR_TIMBER_FRAME
		AreaTheme.CRYSTAL:
			if roll < CRYSTAL_STALAGMITE_PERMILLE:
				code = ChunkData.DECOR_STALAGMITE
		_:
			if roll < NATURAL_STALAGMITE_PERMILLE:
				code = ChunkData.DECOR_STALAGMITE
	if code == ChunkData.DECOR_NONE and WorldParams.uses_objects(layout.gen_version):
		code = _scenery(layout.world_seed, x, y, theme)
	return code


## Telaio ogni 6-8 celle, lampada ogni ~14, qualche cassa o barile (tema lavorato).
static func _service_prop(world_seed: int, x: int, y: int, roll: int) -> int:
	var frame_seg: int = _floor_div(x, FRAME_SPAN)
	var frame_x: int = frame_seg * FRAME_SPAN
	frame_x += Rng.hash3(world_seed, frame_seg, y, SALT_FRAME) % 2
	if x == frame_x:
		if roll % FRAME_POST_ONE_IN == 0:
			return ChunkData.DECOR_TIMBER_POST
		return ChunkData.DECOR_TIMBER_FRAME
	var lamp_seg: int = _floor_div(x, LAMP_SPAN)
	var lamp_x: int = lamp_seg * LAMP_SPAN + LAMP_OFFSET
	lamp_x += Rng.hash3(world_seed, lamp_seg, y, SALT_LAMP) % LAMP_JITTER
	var code: int = ChunkData.DECOR_NONE
	if x == lamp_x:
		code = ChunkData.DECOR_LAMP
	elif roll < SERVICE_CRATE_PERMILLE:
		code = ChunkData.DECOR_CRATE
	elif roll < SERVICE_CRATE_PERMILLE + SERVICE_BARREL_PERMILLE:
		code = ChunkData.DECOR_BARREL
	return code


## True se la cella sta in un tratto di cavo lungo la parete (lavorato).
static func _on_cable_run(layout: WorldLayout, x: int, y: int) -> bool:
	var seg: int = _floor_div(x, CABLE_SPAN)
	if Rng.hash3(layout.world_seed, seg, y, SALT_CABLE) % 100 >= CABLE_PERCENT:
		return false
	return x - seg * CABLE_SPAN < CABLE_RUN


## Decalcomania del pavimento senza parete a nord: pozzanghere (naturale, cristallo) e
## fuliggine (frattura).
static func _floor_decal(layout: WorldLayout, x: int, y: int, theme: int) -> int:
	var world_seed: int = layout.world_seed
	match theme:
		AreaTheme.FRACTURE:
			if Rng.hash3(world_seed, x, y, SALT_SOOT) % 1000 < FRACTURE_SOOT_PERMILLE:
				return ChunkData.DECOR_SOOT
		AreaTheme.NATURAL:
			if _puddle(world_seed, x, y, NATURAL_PUDDLE_NOISE, NATURAL_PUDDLE_PERCENT):
				return ChunkData.DECOR_PUDDLE
		AreaTheme.CRYSTAL:
			if _puddle(world_seed, x, y, CRYSTAL_PUDDLE_NOISE, CRYSTAL_PUDDLE_PERCENT):
				return ChunkData.DECOR_PUDDLE
	return ChunkData.DECOR_NONE


static func _puddle(world_seed: int, x: int, y: int, noise_min: int, percent: int) -> bool:
	if ValueNoise.sample(world_seed + SALT_PUDDLE, x, y, PUDDLE_SCALE) <= noise_min:
		return false
	return Rng.hash3(world_seed, x, y, SALT_PUDDLE) % 100 < percent


static func _floor_div(value: int, divisor: int) -> int:
	return (value - posmod(value, divisor)) / divisor
