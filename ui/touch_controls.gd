class_name TouchControls
extends Control
## Controlli touch multitouch scritti da zero:
## - joystick virtuale dinamico nella metà sinistra (compare dove si appoggia il dito);
## - pulsanti Attacco, Schivata, Magia (con cooldown radiale) a destra.
## Tutto viene tradotto in azioni dell'Input Map, come la tastiera.

const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

@export var config: TouchConfig

## Valore corrente del joystick (dopo la zona morta), utile per test e debug.
var joystick_vector: Vector2 = Vector2.ZERO

var _joy_index: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _joy_knob: Vector2 = Vector2.ZERO
## Dito → azione del pulsante che sta premendo.
var _button_fingers: Dictionary[int, StringName] = {}
var _buttons: Array[Dictionary] = []


func _ready() -> void:
	assert(config != null, "TouchControls: TouchConfig mancante")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = config.force_visible or DisplayServer.is_touchscreen_available()
	_buttons = [
		{"action": &"attack", "label": "Attacco", "radius": config.attack_button_radius, "offset": config.attack_button_offset, "color": Color(0.85, 0.3, 0.25)},
		{"action": &"dodge", "label": "Schiva", "radius": config.small_button_radius, "offset": config.dodge_button_offset, "color": Color(0.35, 0.75, 0.45)},
		{"action": &"cast", "label": "Speciale", "radius": config.small_button_radius, "offset": config.cast_button_offset, "color": Color(0.35, 0.55, 1.0)},
	]


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_VISIBILITY_CHANGED:
		release_all()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			_on_touch_down(touch.index, touch.position)
		else:
			_on_touch_up(touch.index)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == _joy_index:
			_update_joystick(drag.position)
			get_viewport().set_input_as_handled()


func _on_touch_down(index: int, pos: Vector2) -> void:
	var action: StringName = _button_at(pos)
	if action != &"":
		_button_fingers[index] = action
		Input.action_press(action)
		get_viewport().set_input_as_handled()
		return
	if _joy_index == -1 and pos.x < size.x * config.joystick_zone_width and pos.y > size.y * 0.15:
		_joy_index = index
		_joy_center = pos
		_update_joystick(pos)
		get_viewport().set_input_as_handled()


func _on_touch_up(index: int) -> void:
	if _button_fingers.has(index):
		var action: StringName = _button_fingers[index]
		_button_fingers.erase(index)
		if not _button_fingers.values().has(action):
			Input.action_release(action)
		get_viewport().set_input_as_handled()
	if index == _joy_index:
		_joy_index = -1
		_set_move_vector(Vector2.ZERO)
		get_viewport().set_input_as_handled()


func _update_joystick(pos: Vector2) -> void:
	var delta: Vector2 = pos - _joy_center
	var radius: float = config.joystick_radius
	if delta.length() > radius:
		delta = delta.normalized() * radius
	_joy_knob = _joy_center + delta
	var raw: Vector2 = delta / radius
	var length: float = raw.length()
	if length < config.joystick_deadzone:
		_set_move_vector(Vector2.ZERO)
	else:
		var scaled: float = (length - config.joystick_deadzone) / (1.0 - config.joystick_deadzone)
		_set_move_vector(raw.normalized() * minf(scaled, 1.0))


func _set_move_vector(v: Vector2) -> void:
	joystick_vector = v
	_apply_axis(&"move_left", maxf(-v.x, 0.0))
	_apply_axis(&"move_right", maxf(v.x, 0.0))
	_apply_axis(&"move_up", maxf(-v.y, 0.0))
	_apply_axis(&"move_down", maxf(v.y, 0.0))


func _apply_axis(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func release_all() -> void:
	for index: int in _button_fingers:
		Input.action_release(_button_fingers[index])
	_button_fingers.clear()
	if _joy_index != -1:
		_joy_index = -1
		_set_move_vector(Vector2.ZERO)


func _button_center(button: Dictionary) -> Vector2:
	var offset: Vector2 = button["offset"]
	return size + offset


func _button_at(pos: Vector2) -> StringName:
	for button: Dictionary in _buttons:
		var radius: float = button["radius"]
		# Area di tocco un po' più grande del disegno: più facile da centrare sul telefono.
		if pos.distance_to(_button_center(button)) <= radius * 1.2:
			var action: StringName = button["action"]
			return action
	return &""


func _draw() -> void:
	# Joystick (solo mentre un dito lo usa).
	if _joy_index != -1:
		var a: float = config.joystick_opacity
		draw_circle(_joy_center, config.joystick_radius, Color(0, 0, 0, a * 0.5))
		draw_arc(_joy_center, config.joystick_radius, 0.0, TAU, 40, Color(1, 1, 1, a), 2.0)
		draw_circle(_joy_knob, config.joystick_radius * 0.42, Color(1, 1, 1, a + 0.15))
	# Pulsanti.
	var font: Font = get_theme_default_font()
	var player: Player = Game.player
	for button: Dictionary in _buttons:
		var center: Vector2 = _button_center(button)
		var radius: float = button["radius"]
		var color: Color = button["color"]
		var action: StringName = button["action"]
		var pressed: bool = _button_fingers.values().has(action)
		var alpha: float = config.button_opacity + (0.3 if pressed else 0.0)
		draw_circle(center, radius, Color(0.05, 0.05, 0.07, alpha))
		var cooldown: float = 0.0
		if player != null and is_instance_valid(player):
			if action == &"cast":
				cooldown = player.get_cast_cooldown_ratio()
			elif action == &"dodge":
				cooldown = player.get_dodge_cooldown_ratio()
		if cooldown > 0.0:
			# Indicatore radiale: la parte colorata cresce fino al pulsante pieno.
			UiDraw.pie(self, center, radius - 2.0, 1.0 - cooldown, Color(color, alpha * 0.8))
		else:
			draw_circle(center, radius - 2.0, Color(color, alpha * (1.0 if pressed else 0.75)))
		draw_arc(center, radius, 0.0, TAU, 40, Color(1, 1, 1, 0.7 if cooldown <= 0.0 else 0.35), 2.0)
		var label: String = button["label"]
		var font_size: int = 11 if radius < 30.0 else 13
		var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		draw_string_outline(font, center + Vector2(-text_size.x * 0.5, font_size * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.9))
		draw_string(font, center + Vector2(-text_size.x * 0.5, font_size * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.95))
