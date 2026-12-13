class_name PlaceholderLpcGenerator
extends RefCounted
## Genera uno spritesheet segnaposto con lo STESSO layout LPC dello sprite definitivo:
## un rettangolo colorato (32×48 di default) con una freccia che indica la direzione,
## più una piccola variazione per frame che rende distinguibili le animazioni.
## Così sostituire il placeholder con il PNG vero non richiede modifiche al codice.

const OUTLINE: Color = Color(0.05, 0.05, 0.08, 1)
const DIR_VECTORS: Array[Vector2] = [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]


static func generate(layout: LpcLayout, visual: CharacterVisual) -> ImageTexture:
	var size: Vector2i = layout.required_size()
	var img: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for anim: LpcAnimation in layout.animations:
		var rows: int = 4 if anim.directional else 1
		for r: int in rows:
			var dir: Vector2 = DIR_VECTORS[r] if anim.directional else Vector2.DOWN
			for i: int in anim.frame_count:
				var t: float = 0.0 if anim.frame_count <= 1 else float(i) / float(anim.frame_count - 1)
				var origin: Vector2i = Vector2i((anim.start_frame + i) * layout.frame_size.x, (anim.row + r) * layout.frame_size.y)
				_draw_frame(img, origin, layout, visual, anim.name, dir, t, i)
	return ImageTexture.create_from_image(img)


static func _draw_frame(img: Image, origin: Vector2i, layout: LpcLayout, visual: CharacterVisual, anim: StringName, dir: Vector2, t: float, index: int) -> void:
	var fw: int = layout.frame_size.x
	var fh: int = layout.frame_size.y
	var body_w: int = visual.placeholder_size.x
	var body_h: int = visual.placeholder_size.y
	var feet_y: int = origin.y + fh - layout.feet_margin
	var cx: int = origin.x + (fw >> 1)
	var body: Color = visual.placeholder_body
	var accent: Color = visual.placeholder_accent
	var bob: int = 0

	match anim:
		&"walk":
			bob = -1 if index % 2 == 1 else 0
		&"hurt":
			# Il personaggio si accascia: il corpo si abbassa e si allarga.
			body_h = int(lerpf(float(body_h), float(body_h) * 0.35, t))
			body_w = int(lerpf(float(body_w), float(body_w) * 1.4, t))
			body = body.darkened(0.35 * t)
		_:
			pass

	var rect: Rect2i = Rect2i(cx - (body_w >> 1), feet_y - body_h + bob, body_w, body_h)
	_fill(img, rect.grow(1), OUTLINE)
	_fill(img, rect, body)
	# Ombreggiatura laterale per dare volume.
	_fill(img, Rect2i(rect.position.x, rect.position.y, 3, rect.size.y), body.darkened(0.2))
	# Piedi che si alternano durante la camminata.
	if anim == &"walk":
		var step: int = 3 if index % 4 < 2 else -3
		_fill(img, Rect2i(cx - 8 + step, feet_y - 4, 6, 4), body.darkened(0.45))
		_fill(img, Rect2i(cx + 2 - step, feet_y - 4, 6, 4), body.darkened(0.45))

	var center: Vector2 = Vector2(float(cx), float(rect.position.y) + float(rect.size.y) * 0.45)
	if anim != &"hurt":
		_arrow(img, center, dir, 9.0, accent)

	match anim:
		&"slash":
			# Arma che descrive un arco davanti al personaggio.
			var angle: float = dir.angle() + lerpf(-1.2, 1.2, t)
			var hand: Vector2 = center + dir * 6.0
			_line(img, hand, hand + Vector2.RIGHT.rotated(angle) * 22.0, Color(0.92, 0.92, 0.98), 2)
		&"thrust":
			var reach: float = lerpf(8.0, 26.0, sin(t * PI))
			_line(img, center, center + dir * reach, Color(0.92, 0.92, 0.98), 2)
		&"spellcast":
			var head: Vector2 = Vector2(float(cx), float(rect.position.y) - 6.0)
			_disc(img, head, 2.0 + 5.0 * sin(t * PI), accent.lightened(0.3))
		&"shoot":
			_line(img, center - dir.orthogonal() * 8.0, center + dir.orthogonal() * 8.0, Color(0.6, 0.4, 0.2), 2)
		_:
			pass


static func _fill(img: Image, rect: Rect2i, color: Color) -> void:
	var clipped: Rect2i = rect.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if clipped.has_area():
		img.fill_rect(clipped, color)


static func _plot(img: Image, p: Vector2i, color: Color) -> void:
	if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
		img.set_pixelv(p, color)


static func _line(img: Image, a: Vector2, b: Vector2, color: Color, thickness: int) -> void:
	var steps: int = maxi(1, ceili((a.distance_to(b))))
	for s: int in steps + 1:
		var p: Vector2 = a.lerp(b, float(s) / float(steps))
		for ox: int in thickness:
			for oy: int in thickness:
				_plot(img, Vector2i(int(p.x) + ox, int(p.y) + oy), color)


static func _disc(img: Image, c: Vector2, radius: float, color: Color) -> void:
	var r: int = ceili((radius))
	for y: int in range(-r, r + 1):
		for x: int in range(-r, r + 1):
			if Vector2(float(x), float(y)).length() <= radius:
				_plot(img, Vector2i(int(c.x) + x, int(c.y) + y), color)


## Freccia piena (triangolo) centrata in `c`, orientata lungo `dir`.
static func _arrow(img: Image, c: Vector2, dir: Vector2, length: float, color: Color) -> void:
	var tip: Vector2 = c + dir * length * 0.6
	var back: Vector2 = c - dir * length * 0.4
	var side: Vector2 = dir.orthogonal() * length * 0.5
	var pts: PackedVector2Array = PackedVector2Array([tip, back + side, back - side])
	var r: int = ceili((length))
	for y: int in range(-r, r + 1):
		for x: int in range(-r, r + 1):
			var p: Vector2 = c + Vector2(float(x), float(y))
			if Geometry2D.is_point_in_polygon(p, pts):
				_plot(img, Vector2i(int(p.x), int(p.y)), color)
