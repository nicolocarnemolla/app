class_name Hub
extends Node2D
## Il Rifugio della Fiamma: hub tra una run e l'altra. Samuele ci cammina; l'Altare apre il negozio,
## la Rastrelliera la scelta della classe, il Varco avvia (o riprende) una run.
## Pianta in data/hub/rifugio.tres: F = fuoco, S = postazioni (da sinistra: Altare, Rastrelliera), D = Varco.

const LAYOUT_PATH: String = "res://data/hub/rifugio.tres"
const TILES_PATH: String = "res://data/floors/crypts_tiles.tres"
## Seed fisso per la grafica del pavimento: il Rifugio è sempre uguale.
const TILE_SEED: int = 7

@onready var tiles: TileMapLayer = $Tiles
@onready var decor: TileMapLayer = $Decor
@onready var props: Node2D = $Props
@onready var entities: Node2D = $Entities
@onready var player: Player = $Entities/Player
@onready var camera: ShakeCamera = $Camera
@onready var ui: HubUi = $HubUi
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var fade: ScreenFade = $Fade

var layout: RoomLayout
var portal: Door
var stations: Array[HubStation] = []

var _leaving: bool = false
var _pending_action: StringName = &""


func _enter_tree() -> void:
	var p: Player = get_node(^"Entities/Player") as Player
	p.stats = _hub_stats(Meta.selected_class())
	var sprite: LpcCharacterSprite = p.get_node(^"Sprite") as LpcCharacterSprite
	sprite.visual = Meta.selected_class().visual


func _ready() -> void:
	Run.active = false
	get_tree().paused = false
	var template: RoomTemplate = load(LAYOUT_PATH) as RoomTemplate
	layout = template.parsed()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = TILE_SEED
	var theme: TileTheme = load(TILES_PATH) as TileTheme
	RoomTiles.build(tiles, decor, layout, rng, template.floor_variant_chance, theme, true)

	player.global_position = layout.cell_center(layout.player_spawn)
	var pixel_size: Vector2i = layout.pixel_size()
	camera.target = player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = pixel_size.x
	camera.limit_bottom = pixel_size.y
	camera.global_position = player.global_position
	camera.reset_smoothing()

	var fire: Campfire = Campfire.new()
	fire.decorative = true
	fire.position = layout.cell_center(layout.feature_point)
	props.add_child(fire)
	_build_stations()
	_build_portal(theme)

	pause_menu.restart_button.hide()
	ui.start_run_requested.connect(_on_start_run)
	ui.resume_run_requested.connect(_on_resume_run)
	ui.abandon_run_requested.connect(_on_abandon_run)
	fade.faded_out.connect(_on_faded_out)
	SaveManager.meta_changed.connect(_on_meta_changed)
	ui.saved_run = SaveManager.load_run()
	fade.fade_in()


func _build_stations() -> void:
	var points: Array[Vector2i] = layout.spawn_points.duplicate()
	points.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
	var kinds: Array[StringName] = [HubStation.KIND_SHOP, HubStation.KIND_CLASSES]
	var titles: Array[String] = ["Altare della Fiamma", "Rastrelliera"]
	for i: int in mini(points.size(), kinds.size()):
		var station: HubStation = HubStation.new()
		station.kind = kinds[i]
		station.title = titles[i]
		station.position = layout.cell_center(points[i])
		station.activated.connect(_on_station_activated)
		entities.add_child(station)
		stations.append(station)


func _build_portal(theme: TileTheme) -> void:
	if layout.door_slots.is_empty():
		return
	var cell: Vector2i = layout.door_slots[0]
	portal = Door.new()
	portal.reusable = true
	portal.show_badge = false
	portal.setup(layout.cell_center(cell), Vector2.DOWN, float(layout.tile_size), 0, RoomTemplate.KIND_BOSS, FloorNode.REWARD_NONE)
	if theme != null:
		portal.closed_texture = theme.door_closed
		portal.open_texture = theme.door_open
	props.add_child(portal)
	portal.entered.connect(func(_target: int) -> void: open_panel(HubUi.PANEL_PORTAL))
	portal.open()


func open_panel(kind: StringName) -> void:
	if _leaving or ui.is_open():
		return
	if kind == HubUi.PANEL_PORTAL:
		ui.saved_run = SaveManager.load_run()
	ui.open_panel(kind)


func _on_station_activated(kind: StringName) -> void:
	open_panel(kind)


## Statistiche e aspetto aggiornati quando cambiano classe o potenziamenti.
func _on_meta_changed() -> void:
	var chosen: ClassData = Meta.selected_class()
	player.apply_stats(_hub_stats(chosen))
	if player.sprite.visual != chosen.visual:
		player.sprite.setup(chosen.visual)
		player.sprite.play_dir(&"idle", player.facing_name())
	ui.refresh_top()


func _on_start_run() -> void:
	_leave(&"start")


func _on_resume_run() -> void:
	_leave(&"resume")


func _on_abandon_run() -> void:
	var saved: RunState = SaveManager.load_run()
	if saved != null:
		Run.abandon(saved)
	ui.saved_run = null
	ui.open_panel(HubUi.PANEL_PORTAL)
	ui.show_message("Run abbandonata: le Braci sono state depositate.")


func _leave(action: StringName) -> void:
	if _leaving:
		return
	_leaving = true
	_pending_action = action
	ui.close_panel()
	player.input_enabled = false
	pause_menu.enabled = false
	fade.fade_out()


func _on_faded_out() -> void:
	match _pending_action:
		&"start":
			Game.start_new_run()
		&"resume":
			var saved: RunState = SaveManager.load_run()
			if saved != null and Run.resume(saved):
				Game.change_room()
			else:
				SaveManager.clear_run()
				Game.go_to_hub()


static func _hub_stats(class_data: ClassData) -> PlayerStats:
	var stats: PlayerStats = class_data.stats.duplicate() as PlayerStats
	Meta.apply_upgrades(stats)
	return stats
