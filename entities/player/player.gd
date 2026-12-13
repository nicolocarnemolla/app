class_name Player
extends CharacterBody2D
## Samuele. Macchina a stati: IDLE, MOVE, ATTACK, DODGE, CAST, HURT, DEAD.
## Tutti i valori di gameplay arrivano da PlayerStats (data/player/samuele_stats.tres).

signal state_changed(new_state: State)
signal health_changed(current: int, maximum: int)
signal died

enum State { IDLE, MOVE, ATTACK, DODGE, CAST, HURT, DEAD }

const BOLT_SCENE: PackedScene = preload("res://entities/projectiles/MagicBolt.tscn")
const ARC_SEGMENTS: int = 8
## Collision layer "world" (bit 1): l'unica maschera attiva durante la schivata (si passa tra i nemici).
const WORLD_MASK: int = 1

@export var stats: PlayerStats

@onready var sprite: LpcCharacterSprite = $Sprite
@onready var health: HealthComponent = $Health
@onready var knockback: KnockbackComponent = $Knockback
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var slash_hitbox: Hitbox = $SlashHitbox
@onready var slash_shape: CollisionPolygon2D = $SlashHitbox/Shape

var state: State = State.IDLE
## Direzione a 4 vie (vettore unitario sugli assi).
var facing: Vector2 = Vector2.DOWN
var move_input: Vector2 = Vector2.ZERO
## Se falso il giocatore ignora i comandi (fine stanza).
var input_enabled: bool = true

var _state_time: float = 0.0
var _move_velocity: Vector2 = Vector2.ZERO
var _combo_index: int = 0
var _combo_queued: bool = false
var _buffered_action: StringName = &""
var _buffer_left: float = 0.0
var _dodge_cooldown_left: float = 0.0
var _cast_cooldown_left: float = 0.0
var _invulnerable_left: float = 0.0
## Scudo concesso dalle reliquie: invulnerabilità con una bolla visibile.
var _shield_left: float = 0.0
var _dodge_dir: Vector2 = Vector2.DOWN
var _ghost_left: float = 0.0
var _cast_released: bool = false
var _shot_released: bool = false
var _base_collision_mask: int = 0


func _ready() -> void:
	assert(stats != null, "Player: PlayerStats mancante")
	health.setup(stats.max_health)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)
	slash_hitbox.source = self
	_base_collision_mask = collision_mask
	_build_slash_shape()
	Game.register_player(self)
	_enter_state(State.IDLE)


func _exit_tree() -> void:
	Game.unregister_player(self)


# --- API pubblica -----------------------------------------------------------

func is_dead() -> bool:
	return state == State.DEAD


func is_invulnerable() -> bool:
	return state == State.DODGE or _invulnerable_left > 0.0 or _shield_left > 0.0 or state == State.DEAD or not hurtbox.enabled


func has_shield() -> bool:
	return _shield_left > 0.0


## Scudo delle reliquie: intoccabile per `duration` secondi.
func grant_shield(duration: float) -> void:
	if state == State.DEAD:
		return
	_shield_left = maxf(_shield_left, duration)
	queue_redraw()


## 0 = magia pronta, 1 = appena lanciata.
func get_cast_cooldown_ratio() -> float:
	return clampf(_cast_cooldown_left / maxf(stats.cast_cooldown, 0.001), 0.0, 1.0)


func get_dodge_cooldown_ratio() -> float:
	return clampf(_dodge_cooldown_left / maxf(stats.dodge_cooldown, 0.001), 0.0, 1.0)


func facing_name() -> StringName:
	return direction_name(facing)


static func direction_name(dir: Vector2) -> StringName:
	if absf(dir.x) > absf(dir.y):
		return &"right" if dir.x > 0.0 else &"left"
	return &"down" if dir.y > 0.0 else &"up"


static func snap_to_four(dir: Vector2) -> Vector2:
	if absf(dir.x) > absf(dir.y):
		return Vector2.RIGHT if dir.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if dir.y > 0.0 else Vector2.UP


## Aggiorna le statistiche durante la run (Benedizioni): la salute la gestisce chi chiama.
func apply_stats(new_stats: PlayerStats) -> void:
	stats = new_stats
	_build_slash_shape()


## Rende Samuele intoccabile e senza controllo (vittoria).
func freeze_for_victory() -> void:
	input_enabled = false
	hurtbox.enabled = false
	if state != State.DEAD:
		_enter_state(State.IDLE)


