class_name LpcSpriteFramesBuilder
extends RefCounted
## Costruisce SpriteFrames da uno spritesheet LPC secondo un LpcLayout.
## Nomi delle animazioni: "<nome>_<direzione>" (es. "walk_left") per quelle direzionali, "<nome>" per le altre.


static func anim_name(base: StringName, direction: StringName) -> StringName:
	return StringName("%s_%s" % [base, direction])


## Verifica le dimensioni dello spritesheet. Restituisce "" se valido, altrimenti il motivo.
static func validate(texture: Texture2D, layout: LpcLayout) -> String:
	if texture == null:
		return "texture mancante"
	var need: Vector2i = layout.required_size()
	var size: Vector2i = Vector2i(texture.get_width(), texture.get_height())
	if size.x < need.x or size.y < need.y:
		return "dimensioni %dx%d, il layout richiede almeno %dx%d" % [size.x, size.y, need.x, need.y]
	if size.x % layout.frame_size.x != 0 or size.y % layout.frame_size.y != 0:
		return "dimensioni %dx%d non multiple del frame %dx%d" % [size.x, size.y, layout.frame_size.x, layout.frame_size.y]
	return ""


static func build(texture: Texture2D, layout: LpcLayout) -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	for anim: LpcAnimation in layout.animations:
		if anim.directional:
			for i: int in LpcLayout.DIRECTIONS.size():
				_add_animation(frames, texture, layout, anim, anim_name(anim.name, LpcLayout.DIRECTIONS[i]), anim.row + i)
		else:
			_add_animation(frames, texture, layout, anim, anim.name, anim.row)
	return frames


static func _add_animation(frames: SpriteFrames, texture: Texture2D, layout: LpcLayout, anim: LpcAnimation, name: StringName, row: int) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name, anim.fps)
	frames.set_animation_loop(name, anim.loop)
	var fs: Vector2 = Vector2(layout.frame_size)
	for i: int in anim.frame_count:
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(Vector2(float(anim.start_frame + i) * fs.x, float(row) * fs.y), fs)
		atlas.filter_clip = true
		frames.add_frame(name, atlas)
