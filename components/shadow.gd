class_name Shadow
extends Node2D
## Ombra ellittica sotto i personaggi: aiuta a leggere la posizione dei piedi.

@export var radius: Vector2 = Vector2(10, 4)
@export var color: Color = Color(0, 0, 0, 0.35)


func _draw() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		var a: float = TAU * float(i) / 16.0
		points.append(Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)
