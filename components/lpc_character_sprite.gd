class_name LpcCharacterSprite
extends AnimatedSprite2D
## Sprite di un personaggio LPC: carica lo spritesheet da CharacterVisual (o genera il placeholder),
## costruisce le animazioni dal LpcLayout e gestisce il flash di colore via shader.
## L'origine del nodo corrisponde ai piedi del personaggio.

const FLASH_SHADER: Shader = preload("res://fx/flash.gdshader")

static var _frames_cache: Dictionary[String, SpriteFrames] = {}

@export var visual: CharacterVisual

var _flash_material: ShaderMaterial
var _flash_tween: Tween
var _overlay_sprites: Array[AnimatedSprite2D] = []


func _ready() -> void:
	if visual != null:
		setup(visual)


## Imposta l'aspetto del personaggio (chiamabile dal proprietario prima o dopo _ready).
func setup(v: CharacterVisual) -> void:
	assert(v != null and v.layout != null, "LpcCharacterSprite: visual/layout mancanti")
	visual = v
	sprite_frames = frames_for(visual)
	self_modulate = visual.tint
	scale = Vector2.ONE * visual.scale
	centered = true
	var layout: LpcLayout = visual.layout
	offset = Vector2(0.0, -(float(layout.frame_size.y) * 0.5 - float(layout.feet_margin)))
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = FLASH_SHADER
	material = _flash_material
	set_flash(Color.WHITE, 0.0)
	_build_overlays()


func _build_overlays() -> void:
	for old: AnimatedSprite2D in _overlay_sprites:
		old.queue_free()
	_overlay_sprites.clear()
	for overlay: LpcOverlay in visual.overlays:
		var frames: SpriteFrames = overlay_frames_for(overlay)
		if frames == null:
			continue
		var child: AnimatedSprite2D = AnimatedSprite2D.new()
		child.name = "Overlay%d" % _overlay_sprites.size()
		child.sprite_frames = frames
		child.centered = true
		child.offset = offset
		child.use_parent_material = true
		child.show_behind_parent = overlay.behind_character
		child.visible = false
		add_child(child)
		_overlay_sprites.append(child)


## SpriteFrames di un overlay (null se il PNG non c'è o non è valido).
static func overlay_frames_for(overlay: LpcOverlay) -> SpriteFrames:
	var key: String = "overlay|%s" % overlay.sprite_path
	if _frames_cache.has(key):
		return _frames_cache[key]
	if overlay.sprite_path == "" or not ResourceLoader.exists(overlay.sprite_path):
		return null
	var texture: Texture2D = load(overlay.sprite_path) as Texture2D
	var layout: LpcLayout = overlay.to_layout()
	var problem: String = LpcSpriteFramesBuilder.validate(texture, layout)
	if problem != "":
		push_warning("Overlay %s non valido (%s): ignorato." % [overlay.sprite_path, problem])
		return null
	var frames: SpriteFrames = LpcSpriteFramesBuilder.build(texture, layout)
	_frames_cache[key] = frames
	return frames


## SpriteFrames condivisi tra tutte le istanze con lo stesso aspetto.
static func frames_for(v: CharacterVisual) -> SpriteFrames:
	var key: String = "%s|%s" % [v.sprite_path, v.resource_path if v.resource_path != "" else str(v.get_instance_id())]
	if _frames_cache.has(key):
		return _frames_cache[key]
	var texture: Texture2D = null
	if v.sprite_path != "" and ResourceLoader.exists(v.sprite_path):
		texture = load(v.sprite_path) as Texture2D
		var problem: String = LpcSpriteFramesBuilder.validate(texture, v.layout)
		if problem != "":
			push_warning("Spritesheet %s non valido (%s): uso il placeholder." % [v.sprite_path, problem])
			texture = null
	if texture == null:
		texture = PlaceholderLpcGenerator.generate(v.layout, v)
	var frames: SpriteFrames = LpcSpriteFramesBuilder.build(texture, v.layout)
	_frames_cache[key] = frames
	return frames


## Riproduce un'animazione nella direzione indicata ("up", "left", "down", "right").
## Con `duration` > 0 la velocità viene adattata perché l'animazione duri esattamente quel tempo.
## Con `restart` vero riparte dal primo frame anche se è già in corso.
func play_dir(base: StringName, direction: StringName, duration: float = -1.0, restart: bool = false) -> void:
	var anim: StringName = LpcSpriteFramesBuilder.anim_name(base, direction)
	if not sprite_frames.has_animation(anim):
		anim = base
	if not sprite_frames.has_animation(anim):
		push_warning("Animazione mancante: %s" % anim)
		return
	if duration > 0.0:
		var count: int = sprite_frames.get_frame_count(anim)
		var natural: float = float(count) / maxf(sprite_frames.get_animation_speed(anim), 0.001)
		speed_scale = natural / duration
	else:
		speed_scale = 1.0
	if restart or animation != anim or not is_playing():
		stop()
		play(anim)
		_sync_overlays(anim)


func _sync_overlays(anim: StringName) -> void:
	for child: AnimatedSprite2D in _overlay_sprites:
		if child.sprite_frames.has_animation(anim):
			child.visible = true
			child.speed_scale = speed_scale
			child.stop()
			child.play(anim)
		else:
			child.visible = false
			child.stop()


func current_frame_texture() -> Texture2D:
	return sprite_frames.get_frame_texture(animation, frame)


func set_flash(color: Color, amount: float) -> void:
	_flash_material.set_shader_parameter(&"flash_color", color)
	_flash_material.set_shader_parameter(&"flash_amount", amount)


## Flash che svanisce in `time` secondi.
func flash(color: Color, time: float) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	set_flash(color, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash_amount, 1.0, 0.0, time)


func _set_flash_amount(amount: float) -> void:
	_flash_material.set_shader_parameter(&"flash_amount", amount)
