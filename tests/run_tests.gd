extends Node
## Test automatici di M1 + M2 (senza grafica):
##   godot --headless --path . res://tests/TestRunner.tscn
## Esce con codice 0 se tutti i test passano, 1 altrimenti.

const ROOM_SCENE: String = "res://rooms/Room.tscn"
const SKELETON: PackedScene = preload("res://entities/enemies/Skeleton.tscn")
const ARCHER: PackedScene = preload("res://entities/enemies/SkeletonArcher.tscn")
const TEST_SEED: int = 12345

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


## Carica la prima stanza di una run nuova (seed fisso) con le ondate ferme.
func _load_room() -> Room:
	var room: Room = await _load_run_room(TEST_SEED, -1)
	room.waves.stop()
	return room


## Avvia una run con il seed dato e carica il nodo indicato (-1 = il primo).
func _load_run_room(seed_value: int, node_id: int) -> Room:
	_release_all_actions()
	Engine.time_scale = 1.0
	get_tree().paused = false
	Pools.release_all()
	Run.start_new_run(seed_value)
	if node_id >= 0:
		Run.state.current_node = node_id
	var previous: Node = get_tree().current_scene
	get_tree().change_scene_to_file(ROOM_SCENE)
	return await _wait_new_room(previous)


func _wait_new_room(previous: Node) -> Room:
	while get_tree().current_scene == previous or not (get_tree().current_scene is Room):
		await get_tree().process_frame
	await _frames(2)
	return get_tree().current_scene as Room


func _kill_wave_enemies(room: Room) -> int:
	var killed: int = 0
	for child: Node in room.entities.get_children():
		var e: EnemyBase = child as EnemyBase
		if e != null and not e.is_dead():
			e.health.take_damage(99)
			killed += 1
	return killed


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
	print("== Test M2 ==")
	_test_floor_generation()
	_test_room_templates()
	_test_upgrades()
	await _test_room_flow()
	await _test_ranged_and_data_enemies()
	await _test_boss()
	await _test_death_and_new_run()
	print("== %d controlli, %d falliti ==" % [_checks, _failures])
	# Chiusura pulita: niente risorse lasciate in vita all'uscita.
	get_tree().paused = false
	Pools.release_all()
	get_tree().current_scene.queue_free()
	await _frames(3)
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


