class_name ChunkView
extends Node2D
## Vista di un chunk: pavimento e pareti come due TileMapLayer, cristalli come sprite.
##
## Non contiene logica di gioco: legge il `WorldModel` e disegna. I cristalli vivono
## nel nodo `entities` (ordinamento per y condiviso con il giocatore) e sono liberati
## con la vista.

const CRYSTAL_TEXTURE: String = "res://assets/art/crystal.png"
const CRYSTAL_SIZE: Vector2i = Vector2i(16, 24)
const CRYSTAL_ANCHOR: Vector2 = Vector2(8.0, 23.0)
## Il cristallo poggia sul bordo nord della cella (anchor più in alto del centro).
const CRYSTAL_FOOT_Y: float = 6.0

## Livello di luce delle pareti (bit 2): illuminate senza ombre da luci dedicate.
const WALL_LIGHT_LAYER: int = 2

const SUPPORT_TEXTURE: String = "res://assets/art/support.png"
const SUPPORT_ANCHOR: Vector2 = Vector2(8.0, 23.0)
## Il puntello poggia sul centro-basso della cella.
const SUPPORT_FOOT_Y: float = 13.0

var key: Vector2i = Vector2i.ZERO

var _floor: TileMapLayer
var _walls: TileMapLayer
var _cracks: TileMapLayer
var _deposits: TileMapLayer
var _supports: Dictionary[Vector2i, Sprite2D] = {}
var _crystals: Dictionary[Vector2i, Sprite2D] = {}
var _entities: Node2D
var _fragile_zones: Dictionary[Vector2i, bool] = {}


func _init() -> void:
	_floor = TileMapLayer.new()
	_cracks = TileMapLayer.new()
	_walls = TileMapLayer.new()
	_deposits = TileMapLayer.new()
	for layer: TileMapLayer in [_floor, _cracks, _walls, _deposits]:
		layer.tile_set = TilesetFactory.get_tileset()
		layer.rendering_quadrant_size = 16
		add_child(layer)
	_cracks.tile_set = TilesetFactory.get_crack_tileset()
	_deposits.tile_set = TilesetFactory.get_deposit_tileset()
	_walls.light_mask = WALL_LIGHT_LAYER
	_deposits.light_mask = WALL_LIGHT_LAYER


## Costruisce l'intero chunk dai dati del modello.
func build(model: WorldModel, chunk_key: Vector2i, entities: Node2D) -> void:
	key = chunk_key
	_entities = entities
	position = Vector2(key * WorldParams.CHUNK_SIZE * WorldParams.CELL_PX)
	var count: int = WorldParams.CHUNK_SIZE * WorldParams.CHUNK_SIZE
	var floor_tiles: PackedVector2Array = PackedVector2Array()
	var wall_tiles: PackedVector2Array = PackedVector2Array()
	floor_tiles.resize(count)
	wall_tiles.resize(count)
	ChunkTiler.build_chunk(
		model.world_seed, key, ChunkTiler.padded_terrain(model, key), floor_tiles, wall_tiles
	)
	var side: int = WorldParams.CHUNK_SIZE
	for index: int in count:
		var coords: Vector2i = Vector2i(index % side, index / side)
		var floor_tile: Vector2i = Vector2i(floor_tiles[index])
		if floor_tile != ChunkTiler.NO_TILE:
			_floor.set_cell(coords, 0, floor_tile)
		_put_wall(coords, Vector2i(wall_tiles[index]))
		_put_overlays(model, key * side + coords, coords)
	_build_crystals(model)
	_build_supports(model)


## Aggiorna una cella (globale) dopo una modifica del terreno.
func update_cell(model: WorldModel, cell: Vector2i) -> void:
	var coords: Vector2i = cell - key * WorldParams.CHUNK_SIZE
	var tiles: Dictionary = ChunkTiler.tiles_for_cell(model, cell)
	var floor_tile: Vector2i = tiles["floor"]
	if floor_tile == ChunkTiler.NO_TILE:
		_floor.erase_cell(coords)
	else:
		_floor.set_cell(coords, 0, floor_tile)
	_put_wall(coords, tiles["wall"])
	_put_overlays(model, cell, coords)
	_update_support(model, cell)
	for offset: Vector2i in [Vector2i.ZERO, Vector2i.DOWN]:
		var sprite: Sprite2D = _crystals.get(cell + offset)
		if sprite != null:
			sprite.visible = _crystal_valid(model, cell + offset)