# --- Ciclo principale ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	_read_input()
	_state_time += delta

	match state:
		State.IDLE, State.MOVE:
			_update_locomotion(delta)
		State.ATTACK:
			_update_attack(delta)
		State.DODGE:
			_update_dodge(delta)
		State.CAST:
			_update_cast(delta)
		State.HURT:
			_update_hurt(delta)
		State.DEAD:
			_move_velocity = Vector2.ZERO

	velocity = _move_velocity + knockback.update(delta)
	move_and_slide()
	_update_invulnerability_visual()


func _tick_timers(delta: float) -> void:
	_dodge_cooldown_left = maxf(0.0, _dodge_cooldown_left - delta)
	_cast_cooldown_left = maxf(0.0, _cast_cooldown_left - delta)
	_invulnerable_left = maxf(0.0, _invulnerable_left - delta)
	if _shield_left > 0.0:
		_shield_left = maxf(0.0, _shield_left - delta)
		queue_redraw()
	_buffer_left = maxf(0.0, _buffer_left - delta)
	if _buffer_left <= 0.0:
		_buffered_action = &""
	hurtbox.invulnerable = is_invulnerable()


func _read_input() -> void:
	if not input_enabled or state == State.DEAD:
		move_input = Vector2.ZERO
		return
	move_input = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down", 0.0)
	if move_input.length() > 1.0:
		move_input = move_input.normalized()
	if Input.is_action_just_pressed(&"attack"):
		_on_action_pressed(&"attack")
	if Input.is_action_just_pressed(&"dodge"):
		_on_action_pressed(&"dodge")
	if Input.is_action_just_pressed(&"cast"):
		_on_action_pressed(&"cast")


func _on_action_pressed(action: StringName) -> void:
	# Combo: ripremere attacco nella finestra finale dell'attacco accoda il colpo successivo.
	if action == &"attack" and state == State.ATTACK:
		var remaining: float = stats.attack_duration - _state_time
		if remaining <= stats.combo_window and _combo_index < stats.combo_hits - 1:
			_combo_queued = true
			return
	_buffered_action = action
	_buffer_left = stats.input_buffer_time


## Prova a eseguire l'azione in buffer. Restituisce vero se è partita un'azione.
func _consume_buffer() -> bool:
	if _buffered_action == &"":
		return false
	var action: StringName = _buffered_action
	match action:
		&"dodge":
			if _dodge_cooldown_left > 0.0:
				return false
			_clear_buffer()
			_start_dodge()
			return true
		&"attack":
			_clear_buffer()
			_start_attack(0)
			return true
		&"cast":
			if _cast_cooldown_left > 0.0:
				return false
			_clear_buffer()
			_enter_state(State.CAST)
			return true
	return false


func _clear_buffer() -> void:
	_buffered_action = &""
	_buffer_left = 0.0


## Fine di un'azione: esegue l'eventuale azione in buffer, altrimenti torna libero.
func _finish_action() -> void:
	if not _consume_buffer():
		_enter_state(State.MOVE if move_input != Vector2.ZERO else State.IDLE)


# --- Stati --------------------------------------------------------------------

func _enter_state(new_state: State) -> void:
	var old_state: State = state
	state = new_state
	_state_time = 0.0
	if old_state == State.ATTACK and new_state != State.ATTACK:
		slash_hitbox.active = false
	if old_state == State.DODGE and new_state != State.DODGE:
		collision_mask = _base_collision_mask

	match new_state:
		State.IDLE:
			sprite.play_dir(&"idle", facing_name())
		State.MOVE:
			sprite.play_dir(&"walk", facing_name())
		State.CAST:
			_face_input()
			_cast_released = false
			_cast_cooldown_left = stats.cast_cooldown
			sprite.play_dir(stats.cast_animation, facing_name(), stats.cast_duration, true)
		State.HURT:
			sprite.play_dir(&"idle", facing_name())
		State.DEAD:
			_move_velocity = Vector2.ZERO
			sprite.play_dir(&"hurt", facing_name(), -1.0, true)
		_:
			pass
	state_changed.emit(new_state)


func _update_locomotion(delta: float) -> void:
	if _consume_buffer():
		return
	var target: Vector2 = move_input * stats.move_speed
	var rate: float
	if target == Vector2.ZERO:
		rate = stats.move_speed / maxf(stats.deceleration_time, 0.001)
	else:
		rate = stats.move_speed / maxf(stats.acceleration_time, 0.001)
	_move_velocity = _move_velocity.move_toward(target, rate * delta)

	if move_input != Vector2.ZERO:
		facing = snap_to_four(move_input)
		if state != State.MOVE:
			_enter_state(State.MOVE)
		else:
			sprite.play_dir(&"walk", facing_name())
	elif state != State.IDLE:
		_enter_state(State.IDLE)


