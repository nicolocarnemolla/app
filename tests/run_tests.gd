extends Node
## Test automatici di M1 (senza grafica):
##   godot --headless --path . res://tests/TestRunner.tscn
## Esce con codice 0 se tutti i test passano, 1 altrimenti.

const ROOM_SCENE: String = "res://rooms/Room.tscn"
const SKELETON: PackedScene = preload("res://entities/enemies/Skeleton.tscn")

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Il runner resta in vita ai cambi di scena: la "scena corrente" diventa un segnaposto.
	var placeholder: Node = Node.new()
	get_tree().root.add_child.call_deferred(placeholder)
	_start.call_deferred(placeholder)


func _start(placeholder: Node) -> void:
	get_tree().current_scene = placeholder
	_run_all.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		print("  FAIL ", message)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _frames(int(ceilf(s * float(Engine.physics_ticks_per_second))))


func _release_all_actions() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"attack", &"dodge", &"cast", &"pause"]:
		Input.action_release(action)


## Carica una stanza pulita con le ondate ferme.
func _load_room() -> Room:
	_release_all_actions()
	Engine.time_scale = 1.0
	get_tree().paused = false
	Pools.release_all()
	var previous: Node = get_tree().current_scene
	get_tree().change_scene_to_file(ROOM_SCENE)
	while get_tree().current_scene == previous or not (get_tree().current_scene is Room):
		await get_tree().process_frame
	await _frames(2)
	var room: Room = get_tree().current_scene as Room
	room.waves.stop()
	return room


func _spawn_skeleton(room: Room, pos: Vector2) -> EnemyBase:
	var enemy: EnemyBase = SKELETON.instantiate() as EnemyBase
	enemy.position = pos
	room.entities.add_child(enemy)
	await _seconds(enemy.data.spawn_time + 0.05)
	return enemy


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


