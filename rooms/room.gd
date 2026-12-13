class_name Room
extends Node2D
## Una stanza della run: costruisce la pianta dal RoomTemplate del nodo corrente, gestisce
## combattimento / tesoro / falò / boss, la ricompensa e le porte verso le stanze successive.

## Seed fisso per la run avviata direttamente da questa scena (0 = casuale).
@export var debug_seed: int = 0

@onready var tiles: TileMapLayer = $Tiles
@onready var decor: TileMapLayer = $Decor
@onready var entities: Node2D = $Entities
@onready var props: Node2D = $Props
@onready var player: Player = $Entities/Player
@onready var camera: ShakeCamera = $Camera
@onready var waves: WaveManager = $WaveManager
@onready var hud: Hud = $HUD
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var end_screen: EndScreen = $EndScreen
@onready var end_timer: Timer = $EndTimer
@onready var upgrade_choice: UpgradeChoice = $UpgradeChoice
@onready var fade: ScreenFade = $Fade

var node: FloorNode
var layout: RoomLayout
var rng: RandomNumberGenerator
var doors: Array[Door] = []
var boss: Boss = null
var cleared: bool = false
var reward_pickup: RewardPickup = null
var passage: Passage = null

var _leaving: bool = false
var _pending_target: int = -1
var _advance_biome: bool = false


func _enter_tree() -> void:
	# Le statistiche (base + Benedizioni) devono arrivare a Samuele prima del suo _ready.
	if not Run.active or Run.finished:
		Run.start_new_run(debug_seed)
	var p: Player = get_node(^"Entities/Player") as Player
	p.stats = Run.player_stats
	var sprite: LpcCharacterSprite = p.get_node(^"Sprite") as LpcCharacterSprite
	sprite.visual = Run.class_data.visual


func _ready() -> void:
	node = Run.current_node()
	var template: RoomTemplate = Run.template_for(node)
	layout = template.parsed()
	rng = RandomNumberGenerator.new()
	rng.seed = node.room_seed
	# Anche il gameplay della stanza riparte da un seed noto (bug riproducibili).
	RNG.reseed(node.room_seed)
	SaveManager.run = Run.state
	SaveManager.save_run() # Salvataggio all'ingresso della stanza.

	var feature_floor: bool = node.kind != RoomTemplate.KIND_COMBAT
	RoomTiles.build(tiles, decor, layout, rng, template.floor_variant_chance, Run.config.tile_theme, feature_floor)
	player.global_position = layout.cell_center(layout.player_spawn)
	player.health.current = clampi(Run.state.health, 1, player.health.max_health)
	player.health.max_health = Run.state.max_health
	player.health.health_changed.emit(player.health.current, player.health.max_health)
	player.health.health_changed.connect(func(current: int, _maximum: int) -> void: Run.set_health(current))

	var pixel_size: Vector2i = layout.pixel_size()
	camera.target = player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = pixel_size.x
	camera.limit_bottom = pixel_size.y
	camera.global_position = player.global_position
	camera.reset_smoothing()

	hud.bind_player(player)
	hud.set_room_label("%s — %s %d / %d" % [Run.config.biome_name, _kind_title(node.kind), node.depth + 1, Run.total_depth()])
	if node.depth == 0 and not Run.state.room_cleared:
		hud.show_banner(Run.config.biome_name)
	Game.player_died.connect(_on_player_died)
	end_screen.restart_requested.connect(Game.start_new_run)
	end_screen.hub_requested.connect(Game.go_to_hub)
	pause_menu.restart_button.text = "Torna al Rifugio"
	pause_menu.restart_requested.connect(Game.go_to_hub)
	Run.currency_changed.connect(hud.set_currency)
	hud.set_currency(Run.state.currency)
	end_timer.timeout.connect(_show_end_screen)
	upgrade_choice.chosen.connect(_on_upgrade_chosen)
	upgrade_choice.relic_chosen.connect(_on_relic_chosen)
	Run.relics_changed.connect(_refresh_relics)
	Run.synergy_activated.connect(_on_synergy_activated)
	_refresh_relics()
	fade.faded_out.connect(_on_faded_out)

	_build_doors()
	Game.room_entered.emit()
	if Run.state.room_cleared:
		# Run ripresa dopo aver già superato questa stanza: niente nuova ricompensa.
		cleared = true
		hud.show_banner("Run ripresa")
		_open_doors()
		if node.kind == RoomTemplate.KIND_BOSS and not Run.is_last_biome():
			_spawn_passage()
		return
	match node.kind:
		RoomTemplate.KIND_COMBAT:
			_start_combat()
		RoomTemplate.KIND_TREASURE:
			hud.show_banner("Stanza del tesoro")
			_on_room_cleared()
		RoomTemplate.KIND_REST:
			_start_rest()
		RoomTemplate.KIND_BOSS:
			_start_boss()


