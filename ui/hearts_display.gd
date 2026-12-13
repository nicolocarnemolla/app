class_name HeartsDisplay
extends Control
## Cuori in pixel art: ogni cuore vale 2 HP (mezzi cuori).

const PATTERN: Array[String] = [
	".XX.XX.",
	"XXXXXXX",
	"XXXXXXX",
	".XXXXX.",
	"..XXX..",
	"...X...",
]
const HP_PER_HEART: int = 2

@export var pixel: int = 3
@export var spacing: int = 4
@export var full_color: Color = Color(0.86, 0.15, 0.18)
@export var empty_color: Color = Color(0.22, 0.12, 0.14, 0.85)
@export var outline_color: Color = Color(0, 0, 0, 0.9)

var current: int = 6
var maximum: int = 6


func set_health(value: int, max_value: int) -> void:
	current = value
	maximum = max_value
	var hearts: int = ceili(float(maximum) / float(HP_PER_HEART))
	custom_minimum_size = Vector2(hearts * (7 * pixel + spacing), 6 * pixel)
	queue_redraw()


func _draw() -> void:
	var hearts: int = ceili(float(maximum) / float(HP_PER_HEART))
	for h: int in hearts:
		var hp_in_heart: int = clampi(current - h * HP_PER_HEART, 0, HP_PER_HEART)
		var origin: Vector2 = Vector2(float(h * (7 * pixel + spacing)), 0.0)
		_draw_heart(origin, hp_in_heart)


func _draw_heart(origin: Vector2, hp_in_heart: int) -> void:
	var p: float = float(pixel)
	# Contorno: il disegno ripetuto con offset di 1 px.
	for row: int in PATTERN.size():
		for col: int in PATTERN[row].length():
			if PATTERN[row][col] == "X":
				draw_rect(Rect2(origin + Vector2(col, row) * p - Vector2.ONE, Vector2(p + 2, p + 2)), outline_color)
	for row: int in PATTERN.size():
		for col: int in PATTERN[row].length():
			if PATTERN[row][col] != "X":
				continue
			var filled: bool = hp_in_heart >= HP_PER_HEART or (hp_in_heart == 1 and col <= 3)
			draw_rect(Rect2(origin + Vector2(col, row) * p, Vector2(p, p)), full_color if filled else empty_color)
	if hp_in_heart > 0:
		draw_rect(Rect2(origin + Vector2(1, 1) * p, Vector2(p, p)), Color(1, 0.7, 0.7, 0.8))
