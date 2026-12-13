class_name EnemyBase
extends CharacterBody2D
## Nemico generico guidato da EnemyData: vaga, insegue, attacca con preavviso leggibile.
## Stati: SPAWNING → WANDER ⇄ CHASE → WINDUP → LUNGE → RECOVER; STUN quando colpito; DEAD.
## Comportamento "a distanza": in CHASE mantiene la distanza; LUNGE è lo scoccare dei proiettili.
## Comportamenti ad area: "schianto" (LUNGE = onda d'urto intorno al nemico) ed "esplosivo"
## (LUNGE = esplosione che ferisce Samuele e gli altri nemici vicini, poi il nemico muore).

signal died(enemy: EnemyBase)

enum State { SPAWNING, WANDER, CHASE, WINDUP, LUNGE, RECOVER, STUN, DEAD }

const BEHAVIOR_MELEE: int = 0
const BEHAVIOR_RANGED: int = 1
const BEHAVIOR_SLAM: int = 2
const BEHAVIOR_EXPLODE: int = 3
const PROJECTILE_SCENE: PackedScene = preload("res://entities/projectiles/EnemyProjectile.tscn")
const WORLD_MASK: int = 1
## Frazione del preavviso in cui un nemico a distanza segue ancora il bersaglio con la mira.
const AIM_TRACK_FRACTION: float = 0.6

@export var data: EnemyData

@onready var sprite: LpcCharacterSprite = $Sprite
@onready var health: HealthComponent = $Health
@onready var knockback: KnockbackComponent = $Knockback
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var contact_hitbox: Hitbox = $ContactHitbox
@onready var attack_hitbox: Hitbox = $AttackHitbox
@onready var attack_shape: CollisionShape2D = $AttackHitbox/Shape
@onready var body_shape: CollisionShape2D = $Collision

var state: State = State.SPAWNING
var status: StatusEffects
var facing: Vector2 = Vector2.DOWN

var _state_time: float = 0.0
var _move_velocity: Vector2 = Vector2.ZERO
var _attack_dir: Vector2 = Vector2.DOWN
var _attack_cooldown_left: float = 0.0
var _wander_target: Vector2 = Vector2.ZERO
var _wander_pause_left: float = 0.0
var _home: Vector2 = Vector2.ZERO
var _strafe_sign: float = 1.0


func _ready() -> void:
	assert(data != null, "EnemyBase: EnemyData mancante")
	sprite.setup(data.visual)
	health.setup(data.max_health)
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)

	contact_hitbox.source = self
	contact_hitbox.continuous = true
	contact_hitbox.damage = data.contact_damage
	contact_hitbox.knockback_force = data.contact_knockback

	attack_hitbox.source = self
	attack_hitbox.damage = data.attack_damage
	attack_hitbox.knockback_force = data.attack_knockback
	if is_area():
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = data.area_radius
		attack_shape.shape = circle
		attack_shape.position = Vector2.ZERO
		attack_hitbox.position = Vector2(0.0, -6.0)
	else:
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = data.attack_hitbox_size
		attack_shape.shape = rect
		attack_shape.position = Vector2(data.attack_hitbox_offset, 0.0)

	status = StatusEffects.new()
	status.head_height = 44.0
	status.tint_target = sprite
	add_child(status)
	status.tick_damage.connect(take_effect_damage)
	add_to_group(&"enemies")

	_home = global_position
	_strafe_sign = 1.0 if RNG.chance(0.5) else -1.0
	_enter_state(State.SPAWNING)


func is_dead() -> bool:
	return state == State.DEAD


func is_ranged() -> bool:
	return data.behavior == BEHAVIOR_RANGED


## Schianto o esplosivo: attacco ad area intorno al nemico.
func is_area() -> bool:
	return data.behavior == BEHAVIOR_SLAM or data.behavior == BEHAVIOR_EXPLODE


func _physics_process(delta: float) -> void:
	if status.is_stunned() and state != State.SPAWNING and state != State.DEAD:
		# Stordito (fulmine): il nemico resta fermo e la sua macchina a stati si congela.
		_move_velocity = Vector2.ZERO
		velocity = knockback.update(delta)
		move_and_slide()
		return
	_state_time += delta
	_attack_cooldown_left = maxf(0.0, _attack_cooldown_left - delta)
	var target: Player = _get_target()

	match state:
		State.SPAWNING:
			_update_spawning()
		State.WANDER:
			_update_wander(delta, target)
		State.CHASE:
			_update_chase(delta, target)
		State.WINDUP:
			_update_windup()
		State.LUNGE:
			_update_lunge()
		State.RECOVER:
			_update_recover(delta)
		State.STUN:
			_update_stun(delta)
		State.DEAD:
			_update_dead()

	velocity = _move_velocity * status.speed_multiplier() + knockback.update(delta)
	move_and_slide()


