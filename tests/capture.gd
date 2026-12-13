extends Node
## Cattura screenshot di gioco per verifiche visive (richiede un display, es. xvfb-run):
##   xvfb-run godot --path . --resolution 1280x720 res://tests/Capture.tscn -- <cartella_output>

var out_dir: String = "user://captures"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	# Salvataggi separati da quelli veri.
	SaveManager.meta_path = "user://capture_meta.json"
	SaveManager.run_path = "user://capture_run.json"
	SaveManager.reset_all()
	var placeholder: Node = Node.new()
	get_tree().root.add_child.call_deferred(placeholder)
	_start.call_deferred(placeholder)


func _start(placeholder: Node) -> void:
	get_tree().current_scene = placeholder
	_run.call_deferred()


func _shot(shot_name: String) -> void:
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(shot_name + ".png"))
	print("screenshot: ", shot_name)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _load(node_id: int) -> Room:
	get_tree().paused = false
	Pools.release_all()
	Run.start_new_run(12345)
	if node_id >= 0:
		Run.state.current_node = node_id
	var previous: Node = get_tree().current_scene
	get_tree().change_scene_to_file("res://rooms/Room.tscn")
	while get_tree().current_scene == previous or not (get_tree().current_scene is Room):
		await get_tree().process_frame
	await _wait(0.5)
	return get_tree().current_scene as Room


func _spawn(room: Room, path: String, offset: Vector2) -> EnemyBase:
	var e: EnemyBase = (load(path) as PackedScene).instantiate() as EnemyBase
	e.position = room.player.global_position + offset
	room.entities.add_child(e)
	return e


func _run() -> void:
	var only_m3: bool = OS.get_cmdline_user_args().has("m3")
	await _run_m3()
	if not only_m3:
		await _run_m2()
	SaveManager.reset_all()
	get_tree().quit()


func _hub() -> Hub:
	var previous: Node = get_tree().current_scene
	Game.go_to_hub()
	while get_tree().current_scene == previous or not (get_tree().current_scene is Hub):
		await get_tree().process_frame
	await _wait(0.8)
	return get_tree().current_scene as Hub


func _class_shots(id: StringName, prefix: String) -> void:
	SaveManager.meta.unlocks.append(String(id))
	SaveManager.meta.selected_class = String(id)
	var room: Room = await _load(-1)
	room.waves.stop()
	for child: Node in room.entities.get_children():
		if child is EnemyBase:
			child.queue_free()
	room.player.hurtbox.enabled = false
	for i: int in 3:
		_spawn(room, "res://entities/enemies/Skeleton.tscn", Vector2(150, -40 + i * 40))
	await _wait(1.2)
	room.player.facing = Vector2.RIGHT
	Input.action_press(&"attack")
	await _wait(0.05)
	Input.action_release(&"attack")
	await _wait(0.28)
	await _shot(prefix + "_attack")
	await _wait(0.5)
	Input.action_press(&"cast")
	await _wait(0.05)
	Input.action_release(&"cast")
	await _wait(0.36)
	await _shot(prefix + "_special")


func _run_m3() -> void:
	SaveManager.meta.currency = 140
	SaveManager.meta.meta_levels["vigore"] = 1
	SaveManager.save_meta()
	var hub: Hub = await _hub()
	await _shot("m3_01_hub")
	hub.player.global_position = hub.stations[0].global_position + Vector2(0, 10)
	await _wait(0.5)
	await _shot("m3_02_shop")
	hub.ui.press("close")
	hub.player.global_position = hub.layout.cell_center(hub.layout.player_spawn)
	await _wait(0.3)
	hub.player.global_position = hub.stations[1].global_position + Vector2(0, 10)
	await _wait(0.5)
	await _shot("m3_03_classes")
	hub.ui.press("close")
	hub.open_panel(HubUi.PANEL_PORTAL)
	await _wait(0.4)
	await _shot("m3_04_portal")
	hub.ui.press("close")
	await _class_shots(&"mago", "m3_05_mage")
	await _class_shots(&"ranger", "m3_06_ranger")
	# Run in sospeso: il Varco propone di riprenderla.
	hub = await _hub()
	hub.open_panel(HubUi.PANEL_PORTAL)
	await _wait(0.4)
	await _shot("m3_07_portal_resume")
	hub.ui.press("close")
	# Fine run con le Braci guadagnate.
	SaveManager.clear_run()
	var room: Room = await _load(-1)
	room.waves.stop()
	Run.add_currency(23)
	room.player.health.take_damage(99)
	await _wait(2.0)
	await _shot("m3_08_run_over")
	SaveManager.meta.selected_class = "guerriero"


