class_name CooldownIcon
extends Control
## Piccolo indicatore del cooldown della magia nell'HUD (utile giocando da tastiera).

@export var radius: float = 8.0
@export var ready_color: Color = Color(0.45, 0.7, 1.0)
@export var cooldown_color: Color = Color(0.2, 0.25, 0.35)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var ratio: float = 0.0
	var p: Player = Game.player
	if p != null and is_instance_valid(p):
		ratio = p.get_cast_cooldown_ratio()
	draw_circle(center, radius + 1.5, Color(0, 0, 0, 0.8))
	draw_circle(center, radius, cooldown_color if ratio > 0.0 else ready_color)
	if ratio > 0.0:
		UiDraw.pie(self, center, radius, 1.0 - ratio, ready_color)
	draw_circle(center, radius * 0.35, Color(0.9, 0.95, 1.0, 0.9 if ratio <= 0.0 else 0.4))