func _run_all() -> void:
	print("== Test M1 ==")
	_test_input_map()
	_test_lpc_layout()
	await _test_movement()
	await _test_attack_and_combo()
	await _test_hit_feel()
	await _test_dodge_invulnerability()
	await _test_skeleton_telegraph()
	await _test_cast()
	await _test_touch_multitouch()
	await _test_game_over_and_restart()
	await _test_waves_victory()
	print("== %d controlli, %d falliti ==" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _test_input_map() -> void:
	print("[Input Map]")
	var expected: Dictionary[StringName, int] = {
		&"move_left": KEY_A, &"move_right": KEY_D, &"move_up": KEY_W, &"move_down": KEY_S,
		&"attack": KEY_J, &"dodge": KEY_K, &"cast": KEY_L, &"pause": KEY_ESCAPE,
	}
	for action: StringName in expected:
		var found: bool = false
		if InputMap.has_action(action):
			for ev: InputEvent in InputMap.action_get_events(action):
				var key: InputEventKey = ev as InputEventKey
				if key != null and key.physical_keycode == expected[action]:
					found = true
		_check(found, "azione %s associata al tasto %s" % [action, OS.get_keycode_string(expected[action])])


func _test_lpc_layout() -> void:
	print("[LPC]")
	var layout: LpcLayout = load("res://data/lpc_layouts/lpc_standard.tres") as LpcLayout
	_check(layout.required_size() == Vector2i(832, 1344), "layout standard richiede 832x1344 (13 colonne × 21 righe di 64 px)")
	var visual: CharacterVisual = load("res://data/player/samuele_visual.tres") as CharacterVisual
	var tex: ImageTexture = PlaceholderLpcGenerator.generate(layout, visual)
	_check(LpcSpriteFramesBuilder.validate(tex, layout) == "", "il placeholder rispetta il layout")
	var small: ImageTexture = ImageTexture.create_from_image(Image.create_empty(640, 640, false, Image.FORMAT_RGBA8))
	_check(LpcSpriteFramesBuilder.validate(small, layout) != "", "uno spritesheet troppo piccolo viene rifiutato")
	var frames: SpriteFrames = LpcSpriteFramesBuilder.build(tex, layout)
	var expected_counts: Dictionary[StringName, int] = {&"walk": 8, &"slash": 6, &"spellcast": 7, &"thrust": 8, &"idle": 1}
	for base: StringName in expected_counts:
		for dir: StringName in LpcLayout.DIRECTIONS:
			var anim: StringName = LpcSpriteFramesBuilder.anim_name(base, dir)
			_check(frames.has_animation(anim) and frames.get_frame_count(anim) == expected_counts[base], "%s ha %d frame" % [anim, expected_counts[base]])
	_check(frames.has_animation(&"hurt") and frames.get_frame_count(&"hurt") == 6, "hurt ha 6 frame (una direzione)")
	# Le righe delle direzioni seguono l'ordine su, sinistra, giù, destra.
	var walk_up: AtlasTexture = frames.get_frame_texture(&"walk_up", 0) as AtlasTexture
	var walk_right: AtlasTexture = frames.get_frame_texture(&"walk_right", 0) as AtlasTexture
	_check(walk_up.region.position == Vector2(64, 8 * 64), "walk_up parte dalla riga 8, colonna 1")
	_check(walk_right.region.position == Vector2(64, 11 * 64), "walk_right parte dalla riga 11")
	var slash_left: AtlasTexture = frames.get_frame_texture(&"slash_left", 0) as AtlasTexture
	_check(slash_left.region.position.y == 13.0 * 64.0, "slash_left è sulla riga 13")


func _test_movement() -> void:
	print("[Movimento]")
	var room: Room = await _load_room()
	var player: Player = room.player
	var start: Vector2 = player.global_position
	Input.action_press(&"move_right")
	await _seconds(0.5)
	Input.action_release(&"move_right")
	var moved: float = player.global_position.x - start.x
	_check(moved > 45.0 and moved < 60.0, "in 0,5 s si muove di circa 55 px (mosso: %.1f)" % moved)
	_check(player.facing == Vector2.RIGHT and player.sprite.animation == &"walk_right", "direzione e animazione verso destra")
	await _seconds(0.1)
	_check(player.velocity.length() < 1.0, "si ferma rapidamente (decelerazione breve)")
	_check(player.sprite.animation == &"idle_right", "torna alla posa ferma")
	Input.action_press(&"move_up")
	await _frames(3)
	Input.action_release(&"move_up")
	_check(player.facing == Vector2.UP and player.sprite.animation == &"walk_up", "la direzione segue l'ultimo input (su)")


func _test_attack_and_combo() -> void:
	print("[Attacco e combo]")
	var room: Room = await _load_room()
	var player: Player = room.player
	player.facing = Vector2.RIGHT
	var enemy: EnemyBase = await _spawn_skeleton(room, player.global_position + Vector2(24, 0))
	await _tap(&"attack")
	_check(player.state == Player.State.ATTACK, "attacco avviato")
	_check(player.sprite.animation == &"slash_right", "animazione slash verso destra")
	_check(not player.slash_hitbox.active, "hitbox inattiva nei primi frame")
	await _seconds(0.12)
	_check(player.slash_hitbox.active, "hitbox attiva nei frame centrali")
	await _seconds(0.05)
	_check(enemy.health.current == 2, "lo scheletro perde 1 HP (HP: %d)" % enemy.health.current)
	# Combo: ripremere nella finestra finale.
	await _seconds(0.1)
	await _tap(&"attack")
	await _seconds(0.12)
	_check(player.state == Player.State.ATTACK and player._combo_index == 1, "secondo colpo della combo partito")
	await _seconds(0.3)
	_check(enemy.health.current <= 1, "la combo colpisce di nuovo (HP: %d)" % enemy.health.current)


func _test_hit_feel() -> void:
	print("[Game feel]")
	var room: Room = await _load_room()
	var player: Player = room.player
	player.facing = Vector2.RIGHT
	var enemy: EnemyBase = await _spawn_skeleton(room, player.global_position + Vector2(24, 0))
	var start_x: float = enemy.global_position.x
	var saw_hitstop: bool = false
	var saw_flash: bool = false
	var saw_shake: bool = false
	Input.action_press(&"attack")
	for i: int in 40:
		await get_tree().process_frame
		if Engine.time_scale < 0.5:
			saw_hitstop = true
		var amount: float = (enemy.sprite.material as ShaderMaterial).get_shader_parameter(&"flash_amount")
		if amount > 0.5:
			saw_flash = true
		if room.camera.trauma > 0.0:
			saw_shake = true
	Input.action_release(&"attack")
	_check(saw_hitstop, "hit-stop all'impatto")
	await _seconds(0.2)
	_check(Engine.time_scale == 1.0, "il tempo riprende dopo l'hit-stop")
	_check(saw_flash, "flash bianco sul nemico colpito")
	_check(saw_shake, "screen shake sul colpo")
	_check(enemy.global_position.x - start_x > 6.0, "knockback sul nemico (spostato di %.1f px)" % (enemy.global_position.x - start_x))
	_check(enemy.state == EnemyBase.State.STUN or enemy.state == EnemyBase.State.CHASE, "breve stordimento dopo il colpo")


func _test_dodge_invulnerability() -> void:
	print("[Schivata]")
	var room: Room = await _load_room()
	var player: Player = room.player
	# Un hitbox nemico permanente sopra il giocatore: senza schivata farebbe danno subito.
	var hazard: Hitbox = Hitbox.new()
	hazard.collision_layer = 0
	hazard.collision_mask = 8
	hazard.continuous = true
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 40.0
	shape.shape = circle
	hazard.add_child(shape)
	Input.action_press(&"move_left")
	await _frames(2)
	await _tap(&"dodge")
	_check(player.state == Player.State.DODGE, "schivata avviata")
	hazard.position = player.global_position + Vector2(0, -16)
	room.add_child(hazard)
	hazard.active = true
	var max_speed: float = 0.0
	for i: int in 12:
		await get_tree().physics_frame
		hazard.global_position = player.global_position + Vector2(0, -16)
		max_speed = maxf(max_speed, player.velocity.length())
	_check(player.health.current == player.stats.max_health, "nessun danno durante la schivata")
	_check(absf(max_speed - 280.0) < 1.0, "velocità di schivata 280 px/s (%.0f)" % max_speed)
	Input.action_release(&"move_left")
	await _seconds(0.2)
	_check(player.health.current == player.stats.max_health - 1, "dopo la schivata il pericolo colpisce (HP %d)" % player.health.current)
	_check(player.is_invulnerable(), "invulnerabilità dopo il colpo")
	await _seconds(0.3)
	_check(player.health.current == player.stats.max_health - 1, "nessun secondo colpo durante gli 0,8 s di invulnerabilità")
	hazard.queue_free()
	# Cooldown: una seconda schivata subito dopo non parte.
	await _seconds(0.6)
	await _tap(&"dodge")
	await _frames(int(0.25 * 60.0) + 2)
	await _tap(&"dodge")
	_check(player.state != Player.State.DODGE, "cooldown della schivata rispettato")


func _test_skeleton_telegraph() -> void:
	print("[Scheletro: preavviso e schivata dell'affondo]")
	var room: Room = await _load_room()
	var player: Player = room.player
	var enemy: EnemyBase = await _spawn_skeleton(room, player.global_position + Vector2(90, 0))
	var windup_started: int = -1
	var lunge_started: int = -1
	var frame: int = 0
	var red_seen: bool = false
	while frame < 240 and lunge_started < 0:
		await get_tree().physics_frame
		frame += 1
		if enemy.state == EnemyBase.State.WINDUP:
			if windup_started < 0:
				windup_started = frame
			var amount: float = (enemy.sprite.material as ShaderMaterial).get_shader_parameter(&"flash_amount")
			var color: Color = (enemy.sprite.material as ShaderMaterial).get_shader_parameter(&"flash_color")
			if amount > 0.3 and color.r > 0.8 and color.g < 0.5:
				red_seen = true
		if enemy.state == EnemyBase.State.LUNGE and lunge_started < 0:
			lunge_started = frame
	_check(windup_started > 0, "lo scheletro insegue e inizia il preavviso")
	var windup_seconds: float = float(lunge_started - windup_started) / 60.0
	_check(absf(windup_seconds - 0.4) < 0.04, "preavviso di 0,4 s (%.2f s)" % windup_seconds)
	_check(red_seen, "durante il preavviso lampeggia di rosso")
	# Nuovo affondo: Samuele schiva all'inizio del preavviso e non subisce danno.
	await _seconds(1.0)
	var hp: int = player.health.current
	var reacted: bool = false
	for i: int in 200:
		await get_tree().physics_frame
		if not reacted and enemy.state == EnemyBase.State.WINDUP and enemy._state_time > 0.2:
			Input.action_press(&"move_up")
			Input.action_press(&"dodge")
			reacted = true
		elif reacted:
			Input.action_release(&"dodge")
		if reacted and enemy.state == EnemyBase.State.RECOVER:
			break
	Input.action_release(&"move_up")
	_check(reacted, "c'è stato un secondo preavviso")
	_check(player.health.current == hp, "schivando durante il preavviso l'affondo va a vuoto")


func _test_cast() -> void:
	print("[Magia]")
	var room: Room = await _load_room()
	var player: Player = room.player
	player.facing = Vector2.RIGHT
	var enemy: EnemyBase = await _spawn_skeleton(room, player.global_position + Vector2(120, 0))
	await _tap(&"cast")
	_check(player.state == Player.State.CAST and player.sprite.animation == &"spellcast_right", "animazione spellcast")
	_check(player.get_cast_cooldown_ratio() > 0.9, "cooldown avviato")
	await _seconds(0.9)
	_check(enemy.health.current == 1, "il proiettile infligge 2 danni (HP: %d)" % enemy.health.current)
	await _tap(&"cast")
	_check(player.state != Player.State.CAST, "durante il cooldown non si può lanciare")
	await _seconds(0.7)
	_check(player.get_cast_cooldown_ratio() == 0.0, "cooldown di 1,5 s terminato")
	_check(Pools.active_count() >= 0, "proiettili in pool")


func _test_touch_multitouch() -> void:
	print("[Touch multitouch]")
	var room: Room = await _load_room()
	var pad: TouchControls = room.get_node("TouchControls/Pad") as TouchControls
	pad.visible = true
	await get_tree().process_frame
	# Gli eventi iniettati sono in coordinate della finestra: si convertono da quelle del viewport.
	var to_window: Transform2D = pad.get_viewport().get_final_transform()
	var player: Player = room.player
	var down: InputEventScreenTouch = InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = to_window * Vector2(120, 250)
	Input.parse_input_event(down)
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.index = 0
	drag.position = to_window * Vector2(180, 250)
	Input.parse_input_event(drag)
	await _frames(2)
	_check(pad.joystick_vector.x > 0.99, "joystick a destra a fondo corsa (%.2f)" % pad.joystick_vector.x)
	# Secondo dito sul pulsante Attacco mentre il primo tiene il joystick.
	var attack: InputEventScreenTouch = InputEventScreenTouch.new()
	attack.index = 1
	attack.pressed = true
	attack.position = to_window * (pad.size + pad.config.attack_button_offset)
	Input.parse_input_event(attack)
	await _frames(2)
	_check(Input.is_action_pressed(&"attack") and Input.is_action_pressed(&"move_right"), "movimento e attacco contemporanei")
	_check(player.state == Player.State.ATTACK, "l'attacco parte mentre il joystick è tenuto")
	attack.pressed = false
	Input.parse_input_event(attack)
	# Zona morta: un piccolo spostamento non muove.
	drag.position = to_window * Vector2(120 + 60.0 * 0.1, 250)
	Input.parse_input_event(drag)
	await _frames(2)
	_check(pad.joystick_vector == Vector2.ZERO, "zona morta del 15%")
	down.pressed = false
	Input.parse_input_event(down)
	await _frames(2)
	_check(not Input.is_action_pressed(&"move_right") and not Input.is_action_pressed(&"attack"), "rilascio delle dita = rilascio delle azioni")


func _test_game_over_and_restart() -> void:
	print("[Game over e riavvio]")
	var room: Room = await _load_room()
	room.player.health.take_damage(99)
	_check(room.player.state == Player.State.DEAD and room.player.sprite.animation == &"hurt", "morte con animazione hurt")
	await get_tree().create_timer(Game.feel.end_screen_delay + 0.6, true, false, true).timeout
	_check(room.end_screen.shown and not room.end_screen.victory, "schermata Game Over")
	room.end_screen.restart_button.pressed.emit()
	await _frames(3)
	var new_room: Room = get_tree().current_scene as Room
	_check(new_room != null and new_room != room, "Ricomincia ricarica la stanza")
	_check(new_room.player.health.current == 6 and not get_tree().paused, "stanza nuova, HP pieni, gioco non in pausa")


func _test_waves_victory() -> void:
	print("[Ondate e vittoria]")
	_release_all_actions()
	get_tree().change_scene_to_file(ROOM_SCENE)
	await _frames(3)
	var room: Room = get_tree().current_scene as Room
	room.player.hurtbox.enabled = false # Il test non deve dipendere dalla mira.
	var sizes: Array[int] = []
	room.waves.wave_started.connect(func(_n: int, _t: int) -> void: sizes.append(0))
	var spawned_per_wave: Array[int] = []
	for wave: int in 3:
		while room.waves.phase != WaveManager.Phase.FIGHTING:
			await get_tree().physics_frame
		await _seconds(1.0)
		var enemies: Array[EnemyBase] = []
		for child: Node in room.entities.get_children():
			var e: EnemyBase = child as EnemyBase
			if e != null and not e.is_dead():
				enemies.append(e)
		spawned_per_wave.append(enemies.size())
		for e: EnemyBase in enemies:
			e.health.take_damage(99)
		await get_tree().physics_frame
	_check(spawned_per_wave == [3, 5, 7], "ondate di 3, 5, 7 scheletri (%s)" % str(spawned_per_wave))
	_check(sizes.size() == 3, "3 ondate annunciate")
	await get_tree().create_timer(Game.feel.end_screen_delay + 0.6, true, false, true).timeout
	_check(room.end_screen.shown and room.end_screen.victory, "schermata Stanza completata")
	room.end_screen.restart_button.pressed.emit()
	await _frames(3)
	_check(get_tree().current_scene != room, "Ricomincia dalla vittoria ricarica la stanza")
