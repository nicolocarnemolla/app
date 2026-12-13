class_name Boss
extends CharacterBody2D
## Boss guidato dai dati (BossData). Ogni attacco ha un preavviso leggibile:
## - fendente ad ampio arco (settore rosso che si riempie a terra);
## - evocazione di servitori (cerchi runici dove compariranno);
## - anello di proiettili (cerchio che si stringe);
## - carica in linea retta (corsia rossa a terra);
## - raffica di proiettili a ventaglio (linee di mira);
## - schianto ad area (cerchio che si riempie).
## Sotto la soglia di vita inizia la fase 2: più veloce, con preavvisi più brevi (mai sotto 0,5 s).

signal died

enum State { INTRO, CHASE, SWEEP_WINDUP, SWEEP, RECOVER, SUMMON, RING_WINDUP, RING, PHASE_SHIFT, DEAD,
	CHARGE_WINDUP, CHARGE, VOLLEY_WINDUP, VOLLEY, SLAM_WINDUP, SLAM }

const WINDUP_STATES: Array[State] = [State.SWEEP_WINDUP, State.RING_WINDUP, State.PHASE_SHIFT, State.SUMMON,
	State.CHARGE_WINDUP, State.VOLLEY_WINDUP, State.SLAM_WINDUP]
## Preavviso minimo in fase 2.
const MIN_WINDUP: float = 0.5
## Frazione del preavviso della raffica in cui la mira segue ancora Samuele.
const VOLLEY_AIM_TRACK: float = 0.6

const PROJECTILE_SCENE: PackedScene = preload("res://entities/projectiles/EnemyProjectile.tscn")
const ARC_SEGMENTS: int = 12

@export var data: BossData

@onready var sprite: LpcCharacterSprite = $Sprite
@onready var health: HealthComponent = $Health
@onready var knockback: KnockbackComponent = $Knockback
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var contact_hitbox: Hitbox = $ContactHitbox
@onready var sweep_hitbox: Hitbox = $SweepHitbox
@onready var sweep_shape: CollisionPolygon2D = $SweepHitbox/Shape

## Stanza che lo ospita (per evocare i servitori).
var room: Room = null
var state: State = State.INTRO
var phase: int = 1
var facing: Vector2 = Vector2.DOWN
var attacks_done: int = 0
var minions: Array[EnemyBase] = []
var status: StatusEffects
## Hitbox della carica e dello schianto (create a codice).
var charge_hitbox: Hitbox
var slam_hitbox: Hitbox

var _state_time: float = 0.0
var _move_velocity: Vector2 = Vector2.ZERO
var _attack_dir: Vector2 = Vector2.DOWN
var _cooldown_left: float = 0.0
var _summon_points: Array[Vector2] = []
var _ring_fired: int = 0
var _chase_time: float = 0.0
var _volley_fired: int = 0


func _ready() -> void:
	assert(data != null, "Boss: BossData mancante")
	sprite.setup(data.visual)
	health.setup(data.max_health)
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)
	contact_hitbox.source = self
	contact_hitbox.continuous = true
	contact_hitbox.damage = data.contact_damage
	contact_hitbox.knockback_force = data.contact_knockback
	sweep_hitbox.source = self
	sweep_hitbox.damage = data.sweep_damage
	sweep_hitbox.knockback_force = data.sweep_knockback
	var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	for p: Vector2 in _arc_points(data.sweep_radius):
		points.append(p)
	sweep_shape.polygon = points
	charge_hitbox = _make_hitbox(data.charge_width * 0.5, data.charge_damage, data.charge_knockback)
	slam_hitbox = _make_hitbox(data.slam_radius, data.slam_damage, data.slam_knockback)
	status = StatusEffects.new()
	status.head_height = 64.0
	status.stun_multiplier = data.stun_multiplier
	status.tint_target = sprite
	add_child(status)
	status.tick_damage.connect(take_effect_damage)
	add_to_group(&"enemies")
	_enter_state(State.INTRO)


func is_dead() -> bool:
	return state == State.DEAD


func speed() -> float:
	return data.move_speed * (data.phase2_speed_multiplier if phase == 2 else 1.0)


