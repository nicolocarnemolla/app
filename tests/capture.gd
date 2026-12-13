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


func _run() -> void:
	get_tree().change_scene_to_file("res://rooms/Room.tscn")
	await _wait(0.4)
	var room: Room = get_tree().current_scene as Room
	room.waves.stop()
	var pad: TouchControls = room.get_node("TouchControls/Pad") as TouchControls
	pad.visible = true
	var skeleton_scene: PackedScene = load("res://entities/enemies/Skeleton.tscn") as PackedScene
	for offset: Vector2 in [Vector2(110, -20), Vector2(-120, 30), Vector2(60, 90)]:
		var e: EnemyBase = skeleton_scene.instantiate() as EnemyBase
		e.position = room.player.global_position + offset
		room.entities.add_child(e)
	await _wait(0.35)
	await _shot("01_spawn")
	# Joystick premuto (simulato) + camminata.
	var to_window: Transform2D = get_viewport().get_final_transform()
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = to_window * Vector2(110, 260)
	Input.parse_input_event(touch)
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.index = 0
	drag.position = to_window * Vector2(150, 250)
	Input.parse_input_event(drag)
	await _wait(0.5)
	await _shot("02_walk_joystick")
	touch.pressed = false
	Input.parse_input_event(touch)
	# Attesa del preavviso di uno scheletro.
	for i: int in 300:
		await get_tree().physics_frame
		var telegraph: bool = false
		for child: Node in room.entities.get_children():
			var e: EnemyBase = child as EnemyBase
			if e != null and e.state == EnemyBase.State.WINDUP and e._state_time > 0.1:
				telegraph = true
		if telegraph:
			break
	await _shot("03_telegraph")
	Input.action_press(&"attack")
	await _wait(0.13)
	await _shot("04_slash")
	Input.action_release(&"attack")
	await _wait(0.4)
	room.player.facing = Vector2.LEFT
	Input.action_press(&"cast")
	await _wait(0.32)
	await _shot("05_cast")
	Input.action_release(&"cast")
	await _wait(0.4)
	Input.action_press(&"dodge")
	Input.action_press(&"move_down")
	await _wait(0.12)
	await _shot("06_dodge")
	Input.action_release(&"dodge")
	Input.action_release(&"move_down")
	room.pause_menu.open()
	await _wait(0.2)
	await _shot("07_pause")
	room.pause_menu.close()
	room.player.health.take_damage(99)
	await _wait(0.4)
	await _shot("08_death")
	await _wait(1.5)
	await _shot("09_game_over")
	get_tree().quit()