func feature_position() -> Vector2:
	return layout.cell_center(layout.feature_point)


# --- Tipi di stanza -------------------------------------------------------------

func _start_combat() -> void:
	var encounter: EncounterData = Run.encounter_for(node)
	if encounter == null:
		_on_room_cleared()
		return
	waves.setup(encounter, layout, entities, player, rng)
	waves.wave_started.connect(hud.show_wave)
	waves.all_waves_cleared.connect(_on_room_cleared)
	waves.start()


func _start_rest() -> void:
	hud.show_banner("Un falò: riposa")
	var fire: Campfire = Campfire.new()
	fire.position = feature_position()
	props.add_child(fire)
	fire.used.connect(_on_campfire_used.bind(fire))
	cleared = true
	Run.mark_room_cleared()
	_open_doors()


func _on_campfire_used(fire: Campfire) -> void:
	var amount: int = ceili(float(Run.state.max_health) * Run.config.rest_heal_fraction)
	var before: int = player.health.current
	player.health.heal(amount)
	var healed: int = player.health.current - before
	if healed > 0:
		Fx.damage_number(fire.global_position + Vector2(0, -30), healed, Fx.HEAL_COLOR)


func _start_boss() -> void:
	var scene: PackedScene = Run.config.boss_scene
	boss = scene.instantiate() as Boss
	boss.position = feature_position()
	boss.room = self
	entities.add_child(boss)
	boss.died.connect(_on_boss_died)
	hud.boss_bar.bind(boss.data.display_name, boss.health)
	hud.show_banner(boss.data.display_name)


func _on_boss_died() -> void:
	waves.stop()
	Run.record_kill()
	Run.add_currency(Run.config.currency_boss)
	Run.mark_room_cleared()
	cleared = true
	player.freeze_for_victory()
	pause_menu.enabled = false
	# Le schegge ancora in volo svaniscono e gli scheletri evocati crollano con il loro re.
	for child: Node in Pools.get_children():
		var shot: EnemyProjectile = child as EnemyProjectile
		if shot != null and shot.active:
			shot.active = false
			Pools.release(shot)
	for child: Node in entities.get_children():
		var e: EnemyBase = child as EnemyBase
		if e != null and not e.is_dead():
			e.health.take_damage(999)
	if Run.is_last_biome():
		Run.finish(true)
		end_timer.start(Game.feel.end_screen_delay + 0.8)
		return
	# Bioma superato: una reliquia in premio e poi il Passaggio verso il bioma successivo.
	Game.room_cleared.emit()
	player.input_enabled = true
	player.hurtbox.enabled = true
	pause_menu.enabled = true
	Run.mark_reward_taken()
	hud.show_banner("%s è caduto" % boss.data.display_name)
	get_tree().create_timer(1.6).timeout.connect(_spawn_boss_rewards)


func _spawn_boss_rewards() -> void:
	if not is_inside_tree():
		return
	reward_pickup = RewardPickup.new()
	reward_pickup.reward = FloorNode.REWARD_RELIC
	reward_pickup.position = feature_position() + Vector2(0, 52)
	props.add_child(reward_pickup)
	reward_pickup.collected.connect(_on_reward_collected)
	_spawn_passage()


func _spawn_passage() -> void:
	if passage != null or not is_inside_tree():
		return
	passage = Passage.new()
	var next_floor: FloorConfig = Run.campaign.floors[Run.state.floor_index + 1]
	passage.title = "Verso %s" % next_floor.biome_name
	passage.position = feature_position()
	props.add_child(passage)
	passage.entered.connect(_on_passage_entered)


func _on_passage_entered() -> void:
	if _leaving or player.is_dead():
		return
	_leaving = true
	_pending_target = -1
	_advance_biome = true
	player.input_enabled = false
	pause_menu.enabled = false
	fade.fade_out()


# --- Ricompense e porte ---------------------------------------------------------

func _on_room_cleared() -> void:
	if cleared:
		return
	cleared = true
	Run.mark_room_cleared()
	Game.room_cleared.emit()
	if node.reward == FloorNode.REWARD_NONE:
		_open_doors()
		return
	reward_pickup = RewardPickup.new()
	reward_pickup.reward = node.reward
	reward_pickup.position = _reward_position()
	props.add_child(reward_pickup)
	reward_pickup.collected.connect(_on_reward_collected)
	if node.kind == RoomTemplate.KIND_COMBAT:
		hud.show_banner("Stanza superata")


func _reward_position() -> Vector2:
	var pos: Vector2 = feature_position()
	if node.kind == RoomTemplate.KIND_COMBAT and player.global_position.distance_to(pos) < 24.0:
		pos += Vector2(0, -48)
	return pos


