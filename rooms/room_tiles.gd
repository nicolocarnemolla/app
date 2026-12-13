class_name RoomTiles
extends RefCounted
## Costruisce i TileMapLayer di una stanza da una RoomLayout (pianta ASCII interpretata).
## Con un TileTheme compone a runtime un atlante dalle sue texture; senza, usa tile segnaposto
## generate a codice. I muri e le colonne hanno la collisione sul layer "world".

const SOURCE_ID: int = 0
const WORLD_LAYER_BIT: int = 1

enum Kind { FLOOR, FEATURE, WALL_FACE, WALL_TOP, PILLAR, DECOR }


static func build(layer: TileMapLayer, decor_layer: TileMapLayer, layout: RoomLayout, rng: RandomNumberGenerator,
		variant_chance: float, theme: TileTheme, feature_floor: bool) -> void:
	var tiles: Dictionary[Kind, Array] = _tile_lists(theme)
	var atlas: Array[Image] = []
	var coords: Dictionary[Kind, Array] = {}
	for kind: Kind in tiles:
		var list: Array[Vector2i] = []
		for img: Image in tiles[kind]:
			list.append(Vector2i(atlas.size(), 0))
			atlas.append(img)
		coords[kind] = list
	var solid: Array[Vector2i] = []
	solid.append_array(coords[Kind.WALL_FACE])
	solid.append_array(coords[Kind.WALL_TOP])
	solid.append_array(coords[Kind.PILLAR])
	layer.tile_set = _make_tileset(layout.tile_size, atlas, solid)
	decor_layer.tile_set = layer.tile_set
	layer.clear()
	decor_layer.clear()
	var weights: Array[float] = theme.floor_weights if theme != null else []
	for y: int in layout.size.y:
		for x: int in layout.size.x:
			var cell: Vector2i = Vector2i(x, y)
			var tile: Vector2i
			match layout.get_cell(cell):
				RoomLayout.Cell.FLOOR:
					if feature_floor and cell == layout.feature_point and not coords[Kind.FEATURE].is_empty():
						tile = coords[Kind.FEATURE][0]
					elif theme == null:
						tile = coords[Kind.FLOOR][1 if rng.randf() < variant_chance else 0]
					else:
						tile = _pick_weighted(coords[Kind.FLOOR], weights, rng)
					var decor: Array = coords[Kind.DECOR]
					if not decor.is_empty() and rng.randf() < theme.decoration_chance and _is_open(layout, cell):
						var decor_tile: Vector2i = decor[rng.randi_range(0, decor.size() - 1)]
						decor_layer.set_cell(cell, SOURCE_ID, decor_tile)
				RoomLayout.Cell.WALL:
					var faces: Array = coords[Kind.WALL_FACE]
					if layout.is_walkable(cell + Vector2i.DOWN):
						tile = faces[rng.randi_range(0, faces.size() - 1)]
					else:
						tile = _pick(coords[Kind.WALL_TOP], rng)
				RoomLayout.Cell.PILLAR:
					tile = _pick(coords[Kind.PILLAR], rng)
				_:
					continue
			layer.set_cell(cell, SOURCE_ID, tile)


## Le decorazioni stanno lontano da porte e muri, così non coprono niente di importante.
static func _is_open(layout: RoomLayout, cell: Vector2i) -> bool:
	if cell == layout.player_spawn or cell == layout.feature_point:
		return false
	for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not layout.is_walkable(cell + dir):
			return false
	return true


static func _pick(list: Array, rng: RandomNumberGenerator) -> Vector2i:
	return list[rng.randi_range(0, list.size() - 1)]


static func _pick_weighted(list: Array, weights: Array[float], rng: RandomNumberGenerator) -> Vector2i:
	if weights.size() != list.size():
		return _pick(list, rng)
	var total: float = 0.0
	for w: float in weights:
		total += w
	var roll: float = rng.randf() * total
	for i: int in list.size():
		roll -= weights[i]
		if roll <= 0.0:
			return list[i]
	return list[list.size() - 1]


