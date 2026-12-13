class_name WaveManager
extends Node
## Gestisce le ondate della stanza secondo WaveConfig. Macchina a stati senza await,
## così un riavvio della stanza non lascia coroutine pendenti.

signal wave_started(wave_number: int, total_waves: int)
signal wave_cleared(wave_number: int)
signal all_waves_cleared

enum Phase { IDLE, WAITING, SPAWNING, FIGHTING, DONE, STOPPED }

var phase: Phase = Phase.IDLE
var current_wave: int = -1
var alive: int = 0
## Ondate completate (tutti i nemici sconfitti).
var cleared_waves: int = 0

var _config: WaveConfig
var _room: RoomData
var _container: Node2D
var _player: Player
var _timer: float = 0.0
var _to_spawn: int = 0


func setup(config: WaveConfig, room: RoomData, container: Node2D, player: Player) -> void:
	_config = config
	_room = room
	_container = container
	_player = player


func total_waves() -> int:
	return _config.wave_sizes.size()


func start() -> void:
	current_wave = -1
	phase = Phase.WAITING
	_timer = _config.first_wave_delay


func stop() -> void:
	phase = Phase.STOPPED


func _physics_process(delta: float) -> void:
	match phase:
		Phase.WAITING:
			_timer -= delta
			if _timer <= 0.0:
				_begin_wave(current_wave + 1)
		Phase.SPAWNING:
			_timer -= delta
			if _timer <= 0.0:
				_spawn_enemy()
				_to_spawn -= 1
				_timer = _config.spawn_stagger
				if _to_spawn <= 0:
					phase = Phase.FIGHTING
					_check_wave_cleared()
		_:
			pass


func _begin_wave(index: int) -> void:
	current_wave = index
	_to_spawn = _config.wave_sizes[index]
	_timer = 0.0
	phase = Phase.SPAWNING
	wave_started.emit(index + 1, total_waves())


func _spawn_enemy() -> void:
	var enemy: EnemyBase = _config.enemy_scene.instantiate() as EnemyBase
	enemy.position = _pick_spawn_position()
	enemy.died.connect(_on_enemy_died)
	alive += 1
	_container.add_child(enemy)


func _on_enemy_died(_enemy: EnemyBase) -> void:
	alive -= 1
	if phase == Phase.FIGHTING:
		_check_wave_cleared()


func _check_wave_cleared() -> void:
	if alive > 0:
		return
	cleared_waves = current_wave + 1
	wave_cleared.emit(cleared_waves)
	if current_wave + 1 >= total_waves():
		phase = Phase.DONE
		all_waves_cleared.emit()
	else:
		phase = Phase.WAITING
		_timer = _config.between_waves_delay


## Punto casuale lungo i bordi interni della stanza, lontano dal giocatore e dagli ostacoli.
func _pick_spawn_position() -> Vector2:
	var size: Vector2i = _room.size_tiles
	var m: int = maxi(1, _config.spawn_margin_tiles)
	var ts: float = float(_room.tile_size)
	var fallback: Vector2 = Vector2(size) * ts * 0.5
	for attempt: int in 40:
		var cell: Vector2i
		var side: int = RNG.range_i(0, 3)
		match side:
			0:
				cell = Vector2i(RNG.range_i(m, size.x - 1 - m), m)
			1:
				cell = Vector2i(RNG.range_i(m, size.x - 1 - m), size.y - 1 - m)
			2:
				cell = Vector2i(m, RNG.range_i(m, size.y - 1 - m))
			_:
				cell = Vector2i(size.x - 1 - m, RNG.range_i(m, size.y - 1 - m))
		if _near_blocked(cell):
			continue
		var pos: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * ts
		fallback = pos
		if _player != null and is_instance_valid(_player) and pos.distance_to(_player.global_position) < _config.min_spawn_distance_from_player:
			continue
		return pos
	return fallback


func _near_blocked(cell: Vector2i) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if RoomTiles.is_blocked(cell + Vector2i(dx, dy), _room):
				return true
	return false