func windup(base: float) -> float:
	if phase != 2:
		return base
	return maxf(base * data.phase2_windup_multiplier, minf(base, MIN_WINDUP))


## Hitbox circolare per la carica e lo schianto.
func _make_hitbox(radius: float, damage: int, knockback_force: float) -> Hitbox:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	var hitbox: Hitbox = Hitbox.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 8
	hitbox.position = Vector2(0, -10)
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	hitbox.add_child(shape)
	hitbox.source = self
	hitbox.damage = damage
	hitbox.knockback_force = knockback_force
	add_child(hitbox)
	return hitbox


func _physics_process(delta: float) -> void:
	_state_time += delta
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	var target: Player = _get_target()
	match state:
		State.INTRO:
			sprite.modulate.a = clampf(_state_time / data.intro_time, 0.0, 1.0)
			if _state_time >= data.intro_time:
				_enter_state(State.CHASE)
		State.CHASE:
			_update_chase(delta, target)
		State.SWEEP_WINDUP:
			_blink()
			_move_velocity = Vector2.ZERO
			queue_redraw()
			if _state_time >= windup(data.sweep_windup):
				_enter_state(State.SWEEP)
		State.SWEEP:
			_move_velocity = _attack_dir * data.sweep_step_speed
			if _state_time >= data.sweep_active_time:
				_enter_state(State.RECOVER)
		State.RECOVER:
			_move_velocity = _move_velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			if _state_time >= data.sweep_recover:
				_enter_state(State.CHASE)
		State.SUMMON:
			_move_velocity = Vector2.ZERO
			queue_redraw()
			if _state_time >= windup(data.summon_windup):
				_spawn_minions()
				_enter_state(State.RECOVER)
		State.RING_WINDUP:
			_blink()
			_move_velocity = Vector2.ZERO
			queue_redraw()
			if _state_time >= windup(data.ring_windup):
				_enter_state(State.RING)
		State.RING:
			_move_velocity = Vector2.ZERO
			if _ring_fired < data.ring_waves and _state_time >= float(_ring_fired) * data.ring_wave_interval:
				_fire_ring(_ring_fired)
				_ring_fired += 1
			if _ring_fired >= data.ring_waves and _state_time >= float(data.ring_waves) * data.ring_wave_interval:
				_enter_state(State.RECOVER)
		State.PHASE_SHIFT:
			_move_velocity = Vector2.ZERO
			_blink()
			if _state_time >= data.phase_shift_time:
				_enter_state(State.CHASE)
		State.CHARGE_WINDUP:
			_blink()
			_move_velocity = Vector2.ZERO
			queue_redraw()
			if _state_time >= windup(data.charge_windup):
				_enter_state(State.CHARGE)
		State.CHARGE:
			_move_velocity = _attack_dir * data.charge_speed * (data.phase2_speed_multiplier if phase == 2 else 1.0)
			if Engine.get_physics_frames() % 3 == 0:
				Fx.dodge_ghost(sprite.current_frame_texture(), sprite.global_position, sprite.offset)
			if _state_time >= data.charge_time or (_state_time > 0.08 and get_slide_collision_count() > 0):
				if get_slide_collision_count() > 0:
					Game.shake(0.45)
				_move_velocity = Vector2.ZERO
				_enter_state(State.RECOVER)
		State.VOLLEY_WINDUP:
			_blink()
			_move_velocity = Vector2.ZERO
			if target != null and _state_time < windup(data.volley_windup) * VOLLEY_AIM_TRACK:
				_attack_dir = (global_position + Vector2(0, -24)).direction_to(target.global_position + Vector2(0, -14))
				facing = Player.snap_to_four(_attack_dir)
			queue_redraw()
			if _state_time >= windup(data.volley_windup):
				_enter_state(State.VOLLEY)
		State.VOLLEY:
			_move_velocity = Vector2.ZERO
			if _volley_fired < data.volley_shots and _state_time >= float(_volley_fired) * data.volley_interval:
				_fire_volley()
				_volley_fired += 1
			if _volley_fired >= data.volley_shots and _state_time >= float(data.volley_shots) * data.volley_interval:
				_enter_state(State.RECOVER)
		State.SLAM_WINDUP:
			_blink()
			_move_velocity = Vector2.ZERO
			queue_redraw()
			if _state_time >= windup(data.slam_windup):
				_enter_state(State.SLAM)
		State.SLAM:
			_move_velocity = Vector2.ZERO
			if _state_time >= data.slam_active_time:
				_enter_state(State.RECOVER)
		State.DEAD:
			_move_velocity = Vector2.ZERO
			var fade: float = clampf((_state_time - data.death_time * 0.5) / (data.death_time * 0.5), 0.0, 1.0)
			sprite.modulate.a = 1.0 - fade
	# Gli stati alterati rallentano il boss; lo stordimento lo ferma ma non interrompe gli attacchi.
	velocity = _move_velocity * status.speed_multiplier() + knockback.update(delta)
	move_and_slide()