func _run_m2() -> void:
	# 1. Prima stanza: combattimento, porte chiuse con le insegne.
	var room: Room = await _load(-1)
	await _wait(1.6)
	await _shot("m2_01_combat")
	room.waves.stop()
	for child: Node in room.entities.get_children():
		var e: EnemyBase = child as EnemyBase
		if e != null:
			e.queue_free()
	# 2. Nemici M2 fermi in posa.
	room.player.hurtbox.enabled = false
	var paths: Array[String] = ["res://entities/enemies/Skeleton.tscn", "res://entities/enemies/SkeletonArcher.tscn",
		"res://entities/enemies/Zombie.tscn", "res://entities/enemies/Wraith.tscn", "res://entities/enemies/Necromancer.tscn"]
	for i: int in paths.size():
		_spawn(room, paths[i], Vector2(-160 + i * 80, -70))
	await _wait(2.2)
	await _shot("m2_02_enemies")
	await _wait(0.8)
	await _shot("m2_03_enemies_attack")
	# 3. Ricompensa e scelta della Benedizione.
	for child: Node in room.entities.get_children():
		var e: EnemyBase = child as EnemyBase
		if e != null:
			e.queue_free()
	room._on_room_cleared()
	await _wait(0.6)
	await _shot("m2_04_reward")
	room.player.global_position = room.reward_pickup.global_position
	await _wait(0.5)
	await _shot("m2_05_upgrade_choice")
	room.upgrade_choice.pick_index(0)
	room.player.global_position = room.doors[0].global_position + Vector2(0, 90)
	await _wait(0.8)
	await _shot("m2_06_doors_open")
	# 4. Falò.
	var rest_id: int = -1
	for n: FloorNode in Run.nodes:
		if n.kind == RoomTemplate.KIND_REST:
			rest_id = n.id
	room = await _load(rest_id)
	await _shot("m2_07_rest")
	# 5. Boss: preavviso del fendente, fase 2, anello.
	var boss_id: int = Run.nodes.size() - 1
	room = await _load(boss_id)
	room.player.hurtbox.enabled = false
	await _wait(1.0)
	await _shot("m2_08_boss_intro")
	room.player.global_position = room.boss.global_position + Vector2(0, 55)
	for i: int in 300:
		await get_tree().physics_frame
		if room.boss.state == Boss.State.SWEEP_WINDUP and room.boss._state_time > 0.45:
			break
	await _shot("m2_09_boss_sweep_telegraph")
	room.boss.health.take_damage(floori(room.boss.health.max_health * 0.5))
	room.boss.hurtbox.receive_hit(HitData.new())
	for i: int in 900:
		await get_tree().physics_frame
		room.player.global_position = room.boss.global_position + Vector2(0, 55)
		if room.boss.state == Boss.State.RING_WINDUP and room.boss._state_time > 0.5:
			break
	await _shot("m2_10_boss_ring_telegraph")
	await _wait(0.45)
	await _shot("m2_11_boss_ring")
	room.boss.health.take_damage(999)
	await _wait(3.2)
	await _shot("m2_12_victory")
	# 6. Morte.
	room = await _load(-1)
	room.player.health.take_damage(99)
	await _wait(2.0)
	await _shot("m2_13_run_over")