func _on_reward_collected(reward: StringName) -> void:
	var at: Vector2 = player.global_position + Vector2(0, -40)
	match reward:
		FloorNode.REWARD_UPGRADE:
			var offer: Array[UpgradeData] = Run.upgrade_offer(rng, Run.config.upgrade_choices)
			if offer.is_empty():
				_open_doors()
			else:
				upgrade_choice.show_offer(offer)
			return
		FloorNode.REWARD_RELIC:
			var relics: Array[RelicData] = Run.relic_offer(rng, Relics.catalog.choices)
			if relics.is_empty():
				_after_reward()
			else:
				upgrade_choice.show_relics(relics)
			return
		FloorNode.REWARD_HEAL:
			player.health.heal(Run.config.heal_amount)
			Fx.damage_number(at, Run.config.heal_amount, Fx.HEAL_COLOR)
		FloorNode.REWARD_MAX_HP:
			Run.add_max_health(Run.config.max_hp_amount)
			player.health.max_health = Run.state.max_health
			player.health.heal(Run.config.max_hp_amount)
			Fx.damage_number(at, Run.config.max_hp_amount, Fx.HEAL_COLOR)
	_open_doors()


## Dopo la ricompensa: si aprono le porte (nella stanza del boss non ce ne sono: c'è il Passaggio).
func _after_reward() -> void:
	if node.kind != RoomTemplate.KIND_BOSS:
		_open_doors()


func _on_relic_chosen(relic: RelicData) -> void:
	Run.add_relic(relic)
	_sync_player_stats()
	hud.show_banner(relic.title)
	_after_reward()
	if node.kind == RoomTemplate.KIND_BOSS:
		SaveManager.save_run()


func _sync_player_stats() -> void:
	player.apply_stats(Run.player_stats)
	player.health.max_health = Run.state.max_health
	player.health.current = Run.state.health
	player.health.health_changed.emit(player.health.current, player.health.max_health)


func _refresh_relics() -> void:
	hud.set_relics(Run.relics, Run.synergies)


func _on_synergy_activated(synergy: SynergyData) -> void:
	# Il banner della reliquia appena presa resta per un attimo, poi arriva quello della sinergia.
	get_tree().create_timer(1.2).timeout.connect(hud.show_banner.bind("Sinergia: %s" % synergy.title))


func _on_upgrade_chosen(upgrade: UpgradeData) -> void:
	Run.apply_upgrade(upgrade)
	_sync_player_stats()
	hud.show_banner(upgrade.title)
	_open_doors()


func _build_doors() -> void:
	var next: Array[FloorNode] = Run.next_nodes()
	if next.is_empty() or layout.door_slots.is_empty():
		return
	var slots: Array[Vector2i] = layout.door_slots.duplicate()
	slots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x if a.x != b.x else a.y < b.y)
	var count: int = mini(next.size(), slots.size())
	for i: int in count:
		var slot_index: int = clampi(roundi((float(i) + 0.5) * float(slots.size()) / float(count) - 0.5), 0, slots.size() - 1)
		var cell: Vector2i = slots[slot_index]
		var target: FloorNode = next[i]
		var door: Door = Door.new()
		door.setup(layout.cell_center(cell), Vector2(_inward(cell)), float(layout.tile_size), target.id, target.kind, target.reward)
		var theme: TileTheme = Run.config.tile_theme
		if theme != null:
			door.closed_texture = theme.door_closed
			door.open_texture = theme.door_open
		props.add_child(door)
		door.entered.connect(_on_door_entered)
		doors.append(door)


func _inward(cell: Vector2i) -> Vector2i:
	for dir: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
		if layout.is_walkable(cell + dir):
			return dir
	return Vector2i.DOWN


func _open_doors() -> void:
	if not Run.state.room_cleared:
		Run.mark_reward_taken()
	for door: Door in doors:
		door.open()
	if not doors.is_empty():
		Audio.play(Audio.ENEMY_SPAWN)


func _on_door_entered(target_id: int) -> void:
	if _leaving or player.is_dead():
		return
	_leaving = true
	_pending_target = target_id
	player.input_enabled = false
	pause_menu.enabled = false
	fade.fade_out()


func _on_faded_out() -> void:
	if _advance_biome:
		Run.advance_biome()
	elif _pending_target >= 0:
		Run.enter_node(_pending_target)


# --- Fine run -------------------------------------------------------------------

func _on_player_died() -> void:
	if Run.finished:
		return
	waves.stop()
	pause_menu.enabled = false
	Run.finish(false)
	end_timer.start(Game.feel.end_screen_delay)


func _show_end_screen() -> void:
	var summary: String = "\n".join(Run.summary_lines())
	if Run.victory:
		end_screen.show_victory(summary, Run.config.victory_title)
	else:
		end_screen.show_game_over(summary)


static func _kind_title(kind: StringName) -> String:
	match kind:
		RoomTemplate.KIND_TREASURE:
			return "Tesoro"
		RoomTemplate.KIND_REST:
			return "Falò"
		RoomTemplate.KIND_BOSS:
			return "Boss"
	return "stanza"