func _get_target() -> Player:
	var p: Player = Game.player
	if p == null or not is_instance_valid(p) or p.is_dead():
		return null
	return p


func _enter_state(new_state: State) -> void:
	var old_state: State = state
	state = new_state
	_state_time = 0.0
	if old_state in WINDUP_STATES:
		sprite.set_flash(Game.feel.telegraph_flash_color, 0.0)
		queue_redraw()
	sweep_hitbox.active = new_state == State.SWEEP
	charge_hitbox.active = new_state == State.CHARGE
	slam_hitbox.active = new_state == State.SLAM
	contact_hitbox.active = new_state != State.INTRO and new_state != State.DEAD
	hurtbox.invulnerable = new_state == State.INTRO or new_state == State.DEAD or new_state == State.PHASE_SHIFT
	var dir_name: StringName = Player.direction_name(facing)
	match new_state:
		State.INTRO:
			sprite.modulate.a = 0.0
			sprite.play_dir(&"idle", &"down")
			Fx.spawn_effect(global_position, data.intro_time)
		State.CHASE:
			_chase_time = 0.0
		State.SWEEP_WINDUP:
			var target: Player = _get_target()
			if target != null:
				_attack_dir = global_position.direction_to(target.global_position)
			if _attack_dir == Vector2.ZERO:
				_attack_dir = facing
			facing = Player.snap_to_four(_attack_dir)
			sprite.play_dir(&"slash", Player.direction_name(facing), -1.0, true)
			sprite.pause()
			sprite.frame = 1
			Audio.play(Audio.ENEMY_TELEGRAPH)
		State.SWEEP:
			sweep_hitbox.rotation = _attack_dir.angle()
			sweep_hitbox.knockback_direction = Vector2.ZERO
			sprite.play_dir(&"slash", Player.direction_name(facing), data.sweep_active_time + 0.2, true)
			sprite.frame = 2
			Audio.play(Audio.SWING)
			Game.shake(0.25)
		State.RECOVER:
			attacks_done += 1
			_cooldown_left = data.attack_cooldown
			sprite.play_dir(&"idle", dir_name)
		State.SUMMON:
			_summon_points = _pick_summon_points()
			sprite.play_dir(&"spellcast", dir_name, windup(data.summon_windup), true)
			Audio.play(Audio.ENEMY_TELEGRAPH)
		State.RING_WINDUP:
			sprite.play_dir(&"spellcast", &"down", -1.0, true)
			sprite.pause()
			sprite.frame = 3
			Audio.play(Audio.ENEMY_TELEGRAPH)
		State.RING:
			_ring_fired = 0
			sprite.play()
		State.PHASE_SHIFT:
			sprite.play_dir(&"spellcast", &"down", data.phase_shift_time, true)
			Game.shake(0.7)
			if room != null:
				room.hud.show_banner("%s si infuria!" % data.display_name)
		State.CHARGE_WINDUP:
			_aim_at_target()
			sprite.play_dir(&"walk", Player.direction_name(facing), -1.0, true)
			sprite.pause()
			Audio.play(Audio.ENEMY_TELEGRAPH)
		State.CHARGE:
			charge_hitbox.knockback_direction = _attack_dir
			sprite.play_dir(&"walk", Player.direction_name(facing), 0.3)
			Audio.play(Audio.DODGE)
		State.VOLLEY_WINDUP:
			_aim_at_target()
			sprite.play_dir(&"spellcast", Player.direction_name(facing), -1.0, true)
			sprite.pause()
			sprite.frame = 2
			Audio.play(Audio.ENEMY_TELEGRAPH)
		State.VOLLEY:
			_volley_fired = 0
			sprite.play()
		State.SLAM_WINDUP:
			sprite.play_dir(&"slash", dir_name, -1.0, true)
			sprite.pause()
			sprite.frame = 1
			Audio.play(Audio.ENEMY_TELEGRAPH)
		State.SLAM:
			slam_hitbox.knockback_direction = Vector2.ZERO
			sprite.play_dir(&"slash", dir_name, data.slam_active_time + 0.25, true)
			sprite.frame = 3
			Fx.nova(global_position, data.slam_radius, Color(1, 0.45, 0.2))
			Audio.play(Audio.HIT)
			Game.shake(0.6)
		State.DEAD:
			sprite.play_dir(&"hurt", dir_name, data.death_time * 0.5, true)
			hurtbox.enabled = false
			$Collision.set_deferred(&"disabled", true)
			Game.shake(1.0)


