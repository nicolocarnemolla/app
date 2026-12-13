class_name ShakeCamera
extends Camera2D
## Camera che segue un bersaglio con smoothing, limitata alla stanza, con screen shake a "trauma".
## Lo shake usa il tempo reale, così continua anche durante l'hit-stop.

@export var target: Node2D
## Spostamento verticale rispetto ai piedi del bersaglio.
@export var target_offset: Vector2 = Vector2(0, -16)

var trauma: float = 0.0

var _noise: FastNoiseLite = FastNoiseLite.new()
var _noise_time: float = 0.0
var _last_ticks: int = 0


func _ready() -> void:
	_noise.seed = 1337
	_noise.frequency = 0.5
	_last_ticks = Time.get_ticks_usec()
	Game.shake_requested.connect(add_trauma)
	if target != null:
		global_position = target.global_position + target_offset
		reset_smoothing()


func add_trauma(amount: float) -> void:
	trauma = minf(1.0, trauma + amount)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var real_delta: float = minf(float(now - _last_ticks) / 1_000_000.0, 0.1)
	_last_ticks = now
	if target != null and is_instance_valid(target):
		global_position = target.global_position + target_offset
	var feel: FeelConfig = Game.feel
	trauma = maxf(0.0, trauma - feel.shake_decay * real_delta)
	if trauma <= 0.0:
		offset = Vector2.ZERO
		rotation = 0.0
		return
	_noise_time += real_delta * feel.shake_noise_speed
	var amount: float = trauma * trauma
	offset = Vector2(
		feel.shake_max_offset.x * amount * _noise.get_noise_2d(_noise_time, 0.0),
		feel.shake_max_offset.y * amount * _noise.get_noise_2d(0.0, _noise_time))
	rotation = deg_to_rad(feel.shake_max_roll_degrees) * amount * _noise.get_noise_2d(_noise_time, _noise_time)
