class_name ChunkView
extends Node2D
## Vista di un chunk: pavimento e pareti come due TileMapLayer, cristalli come sprite.
##
## Non contiene logica di gioco: legge il `WorldModel` e disegna. Cristalli, puntelli e
## oggetti di scena (codici `decor` 4..11) vivono nel nodo `entities` (ordinamento per y
## condiviso con il giocatore) e sono liberati con la vista. Le decalcomanie del pavimento
## (codici 32..37) sono uno strato di tessere sopra il pavimento e sotto il giocatore.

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

## Oggetti di scena della Crosta (`props_crosta.png`: 8 colonne = codici 4..11, 2 righe =
## varianti), addossati alla parete nord come i cristalli.
const PROPS_TEXTURE: String = "res://assets/art/props_crosta.png"
const PROP_SIZE: Vector2i = Vector2i(16, 24)
const PROP_ANCHOR: Vector2 = Vector2(8.0, 23.0)
## Il piede dell'oggetto sta 7 px dentro la cella (la parete nord ha 6 px di fronte).
const PROP_FOOT_Y: float = 7.0
## Posizione della lampadina rispetto al piede dello sprite (la luce ambra nasce qui).
const LAMP_LIGHT_OFFSET: Vector2 = Vector2(0.0, -15.0)

static var _lamp_material: CanvasItemMaterial = null

var key: Vector2i = Vector2i.ZERO

var _floor: TileMapLayer
var _walls: TileMapLayer
var _cracks: TileMapLayer
var _deposits: TileMapLayer
var _decals: TileMapLayer
var _supports: Dictionary[Vector2i, Sprite2D] = {}
var _crystals: Dictionary[Vector2i, Sprite2D] = {}
var _props: Dictionary[Vector2i, Sprite2D] = {}
var _lamps: Array[Sprite2D] = []
var _entities: Node2D
var _fragile_zones: Dictionary[Vector2i, bool] = {}


func _init() -> void:
	_floor = TileMapLayer.new()
	_cracks = TileMapLayer.new()
	_walls = TileMapLayer.new()
	_deposits = TileMapLayer.new()
	_decals = TileMapLayer.new()
	for layer: TileMapLayer in [_floor, _decals, _cracks, _walls, _deposits]:
		layer.tile_set = TilesetFactory.get_tileset()
		layer.rendering_quadrant_size = 16
		add_child(layer)
	_cracks.tile_set = TilesetFactory.get_crack_tileset()
	_decals.tile_set = TilesetFactory.get_decal_tileset()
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
	var decor: PackedByteArray = model.get_chunk(key).decor
	for index: int in count:
		var coords: Vector2i = Vector2i(index % side, index / side)
		var floor_tile: Vector2i = Vector2i(floor_tiles[index])
		if floor_tile != ChunkTiler.NO_TILE:
			_floor.set_cell(coords, 0, floor_tile)
		_put_wall(coords, Vector2i(wall_tiles[index]))
		_put_overlays(model, key * side + coords, coords)
		_put_decal(model, key * side + coords, coords, decor[index])
	_build_crystals(model)
	_build_props(model)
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
	_put_decal(model, cell, coords, _decor_at(model, cell))
	_update_support(model, cell)
	for offset: Vector2i in [Vector2i.ZERO, Vector2i.DOWN]:
		var sprite: Sprite2D = _crystals.get(cell + offset)
		if sprite != null:
			sprite.visible = _crystal_valid(model, cell + offset)
		var prop: Sprite2D = _props.get(cell + offset)
		if prop != null:
			prop.visible = _crystal_valid(model, cell + offset)


## Valore `decor` di una cella globale (0 fuori dal chunk generato).
func _decor_at(model: WorldModel, cell: Vector2i) -> int:
	var chunk: ChunkData = model.get_chunk(WorldParams.chunk_of(cell))
	var local: Vector2i = cell - chunk.key * WorldParams.CHUNK_SIZE
	return chunk.decor[local.y * WorldParams.CHUNK_SIZE + local.x]


## Decalcomania del pavimento: presente solo se la cella è aperta e non coperta da macerie.
func _put_decal(model: WorldModel, cell: Vector2i, coords: Vector2i, code: int) -> void:
	var tile: Vector2i = ChunkTiler.decal_tile(code)
	if (
		tile == ChunkTiler.NO_TILE
		or model.is_solid(cell)
		or model.terrain_at(cell) == Terrain.RUBBLE
	):
		_decals.erase_cell(coords)
	else:
		_decals.set_cell(coords, 0, tile)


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


## Posizioni (px, mondo) delle lampadine delle lampade visibili di questo chunk.
func lamp_points() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for sprite: Sprite2D in _lamps:
		if sprite.visible:
			points.append(sprite.position + LAMP_LIGHT_OFFSET)
	return points


## Numero di sprite di oggetti di scena (visibili o no) di questa vista.
func prop_count() -> int:
	return _props.size()


## Lo sprite dell'oggetto di scena in `cell` (null se assente).
func prop_sprite(cell: Vector2i) -> Sprite2D:
	return _props.get(cell)


## Vero se la cella ha una decalcomania disegnata.
func has_decal(cell: Vector2i) -> bool:
	return _decals.get_cell_source_id(cell - key * WorldParams.CHUNK_SIZE) != -1


## Libera la vista, i suoi cristalli e i suoi oggetti di scena.
func release() -> void:
	for sprite: Sprite2D in _crystals.values():
		sprite.queue_free()
	_crystals.clear()
	for sprite: Sprite2D in _props.values():
		sprite.queue_free()
	_props.clear()
	_lamps.clear()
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


## Oggetti di scena (codici 4..11): sprite nel nodo `entities`, uno per cella.
func _build_props(model: WorldModel) -> void:
	var chunk: ChunkData = model.get_chunk(key)
	var texture: Texture2D = load(PROPS_TEXTURE) as Texture2D
	var side: int = WorldParams.CHUNK_SIZE
	for index: int in chunk.decor.size():
		var code: int = chunk.decor[index]
		if code < ChunkData.DECOR_PROP_FIRST or code > ChunkData.DECOR_PROP_LAST:
			continue
		var cell: Vector2i = key * side + Vector2i(index % side, index / side)
		var tile: Vector2i = ChunkTiler.prop_tile(
			code, ChunkTiler.variant_hash(model.world_seed, cell)
		)
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = texture
		sprite.region_enabled = true
		sprite.region_rect = Rect2(Vector2(tile * PROP_SIZE), Vector2(PROP_SIZE))
		sprite.centered = false
		sprite.offset = -PROP_ANCHOR
		sprite.position = Vector2(cell * WorldParams.CELL_PX) + Vector2(8.0, PROP_FOOT_Y)
		sprite.visible = _crystal_valid(model, cell)
		if code == ChunkData.DECOR_LAMP:
			sprite.material = _get_lamp_material()
			_lamps.append(sprite)
		_entities.add_child(sprite)
		_props[cell] = sprite


## La lampada si disegna sempre accesa (non dipende dalla luce del giocatore).
static func _get_lamp_material() -> CanvasItemMaterial:
	if _lamp_material == null:
		_lamp_material = CanvasItemMaterial.new()
		_lamp_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _lamp_material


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
