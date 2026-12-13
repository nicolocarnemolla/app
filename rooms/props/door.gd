class_name Door
extends Area2D
## Porta verso una stanza successiva. Mostra tipo di stanza e ricompensa; si apre a stanza finita
## e si attraversa camminandoci dentro.

signal entered(target_id: int)

const PLAYER_BODY_LAYER: int = 2

var target_id: int = -1
var kind: StringName = &"combat"
var reward: StringName = &"none"
## Direzione verso l'interno della stanza.
var inward: Vector2 = Vector2.DOWN
var tile_size: float = 32.0
var is_open: bool = false
## Si può attraversare più volte (Varco del Rifugio).
var reusable: bool = false
## Insegna con tipo di stanza e ricompensa.
var show_badge: bool = true
## Grafica del varco (facoltativa): senza, la porta è disegnata a codice.
var closed_texture: Texture2D
var open_texture: Texture2D

var _open_amount: float = 0.0
var _time: float = 0.0
var _used: bool = false


func setup(at: Vector2, inward_dir: Vector2, size: float, target: int, target_kind: StringName, target_reward: StringName) -> void:
	position = at
	inward = inward_dir
	tile_size = size
	target_id = target
	kind = target_kind
	reward = target_reward


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_BODY_LAYER
	monitoring = false
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	# Zona sottile appena dentro la stanza, a ridosso del muro.
	var across: float = tile_size * 0.8
	var depth: float = tile_size * 0.5
	rect.size = Vector2(across, depth) if absf(inward.y) > 0.5 else Vector2(depth, across)
	shape.shape = rect
	shape.position = inward * (tile_size * 0.5 + depth * 0.5 - 4.0)
	add_child(shape)
	body_entered.connect(_on_body_entered)
	z_index = 1


func open() -> void:
	if is_open:
		return
	is_open = true
	monitoring = true
	var tween: Tween = create_tween()
	tween.tween_property(self, "_open_amount", 1.0, 0.45).set_trans(Tween.TRANS_QUAD)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var half: float = tile_size * 0.5
	var frame: Rect2 = Rect2(-half, -half, tile_size, tile_size)
	if closed_texture != null and open_texture != null:
		_draw_textured(frame)
	else:
		_draw_procedural(frame, half)
	_draw_badge()


func _draw_textured(frame: Rect2) -> void:
	draw_texture_rect(open_texture, frame, false)
	if _open_amount > 0.0:
		var base: Color = PixelIcons.COLORS.get(kind, Color.WHITE)
		draw_rect(frame.grow(-9.0), Color(base, (0.15 + 0.1 * sin(_time * 4.0)) * _open_amount))
	# Il cancello si alza scorrendo verso l'alto.
	if _open_amount < 1.0:
		var visible_h: float = frame.size.y * (1.0 - _open_amount)
		var src: Rect2 = Rect2(0, frame.size.y - visible_h, frame.size.x, visible_h)
		draw_texture_rect_region(closed_texture, Rect2(frame.position, Vector2(frame.size.x, visible_h)), src)


func _draw_procedural(frame: Rect2, half: float) -> void:
	# Arco scuro e cornice.
	draw_rect(frame.grow(-2.0), Color(0.03, 0.02, 0.04))
	draw_rect(frame.grow(-2.0), Color(0.55, 0.45, 0.3), false, 2.0)
	if _open_amount > 0.0:
		var base: Color = PixelIcons.COLORS.get(kind, Color.WHITE)
		var glow: Color = Color(base, 0.25 + 0.15 * sin(_time * 4.0))
		draw_rect(frame.grow(-4.0), glow * Color(1, 1, 1, _open_amount))
	# Sbarre che si alzano all'apertura.
	var bars_offset: float = -_open_amount * tile_size
	for i: int in 4:
		var x: float = -half + 5.0 + float(i) * (tile_size - 10.0) / 3.0
		var top: float = maxf(-half + 2.0, -half + 2.0 + bars_offset)
		var bottom: float = half - 2.0 + bars_offset
		if bottom > top:
			draw_line(Vector2(x, top), Vector2(x, bottom), Color(0.42, 0.4, 0.45), 2.0)


func _draw_badge() -> void:
	if not show_badge:
		return
	# Insegna con tipo di stanza e ricompensa.
	var bob: float = sin(_time * 3.0) * 1.5 if is_open else 0.0
	var badge_center: Vector2 = inward * (tile_size * 0.9) + Vector2(0, bob)
	var has_reward: bool = reward != &"none"
	var badge: Rect2 = Rect2(badge_center - Vector2(13 if has_reward else 7, 7), Vector2(26 if has_reward else 14, 14))
	draw_rect(badge.grow(1.0), Color(0, 0, 0, 0.7))
	draw_rect(badge, Color(0.12, 0.1, 0.1, 0.85))
	if has_reward:
		PixelIcons.draw(self, kind, badge_center + Vector2(-6, 0), 1.5)
		PixelIcons.draw(self, reward, badge_center + Vector2(6, 0), 1.5)
	else:
		PixelIcons.draw(self, kind, badge_center, 1.5)


func _on_body_entered(body: Node2D) -> void:
	if not is_open or _used or not (body is Player):
		return
	_used = not reusable
	entered.emit(target_id)
