class_name RoomLayout
extends RefCounted
## Pianta di una stanza già interpretata da RoomTemplate.

enum Cell { VOID, FLOOR, WALL, PILLAR }

var size: Vector2i = Vector2i.ZERO
var tile_size: int = 32
var cells: PackedByteArray = PackedByteArray()
var player_spawn: Vector2i = Vector2i(-1, -1)
var spawn_points: Array[Vector2i] = []
var door_slots: Array[Vector2i] = []
var feature_point: Vector2i = Vector2i(-1, -1)


static func parse(text: String, tile: int) -> RoomLayout:
	var result: RoomLayout = RoomLayout.new()
	result.tile_size = tile
	var lines: PackedStringArray = text.strip_edges(false, true).split("\n")
	# Le righe vuote iniziali vengono ignorate.
	while lines.size() > 0 and lines[0].strip_edges() == "":
		lines.remove_at(0)
	var width: int = 0
	for line: String in lines:
		width = maxi(width, line.length())
	result.size = Vector2i(width, lines.size())
	result.cells.resize(width * lines.size())
	result.cells.fill(Cell.VOID)
	for y: int in lines.size():
		var line: String = lines[y]
		for x: int in line.length():
			var cell: Vector2i = Vector2i(x, y)
			match line[x]:
				"#":
					result.set_cell(cell, Cell.WALL)
				"D":
					result.set_cell(cell, Cell.WALL)
					result.door_slots.append(cell)
				"O":
					result.set_cell(cell, Cell.PILLAR)
				".":
					result.set_cell(cell, Cell.FLOOR)
				"P":
					result.set_cell(cell, Cell.FLOOR)
					result.player_spawn = cell
				"S":
					result.set_cell(cell, Cell.FLOOR)
					result.spawn_points.append(cell)
				"F":
					result.set_cell(cell, Cell.FLOOR)
					result.feature_point = cell
				_:
					pass
	if result.player_spawn.x < 0:
		result.player_spawn = Vector2i(width >> 1, lines.size() - 3)
	if result.feature_point.x < 0:
		result.feature_point = Vector2i(width >> 1, lines.size() >> 1)
	return result


func get_cell(cell: Vector2i) -> Cell:
	if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
		return Cell.VOID
	return cells[cell.y * size.x + cell.x] as Cell


func set_cell(cell: Vector2i, value: Cell) -> void:
	cells[cell.y * size.x + cell.x] = value


func is_walkable(cell: Vector2i) -> bool:
	return get_cell(cell) == Cell.FLOOR


func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * float(tile_size)


func pixel_size() -> Vector2i:
	return size * tile_size


## Celle di pavimento lontane dai muri (per spawn quando la pianta non ha punti S).
func open_floor_cells(margin: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in size.y:
		for x: int in size.x:
			var cell: Vector2i = Vector2i(x, y)
			if not is_walkable(cell):
				continue
			var ok: bool = true
			for dy: int in range(-margin, margin + 1):
				for dx: int in range(-margin, margin + 1):
					if not is_walkable(cell + Vector2i(dx, dy)):
						ok = false
			if ok:
				result.append(cell)
	return result
