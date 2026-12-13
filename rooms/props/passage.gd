class_name Passage
extends Area2D
## Passaggio verso il bioma successivo: compare dopo il boss; si attraversa camminandoci sopra.

signal entered

const PLAYER_BODY_LAYER: int = 2

## Colore del vortice (preso dal bioma successivo, se definito).
var color: Color = Color(0.55, 0.8, 1.0)
var title: String = ""

var _time: float = 0.0
var _used: bool = false
var _label: Label


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_BODY_LAYER
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 18.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_label = Label.new()
	_label.text = title
	_label.add_theme_font_size_override(&"font_size", 10)
	_label.add_theme_constant_override(&"outline_size", 4)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.size = Vector2(200, 14)
	_label.position = Vector2(-100, -44)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	scale = Vector2.ZERO
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 30.0 + sin(_time * 3.0) * 2.0, Color(color, 0.12))
	for i: int in 3:
		var r: float = 22.0 - float(i) * 6.0
		var start: float = _time * (2.0 + float(i)) + float(i)
		draw_arc(Vector2.ZERO, r, start, start + PI * 1.3, 18, Color(color, 0.85 - float(i) * 0.2), 2.0)
	draw_circle(Vector2.ZERO, 5.0, Color(1, 1, 1, 0.8))


func _on_body_entered(body: Node2D) -> void:
	if _used or not (body is Player):
		return
	_used = true
	entered.emit()
