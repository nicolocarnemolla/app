class_name WaveManager
extends Node
## Gestisce le ondate di un incontro (EncounterData). Macchina a stati senza await,
## così un cambio di stanza non lascia coroutine pendenti.

signal wave_started(wave_number: int, total_waves: int)
signal wave_cleared(wave_number: int)
signal all_waves_cleared
signal enemy_spawned(enemy: EnemyBase)

enum Phase { IDLE, WAITING, SPAWNING, FIGHTING, DONE, STOPPED }

var phase: Phase = Phase.IDLE
var current_wave: int = -1
var alive: int = 0
## Ondate completate (tutti i nemici sconfitti).
var cleared_waves: int = 0

var _encounter: EncounterData
var _layout: RoomLayout
var _container: Node2D
var _player: Player
var _rng: RandomNumberGenerator
var _timer: float = 0.0
var _queue: Array[PackedScene] = []
var _candidates: Array[Vector2i] = []


func setup(encounter: EncounterData, layout: RoomLayout, container: Node2D, player: Player, rng: RandomNumberGenerator) -> void:
	_encounter = encounter
	_layout = layout
	_container = container
	_player = player
	_rng = rng
	_candidates = layout.spawn_points.duplicate()
	if _candidates.is_empty():
		_candidates = layout.open_floor_cells(1)


func total_waves() -> int:
	return _encounter.waves.size()


func start() -> void:
	current_wave = -1
	phase = Phase.WAITING
	_timer = _encounter.first_wave_delay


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
				var scene: PackedScene = _queue.pop_front()
				_spawn_enemy(scene)
				_timer = _encounter.spawn_stagger
				if _queue.is_empty():
					phase = Phase.FIGHTING
					_check_wave_cleared()
		_:
			pass


func _begin_wave(index: int) -> void:
	current_wave = index
	_queue.clear()
	for entry: EncounterEntry in _encounter.waves[index].entries:
		for i: int in entry.count:
			_queue.append(entry.enemy)
	# Ordine di comparsa mescolato, ma deterministico (RNG della stanza).
	for i: int in range(_queue.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: PackedScene = _queue[i]
		_queue[i] = _queue[j]
		_queue[j] = tmp
	_timer = 0.0
	phase = Phase.SPAWNING if not _queue.is_empty() else Phase.FIGHTING
	wave_started.emit(index + 1, total_waves())
	if _queue.is_empty():
		_check_wave_cleared()


func _spawn_enemy(scene: PackedScene) -> void:
	var enemy: EnemyBase = scene.instantiate() as EnemyBase
	enemy.position = pick_spawn_position()
	enemy.died.connect(_on_enemy_died)
	alive += 1
	_container.add_child(enemy)
	enemy_spawned.emit(enemy)


func _on_enemy_died(enemy: EnemyBase) -> void:
	alive -= 1
	Run.record_kill(enemy)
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
		_timer = _encounter.between_waves_delay


## Punto di spawn (celle "S" della pianta) lontano dal giocatore.
func pick_spawn_position() -> Vector2:
	var fallback: Vector2 = _layout.cell_center(_layout.feature_point)
	if _candidates.is_empty():
		return fallback
	var best: Vector2 = fallback
	var best_distance: float = -1.0
	for attempt: int in 12:
		var cell: Vector2i = _candidates[_rng.randi_range(0, _candidates.size() - 1)]
		var pos: Vector2 = _layout.cell_center(cell) + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-6.0, 6.0))
		if _player == null or not is_instance_valid(_player):
			return pos
		var distance: float = pos.distance_to(_player.global_position)
		if distance >= _encounter.min_spawn_distance_from_player:
			return pos
		if distance > best_distance:
			best_distance = distance
			best = pos
	return best
