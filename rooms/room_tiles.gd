class_name RoomTiles
extends RefCounted
## Costruisce il TileMapLayer di una stanza da RoomData.
## Finché i tile LPC non sono in assets/tiles/, usa un tileset segnaposto generato a runtime
## (pavimento, variante, muro, colonna) con collisioni sui tile solidi.

const FLOOR: Vector2i = Vector2i(0, 0)
const FLOOR_VARIANT: Vector2i = Vector2i(1, 0)
const WALL: Vector2i = Vector2i(2, 0)
const PILLAR: Vector2i = Vector2i(3, 0)
const SOURCE_ID: int = 0
const WORLD_LAYER_BIT: int = 1


static func build(layer: TileMapLayer, room: RoomData) -> void:
	layer.tile_set = _make_tileset(room.tile_size)
	layer.clear()
	for y: int in room.size_tiles.y:
		for x: int in room.size_tiles.x:
			var cell: Vector2i = Vector2i(x, y)
			layer.set_cell(cell, SOURCE_ID, _tile_for(cell, room))


static func is_blocked(cell: Vector2i, room: RoomData) -> bool:
	var tile: Vector2i = _tile_for_static(cell, room)
	return tile == WALL or tile == PILLAR


static func _tile_for(cell: Vector2i, room: RoomData) -> Vector2i:
	var tile: Vector2i = _tile_for_static(cell, room)
	if tile == FLOOR and RNG.chance(room.floor_variant_chance):
		return FLOOR_VARIANT
	return tile


static func _tile_for_static(cell: Vector2i, room: RoomData) -> Vector2i:
	if cell.x <= 0 or cell.y <= 0 or cell.x >= room.size_tiles.x - 1 or cell.y >= room.size_tiles.y - 1:
		return WALL
	for rect: Rect2i in room.obstacles:
		if rect.has_point(cell):
			return PILLAR
	return FLOOR


static func _make_tileset(size: int) -> TileSet:
	var tileset: TileSet = TileSet.new()
	tileset.tile_size = Vector2i(size, size)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, WORLD_LAYER_BIT)
	tileset.set_physics_layer_collision_mask(0, 0)

	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(_make_atlas_image(size))
	source.texture_region_size = Vector2i(size, size)
	tileset.add_source(source, SOURCE_ID)
	var half: float = float(size) * 0.5
	var square: PackedVector2Array = PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	for coords: Vector2i in [FLOOR, FLOOR_VARIANT, WALL, PILLAR]:
		source.create_tile(coords)
		if coords == WALL or coords == PILLAR:
			var tile_data: TileData = source.get_tile_data(coords, 0)
			tile_data.add_collision_polygon(0)
			tile_data.set_collision_polygon_points(0, 0, square)
	return tileset


static func _make_atlas_image(size: int) -> Image:
	var img: Image = Image.create_empty(size * 4, size, false, Image.FORMAT_RGBA8)
	var half: int = size >> 1
	var third: int = floori(size / 3.0)
	var floor_color: Color = Color(0.17, 0.16, 0.19)
	var mortar: Color = Color(0.11, 0.1, 0.12)
	# Pavimento a lastre.
	for i: int in 2:
		var ox: int = i * size
		img.fill_rect(Rect2i(ox, 0, size, size), floor_color if i == 0 else floor_color.darkened(0.08))
		img.fill_rect(Rect2i(ox, 0, size, 1), mortar)
		img.fill_rect(Rect2i(ox, 0, 1, size), mortar)
		img.fill_rect(Rect2i(ox, half, size, 1), mortar)
		img.fill_rect(Rect2i(ox + half, 0, 1, half), mortar)
		img.fill_rect(Rect2i(ox + 1, 1, size - 2, 1), floor_color.lightened(0.06))
	# Variante: crepa e muschio.
	var crack: Color = Color(0.08, 0.08, 0.09)
	for k: int in 9:
		img.set_pixel(size + 6 + k, 20 + (k % 3) - 1, crack)
	img.fill_rect(Rect2i(size + 20, 6, 4, 3), Color(0.2, 0.3, 0.18))
	img.fill_rect(Rect2i(size + 22, 8, 3, 2), Color(0.24, 0.36, 0.2))
	# Muro: faccia superiore chiara, fronte scura.
	var wx: int = size * 2
	img.fill_rect(Rect2i(wx, 0, size, size), Color(0.3, 0.28, 0.33))
	img.fill_rect(Rect2i(wx, size - third, size, third), Color(0.2, 0.18, 0.22))
	img.fill_rect(Rect2i(wx, 0, size, 1), Color(0.42, 0.4, 0.46))
	img.fill_rect(Rect2i(wx, third, size, 1), Color(0.23, 0.21, 0.25))
	img.fill_rect(Rect2i(wx + half, 0, 1, third), Color(0.23, 0.21, 0.25))
	# Colonna: blocco con riflesso.
	var px: int = size * 3
	img.fill_rect(Rect2i(px, 0, size, size), Color(0.36, 0.34, 0.4))
	img.fill_rect(Rect2i(px + 3, 0, 4, size), Color(0.46, 0.44, 0.5))
	img.fill_rect(Rect2i(px + size - 6, 0, 6, size), Color(0.26, 0.24, 0.3))
	img.fill_rect(Rect2i(px, size - 3, size, 3), Color(0.18, 0.16, 0.2))
	return img