func _get_target() -> Player:
	var p: Player = Game.player
	if p == null or not is_instance_valid(p) or p.is_dead():
		return null
	return p


# --- Stati --------------------------------------------------------------------

func _enter_state(new_state: State) -> void:
	var old_state: State = state
	state = new_state
	_state_time = 0.0
	if old_state == State.WINDUP:
		sprite.set_flash(Game.feel.telegraph_flash_color, 0.0)
		queue_redraw()
	attack_hitbox.active = new_state == State.LUNGE and not is_ranged()
	contact_hitbox.active = new_state != State.SPAWNING and new_state != State.DEAD and new_state != State.STUN
	hurtbox.invulnerable = new_state == State.SPAWNING or new_state == State.DEAD

	match new_state:
		State.SPAWNING:
			_move_velocity = Vector2.ZERO
			sprite.modulate.a = 0.0
			sprite.play_dir(&"idle", Player.direction_name(facing))
			Fx.spawn_effect(global_position, data.spawn_time)
			Audio.play(Audio.ENEMY_SPAWN)
		State.WANDER:
			_wander_pause_left = RNG.range_f(data.wander_pause_min, data.wander_pause_max)
			_wander_target = global_position
		State.CHASE:
			pass
		State.WINDUP:
			_move_velocity = Vector2.ZERO
			var target: Player = _get_target()
			if target != null:
				_attack_dir = global_position.direction_to(target.global_position)
			if _attack_dir == Vector2.ZERO:
				_attack_dir = facing
			facing = Player.snap_to_four(_attack_dir)
			# Un frame dell'attacco tenuto fermo: posa di carica.
			sprite.play_dir(data.attack_animation, Player.direction_name(facing), -1.0, true)
			sprite.pause()
			sprite.frame = data.windup_frame
			Audio.play(Audio.ENEMY_TELEGRAPH)
		State.LUNGE:
			attack_hitbox.rotation = _attack_dir.angle()
			attack_hitbox.knockback_direction = _attack_dir
			if is_ranged():
				sprite.frame = mini(data.windup_frame + 2, sprite.sprite_frames.get_frame_count(sprite.animation) - 1)
				_fire_projectiles()
			elif is_area():
				_area_blast()
			else:
				sprite.play_dir(data.attack_animation, Player.direction_name(facing), data.lunge_time + data.recover_time * 0.3, true)
		State.RECOVER:
			_attack_cooldown_left = data.attack_cooldown
		State.STUN:
			_move_velocity = Vector2.ZERO
			sprite.play_dir(&"idle", Player.direction_name(facing))
		State.DEAD:
			_move_velocity = Vector2.ZERO
			sprite.play_dir(&"hurt", Player.direction_name(facing), data.death_anim_time, true)
			body_shape.set_deferred(&"disabled", true)
			hurtbox.enabled = false


func _update_spawning() -> void:
	var t: float = clampf(_state_time / maxf(data.spawn_time, 0.001), 0.0, 1.0)
	sprite.modulate.a = t
	if _state_time >= data.spawn_time:
		sprite.modulate.a = 1.0
		_enter_state(State.WANDER)


func _update_wander(delta: float, target: Player) -> void:
	if target != null and global_position.distance_to(target.global_position) <= data.engage_radius:
		_enter_state(State.CHASE)
		return
	if _wander_pause_left > 0.0:
		_wander_pause_left -= delta
		_steer(Vector2.ZERO, data.wander_speed, delta)
		if _wander_pause_left <= 0.0:
			_wander_target = _pick_wander_target(target)
		return
	var to_target: Vector2 = _wander_target - global_position
	if to_target.length() < 4.0 or (_state_time > 4.0 and get_real_velocity().length() < 2.0):
		_wander_pause_left = RNG.range_f(data.wander_pause_min, data.wander_pause_max)
		_state_time = 0.0
		return
	_steer(to_target.normalized(), data.wander_speed, delta)


func _pick_wander_target(target: Player) -> Vector2:
	var dir: Vector2 = RNG.direction()
	var distance: float = RNG.range_f(data.wander_radius * 0.3, data.wander_radius)
	if target == null:
		return _home + dir * distance
	var to_player: Vector2 = global_position.direction_to(target.global_position)
	dir = dir.lerp(to_player, data.wander_player_bias).normalized()
	return global_position + dir * distance


func _update_chase(delta: float, target: Player) -> void:
	if target == null:
		_home = global_position
		_enter_state(State.WANDER)
		return
	var distance: float = global_position.distance_to(target.global_position)
	if distance > data.disengage_radius:
		_home = global_position
		_enter_state(State.WANDER)
		return
	if is_ranged():
		_update_ranged_chase(delta, target, distance)
		return
	if distance <= data.attack_range and _attack_cooldown_left <= 0.0:
		_enter_state(State.WINDUP)
		return
	var dir: Vector2 = global_position.direction_to(target.global_position)
	if distance <= data.attack_range:
		dir = Vector2.ZERO # Aspetta la fine del cooldown restando vicino.
	_steer(dir, data.move_speed, delta)