func _face_input() -> void:
	if move_input != Vector2.ZERO:
		facing = snap_to_four(move_input)


func is_ranged() -> bool:
	return stats.primary_mode == PlayerStats.PrimaryMode.SHOT


func _start_attack(combo_index: int) -> void:
	_combo_index = combo_index
	_combo_queued = false
	_face_input()
	_enter_state(State.ATTACK)
	if is_ranged():
		_shot_released = false
		slash_hitbox.active = false
		sprite.play_dir(stats.primary_animation, facing_name(), stats.attack_duration, true)
		return
	var finisher: bool = combo_index >= stats.combo_hits - 1 and stats.combo_hits > 1
	slash_hitbox.damage = stats.combo_finisher_damage if finisher else stats.attack_damage
	slash_hitbox.knockback_force = stats.combo_finisher_knockback if finisher else stats.attack_knockback
	slash_hitbox.rotation = facing.angle()
	slash_hitbox.active = false
	sprite.play_dir(stats.primary_animation, facing_name(), stats.attack_duration, true)
	Audio.play(Audio.SWING)


func _update_attack(delta: float) -> void:
	if is_ranged():
		_update_shot(delta)
		return
	var t: float = _state_time
	var in_active_window: bool = t >= stats.attack_active_start and t < stats.attack_active_end
	slash_hitbox.active = in_active_window
	# Piccolo passo in avanti nella prima parte del colpo, poi frenata rapida.
	var target: Vector2 = facing * stats.attack_step_speed if t < stats.attack_active_end else Vector2.ZERO
	var rate: float = stats.move_speed / maxf(stats.deceleration_time, 0.001)
	_move_velocity = _move_velocity.move_toward(target, rate * delta)

	# La schivata può annullare la parte finale dell'attacco.
	if t >= stats.attack_active_end and _buffered_action == &"dodge" and _dodge_cooldown_left <= 0.0:
		_clear_buffer()
		_start_dodge()
		return

	if t >= stats.attack_duration:
		if _combo_queued:
			_start_attack(_combo_index + 1)
		else:
			_finish_action()


## Attacco base a distanza: si ferma, scocca a `attack_active_start`, la schivata annulla la parte finale.
func _update_shot(delta: float) -> void:
	var rate: float = stats.move_speed / maxf(stats.deceleration_time, 0.001)
	_move_velocity = _move_velocity.move_toward(Vector2.ZERO, rate * delta)
	if not _shot_released and _state_time >= stats.attack_active_start:
		_shot_released = true
		_fire(stats.shot_count, stats.shot_spread_degrees, stats.shot_speed, stats.attack_damage, stats.attack_knockback, stats.shot_lifetime, stats.shot_pierce, stats.shot_look)
		Audio.play(Audio.SWING)
	if _shot_released and _buffered_action == &"dodge" and _dodge_cooldown_left <= 0.0:
		_clear_buffer()
		_start_dodge()
		return
	if _state_time >= stats.attack_duration:
		_finish_action()


func _start_dodge() -> void:
	_dodge_dir = move_input.normalized() if move_input != Vector2.ZERO else facing
	if move_input != Vector2.ZERO:
		facing = snap_to_four(move_input)
	_enter_state(State.DODGE)
	collision_mask = WORLD_MASK
	_ghost_left = 0.0
	knockback.clear()
	sprite.play_dir(&"walk", facing_name(), stats.dodge_duration, true)
	Audio.play(Audio.DODGE)
	Game.player_dodged.emit()


func _update_dodge(delta: float) -> void:
	_move_velocity = _dodge_dir * stats.dodge_speed
	_ghost_left -= delta
	if _ghost_left <= 0.0:
		_ghost_left = stats.dodge_ghost_interval
		Fx.dodge_ghost(sprite.current_frame_texture(), sprite.global_position, sprite.offset)
	if _state_time >= stats.dodge_duration:
		_dodge_cooldown_left = stats.dodge_cooldown
		_move_velocity = _dodge_dir * stats.move_speed
		_finish_action()


func _update_cast(delta: float) -> void:
	var rate: float = stats.move_speed / maxf(stats.deceleration_time, 0.001)
	_move_velocity = _move_velocity.move_toward(Vector2.ZERO, rate * delta)
	if not _cast_released and _state_time >= stats.cast_release_time:
		_cast_released = true
		_launch_bolt()
	if _state_time >= stats.cast_duration:
		_finish_action()


