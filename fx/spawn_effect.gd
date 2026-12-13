class_name SpawnEffect
extends Node2D
## Effetto di comparsa dei nemici: cerchio runico che si chiude e colonna di luce (in pool).

@export var color: Color = Color(0.55, 0.9, 0.75, 1)
@export var radius: float = 18.0

@onready var particles: CPUParticles2D = $Particles

var _duration: float = 0.7
var _time: float = 0.0


func play(at: Vector2, duration: float) -> void:
	global_position = at
	_duration = maxf(duration, 0.05)
	_time = 0.0
	particles.restart()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= _duration + 0.25:
		Pools.release(self)


func _draw() -> void:
	var t: float = clampf(_time / _duration, 0.0, 1.0)
	var fade: float = 1.0 - clampf((_time - _duration) / 0.25, 0.0, 1.0)
	var ring_color: Color = Color(color, 0.8 * fade)
	# Cerchio a terra che si restringe.
	var r: float = lerpf(radius * 1.6, radius * 0.6, t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, ring_color, 2.0)
	draw_arc(Vector2.ZERO, r * 0.65, 0.0, TAU, 24, Color(color, 0.4 * fade), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Colonna di luce che cresce verso la fine.
	var h: float = 48.0 * t
	var w: float = 10.0 * (1.0 - t * 0.5)
	draw_rect(Rect2(-w * 0.5, -h, w, h), Color(color, 0.25 * fade * t))
