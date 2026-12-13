class_name DodgeGhost
extends Sprite2D
## Immagine fantasma lasciata dalla schivata (in pool).

var _tween: Tween


func play(tex: Texture2D, at: Vector2, sprite_offset: Vector2, color: Color, fade_time: float) -> void:
	texture = tex
	global_position = at
	offset = sprite_offset
	modulate = color
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, fade_time)
	_tween.tween_callback(Pools.release.bind(self))