func _update_chase(delta: float, target: Player) -> void:
	if target == null:
		_move_velocity = _move_velocity.move_toward(Vector2.ZERO, 400.0 * delta)
		sprite.play_dir(&"idle", Player.direction_name(facing))
		return
	_chase_time += delta
	if _cooldown_left <= 0.0:
		var next_attack: int = attacks_done + 1
		if _due(next_attack, data.ring_every, data.ring_phase) and data.ring_projectile != null:
			_enter_state(State.RING_WINDUP)
			return
		if _due(next_attack, data.summon_every, data.summon_phase) and _alive_minions() < data.max_minions and data.summon_scene != null:
			_enter_state(State.SUMMON)
			return
		if _due(next_attack, data.slam_every, data.slam_phase):
			_enter_state(State.SLAM_WINDUP)
			return
		if _due(next_attack, data.volley_every, data.volley_phase) and data.volley_projectile != null:
			_enter_state(State.VOLLEY_WINDUP)
			return
		if _due(next_attack, data.charge_every, data.charge_phase):
			_enter_state(State.CHARGE_WINDUP)
			return
		var distance: float = global_position.distance_to(target.global_position)
		if distance <= data.sweep_trigger_range:
			_enter_state(State.SWEEP_WINDUP)
			return
		# Se Samuele scappa troppo a lungo, il re lo costringe a muoversi.
		if _chase_time > 3.5:
			attacks_done += 1
			_chase_time = 0.0
	var dir: Vector2 = global_position.direction_to(target.global_position)
	_move_velocity = _move_velocity.move_toward(dir * speed(), speed() * 6.0 * delta)
	facing = Player.snap_to_four(dir)
	sprite.play_dir(&"walk", Player.direction_name(facing))


## L'attacco è attivo, la fase è quella giusta e tocca a lui (ogni `every` attacchi).
func _due(next_attack: int, every: int, min_phase: int) -> bool:
	return every > 0 and phase >= min_phase and next_attack % every == 0


func _aim_at_target() -> void:
	var target: Player = _get_target()
	if target != null:
		_attack_dir = global_position.direction_to(target.global_position)
	if _attack_dir == Vector2.ZERO:
		_attack_dir = facing
	facing = Player.snap_to_four(_attack_dir)


func _fire_volley() -> void:
	var origin: Vector2 = global_position + Vector2(0, -24)
	var n: int = maxi(1, data.volley_count)
	var spread: float = deg_to_rad(data.volley_spread_degrees)
	for i: int in n:
		var angle: float = 0.0 if n == 1 else lerpf(-spread * 0.5, spread * 0.5, float(i) / float(n - 1))
		var shot: EnemyProjectile = Pools.acquire(PROJECTILE_SCENE) as EnemyProjectile
		shot.launch(origin, _attack_dir.rotated(angle), data.volley_projectile, self)
	Audio.play(Audio.CAST)
	Game.shake(0.2)


