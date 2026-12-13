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


func _ready() -> void:
	if visual != null:
		setup(visual)


## Imposta l'aspetto del personaggio (chiamabile dal proprietario prima o dopo _ready).
func setup(v: CharacterVisual) -> void:
	assert(v != null and v.layout != null, "LpcCharacterSprite: visual/layout mancanti")
	visual = v
	sprite_frames = frames_for(visual)
	centered = true
	var layout: LpcLayout = visual.layout
	offset = Vector2(0.0, -(float(layout.frame_size.y) * 0.5 - float(layout.feet_margin)))
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = FLASH_SHADER
	material = _flash_material
	set_flash(Color.WHITE, 0.0)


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
