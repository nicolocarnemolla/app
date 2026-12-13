class_name ScreenFade
extends CanvasLayer
## Dissolvenza a nero per i passaggi tra le stanze (tempo reale, funziona anche in pausa).

signal faded_out

@export var duration: float = 0.3

var _rect: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	_rect = ColorRect.new()
	_rect.color = Color.BLACK
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	fade_in()


func fade_in() -> void:
	_rect.modulate.a = 1.0
	var tween: Tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(_rect, "modulate:a", 0.0, duration)


func fade_out() -> void:
	var tween: Tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(_rect, "modulate:a", 1.0, duration)
	tween.tween_callback(func() -> void: faded_out.emit())