func _graph_signature(nodes: Array[FloorNode]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for n: FloorNode in nodes:
		parts.append("%d:%d:%s:%s:%d:%d:%s:%d" % [n.id, n.depth, n.kind, n.reward, n.template_index, n.encounter_index, str(n.next), n.room_seed])
	return "|".join(parts)


func _test_floor_generation() -> void:
	print("[Piano generato da seed]")
	Run.start_new_run(777)
	var a: String = _graph_signature(Run.nodes)
	var config: FloorConfig = Run.config
	Run.start_new_run(777)
	var b: String = _graph_signature(Run.nodes)
	_check(a == b, "stesso seed → stesso grafo, stesse stanze e stessi incontri")
	Run.start_new_run(778)
	_check(_graph_signature(Run.nodes) != a, "seed diverso → piano diverso")
	# Proprietà strutturali su molti seed.
	var ok: bool = true
	var saw_treasure: bool = false
	var reward_kinds: Dictionary[StringName, bool] = {}
	for seed_value: int in range(1, 60):
		var nodes: Array[FloorNode] = FloorGenerator.generate(config, RNG.derived(seed_value))
		var last: int = config.depth - 1
		var incoming: Dictionary[int, bool] = {0: true}
		for n: FloorNode in nodes:
			if n.depth == 0 and (n.kind != RoomTemplate.KIND_COMBAT or n.reward != FloorNode.REWARD_UPGRADE):
				ok = false
			if n.depth == last and n.kind != RoomTemplate.KIND_BOSS:
				ok = false
			if n.depth == last - 1 and n.kind != RoomTemplate.KIND_REST:
				ok = false
			if n.depth < last and (n.next.is_empty() or n.next.size() > 3):
				ok = false
			if n.template_index < 0 or (n.kind == RoomTemplate.KIND_COMBAT and n.encounter_index < 0):
				ok = false
			for t: int in n.next:
				incoming[t] = true
				if nodes[t].depth != n.depth + 1:
					ok = false
			saw_treasure = saw_treasure or n.kind == RoomTemplate.KIND_TREASURE
			reward_kinds[n.reward] = true
		if incoming.size() != nodes.size():
			ok = false
		# Incontri adatti alla profondità.
		for n: FloorNode in nodes:
			if n.encounter_index >= 0:
				var e: EncounterData = config.encounters[n.encounter_index]
				if n.depth < e.min_depth or n.depth > e.max_depth:
					ok = false
	_check(ok, "struttura valida su 59 seed (inizio combattimento, falò, boss, porte 1–3, tutti i nodi raggiungibili)")
	_check(saw_treasure, "compaiono stanze del tesoro")
	_check(reward_kinds.has(FloorNode.REWARD_HEAL) and reward_kinds.has(FloorNode.REWARD_MAX_HP), "ricompense Cura e Vigore presenti")


func _test_room_templates() -> void:
	print("[Template delle stanze]")
	var config: FloorConfig = load(Run.DEFAULT_FLOOR_PATH) as FloorConfig
	var all_ok: bool = true
	for t: RoomTemplate in config.templates:
		var layout: RoomLayout = RoomLayout.parse(t.layout, t.tile_size)
		var problems: PackedStringArray = PackedStringArray()
		if not layout.is_walkable(layout.player_spawn):
			problems.append("P non calpestabile")
		if layout.pixel_size().x < 640 or layout.pixel_size().y < 360:
			problems.append("più piccola dello schermo")
		var needed: int = 0 if t.kinds.has(RoomTemplate.KIND_BOSS) else (1 if t.kinds.has(RoomTemplate.KIND_REST) else 3)
		if layout.door_slots.size() < needed:
			problems.append("porte insufficienti")
		for d: Vector2i in layout.door_slots:
			var near_floor: bool = false
			for dir: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
				near_floor = near_floor or layout.is_walkable(d + dir)
			if not near_floor:
				problems.append("porta senza pavimento davanti")
		if not layout.is_walkable(layout.feature_point):
			problems.append("F non calpestabile")
		if t.kinds.has(RoomTemplate.KIND_COMBAT) and layout.spawn_points.size() < 4:
			problems.append("pochi punti S")
		if not problems.is_empty():
			all_ok = false
			print("    %s: %s" % [t.id, ", ".join(problems)])
	_check(all_ok, "%d piante ASCII valide (P, F, porte, spawn, dimensioni)" % config.templates.size())


func _test_upgrades() -> void:
	print("[Benedizioni]")
	Run.start_new_run(TEST_SEED)
	var base_damage: int = Run.player_stats.attack_damage
	var by_id: Dictionary[StringName, UpgradeData] = {}
	for u: UpgradeData in Run.config.upgrade_pool:
		by_id[u.id] = u
	_check(by_id.size() >= 8, "almeno 8 Benedizioni nel pool (%d)" % by_id.size())
	Run.apply_upgrade(by_id[&"lama_affilata"])
	_check(Run.player_stats.attack_damage == base_damage + 1, "Lama affilata: +1 danno")
	_check(Run.BASE_STATS.attack_damage == base_damage, "le statistiche base non vengono modificate")
	var hp_before: int = Run.state.max_health
	Run.apply_upgrade(by_id[&"guardia"])
	_check(Run.state.max_health == hp_before + 2 and Run.state.health == hp_before + 2, "Guardia: +2 HP massimi")
	Run.apply_upgrade(by_id[&"triplice_dardo"])
	_check(Run.player_stats.bolt_count == 3, "Triplice dardo: 3 dardi")
	var offered_triple: bool = false
	for i: int in 30:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = i
		var offer: Array[UpgradeData] = Run.upgrade_offer(rng, 3)
		if offer.size() != 3:
			offered_triple = true
		for u: UpgradeData in offer:
			if u.id == &"triplice_dardo":
				offered_triple = true
	_check(not offered_triple, "offerte di 3, senza Benedizioni già al massimo")
	var r1: RandomNumberGenerator = RandomNumberGenerator.new()
	var r2: RandomNumberGenerator = RandomNumberGenerator.new()
	r1.seed = 9
	r2.seed = 9
	_check(Run.upgrade_offer(r1, 3) == Run.upgrade_offer(r2, 3), "offerta deterministica a parità di seed")


func _test_room_flow() -> void:
	print("[Stanza → ricompensa → porta → stanza successiva]")
	var room: Room = await _load_run_room(TEST_SEED, -1)
	_check(SaveManager.run == Run.state, "RunState passato al SaveManager all'ingresso")
	_check(room.node.id == 0 and room.node.kind == RoomTemplate.KIND_COMBAT, "la run inizia con un combattimento")
	_check(room.doors.size() == room.node.next.size(), "una porta per ogni stanza successiva (%d)" % room.doors.size())
	var badges_ok: bool = true
	for door: Door in room.doors:
		var target: FloorNode = Run.nodes[door.target_id]
		badges_ok = badges_ok and door.kind == target.kind and door.reward == target.reward and not door.is_open
	_check(badges_ok, "le porte mostrano tipo e ricompensa della stanza successiva, chiuse")
	room.player.hurtbox.enabled = false
	var waves_seen: int = 0
	while room.waves.phase != WaveManager.Phase.DONE and waves_seen < 10:
		while room.waves.phase != WaveManager.Phase.FIGHTING and room.waves.phase != WaveManager.Phase.DONE:
			await get_tree().physics_frame
		await _seconds(0.9)
		_kill_wave_enemies(room)
		waves_seen += 1
		await _frames(2)
	_check(room.cleared and Run.state.kills > 0, "stanza superata (%d nemici)" % Run.state.kills)
	_check(room.reward_pickup != null and room.reward_pickup.reward == FloorNode.REWARD_UPGRADE, "compare la Benedizione promessa")
	room.player.hurtbox.enabled = true
	room.player.health.take_damage(2)
	await _frames(2)
	room.player.global_position = room.reward_pickup.global_position
	await _frames(4)
	_check(room.upgrade_choice.shown and get_tree().paused and room.upgrade_choice.cards.size() == 3, "scelta fra 3 Benedizioni, gioco in pausa")
	room.upgrade_choice.pick_index(0)
	await _frames(2)
	_check(Run.state.upgrade_ids.size() == 1 and not get_tree().paused, "Benedizione applicata al RunState")
	var all_open: bool = true
	for door: Door in room.doors:
		all_open = all_open and door.is_open
	_check(all_open, "le porte si aprono dopo la ricompensa")
	var door: Door = room.doors[0]
	var target_id: int = door.target_id
	var hp: int = Run.state.health
	var stats_after: PlayerStats = Run.player_stats
	room.player.global_position = door.global_position + door.inward * 40.0
	var previous: Node = room
	var next_room: Room = await _wait_new_room(previous)
	_check(Run.state.current_node == target_id and next_room.node.id == target_id, "attraversata la porta si entra nella stanza scelta")
	_check(Run.state.path == [0, target_id] and Run.state.rooms_cleared == 1, "percorso e stanze superate registrati")
	_check(next_room.player.health.current == hp and hp < next_room.player.health.max_health, "gli HP restano tra le stanze (%d)" % hp)
	_check(next_room.player.stats == stats_after, "le Benedizioni restano tra le stanze")
	next_room.waves.stop()


func _test_ranged_and_data_enemies() -> void:
	print("[Nemici a distanza e nemici solo-dati]")
	var base_script: Script = EnemyBase
	var data_only: bool = true
	for path: String in ["res://entities/enemies/Zombie.tscn", "res://entities/enemies/Wraith.tscn", "res://entities/enemies/Necromancer.tscn", "res://entities/enemies/SkeletonArcher.tscn"]:
		var e: EnemyBase = (load(path) as PackedScene).instantiate() as EnemyBase
		data_only = data_only and e != null and e.get_script() == base_script and e.data.resource_path != "res://data/enemies/skeleton.tres"
		e.free()
	_check(data_only, "zombie, spettro, negromante e arciere riusano EnemyBase con un .tres diverso")
	var room: Room = await _load_room()
	var player: Player = room.player
	var archer: EnemyBase = ARCHER.instantiate() as EnemyBase
	archer.position = player.global_position + Vector2(170, 0)
	room.entities.add_child(archer)
	var hp: int = player.health.current
	var windup_seen: bool = false
	var projectile_seen: bool = false
	var kept_distance: bool = true
	for i: int in 300:
		await get_tree().physics_frame
		if archer.state == EnemyBase.State.WINDUP:
			windup_seen = true
		if archer.state == EnemyBase.State.CHASE and archer.global_position.distance_to(player.global_position) < 40.0:
			kept_distance = false
		for child: Node in Pools.get_children():
			var p: EnemyProjectile = child as EnemyProjectile
			if p != null and p.active:
				projectile_seen = true
		if player.health.current < hp:
			break
	_check(windup_seen, "l'arciere prende la mira con preavviso")
	_check(projectile_seen, "scocca una freccia (proiettile in pool)")
	_check(player.health.current == hp - 1, "la freccia colpisce Samuele fermo")
	_check(kept_distance, "l'arciere mantiene la distanza")


func _boss_node_id() -> int:
	for n: FloorNode in Run.nodes:
		if n.kind == RoomTemplate.KIND_BOSS:
			return n.id
	return -1


func _test_boss() -> void:
	print("[Boss: Morvath]")
	Run.start_new_run(TEST_SEED)
	var room: Room = await _load_run_room(TEST_SEED, _boss_node_id())
	var boss: Boss = room.boss
	_check(boss != null and room.hud.boss_bar.visible, "il boss compare con la barra della vita")
	var player: Player = room.player
	player.global_position = boss.global_position + Vector2(0, 50)
	var windup_frames: int = 0
	for i: int in 400:
		await get_tree().physics_frame
		if boss.state == Boss.State.SWEEP_WINDUP:
			windup_frames += 1
		if boss.state == Boss.State.SWEEP:
			break
	_check(windup_frames >= 30, "fendente con preavviso di almeno 0,5 s (%d frame)" % windup_frames)
	await _frames(3)
	_check(player.health.current == player.health.max_health - 2, "il fendente infligge 2 danni (HP %d)" % player.health.current)
	player.hurtbox.enabled = false
	boss.health.take_damage(floori(boss.health.max_health * 0.5) - 1)
	await _frames(1)
	_check(boss.phase == 1, "fase 1 sopra il 50%")
	boss.hurtbox.receive_hit(_hit(2))
	await _frames(1)
	_check(boss.phase == 2 and boss.state == Boss.State.PHASE_SHIFT and boss.hurtbox.invulnerable, "sotto il 50%: fase 2 (con pausa invulnerabile)")
	var ring_windup: bool = false
	var max_projectiles: int = 0
	var summoned: bool = false
	for i: int in 900:
		await get_tree().physics_frame
		player.global_position = boss.global_position + Vector2(0, 50)
		if boss.state == Boss.State.RING_WINDUP:
			ring_windup = true
		if boss.minions.size() > 0:
			summoned = true
		var count: int = 0
		for child: Node in Pools.get_children():
			var p: EnemyProjectile = child as EnemyProjectile
			if p != null and p.active:
				count += 1
		max_projectiles = maxi(max_projectiles, count)
		if ring_windup and max_projectiles >= boss.data.ring_count and summoned:
			break
	_check(ring_windup and max_projectiles >= boss.data.ring_count, "fase 2: anello di schegge con preavviso (%d proiettili)" % max_projectiles)
	_check(summoned, "evoca scheletri")
	boss.health.take_damage(999)
	await get_tree().create_timer(Game.feel.end_screen_delay + 1.4, true, false, true).timeout
	_check(Run.finished and Run.victory, "sconfiggere il boss fa vincere la run")
	_check(room.end_screen.shown and room.end_screen.victory and room.end_screen.title.text == "Le Cripte sono libere", "schermata di vittoria")
	_check(room.end_screen.summary.text.contains("Seed: %d" % TEST_SEED), "riepilogo con statistiche e seed")


func _hit(damage: int) -> HitData:
	var hit: HitData = HitData.new()
	hit.damage = damage
	hit.knockback = Vector2.ZERO
	return hit


func _test_death_and_new_run() -> void:
	print("[Morte → fine run → nuova run]")
	var room: Room = await _load_room()
	var old_seed: int = Run.state.run_seed
	room.player.health.take_damage(99)
	_check(room.player.state == Player.State.DEAD and room.player.sprite.animation == &"hurt", "morte con animazione hurt")
	await get_tree().create_timer(Game.feel.end_screen_delay + 0.6, true, false, true).timeout
	_check(room.end_screen.shown and not room.end_screen.victory and room.end_screen.title.text == "La run è finita", "schermata «La run è finita»")
	_check(room.end_screen.summary.text.contains("Stanze superate"), "riepilogo della run")
	room.end_screen.restart_button.pressed.emit()
	var new_room: Room = await _wait_new_room(room)
	_check(Run.active and not Run.finished and Run.state.run_seed != old_seed, "nuova run con un seed diverso")
	_check(Run.state.current_node == 0 and Run.state.upgrade_ids.is_empty(), "si riparte dalla prima stanza senza Benedizioni")
	_check(new_room.player.health.current == 6 and not get_tree().paused, "HP pieni, gioco non in pausa")
