class_name Room
extends Node2D
## Stanza di combattimento: costruisce la mappa, collega giocatore, ondate, HUD e schermate finali.

## Seed fisso per riprodurre una run (0 = casuale).
@export var debug_seed: int = 0
@export var data: RoomData

@onready var tiles: TileMapLayer = $Tiles
@onready var entities: Node2D = $Entities
@onready var player: Player = $Entities/Player
@onready var camera: ShakeCamera = $Camera
@onready var waves: WaveManager = $WaveManager
@onready var hud: Hud = $HUD
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var end_screen: EndScreen = $EndScreen
@onready var end_timer: Timer = $EndTimer

var _victory: bool = false
var _elapsed: float = 0.0


func _ready() -> void:
	assert(data != null, "Room: RoomData mancante")
	RNG.start_run(debug_seed)
	var run: RunState = RunState.new()
	run.run_seed = RNG.run_seed
	run.health = player.stats.max_health
	SaveManager.run = run
	SaveManager.save_run() # Salvataggio all'ingresso della stanza (stub in M1).

	RoomTiles.build(tiles, data)
	var ts: float = float(data.tile_size)
	player.global_position = (Vector2(data.player_spawn) + Vector2(0.5, 0.5)) * ts

	camera.target = player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = data.size_tiles.x * data.tile_size
	camera.limit_bottom = data.size_tiles.y * data.tile_size
	camera.global_position = player.global_position
	camera.reset_smoothing()

	hud.bind_player(player)
	waves.setup(data.waves, data, entities, player)
	waves.wave_started.connect(_on_wave_started)
	waves.all_waves_cleared.connect(_on_all_waves_cleared)
	Game.player_died.connect(_on_player_died)
	end_screen.restart_requested.connect(Game.restart_room)
	pause_menu.restart_requested.connect(Game.restart_room)
	end_timer.timeout.connect(_show_end_screen)
	waves.start()


func _process(delta: float) -> void:
	_elapsed += delta


func _on_wave_started(wave_number: int, total: int) -> void:
	hud.show_wave(wave_number, total)


func _on_all_waves_cleared() -> void:
	_victory = true
	player.freeze_for_victory()
	pause_menu.enabled = false
	end_timer.start(Game.feel.end_screen_delay)


func _on_player_died() -> void:
	if _victory:
		return
	waves.stop()
	pause_menu.enabled = false
	end_timer.start(Game.feel.end_screen_delay)


func _show_end_screen() -> void:
	var summary: String = "Ondate superate: %d/%d — Tempo: %s" % [
		waves.cleared_waves, waves.total_waves(), _format_time(_elapsed)]
	if _victory:
		end_screen.show_victory(summary)
	else:
		end_screen.show_game_over(summary)


static func _format_time(seconds: float) -> String:
	var minutes: int = floori(seconds / 60.0)
	var secs: int = int(seconds) % 60
	return "%d:%02d" % [minutes, secs]