## Lunghezza della corsia della carica.
func charge_length() -> float:
	return data.charge_speed * (data.phase2_speed_multiplier if phase == 2 else 1.0) * data.charge_time


func _blink() -> void:
	var feel: FeelConfig = Game.feel
	var on: float = 1.0 if fmod(_state_time * 10.0, 1.0) < 0.5 else 0.3
	sprite.set_flash(feel.telegraph_flash_color, feel.telegraph_flash_strength * on)


func _alive_minions() -> int:
	var alive: int = 0
	for m: EnemyBase in minions:
		if is_instance_valid(m) and not m.is_dead():
			alive += 1
	return alive


func _pick_summon_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i: int in data.summon_count:
		var angle: float = TAU * float(i) / float(data.summon_count) + RNG.range_f(-0.5, 0.5) + PI * 0.5
		var p: Vector2 = global_position + Vector2.RIGHT.rotated(angle) * data.summon_distance
		if room != null:
			var cell: Vector2i = Vector2i((p / float(room.layout.tile_size)).floor())
			if not room.layout.is_walkable(cell):
				p = global_position + Vector2.RIGHT.rotated(angle + PI) * data.summon_distance * 0.6
		points.append(p)
	return points


func _spawn_minions() -> void:
	if room == null:
		return
	for p: Vector2 in _summon_points:
		var minion: EnemyBase = data.summon_scene.instantiate() as EnemyBase
		minion.position = p
		minion.died.connect(func(e: EnemyBase) -> void: Run.record_kill(e))
		room.entities.add_child(minion)
		minions.append(minion)
	_summon_points.clear()


func _fire_ring(wave: int) -> void:
	var offset: float = PI / float(data.ring_count) * float(wave % 2)
	var origin: Vector2 = global_position + Vector2(0, -24)
	for i: int in data.ring_count:
		var dir: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / float(data.ring_count) + offset)
		var shard: EnemyProjectile = Pools.acquire(PROJECTILE_SCENE) as EnemyProjectile
		shard.launch(origin, dir, data.ring_projectile, self)
	Audio.play(Audio.CAST)
	Game.shake(0.3)