func _launch_bolt() -> void:
	_fire(stats.bolt_count, stats.bolt_spread_degrees, stats.bolt_speed, stats.cast_damage, stats.bolt_knockback, stats.bolt_lifetime, stats.bolt_pierce, stats.bolt_look)
	Audio.play(Audio.CAST)
	Game.shake(Game.feel.shake_on_cast)
	Game.player_cast.emit()


## Proiettili a ventaglio nella direzione in cui guarda Samuele (in pool).
func _fire(count: int, spread_degrees: float, speed: float, dmg: int, kb: float, lifetime: float, pierce: int, look: BoltLook) -> void:
	var origin: Vector2 = global_position + Vector2(0.0, -stats.attack_origin_height) + facing * 10.0
	var n: int = maxi(1, count)
	var spread: float = deg_to_rad(spread_degrees)
	for i: int in n:
		var angle: float = (float(i) - float(n - 1) * 0.5) * spread
		var bolt: MagicBolt = Pools.acquire(BOLT_SCENE) as MagicBolt
		bolt.pierce = pierce
		bolt.look = look
		bolt.procs = true
		bolt.status = null
		bolt.launch(origin, facing.rotated(angle), speed, dmg, kb, lifetime, self)


func _update_hurt(delta: float) -> void:
	var rate: float = stats.move_speed / maxf(stats.deceleration_time, 0.001)
	_move_velocity = _move_velocity.move_toward(Vector2.ZERO, rate * delta)
	if _state_time >= stats.hurt_stun_time:
		_finish_action()


# --- Danno --------------------------------------------------------------------

func _on_hit_received(hit: HitData) -> void:
	if state == State.DEAD:
		return
	var dealt: int = health.take_damage(hit.damage)
	if dealt <= 0:
		return
	var feel: FeelConfig = Game.feel
	_invulnerable_left = stats.hurt_invulnerability_time
	hurtbox.invulnerable = true
	knockback.apply(hit.knockback * stats.knockback_taken_multiplier)
	sprite.flash(feel.hit_flash_color, feel.hit_flash_time)
	var chest: Vector2 = global_position + Vector2(0.0, -stats.attack_origin_height)
	Fx.hit_spark(chest, hit.source_position.direction_to(chest))
	Fx.damage_number(chest + Vector2(0, -14), dealt, Fx.PLAYER_DAMAGE_COLOR)
	Game.hit_stop(feel.hitstop_on_player_hurt)
	Game.shake(feel.shake_on_player_hurt)
	Audio.play(Audio.PLAYER_HURT)
	if not health.is_dead:
		_enter_state(State.HURT)
		Game.player_hurt.emit(dealt)


func _on_health_changed(current: int, maximum: int) -> void:
	health_changed.emit(current, maximum)


func _on_died() -> void:
	_enter_state(State.DEAD)
	knockback.clear()
	Audio.play(Audio.PLAYER_DEATH)
	died.emit()
	Game.notify_player_died()


func _update_invulnerability_visual() -> void:
	if state != State.DEAD and _invulnerable_left > 0.0:
		var phase: float = fmod(_invulnerable_left * stats.invulnerability_blink_rate, 1.0)
		sprite.modulate.a = 0.35 if phase < 0.5 else 1.0
	elif state == State.DODGE:
		sprite.modulate.a = 0.75
	else:
		sprite.modulate.a = 1.0


func _draw() -> void:
	if _shield_left <= 0.0:
		return
	var fade: float = clampf(_shield_left / 0.4, 0.0, 1.0)
	var center: Vector2 = Vector2(0.0, -stats.attack_origin_height + 2.0)
	var pulse: float = sin(Time.get_ticks_msec() * 0.012) * 1.5
	draw_circle(center, 20.0 + pulse, Color(0.55, 0.75, 1.0, 0.18 * fade))
	draw_arc(center, 20.0 + pulse, 0.0, TAU, 28, Color(0.75, 0.9, 1.0, 0.8 * fade), 1.5)


## Arco dell'hitbox orientato verso destra: il nodo SlashHitbox viene ruotato verso `facing`.
func _build_slash_shape() -> void:
	var half: float = deg_to_rad(stats.attack_arc_degrees) * 0.5
	var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	for i: int in ARC_SEGMENTS + 1:
		var a: float = lerpf(-half, half, float(i) / float(ARC_SEGMENTS))
		points.append(Vector2.RIGHT.rotated(a) * stats.attack_radius)
	slash_shape.polygon = points
	slash_hitbox.position = Vector2(0.0, -stats.attack_origin_height)