## A distanza: si avvicina finché non è a tiro, indietreggia se il giocatore è troppo vicino,
## altrimenti si sposta di lato; scocca solo con la linea di tiro libera.
func _update_ranged_chase(delta: float, target: Player, distance: float) -> void:
	var to_target: Vector2 = global_position.direction_to(target.global_position)
	var clear: bool = has_line_of_sight(target.global_position)
	if distance <= data.attack_range and clear and _attack_cooldown_left <= 0.0:
		_enter_state(State.WINDUP)
		return
	var dir: Vector2
	var speed: float = data.move_speed
	if distance > data.preferred_distance or not clear:
		dir = to_target
	elif distance < data.retreat_distance:
		dir = -to_target
	else:
		dir = to_target.orthogonal() * _strafe_sign
		speed = data.strafe_speed
		if _state_time > 1.5:
			_strafe_sign = -_strafe_sign
			_state_time = 0.0
	_steer(dir, speed, delta)
	if dir != Vector2.ZERO:
		facing = Player.snap_to_four(to_target)
		sprite.play_dir(&"walk", Player.direction_name(facing))


func has_line_of_sight(point: Vector2) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0, -data.projectile_origin_height), point + Vector2(0, -14), WORLD_MASK)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _update_windup() -> void:
	# Preavviso leggibile: lampeggio rosso + piccolo arretramento (+ traiettoria a terra se richiesta).
	var feel: FeelConfig = Game.feel
	var blink: float = 1.0 if fmod(_state_time * data.windup_blink_rate, 1.0) < 0.5 else 0.35
	sprite.set_flash(feel.telegraph_flash_color, feel.telegraph_flash_strength * blink)
	_move_velocity = -_attack_dir * data.windup_backstep_speed
	if is_ranged():
		var target: Player = _get_target()
		if target != null and _state_time < data.windup_time * AIM_TRACK_FRACTION:
			_attack_dir = (global_position + Vector2(0, -data.projectile_origin_height)).direction_to(target.global_position + Vector2(0, -14))
	if data.telegraph_line or is_area():
		queue_redraw()
	if _state_time >= data.windup_time:
		_enter_state(State.LUNGE)


func _update_lunge() -> void:
	_move_velocity = Vector2.ZERO if is_ranged() or is_area() else _attack_dir * data.lunge_speed
	if _state_time >= data.lunge_time:
		if data.behavior == BEHAVIOR_EXPLODE:
			health.take_damage(health.current)
		else:
			_enter_state(State.RECOVER)


## Onda d'urto (schianto) o esplosione: l'hitbox circolare è attiva per `lunge_time`.
func _area_blast() -> void:
	attack_hitbox.rotation = 0.0
	attack_hitbox.knockback_direction = Vector2.ZERO
	sprite.play_dir(data.attack_animation, Player.direction_name(facing), data.lunge_time + data.recover_time * 0.3, true)
	Fx.nova(global_position, data.area_radius, Color(data.telegraph_color, 1.0))
	Audio.play(Audio.HIT)
	if data.behavior == BEHAVIOR_EXPLODE:
		Game.shake(Game.feel.shake_on_enemy_kill * 1.5)
		Fx.hit_spark(global_position + Vector2(0, -12), Vector2.UP)
		# L'esplosione ferisce anche gli altri nemici vicini.
		for node: Node in get_tree().get_nodes_in_group(&"enemies"):
			var other: EnemyBase = node as EnemyBase
			if other != null and other != self and other.global_position.distance_to(global_position) <= data.area_radius:
				other.take_effect_damage(data.attack_damage, data.telegraph_color)
	else:
		Game.shake(Game.feel.shake_on_enemy_kill)


func _fire_projectiles() -> void:
	if data.projectile == null:
		return
	var count: int = maxi(1, data.projectile_count)
	var spread: float = deg_to_rad(data.projectile_spread_degrees)
	var origin: Vector2 = global_position + Vector2(0, -data.projectile_origin_height)
	for i: int in count:
		var angle: float = (float(i) - float(count - 1) * 0.5) * spread
		var shot: EnemyProjectile = Pools.acquire(PROJECTILE_SCENE) as EnemyProjectile
		shot.launch(origin, _attack_dir.rotated(angle), data.projectile, self)
	Audio.play(Audio.SWING)


## Lunghezza della traiettoria disegnata durante il preavviso.
func telegraph_length() -> float:
	if is_ranged():
		return data.attack_range + 40.0
	return data.lunge_speed * data.lunge_time + data.attack_hitbox_offset + data.attack_hitbox_size.x * 0.5


