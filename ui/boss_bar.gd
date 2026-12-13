class_name BossBar
extends Control
## Barra della vita del boss, in alto al centro.

var title: String = ""
var ratio: float = 1.0
var shown_ratio: float = 1.0


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -150.0
	offset_right = 150.0
	offset_top = 36.0
	offset_bottom = 66.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func bind(boss_name: String, health: HealthComponent) -> void:
	title = boss_name
	ratio = 1.0
	shown_ratio = 1.0
	health.health_changed.connect(func(current: int, maximum: int) -> void:
		ratio = float(current) / float(maxi(maximum, 1)))
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	shown_ratio = move_toward(shown_ratio, ratio, delta * 0.6)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	draw_string_outline(font, Vector2(0, 10), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, 3, Color.BLACK)
	draw_string(font, Vector2(0, 10), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.95, 0.85, 0.7))
	var bar: Rect2 = Rect2(0, 16, size.x, 9)
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(bar, Color(0.2, 0.06, 0.08))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * shown_ratio, bar.size.y)), Color(1, 0.85, 0.6))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color(0.8, 0.12, 0.15))
	draw_rect(bar.grow(1.0), Color(0.72, 0.58, 0.3), false, 1.0)
