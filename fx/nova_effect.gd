class_name NovaEffect
extends Node2D
## Onda di danno delle reliquie: anello che si allarga a terra (in pool).

var color: Color = Color(1, 0.7, 0.3)
var radius: float = 48.0

var _time: float = 0.0
const DURATION: float = 0.3


func play(at: Vector2, r: float, c: Color) -> void:
	global_position = at
	radius = r
	color = c
	_time = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= DURATION:
		Pools.release(self)


func _draw() -> void:
	var t: float = clampf(_time / DURATION, 0.0, 1.0)
	var r: float = lerpf(radius * 0.3, radius, sqrt(t))
	var fade: float = 1.0 - t
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, r, Color(color, 0.18 * fade))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(color, 0.9 * fade), 2.5)
	draw_arc(Vector2.ZERO, r * 0.7, 0.0, TAU, 32, Color(color, 0.4 * fade), 1.0)
