class_name IconView
extends Control
## Mostra un'icona di PixelIcons centrata nel controllo.

@export var icon: StringName = &"relic":
	set(value):
		icon = value
		queue_redraw()
@export var color: Color = Color(0, 0, 0, 0):
	set(value):
		color = value
		queue_redraw()
@export var pixel: float = 2.0
## Sfumato (es. sinergia non ancora attiva).
@export var dimmed: bool = false:
	set(value):
		dimmed = value
		queue_redraw()


func _draw() -> void:
	var c: Color = color if color.a > 0.0 else PixelIcons.COLORS.get(icon, Color.WHITE)
	if dimmed:
		c = Color(c, 0.35)
	PixelIcons.draw(self, icon, size * 0.5, pixel, c)
