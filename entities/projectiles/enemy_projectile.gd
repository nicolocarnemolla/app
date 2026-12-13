class_name EnemyProjectile
extends Hitbox
## Proiettile nemico in pool (frecce, sfere del negromante, schegge d'osso del boss), guidato da ProjectileData.
## Si ferma contro i muri o colpendo Samuele; la schivata ci passa attraverso.

@onready var shape: CollisionShape2D = $Shape

var data: ProjectileData
var _dir: Vector2 = Vector2.RIGHT
var _life: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	super()
	body_entered.connect(_on_body_entered)
	hit_landed.connect(_on_hit_landed)


func launch(origin: Vector2, dir: Vector2, projectile: ProjectileData, from: Node) -> void:
	data = projectile
	global_position = origin
	_dir = dir.normalized()
	_life = projectile.lifetime
	_time = 0.0
	damage = projectile.damage
	knockback_force = projectile.knockback
	knockback_direction = Vector2.ZERO
	source = from
	rotation = _dir.angle()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = projectile.radius
	shape.shape = circle
	active = true
	queue_redraw()


func _physics_process(delta: float) -> void:
	super(delta)
	if not active:
		return
	_time += delta
	if data.homing_turn_rate > 0.0:
		var target: Player = Game.player
		if target != null and is_instance_valid(target) and not target.is_dead():
			var wanted: Vector2 = global_position.direction_to(target.global_position + Vector2(0, -14))
			var max_turn: float = deg_to_rad(data.homing_turn_rate) * delta
			_dir = _dir.rotated(clampf(_dir.angle_to(wanted), -max_turn, max_turn))
			rotation = _dir.angle()
	global_position += _dir * data.speed * delta
	knockback_direction = _dir
	_life -= delta
	if _life <= 0.0:
		_impact(false)
	elif not data.is_arrow:
		queue_redraw()


func _draw() -> void:
	if data == null:
		return
	if data.is_arrow:
		draw_line(Vector2(-10, 0), Vector2(5, 0), Color(0.45, 0.3, 0.18), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(9, 0), Vector2(4, -3), Vector2(4, 3)]), data.color)
		draw_line(Vector2(-11, -2), Vector2(-8, 0), Color(0.9, 0.9, 0.85), 1.0)
		draw_line(Vector2(-11, 2), Vector2(-8, 0), Color(0.9, 0.9, 0.85), 1.0)
	else:
		var pulse: float = 1.0 + sin(_time * 14.0) * 0.15
		draw_circle(Vector2.ZERO, data.radius * 2.0 * pulse, data.glow_color)
		draw_circle(Vector2.ZERO, data.radius, data.color)


func on_pool_release() -> void:
	active = false


func _on_body_entered(_body: Node2D) -> void:
	if active:
		_impact(true)


func _on_hit_landed(_hurtbox: Hurtbox, _hit: HitData) -> void:
	_impact(true)


func _impact(with_spark: bool) -> void:
	if not active:
		return
	active = false
	if with_spark:
		Fx.hit_spark(global_position, -_dir)
	Pools.release(self)
