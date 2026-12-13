class_name MagicBolt
extends Hitbox
## Proiettile magico di Samuele (in pool). Si ferma su un muro o dopo aver trapassato `pierce` nemici.

@export var core_color: Color = Color(0.85, 0.95, 1.0, 1)
@export var glow_color: Color = Color(0.35, 0.6, 1.0, 0.55)
@export var radius: float = 4.0

@onready var trail: CPUParticles2D = $Trail

## Nemici che può ancora attraversare.
var pierce: int = 0
## Aspetto (null = dardo magico predefinito).
var look: BoltLook = null

var _dir: Vector2 = Vector2.RIGHT
var _speed: float = 0.0
var _life: float = 0.0


func _ready() -> void:
	super()
	body_entered.connect(_on_body_entered)
	hit_landed.connect(_on_hit_landed)


func launch(origin: Vector2, dir: Vector2, speed: float, dmg: int, knockback: float, lifetime: float, from: Node) -> void:
	global_position = origin
	_dir = dir.normalized()
	_speed = speed
	_life = lifetime
	damage = dmg
	knockback_force = knockback
	knockback_direction = _dir
	source = from
	rotation = _dir.angle()
	active = true
	trail.visible = look == null or look.trail
	if trail.visible:
		trail.restart()
	else:
		trail.emitting = false
	queue_redraw()


func _physics_process(delta: float) -> void:
	super(delta)
	if not active:
		return
	global_position += _dir * _speed * delta
	_life -= delta
	if _life <= 0.0:
		_impact(false)


func _draw() -> void:
	if look == null:
		draw_circle(Vector2.ZERO, radius * 2.0, glow_color)
		draw_circle(Vector2.ZERO, radius, core_color)
		return
	var r: float = look.radius
	if look.style == BoltLook.Style.ARROW:
		# Freccia orientata verso destra (il nodo è ruotato nella direzione di volo).
		draw_line(Vector2(-r * 1.6, 0), Vector2(r, 0), look.core_color, 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(r + 3.0, 0), Vector2(r - 1.0, -2.0), Vector2(r - 1.0, 2.0)]), look.glow_color)
		draw_line(Vector2(-r * 1.6, 0), Vector2(-r * 1.6 - 2.0, -2.0), look.glow_color, 1.0)
		draw_line(Vector2(-r * 1.6, 0), Vector2(-r * 1.6 - 2.0, 2.0), look.glow_color, 1.0)
	else:
		draw_circle(Vector2.ZERO, r * 2.0, look.glow_color)
		draw_circle(Vector2.ZERO, r, look.core_color)


func on_pool_release() -> void:
	active = false
	trail.emitting = false


func _on_body_entered(_body: Node2D) -> void:
	if active:
		_impact(true)


func _on_hit_landed(_hurtbox: Hurtbox, _hit: HitData) -> void:
	if pierce > 0:
		pierce -= 1
		Fx.hit_spark(global_position, -_dir)
		return
	_impact(true)


func _impact(with_spark: bool) -> void:
	if not active:
		return
	active = false
	if with_spark:
		Fx.hit_spark(global_position, -_dir)
		Audio.play(Audio.BOLT_IMPACT)
	Pools.release(self)
