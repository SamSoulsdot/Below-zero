class_name GoldenHelper
extends RefCounted
## Impronte (SHA-256) dell'intera sezione generata e del piano del mondo, per i test golden.
##
## Un'impronta cattura ogni cella di tutti i chunk: una modifica a soglie, raggi o
## flussi casuali cambia il valore. Se cambia di proposito va incrementata `GEN_VERSION`
## (i delta salvati sono relativi alla versione di generazione) e rigenerati i valori.


## Impronta di tutti i chunk della sezione (terreno e decorazioni) per `world_seed`.
static func section_hash(world_seed: int) -> String:
	var layout: WorldLayout = WorldLayout.new(world_seed)
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for cy: int in WorldParams.SECTION_CHUNKS.y:
		for cx: int in WorldParams.SECTION_CHUNKS.x:
			ctx.update(
				ChunkGenerator.generate(layout, Vector2i(cx, cy)).content_hash().to_utf8_buffer()
			)
	return ctx.finish().hex_encode()


## Impronta del piano: waypoint, raggi delle camere, camere a cristalli, dischi delle gallerie.
static func layout_hash(layout: WorldLayout) -> String:
	var parts: PackedInt32Array = PackedInt32Array()
	for waypoint: Vector2i in layout.waypoints:
		parts.append(waypoint.x)
		parts.append(waypoint.y)
	parts.append_array(layout.chamber_radius)
	for flag: int in layout.crystal_chamber:
		parts.append(flag)
	parts.append_array(layout.corridor_discs)
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(parts.to_byte_array())
	return ctx.finish().hex_encode()