func _draw() -> void:
	if state != State.WINDUP:
		return
	var progress: float = clampf(_state_time / maxf(data.windup_time, 0.001), 0.0, 1.0)
	if is_area():
		# Cerchio a terra che si riempie: chi è dentro alla fine viene colpito.
		var c: Color = data.telegraph_color
		draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, data.area_radius, Color(c, c.a * 0.3))
		draw_circle(Vector2.ZERO, data.area_radius * progress, Color(c, c.a * 0.8))
		draw_arc(Vector2.ZERO, data.area_radius, 0.0, TAU, 32, Color(c, 0.9), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if not data.telegraph_line:
		return
	var length: float = telegraph_length()
	var origin: Vector2 = Vector2(0, -4)
	var color: Color = data.telegraph_color
	var side: Vector2 = _attack_dir.orthogonal() * data.telegraph_width * 0.5
	var far: Vector2 = origin + _attack_dir * length
	var lane: PackedVector2Array = PackedVector2Array([origin + side, far + side, far - side, origin - side])
	draw_colored_polygon(lane, Color(color, color.a * 0.35))
	var filled: Vector2 = origin + _attack_dir * length * progress
	var fill: PackedVector2Array = PackedVector2Array([origin + side * 0.6, filled + side * 0.6, filled - side * 0.6, origin - side * 0.6])
	draw_colored_polygon(fill, color)


func _update_recover(delta: float) -> void:
	_move_velocity = _move_velocity.move_toward(Vector2.ZERO, data.lunge_speed * 8.0 * delta)
	if _state_time >= data.recover_time * 0.3 and sprite.animation != StringName("idle_%s" % Player.direction_name(facing)):
		sprite.play_dir(&"idle", Player.direction_name(facing))
	if _state_time >= data.recover_time:
		_enter_state(State.CHASE)


func _update_stun(delta: float) -> void:
	_move_velocity = _move_velocity.move_toward(Vector2.ZERO, data.move_speed * 10.0 * delta)
	if _state_time >= data.stun_time:
		_enter_state(State.CHASE)


func _update_dead() -> void:
	if _state_time >= data.death_anim_time:
		var fade: float = clampf((_state_time - data.death_anim_time) / maxf(data.death_fade_time, 0.001), 0.0, 1.0)
		sprite.modulate.a = 1.0 - fade
		if fade >= 1.0:
			queue_free()


func _steer(dir: Vector2, speed: float, delta: float) -> void:
	_move_velocity = _move_velocity.move_toward(dir * speed, speed * 8.0 * delta)
	if dir != Vector2.ZERO:
		facing = Player.snap_to_four(dir)
		sprite.play_dir(&"walk", Player.direction_name(facing))
	elif _move_velocity.length() < 1.0:
		sprite.play_dir(&"idle", Player.direction_name(facing))


# --- Danno --------------------------------------------------------------------

func _on_hit_received(hit: HitData) -> void:
	if state == State.DEAD or state == State.SPAWNING:
		return
	var dealt: int = health.take_damage(hit.damage)
	if dealt <= 0:
		return
	if hit.status != null:
		status.apply(hit.status)
	if hit.procs and hit.source is Player:
		Game.enemy_hit.emit(self, hit, dealt)
	var feel: FeelConfig = Game.feel
	knockback.apply(hit.knockback * data.knockback_multiplier)
	sprite.flash(feel.hit_flash_color, feel.hit_flash_time)
	var chest: Vector2 = global_position + Vector2(0, -18)
	Fx.hit_spark(chest, hit.knockback.normalized())
	Fx.damage_number(chest + Vector2(0, -12), dealt, Fx.ENEMY_DAMAGE_COLOR)
	Audio.play(Audio.HIT)
	if health.is_dead:
		Game.hit_stop(feel.hitstop_on_enemy_kill)
		Game.shake(feel.shake_on_enemy_kill)
		return
	Game.hit_stop(feel.hitstop_on_enemy_hit)
	Game.shake(feel.shake_on_enemy_hit)
	var attacking: bool = state == State.WINDUP or state == State.LUNGE
	if not attacking or data.hit_interrupts_attack:
		_enter_state(State.STUN)


## Danno da stati alterati e reliquie: niente respinta, stordimento o hit-stop.
func take_effect_damage(amount: int, color: Color) -> void:
	if state == State.DEAD or state == State.SPAWNING:
		return
	var dealt: int = health.take_damage(amount)
	if dealt <= 0:
		return
	sprite.flash(color, Game.feel.hit_flash_time * 0.6)
	Fx.damage_number(global_position + Vector2(0, -30), dealt, color)


func _on_died() -> void:
	status.clear()
	remove_from_group(&"enemies")
	_enter_state(State.DEAD)
	Audio.play(Audio.ENEMY_DEATH)
	Game.enemy_killed.emit(self)
	died.emit(self)
