class_name RewardPickup
extends Area2D
## Ricompensa a terra (Benedizione, Cura, Vigore): si raccoglie camminandoci sopra.

signal collected(reward: StringName)

const PLAYER_BODY_LAYER: int = 2

var reward: StringName = &"upgrade"
var _time: float = 0.0
var _taken: bool = false
var _appear: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_BODY_LAYER
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 12.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	var tween: Tween = create_tween()
	tween.tween_property(self, "_appear", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var color: Color = PixelIcons.COLORS.get(reward, Color.WHITE)
	var bob: float = sin(_time * 3.0) * 2.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _appear)
	draw_circle(Vector2(0, 6), 9.0, Color(0, 0, 0, 0.35))
	draw_circle(Vector2(0, -8 + bob), 13.0 + sin(_time * 5.0), Color(color, 0.22))
	draw_circle(Vector2(0, -8 + bob), 8.0, Color(color, 0.25))
	PixelIcons.draw(self, reward, Vector2(0, -8 + bob), 2.0)


func _on_body_entered(body: Node2D) -> void:
	if _taken or not (body is Player):
		return
	_taken = true
	Audio.play(Audio.CAST)
	collected.emit(reward)
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.6, 1.6), 0.2)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
