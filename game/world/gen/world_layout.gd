class_name WorldLayout
extends RefCounted
## Disposizione a grande scala della sezione: camere, gallerie e punto di partenza.
##
## È una funzione pura del solo `world_seed`: stessa disposizione su qualsiasi
## piattaforma e indipendente dall'ordine di visita dei chunk. Le gallerie
## collegano le camere in sequenza (più due collegamenti alternativi), così la
## sezione è percorribile per costruzione; `WorldValidator` lo verifica.

const CHAMBER_RADIUS_MIN: int = 5
const CHAMBER_RADIUS_SPREAD: int = 4
const SPAWN_CHAMBER_RADIUS: int = 7
const CORRIDOR_RADIUS: int = 2
const CORRIDOR_WOBBLE: int = 6
const CORRIDOR_WOBBLE_SCALE: int = 12
const EDGE_MARGIN: int = 14
## Collegamenti alternativi tra camere non consecutive (indici dei waypoint).
const EXTRA_LINKS: Array[Vector2i] = [Vector2i(1, 3), Vector2i(4, 6)]

var world_seed: int
var waypoints: Array[Vector2i] = []
var chamber_radius: PackedInt32Array = PackedInt32Array()
## True per le camere con grappoli di cristalli turchesi (luce fredda).
var crystal_chamber: PackedByteArray = PackedByteArray()
## Dischi di galleria: terne consecutive (x, y, raggio).
var corridor_discs: PackedInt32Array = PackedInt32Array()
var spawn_cell: Vector2i


func _init(seed_value: int) -> void:
	world_seed = seed_value & Rng.MASK32
	_build_waypoints()
	spawn_cell = waypoints[0]
	for k: int in range(WorldParams.WAYPOINT_COUNT - 1):
		_add_corridor(waypoints[k], waypoints[k + 1], 100 + k)
	for i: int in EXTRA_LINKS.size():
		var link: Vector2i = EXTRA_LINKS[i]
		_add_corridor(waypoints[link.x], waypoints[link.y], 200 + i)


## Raggio della camera `k`, in celle.
func radius_of(k: int) -> int:
	return chamber_radius[k]


func _build_waypoints() -> void:
	var size: Vector2i = WorldParams.SECTION_CELLS
	var count: int = WorldParams.WAYPOINT_COUNT
	for k: int in count:
		var x: int = 24 + Rng.hash2(world_seed, k, 11) % (size.x - 48)
		var y: int = EDGE_MARGIN + k * (size.y - 2 * EDGE_MARGIN) / (count - 1)
		y += int(Rng.hash2(world_seed, k, 12) % 11) - 5
		if k == 0:
			x = 48 + Rng.hash2(world_seed, k, 11) % 32
			y = EDGE_MARGIN
		y = clampi(y, EDGE_MARGIN, size.y - EDGE_MARGIN)
		waypoints.append(Vector2i(x, y))
		var radius: int = CHAMBER_RADIUS_MIN + Rng.hash2(world_seed, k, 13) % CHAMBER_RADIUS_SPREAD
		if k == 0:
			radius = SPAWN_CHAMBER_RADIUS
		chamber_radius.append(radius)
		crystal_chamber.append(1 if k % 2 == 0 else 0)


func _add_corridor(from: Vector2i, to: Vector2i, stream: int) -> void:
	var delta: Vector2i = to - from
	var steps: int = maxi(absi(delta.x), absi(delta.y))
	var horizontal: bool = absi(delta.x) >= absi(delta.y)
	var size: Vector2i = WorldParams.SECTION_CELLS
	for i: int in range(steps + 1):
		var x: int = from.x + delta.x * i / steps
		var y: int = from.y + delta.y * i / steps
		var wobble: int = (
			(ValueNoise.sample_1d(world_seed + stream, i, CORRIDOR_WOBBLE_SCALE) - 128)
			* CORRIDOR_WOBBLE
			/ 128
		)
		if horizontal:
			y += wobble
		else:
			x += wobble
		x = clampi(x, WorldParams.BEDROCK_RING + 3, size.x - WorldParams.BEDROCK_RING - 4)
		y = clampi(y, WorldParams.BEDROCK_RING + 3, size.y - WorldParams.BEDROCK_RING - 4)
		corridor_discs.append(x)
		corridor_discs.append(y)
		corridor_discs.append(CORRIDOR_RADIUS)