## Pone (o toglie) la tessera di parete; le macerie vengono dalla loro sorgente.
func _put_wall(coords: Vector2i, tile: Vector2i) -> void:
	if tile == ChunkTiler.NO_TILE:
		_walls.erase_cell(coords)
	elif tile.y == ChunkTiler.ROW_DEBRIS:
		_walls.set_cell(coords, TilesetFactory.SOURCE_DEBRIS, Vector2i(tile.x, 0))
	else:
		_walls.set_cell(coords, TilesetFactory.SOURCE_CAVE, tile)


## Giacimento (sulle pareti) e crepe di geologia fragile (sui pavimenti).
func _put_overlays(model: WorldModel, cell: Vector2i, coords: Vector2i) -> void:
	var variant: int = ChunkTiler.variant_hash(model.world_seed, cell)
	var tile: Vector2i = ChunkTiler.deposit_tile(model.deposit_at(cell), variant)
	if (
		tile == ChunkTiler.NO_TILE
		or not model.is_solid(cell)
		or model.terrain_at(cell) == Terrain.DEBRIS
	):
		_deposits.erase_cell(coords)
	else:
		_deposits.set_cell(coords, 0, tile)
	if not model.is_solid(cell) and _is_fragile(model, cell):
		_cracks.set_cell(coords, 0, Vector2i(variant % OverlayTextures.VARIANTS, 0))
	else:
		_cracks.erase_cell(coords)


## Fragilità con una cache per zona 4×4 (il rumore si calcola una volta per zona).
func _is_fragile(model: WorldModel, cell: Vector2i) -> bool:
	var zone: Vector2i = FragileZones.zone_of(cell)
	if not _fragile_zones.has(zone):
		_fragile_zones[zone] = model.is_fragile(cell)
	return _fragile_zones[zone]


## Posizioni (px, mondo) dei cristalli visibili di questo chunk.
func crystal_points() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for sprite: Sprite2D in _crystals.values():
		if sprite.visible:
			points.append(sprite.position + Vector2(0.0, -10.0))
	return points


## Libera la vista e i suoi cristalli.
func release() -> void:
	for sprite: Sprite2D in _crystals.values():
		sprite.queue_free()
	_crystals.clear()
	for sprite: Sprite2D in _supports.values():
		sprite.queue_free()
	_supports.clear()
	queue_free()


func _build_crystals(model: WorldModel) -> void:
	var chunk: ChunkData = model.get_chunk(key)
	var texture: Texture2D = load(CRYSTAL_TEXTURE) as Texture2D
	var material: CanvasItemMaterial = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var side: int = WorldParams.CHUNK_SIZE
	for index: int in chunk.decor.size():
		var variant: int = chunk.decor[index]
		if variant < ChunkData.DECOR_CRYSTAL_FIRST or variant > ChunkData.DECOR_CRYSTAL_LAST:
			continue
		var cell: Vector2i = key * side + Vector2i(index % side, index / side)
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = texture
		sprite.region_enabled = true
		sprite.region_rect = Rect2(
			Vector2((variant - ChunkData.DECOR_CRYSTAL_FIRST) * CRYSTAL_SIZE.x, 0), CRYSTAL_SIZE
		)
		sprite.centered = false
		sprite.offset = -CRYSTAL_ANCHOR
		sprite.material = material
		sprite.position = Vector2(cell * WorldParams.CELL_PX) + Vector2(8.0, CRYSTAL_FOOT_Y)
		sprite.visible = _crystal_valid(model, cell)
		_entities.add_child(sprite)
		_crystals[cell] = sprite


func _crystal_valid(model: WorldModel, cell: Vector2i) -> bool:
	return not model.is_solid(cell) and model.is_solid(cell + Vector2i.UP)


func _build_supports(model: WorldModel) -> void:
	var chunk: ChunkData = model.get_chunk(key)
	var side: int = WorldParams.CHUNK_SIZE
	for index: int in chunk.terrain.size():
		if chunk.terrain[index] == Terrain.SUPPORT:
			_update_support(model, key * side + Vector2i(index % side, index / side))


## Crea o toglie lo sprite del puntello di una cella secondo il terreno attuale.
func _update_support(model: WorldModel, cell: Vector2i) -> void:
	var present: bool = model.terrain_at(cell) == Terrain.SUPPORT
	if not present:
		var old: Sprite2D = _supports.get(cell)
		if old != null:
			old.queue_free()
			_supports.erase(cell)
		return
	if _supports.has(cell):
		return
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = load(SUPPORT_TEXTURE) as Texture2D
	sprite.centered = false
	sprite.offset = -SUPPORT_ANCHOR
	sprite.position = Vector2(cell * WorldParams.CELL_PX) + Vector2(8.0, SUPPORT_FOOT_Y)
	_entities.add_child(sprite)
	_supports[cell] = sprite
