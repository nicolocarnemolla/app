class_name PixelIcons
extends RefCounted
## Piccole icone in pixel art disegnate a codice (tipo di stanza e ricompense sopra le porte).

const PATTERNS: Dictionary[StringName, Array] = {
	&"combat": [
		"......X",
		".....XX",
		"....XX.",
		"X..XX..",
		".XXX...",
		"..X....",
		".X.X...",
	],
	&"treasure": [
		".XXXXX.",
		"X.....X",
		"XXXXXXX",
		"X..X..X",
		"X.....X",
		"XXXXXXX",
	],
	&"rest": [
		"...X...",
		"..XX...",
		"..XXX..",
		".XXXXX.",
		".XX.XX.",
		"..XXX..",
		"X.X.X.X",
	],
	&"boss": [
		".XXXXX.",
		"XXXXXXX",
		"X..X..X",
		"XXXXXXX",
		".XX.XX.",
		".X.X.X.",
	],
	&"upgrade": [
		"...X...",
		"...X...",
		"XXXXXXX",
		".XXXXX.",
		"..XXX..",
		".XX.XX.",
		".X...X.",
	],
	&"heal": [
		".XX.XX.",
		"XXXXXXX",
		"XXXXXXX",
		".XXXXX.",
		"..XXX..",
		"...X...",
	],
	&"max_hp": [
		"XX.XX.X",
		"XXXXXXX",
		"XXXXXXX",
		".XXXXX.",
		"..XXX..",
		"...X...",
	],
	&"ember": [
		"...X...",
		"..XX...",
		".XXXX..",
		".XXXXX.",
		"XXX.XXX",
		".XX.XX.",
		"..XXX..",
	],
	&"relic": [
		"..XXX..",
		".XX.XX.",
		"XX...XX",
		".XX.XX.",
		"..XXX..",
		"...X...",
	],
	&"frost": [
		"X..X..X",
		".X.X.X.",
		"..XXX..",
		"XXXXXXX",
		"..XXX..",
		".X.X.X.",
		"X..X..X",
	],
	&"poison": [
		"...X...",
		"..XXX..",
		".XXXXX.",
		"XX.XXXX",
		"XX.XXXX",
		"XXXXXXX",
		".XXXXX.",
	],
	&"storm": [
		"...XXX.",
		"..XXX..",
		".XXX...",
		"XXXXXX.",
		"...XX..",
		"..XX...",
		".X.....",
	],
	&"blood": [
		"...X...",
		"..XXX..",
		"..XXX..",
		".XXXXX.",
		".XX.XX.",
		".XXXXX.",
		"..XXX..",
	],
	&"shadow": [
		"..XXX..",
		".XX....",
		"XX.....",
		"XX.....",
		"XX.....",
		".XX....",
		"..XXX..",
	],
	&"shield": [
		"XXXXXXX",
		"X..X..X",
		"X..X..X",
		"XXXXXXX",
		".X.X.X.",
		"..XXX..",
		"...X...",
	],
}

const COLORS: Dictionary[StringName, Color] = {
	&"combat": Color(0.85, 0.85, 0.9),
	&"treasure": Color(0.95, 0.75, 0.3),
	&"rest": Color(1.0, 0.55, 0.2),
	&"boss": Color(0.95, 0.3, 0.3),
	&"upgrade": Color(1.0, 0.88, 0.35),
	&"heal": Color(0.9, 0.2, 0.25),
	&"max_hp": Color(1.0, 0.45, 0.55),
	&"ember": Color(1.0, 0.6, 0.2),
	&"relic": Color(0.75, 0.55, 1.0),
	&"frost": Color(0.5, 0.85, 1.0),
	&"poison": Color(0.55, 0.95, 0.3),
	&"storm": Color(1.0, 0.92, 0.35),
	&"blood": Color(0.95, 0.25, 0.3),
	&"shadow": Color(0.7, 0.5, 1.0),
	&"shield": Color(0.6, 0.7, 1.0),
}


static func size_of(icon: StringName, pixel: float) -> Vector2:
	var rows: Array = PATTERNS.get(icon, [])
	if rows.is_empty():
		return Vector2.ZERO
	var first: String = rows[0]
	return Vector2(first.length(), rows.size()) * pixel


## Disegna l'icona centrata in `center` con contorno scuro.
static func draw(canvas: CanvasItem, icon: StringName, center: Vector2, pixel: float, color: Color = Color(0, 0, 0, 0)) -> void:
	var rows: Array = PATTERNS.get(icon, [])
	if rows.is_empty():
		return
	var fill: Color = color if color.a > 0.0 else COLORS.get(icon, Color.WHITE)
	var origin: Vector2 = center - size_of(icon, pixel) * 0.5
	var outline: Color = Color(0, 0, 0, 0.85 * fill.a)
	for pass_index: int in 2:
		for y: int in rows.size():
			var row: String = rows[y]
			for x: int in row.length():
				if row[x] != "X":
					continue
				var rect: Rect2 = Rect2(origin + Vector2(x, y) * pixel, Vector2(pixel, pixel))
				if pass_index == 0:
					canvas.draw_rect(rect.grow(pixel * 0.5), outline)
				else:
					canvas.draw_rect(rect, fill)
