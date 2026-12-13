class_name CurrencyLabel
extends Control
## Contatore delle Braci: icona di brace + numero. Lampeggia quando aumenta.

const PIXEL: float = 2.0

var amount: int = 0
var _label: Label
var _pulse: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(70, 18)
	_label = Label.new()
	_label.position = Vector2(20, -2)
	_label.add_theme_font_size_override(&"font_size", 14)
	_label.add_theme_constant_override(&"outline_size", 4)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_color_override(&"font_color", Color(1.0, 0.85, 0.55))
	add_child(_label)
	_refresh()


func set_amount(value: int) -> void:
	if value > amount:
		_pulse = 1.0
	amount = value
	_refresh()


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 3.0)
		queue_redraw()


func _refresh() -> void:
	if _label != null:
		_label.text = str(amount)
	queue_redraw()


func _draw() -> void:
	PixelIcons.draw(self, &"ember", Vector2(8, 9), PIXEL * (1.0 + _pulse * 0.25))
