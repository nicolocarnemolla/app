extends Node
## Autoload "Audio": punti di chiamata per gli effetti sonori.
## Gli stream si assegnano in data/audio/sfx_library.tres; se un suono non ha file, la chiamata non fa nulla.

const SWING: StringName = &"swing"
const HIT: StringName = &"hit"
const DODGE: StringName = &"dodge"
const CAST: StringName = &"cast"
const BOLT_IMPACT: StringName = &"bolt_impact"
const PLAYER_HURT: StringName = &"player_hurt"
const PLAYER_DEATH: StringName = &"player_death"
const ENEMY_DEATH: StringName = &"enemy_death"
const ENEMY_TELEGRAPH: StringName = &"enemy_telegraph"
const ENEMY_SPAWN: StringName = &"enemy_spawn"

const LIBRARY: SfxLibrary = preload("res://data/audio/sfx_library.tres")
const VOICES: int = 8
const PITCH_VARIANCE: float = 0.06

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _pitch_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pitch_rng.randomize()
	for i: int in VOICES:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "Voice%d" % i
		add_child(p)
		_players.append(p)


func play(id: StringName) -> void:
	if not LIBRARY.streams.has(id):
		return
	var stream: AudioStream = LIBRARY.streams[id]
	if stream == null:
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = LIBRARY.volume_db.get(id, 0.0)
	p.pitch_scale = 1.0 + _pitch_rng.randf_range(-PITCH_VARIANCE, PITCH_VARIANCE)
	p.play()
