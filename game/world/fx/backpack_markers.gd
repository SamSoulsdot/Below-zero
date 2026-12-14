class_name BackpackMarkers
extends Node2D
## Sprite degli zaini lasciati (C-18): uno per voce di `BackpackStore`, visibili al buio
## (non illuminati), con il bagliore di segnalazione del disegno.

const SPRITE_PATH: String = "res://assets/art/backpack.png"
const ANCHOR: Vector2 = Vector2(8.0, 15.0)

var _sprites: Dictionary[int, Sprite2D] = {}


## Allinea gli sprite alle voci dello store che stanno sul livello `level`.
func sync(store: BackpackStore, level: int = 0) -> void:
	var wanted: Array[int] = []
	for id: int in store.ids():
		if store.level_of(id) == level:
			wanted.append(id)
	for id: int in _sprites.keys():
		if not wanted.has(id):
			_sprites[id].queue_free()
			_sprites.erase(id)
	for id: int in wanted:
		if _sprites.has(id):
			continue
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = load(SPRITE_PATH) as Texture2D
		sprite.centered = false
		sprite.offset = -ANCHOR
		var material: CanvasItemMaterial = CanvasItemMaterial.new()
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		sprite.material = material
		sprite.position = Vector2(store.cell_of(id) * WorldParams.CELL_PX) + Vector2(8.0, 14.0)
		add_child(sprite)
		_sprites[id] = sprite


func count() -> int:
	return _sprites.size()
