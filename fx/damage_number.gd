class_name DamageNumber
extends Node2D
## Numero del danno che sale e svanisce (in pool). Si attiva da FeelConfig.damage_numbers_enabled.

@onready var label: Label = $Label

var _tween: Tween


func play(at: Vector2, amount: int, color: Color) -> void:
	global_position = at
	label.text = str(amount)
	modulate = color
	scale = Vector2.ONE * 1.4
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var feel: FeelConfig = Game.feel
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.12)
	_tween.tween_property(self, "position:y", position.y - feel.damage_number_rise, feel.damage_number_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(self, "modulate:a", 0.0, feel.damage_number_time * 0.4).set_delay(feel.damage_number_time * 0.6)
	_tween.chain().tween_callback(Pools.release.bind(self))
