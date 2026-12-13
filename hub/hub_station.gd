class_name HubStation
extends Area2D
## Punto di interesse del Rifugio: avvicinandosi si apre il pannello relativo.
## Per riaprirlo bisogna allontanarsi e tornare.

signal activated(kind: StringName)

const KIND_SHOP: StringName = &"shop"
const KIND_CLASSES: StringName = &"classes"
const PLAYER_BODY_LAYER: int = 2

var kind: StringName = KIND_SHOP
var title: String = ""

var _time: float = 0.0
var _label: Label


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_BODY_LAYER
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 22.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(func(_body: Node2D) -> void: activated.emit(kind))
	_label = Label.new()
	_label.text = title
	_label.add_theme_font_size_override(&"font_size", 10)
	_label.add_theme_constant_override(&"outline_size", 4)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_color_override(&"font_color", Color(1, 0.88, 0.6))
	_label.size = Vector2(120, 14)
	_label.position = Vector2(-60, -46)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(0, 6), 26.0, Color(1, 0.7, 0.3, 0.06 + 0.03 * sin(_time * 3.0)))
	if kind == KIND_SHOP:
		_draw_altar()
	else:
		_draw_rack()


## Altare di pietra con una brace sospesa.
func _draw_altar() -> void:
	draw_rect(Rect2(-16, -6, 32, 18), Color(0.32, 0.3, 0.34))
	draw_rect(Rect2(-18, -10, 36, 6), Color(0.45, 0.42, 0.47))
	draw_rect(Rect2(-16, 10, 32, 2), Color(0.15, 0.14, 0.16))
	var bob: float = sin(_time * 2.5) * 2.0
	draw_circle(Vector2(0, -22 + bob), 8.0, Color(1, 0.5, 0.15, 0.25))
	PixelIcons.draw(self, &"ember", Vector2(0, -22 + bob), 2.0)


## Rastrelliera di legno con spada, bastone e arco.
func _draw_rack() -> void:
	var wood: Color = Color(0.45, 0.3, 0.17)
	var dark: Color = Color(0.28, 0.18, 0.1)
	draw_rect(Rect2(-20, -26, 4, 38), wood)
	draw_rect(Rect2(16, -26, 4, 38), wood)
	draw_rect(Rect2(-20, -22, 40, 3), dark)
	draw_rect(Rect2(-20, 4, 40, 3), dark)
	# Spada.
	draw_line(Vector2(-9, -28), Vector2(-9, 8), Color(0.8, 0.82, 0.88), 2.0)
	draw_line(Vector2(-13, 0), Vector2(-5, 0), Color(0.7, 0.55, 0.25), 2.0)
	# Bastone nodoso.
	draw_line(Vector2(0, -30), Vector2(1, 10), Color(0.55, 0.38, 0.2), 2.0)
	draw_circle(Vector2(0, -31), 2.5, Color(0.6, 0.5, 1.0))
	# Arco.
	draw_arc(Vector2(5, -10), 14.0, -PI * 0.45, PI * 0.45, 8, Color(0.6, 0.42, 0.22), 2.0)
	draw_line(Vector2(5, -10) + Vector2.RIGHT.rotated(-PI * 0.45) * 14.0, Vector2(5, -10) + Vector2.RIGHT.rotated(PI * 0.45) * 14.0, Color(0.85, 0.85, 0.8), 1.0)
