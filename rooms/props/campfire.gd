class_name Campfire
extends Area2D
## Falò: avvicinandosi Samuele recupera la salute (una sola volta).

signal used

const PLAYER_BODY_LAYER: int = 2

## Solo decorativo (Rifugio): non si consuma.
var decorative: bool = false

var _time: float = 0.0
var _spent: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_BODY_LAYER
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 26.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var strength: float = 0.35 if _spent else 1.0
	draw_circle(Vector2.ZERO, 40.0 + sin(_time * 7.0) * 2.0, Color(1.0, 0.5, 0.15, 0.08 * strength))
	draw_circle(Vector2.ZERO, 24.0, Color(1.0, 0.55, 0.2, 0.1 * strength))
	# Ceppi.
	draw_line(Vector2(-12, 6), Vector2(12, -1), Color(0.35, 0.22, 0.12), 5.0)
	draw_line(Vector2(-12, -1), Vector2(12, 6), Color(0.42, 0.27, 0.15), 5.0)
	# Pietre.
	for i: int in 7:
		var a: float = float(i) / 7.0 * TAU
		draw_circle(Vector2(cos(a) * 15.0, sin(a) * 7.0 + 4.0), 3.0, Color(0.4, 0.38, 0.42))
	# Fiamme tremolanti.
	for i: int in 3:
		var h: float = (14.0 + sin(_time * 9.0 + float(i) * 2.0) * 4.0) * strength
		var x: float = float(i - 1) * 5.0
		var base_w: float = 5.0 - absf(float(i - 1))
		var flame: PackedVector2Array = PackedVector2Array([
			Vector2(x - base_w, 2), Vector2(x + sin(_time * 6.0 + float(i)) * 2.0, 2 - h), Vector2(x + base_w, 2)])
		draw_colored_polygon(flame, Color(1.0, 0.45 + 0.1 * float(i), 0.1, 0.9))
		var inner: PackedVector2Array = PackedVector2Array([
			Vector2(x - base_w * 0.5, 2), Vector2(x, 2 - h * 0.55), Vector2(x + base_w * 0.5, 2)])
		draw_colored_polygon(inner, Color(1.0, 0.9, 0.5, 0.95))


func _on_body_entered(body: Node2D) -> void:
	if decorative or _spent or not (body is Player):
		return
	_spent = true
	used.emit()
