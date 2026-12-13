extends Node
## Autoload "Game": servizi globali della partita (hit-stop, screen shake, riavvio, riferimento al giocatore).

signal shake_requested(trauma: float)
signal player_registered(player: Player)
signal player_died
## Eventi di combattimento ascoltati dalle reliquie (autoload Relics).
@warning_ignore("unused_signal")
signal enemy_hit(target: Node2D, hit: HitData, dealt: int)
@warning_ignore("unused_signal")
signal enemy_killed(target: Node2D)
@warning_ignore("unused_signal")
signal player_dodged
@warning_ignore("unused_signal")
signal player_hurt(amount: int)
@warning_ignore("unused_signal")
signal player_cast
@warning_ignore("unused_signal")
signal room_entered
@warning_ignore("unused_signal")
signal room_cleared

const FEEL: FeelConfig = preload("res://data/feel/feel_config.tres")

## Configurazione di game feel attiva (sostituibile a runtime per test).
var feel: FeelConfig = FEEL
var player: Player = null

var _hitstop_end_msec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if _hitstop_end_msec > 0 and Time.get_ticks_msec() >= _hitstop_end_msec:
		_end_hit_stop()


func register_player(p: Player) -> void:
	player = p
	player_registered.emit(p)


func unregister_player(p: Player) -> void:
	if player == p:
		player = null


## Congela brevemente il tempo di gioco. Più richieste sovrapposte non si sommano: vince la più lunga.
func hit_stop(duration: float) -> void:
	if not feel.hitstop_enabled or duration <= 0.0:
		return
	var end_msec: int = Time.get_ticks_msec() + int(duration * 1000.0)
	if end_msec <= _hitstop_end_msec:
		return
	_hitstop_end_msec = end_msec
	Engine.time_scale = feel.hitstop_time_scale


func is_hit_stopped() -> bool:
	return _hitstop_end_msec > 0


func shake(trauma: float) -> void:
	if feel.shake_enabled and trauma > 0.0:
		shake_requested.emit(trauma)


func notify_player_died() -> void:
	player_died.emit()


## Carica la stanza corrente della run (dopo una porta o all'inizio di una run).
func change_room() -> void:
	_end_hit_stop()
	get_tree().paused = false
	Pools.release_all()
	get_tree().change_scene_to_file(Run.ROOM_SCENE)


## Inizia una nuova run con la classe scelta al Rifugio.
func start_new_run() -> void:
	Run.start_new_run()
	change_room()


## Torna al Rifugio. Una run non finita resta salvata su disco e si potrà riprendere.
func go_to_hub() -> void:
	if Run.active and not Run.finished:
		SaveManager.save_run()
	Run.active = false
	_end_hit_stop()
	get_tree().paused = false
	Pools.release_all()
	get_tree().change_scene_to_file(Run.HUB_SCENE)


func _end_hit_stop() -> void:
	_hitstop_end_msec = 0
	Engine.time_scale = 1.0