static func _tile_lists(theme: TileTheme) -> Dictionary[Kind, Array]:
	var result: Dictionary[Kind, Array] = {}
	if theme == null:
		var placeholder: Array[Image] = _placeholder_images(32)
		result[Kind.FLOOR] = [placeholder[0], placeholder[1]]
		result[Kind.FEATURE] = []
		result[Kind.WALL_FACE] = [placeholder[2]]
		result[Kind.WALL_TOP] = [placeholder[2]]
		result[Kind.PILLAR] = [placeholder[3]]
		result[Kind.DECOR] = []
		return result
	result[Kind.FLOOR] = _images(theme.floors)
	result[Kind.FEATURE] = _images([theme.feature_floor] if theme.feature_floor != null else [])
	result[Kind.WALL_FACE] = _images(theme.wall_faces)
	result[Kind.WALL_TOP] = _images(theme.wall_tops if not theme.wall_tops.is_empty() else theme.wall_faces)
	result[Kind.PILLAR] = _images(theme.pillars if not theme.pillars.is_empty() else theme.wall_tops)
	result[Kind.DECOR] = _images(theme.decorations)
	return result


static func _images(textures: Array) -> Array[Image]:
	var result: Array[Image] = []
	for item: Variant in textures:
		var tex: Texture2D = item
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		result.append(img)
	return result


static func _make_tileset(size: int, images: Array[Image], solid: Array[Vector2i]) -> TileSet:
	var tileset: TileSet = TileSet.new()
	tileset.tile_size = Vector2i(size, size)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, WORLD_LAYER_BIT)
	tileset.set_physics_layer_collision_mask(0, 0)
	var atlas: Image = Image.create_empty(size * images.size(), size, false, Image.FORMAT_RGBA8)
	for i: int in images.size():
		var img: Image = images[i]
		if img.get_size() != Vector2i(size, size):
			img.resize(size, size, Image.INTERPOLATE_NEAREST)
		atlas.blit_rect(img, Rect2i(Vector2i.ZERO, Vector2i(size, size)), Vector2i(i * size, 0))
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(atlas)
	source.texture_region_size = Vector2i(size, size)
	tileset.add_source(source, SOURCE_ID)
	var half: float = float(size) * 0.5
	var square: PackedVector2Array = PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	for i: int in images.size():
		var coords: Vector2i = Vector2i(i, 0)
		source.create_tile(coords)
		if solid.has(coords):
			var tile_data: TileData = source.get_tile_data(coords, 0)
			tile_data.add_collision_polygon(0)
			tile_data.set_collision_polygon_points(0, 0, square)
	return tileset


## Tile segnaposto: pavimento, variante, muro, colonna.
static func _placeholder_images(size: int) -> Array[Image]:
	var result: Array[Image] = []
	var half: int = size >> 1
	var third: int = floori(size / 3.0)
	var floor_color: Color = Color(0.17, 0.16, 0.19)
	var mortar: Color = Color(0.11, 0.1, 0.12)
	for i: int in 2:
		var img: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
		img.fill(floor_color if i == 0 else floor_color.darkened(0.08))
		img.fill_rect(Rect2i(0, 0, size, 1), mortar)
		img.fill_rect(Rect2i(0, 0, 1, size), mortar)
		img.fill_rect(Rect2i(0, half, size, 1), mortar)
		img.fill_rect(Rect2i(half, 0, 1, half), mortar)
		result.append(img)
	var wall: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	wall.fill(Color(0.3, 0.28, 0.33))
	wall.fill_rect(Rect2i(0, size - third, size, third), Color(0.2, 0.18, 0.22))
	wall.fill_rect(Rect2i(0, 0, size, 1), Color(0.42, 0.4, 0.46))
	result.append(wall)
	var pillar: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	pillar.fill(Color(0.36, 0.34, 0.4))
	pillar.fill_rect(Rect2i(3, 0, 4, size), Color(0.46, 0.44, 0.5))
	pillar.fill_rect(Rect2i(size - 6, 0, 6, size), Color(0.26, 0.24, 0.3))
	result.append(pillar)
	return result