func _arc_points(radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var half: float = deg_to_rad(data.sweep_arc_degrees) * 0.5
	for i: int in ARC_SEGMENTS + 1:
		var a: float = lerpf(-half, half, float(i) / float(ARC_SEGMENTS))
		points.append(Vector2.RIGHT.rotated(a) * radius)
	return points


func _draw() -> void:
	var color: Color = Game.feel.telegraph_flash_color
	match state:
		State.CHARGE_WINDUP:
			var progress: float = clampf(_state_time / windup(data.charge_windup), 0.0, 1.0)
			var origin: Vector2 = Vector2(0, -6)
			var side: Vector2 = _attack_dir.orthogonal() * data.charge_width * 0.5
			var far: Vector2 = origin + _attack_dir * charge_length()
			draw_colored_polygon(PackedVector2Array([origin + side, far + side, far - side, origin - side]), Color(color, 0.18))
			var filled: Vector2 = origin + _attack_dir * charge_length() * progress
			draw_colored_polygon(PackedVector2Array([origin + side * 0.7, filled + side * 0.7, filled - side * 0.7, origin - side * 0.7]), Color(color, 0.45))
			draw_polyline(PackedVector2Array([origin + side, far + side, far - side, origin - side, origin + side]), Color(color, 0.8), 1.5)
		State.VOLLEY_WINDUP:
			var progress: float = clampf(_state_time / windup(data.volley_windup), 0.0, 1.0)
			var n: int = maxi(1, data.volley_count)
			var spread: float = deg_to_rad(data.volley_spread_degrees)
			var origin: Vector2 = Vector2(0, -24)
			for i: int in n:
				var angle: float = 0.0 if n == 1 else lerpf(-spread * 0.5, spread * 0.5, float(i) / float(n - 1))
				var dir: Vector2 = _attack_dir.rotated(angle)
				draw_line(origin + dir * 14.0, origin + dir * lerpf(40.0, 150.0, progress), Color(color, 0.25 + 0.45 * progress), 1.5)
		State.SLAM_WINDUP:
			var progress: float = clampf(_state_time / windup(data.slam_windup), 0.0, 1.0)
			draw_set_transform(Vector2(0, -4), 0.0, Vector2(1.0, 0.6))
			draw_circle(Vector2.ZERO, data.slam_radius, Color(color, 0.15))
			draw_circle(Vector2.ZERO, data.slam_radius * progress, Color(color, 0.35))
			draw_arc(Vector2.ZERO, data.slam_radius, 0.0, TAU, 40, Color(color, 0.85), 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		State.SWEEP_WINDUP:
			var progress: float = clampf(_state_time / windup(data.sweep_windup), 0.0, 1.0)
			var origin: Vector2 = sweep_hitbox.position
			var outer: PackedVector2Array = PackedVector2Array([origin])
			for p: Vector2 in _arc_points(data.sweep_radius):
				outer.append(origin + p.rotated(_attack_dir.angle()))
			draw_colored_polygon(outer, Color(color, 0.18))
			var inner: PackedVector2Array = PackedVector2Array([origin])
			for p: Vector2 in _arc_points(data.sweep_radius * progress):
				inner.append(origin + p.rotated(_attack_dir.angle()))
			if progress > 0.02:
				draw_colored_polygon(inner, Color(color, 0.4))
			draw_polyline(outer, Color(color, 0.8), 1.5)
		State.RING_WINDUP:
			var progress: float = clampf(_state_time / windup(data.ring_windup), 0.0, 1.0)
			draw_arc(Vector2(0, -20), lerpf(90.0, 20.0, progress), 0.0, TAU, 32, Color(0.95, 0.9, 0.8, 0.3 + 0.5 * progress), 2.0)
			draw_circle(Vector2(0, -20), 20.0, Color(color, 0.25 * progress))
		State.SUMMON:
			var progress: float = clampf(_state_time / windup(data.summon_windup), 0.0, 1.0)
			for p: Vector2 in _summon_points:
				var local: Vector2 = p - global_position
				draw_circle(local, 16.0 * progress, Color(0.55, 0.9, 0.75, 0.25))
				draw_arc(local, 16.0, 0.0, TAU * progress, 24, Color(0.55, 0.9, 0.75, 0.8), 1.5)
		_:
			pass


func _on_hit_received(hit: HitData) -> void:
	if state == State.DEAD or state == State.INTRO:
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
	var chest: Vector2 = global_position + Vector2(0, -30)
	Fx.hit_spark(chest, hit.knockback.normalized())
	Fx.damage_number(chest + Vector2(0, -16), dealt, Fx.ENEMY_DAMAGE_COLOR)
	Audio.play(Audio.HIT)
	Game.hit_stop(feel.hitstop_on_enemy_hit)
	Game.shake(feel.shake_on_enemy_hit)
	if health.is_dead:
		return
	_check_phase()


## Danno da stati alterati e reliquie: niente respinta né hit-stop.
func take_effect_damage(amount: int, color: Color) -> void:
	if state == State.DEAD or state == State.INTRO:
		return
	var dealt: int = health.take_damage(amount)
	if dealt <= 0:
		return
	sprite.flash(color, Game.feel.hit_flash_time * 0.6)
	Fx.damage_number(global_position + Vector2(0, -46), dealt, color)
	if not health.is_dead:
		_check_phase()


func _check_phase() -> void:
	if phase == 1 and float(health.current) <= float(health.max_health) * data.phase2_threshold:
		phase = 2
		attacks_done = 0
		_enter_state(State.PHASE_SHIFT)


func _on_died() -> void:
	status.clear()
	remove_from_group(&"enemies")
	_enter_state(State.DEAD)
	Game.hit_stop(Game.feel.hitstop_on_enemy_kill * 2.0)
	Audio.play(Audio.ENEMY_DEATH)
	died.emit()
