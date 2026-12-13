extends Node
## Test automatici di M1 + M2 + M3 + M4 (senza grafica):
##   godot --headless --path . res://tests/TestRunner.tscn
## Esce con codice 0 se tutti i test passano, 1 altrimenti.

const ROOM_SCENE: String = "res://rooms/Room.tscn"
const SKELETON: PackedScene = preload("res://entities/enemies/Skeleton.tscn")
const ARCHER: PackedScene = preload("res://entities/enemies/SkeletonArcher.tscn")
const HUB_SCENE: String = "res://hub/Hub.tscn"
const TEST_SEED: int = 12345
## Salvataggi dei test, separati da quelli veri.
const TEST_META_PATH: String = "user://test_meta.json"
const TEST_RUN_PATH: String = "user://test_run.json"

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
	SaveManager.meta_path = TEST_META_PATH
	SaveManager.run_path = TEST_RUN_PATH
	SaveManager.reset_all()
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
func _load_run_room(seed_value: int, node_id: int, floor_config: FloorConfig = null) -> Room:
	_release_all_actions()
	Engine.time_scale = 1.0
	get_tree().paused = false
	Pools.release_all()
	Run.start_new_run(seed_value, floor_config)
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
	print("== Test M3 ==")
	_test_save_files()
	_test_meta_shop()
	await _test_currency()
	await _test_classes()
	await _test_resume()
	await _test_hub()
	print("== Test M4 ==")
	await _test_campaign()
	await _test_status_effects()
	_test_relic_catalog()
	await _test_relics()
	await _test_new_enemies()
	await _test_new_bosses()
	await _test_final_victory()
	SaveManager.reset_all()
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
	var config: FloorConfig = load("res://data/floors/crypts.tres") as FloorConfig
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
	_check(Run.class_data.stats.attack_damage == base_damage, "le statistiche base non vengono modificate")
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
	# Campagna di un solo bioma: battere Morvath vince la run.
	var crypts: FloorConfig = load("res://data/floors/crypts.tres") as FloorConfig
	Run.start_new_run(TEST_SEED, crypts)
	var room: Room = await _load_run_room(TEST_SEED, _boss_node_id(), crypts)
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


# --- M3 -------------------------------------------------------------------------

func _class(id: StringName) -> ClassData:
	return Meta.catalog.class_by_id(id)


## Sceglie una classe (sbloccandola gratis) per le run successive.
func _use_class(id: StringName) -> void:
	if not SaveManager.meta.unlocks.has(String(id)):
		SaveManager.meta.unlocks.append(String(id))
	SaveManager.meta.selected_class = String(id)


func _test_save_files() -> void:
	print("[Salvataggi su disco]")
	SaveManager.reset_all()
	var meta: MetaState = SaveManager.meta
	meta.currency = 123
	meta.unlocks.append("mago")
	meta.selected_class = "mago"
	meta.meta_levels["vigore"] = 2
	meta.total_runs = 4
	SaveManager.save_meta()
	_check(FileAccess.file_exists(TEST_META_PATH), "MetaState scritto su disco")
	SaveManager.meta = MetaState.new()
	SaveManager.load_meta()
	var loaded: MetaState = SaveManager.meta
	_check(loaded.currency == 123 and loaded.unlocks == ["mago"] and loaded.selected_class == "mago" and loaded.level_of(&"vigore") == 2 and loaded.total_runs == 4, "MetaState ricaricato identico")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_META_PATH))
	var as_dict: Dictionary = parsed
	var version: float = as_dict.get("save_version", 0)
	_check(roundi(version) == SaveManager.SAVE_VERSION, "salvataggio versionato (save_version)")

	var state: RunState = RunState.new()
	state.run_seed = 9007199254740993 # oltre la precisione dei float JSON
	state.rng_state = -1234567890123456789
	state.class_id = "ranger"
	state.health = 3
	state.max_health = 8
	state.current_node = 4
	state.path = [0, 2, 4]
	state.upgrade_ids = ["guardia", "passo_vento"]
	state.currency = 17
	state.room_cleared = true
	SaveManager.run = state
	SaveManager.save_run()
	var reloaded: RunState = SaveManager.load_run()
	state.rng_state = RNG.get_state() # save_run registra lo stato attuale dell'RNG
	_check(reloaded != null and reloaded.run_seed == 9007199254740993 and reloaded.rng_state == state.rng_state, "seed e stato RNG a 64 bit conservati")
	_check(reloaded != null and reloaded.class_id == "ranger" and reloaded.path == [0, 2, 4] and reloaded.upgrade_ids == ["guardia", "passo_vento"] and reloaded.currency == 17 and reloaded.room_cleared, "RunState ricaricato identico")

	# File rovinati: il gioco non si blocca, il file finisce in .bak.
	var f: FileAccess = FileAccess.open(TEST_RUN_PATH, FileAccess.WRITE)
	f.store_string("{ questo non è json")
	f.close()
	_check(SaveManager.load_run() == null and not FileAccess.file_exists(TEST_RUN_PATH) and FileAccess.file_exists(TEST_RUN_PATH + ".bak"), "run corrotta ignorata e messa da parte (.bak)")
	f = FileAccess.open(TEST_META_PATH, FileAccess.WRITE)
	f.store_string("[1, 2")
	f.close()
	SaveManager.load_meta()
	_check(SaveManager.meta.currency == 0 and FileAccess.file_exists(TEST_META_PATH + ".bak"), "MetaState corrotto: si riparte da zero")
	SaveManager.reset_all()


func _test_meta_shop() -> void:
	print("[Braci, negozio e sblocchi]")
	SaveManager.reset_all()
	_check(Meta.selected_class().id == &"guerriero", "al primo avvio la classe è il Guerriero")
	_check(Meta.catalog.classes.size() == 3 and Meta.catalog.upgrades.size() >= 6, "3 classi e %d potenziamenti permanenti" % Meta.catalog.upgrades.size())
	var vigore: MetaUpgradeData = Meta.catalog.upgrade_by_id(&"vigore")
	_check(not Meta.buy(vigore), "senza Braci non si compra")
	SaveManager.meta.currency = 100
	_check(Meta.buy(vigore) and Meta.currency() == 80 and Meta.level_of(vigore) == 1, "Vigore livello 1 per 20 Braci")
	var on_disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_META_PATH))
	var disk: Dictionary = on_disk
	var disk_currency: float = disk.get("currency", -1)
	_check(roundi(disk_currency) == 80, "acquisto salvato subito su disco")
	Run.start_new_run(TEST_SEED)
	_check(Run.player_stats.max_health == _class(&"guerriero").stats.max_health + 1 and Run.state.max_health == Run.player_stats.max_health, "il potenziamento permanente vale nella run (+1 HP)")
	var mago: ClassData = _class(&"mago")
	_check(not Meta.select_class(mago), "una classe bloccata non si può scegliere")
	SaveManager.meta.currency = mago.unlock_cost - 1
	_check(not Meta.unlock_class(mago), "sblocco negato con Braci insufficienti")
	SaveManager.meta.currency = 200
	_check(Meta.unlock_class(mago) and Meta.selected_class() == mago and Meta.currency() == 200 - mago.unlock_cost, "Mago sbloccato e scelto")
	_check(Meta.select_class(_class(&"guerriero")) and Meta.selected_class().id == &"guerriero", "si torna al Guerriero")
	var max_level: int = vigore.max_level()
	SaveManager.meta.currency = 9999
	while Meta.buy(vigore):
		pass
	_check(Meta.level_of(vigore) == max_level and Meta.next_cost(vigore) == -1, "il potenziamento si ferma al livello massimo (%d)" % max_level)
	SaveManager.reset_all()


func _test_currency() -> void:
	print("[Braci nella run]")
	SaveManager.reset_all()
	var room: Room = await _load_room()
	room.player.hurtbox.enabled = false
	var enemy: EnemyBase = await _spawn_skeleton(room, room.player.global_position + Vector2(80, 0))
	enemy.died.connect(func(e: EnemyBase) -> void: Run.record_kill(e))
	enemy.health.take_damage(99)
	await _frames(2)
	_check(Run.state.currency == enemy.data.currency_reward and room.hud.currency.amount == Run.state.currency, "un nemico lascia %d Braci, mostrate nell'HUD" % enemy.data.currency_reward)
	var before: int = Run.state.currency
	Run.mark_room_cleared()
	_check(Run.state.currency == before + Run.config.currency_per_room, "bonus per la stanza superata")
	var earned: int = Run.state.currency
	room.player.hurtbox.enabled = true
	room.player.health.take_damage(99)
	await get_tree().create_timer(Game.feel.end_screen_delay + 0.6, true, false, true).timeout
	_check(Meta.currency() == earned and SaveManager.meta.total_runs == 1, "a fine run le Braci vengono depositate (%d)" % earned)
	_check(room.end_screen.summary.text.contains("Braci guadagnate: %d" % earned), "il riepilogo mostra le Braci guadagnate")
	_check(not FileAccess.file_exists(TEST_RUN_PATH), "a fine run il salvataggio della run viene cancellato")
	get_tree().paused = false


## Proiettili di Samuele attivi in pool.
func _player_bolts() -> Array[MagicBolt]:
	var result: Array[MagicBolt] = []
	for child: Node in Pools.get_children():
		var bolt: MagicBolt = child as MagicBolt
		if bolt != null and bolt.active:
			result.append(bolt)
	return result


func _test_classes() -> void:
	print("[Classi]")
	SaveManager.reset_all()
	# Guerriero: fendente come in M1.
	var room: Room = await _load_room()
	_check(room.player.sprite.visual == _class(&"guerriero").visual and not room.player.is_ranged(), "Guerriero: sprite con spada e attacco a fendente")

	for id: StringName in [&"mago", &"ranger"]:
		_use_class(id)
		var class_data: ClassData = _class(id)
		room = await _load_room()
		var player: Player = room.player
		_check(Run.class_data == class_data and Run.state.class_id == String(id) and player.sprite.visual == class_data.visual, "%s: classe e sprite applicati alla run" % class_data.display_name)
		player.facing = Vector2.RIGHT
		var enemy: EnemyBase = await _spawn_skeleton(room, player.global_position + Vector2(110, 0))
		var hp: int = enemy.health.current
		await _tap(&"attack")
		_check(player.state == Player.State.ATTACK and String(player.sprite.animation).begins_with(String(class_data.stats.primary_animation)), "%s: animazione dell'attacco base (%s)" % [class_data.display_name, player.sprite.animation])
		var shot_seen: bool = false
		for i: int in 40:
			await get_tree().physics_frame
			for bolt: MagicBolt in _player_bolts():
				if bolt.look == class_data.stats.shot_look:
					shot_seen = true
			if enemy.health.current < hp:
				break
		_check(shot_seen, "%s: l'attacco base è un proiettile" % class_data.display_name)
		_check(enemy.health.current == hp - class_data.stats.attack_damage, "%s: il colpo a distanza ferisce lo scheletro a 110 px" % class_data.display_name)
		await _seconds(0.6)
		var before: int = _player_bolts().size()
		await _tap(&"cast")
		await _seconds(class_data.stats.cast_release_time + 0.03)
		_check(_player_bolts().size() - before >= class_data.stats.bolt_count, "%s: l'abilità speciale lancia %d colpi" % [class_data.display_name, class_data.stats.bolt_count])
		# Le Benedizioni proposte rispettano la classe.
		var wrong: bool = false
		for seed_value: int in 40:
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = seed_value
			for u: UpgradeData in Run.upgrade_offer(rng, 3):
				wrong = wrong or not u.allowed_for(id)
		_check(not wrong, "%s: nessuna Benedizione da Guerriero nelle offerte" % class_data.display_name)
	SaveManager.reset_all()


func _test_resume() -> void:
	print("[Ripresa della run]")
	SaveManager.reset_all()
	_use_class(&"ranger")
	var room: Room = await _load_run_room(TEST_SEED, -1)
	room.waves.stop()
	var path_node: int = Run.state.current_node
	_check(FileAccess.file_exists(TEST_RUN_PATH), "RunState salvato all'ingresso della stanza")
	var guardia: UpgradeData = null
	for u: UpgradeData in Run.config.upgrade_pool:
		if u.id == &"guardia":
			guardia = u
	Run.apply_upgrade(guardia)
	room.player.apply_stats(Run.player_stats)
	Run.add_currency(11)
	Run.set_health(3)
	Run.mark_reward_taken()
	var expected_max: int = Run.state.max_health
	var expected_stats: int = Run.player_stats.max_health
	# Simula la chiusura dell'app: si torna al Rifugio, poi si riprende dal disco.
	SaveManager.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	Run.active = false
	var saved: RunState = SaveManager.load_run()
	_check(saved != null and saved.class_id == "ranger" and saved.room_cleared and saved.currency == 11, "run in sospeso su disco")
	_check(Run.resume(saved), "run ripresa")
	_check(Run.class_data.id == &"ranger" and Run.state.current_node == path_node and Run.state.health == 3 and Run.state.max_health == expected_max, "stessa classe, stanza e HP")
	_check(Run.upgrades.size() == 1 and Run.player_stats.max_health == expected_stats and Run.state.currency == 11, "Benedizioni e Braci ripristinate")
	var previous: Node = get_tree().current_scene
	Game.change_room()
	var resumed: Room = await _wait_new_room(previous)
	var all_open: bool = not resumed.doors.is_empty()
	for door: Door in resumed.doors:
		all_open = all_open and door.is_open
	var enemies: int = 0
	for child: Node in resumed.entities.get_children():
		if child is EnemyBase:
			enemies += 1
	_check(resumed.cleared and all_open and enemies == 0 and resumed.reward_pickup == null, "stanza già superata: porte aperte, niente nemici né nuova ricompensa")
	_check(resumed.player.health.current == 3 and resumed.player.sprite.visual == _class(&"ranger").visual, "Samuele riprende con i suoi HP e il suo equipaggiamento")

	# Run salvata in una stanza non ancora superata: ricomincia la stanza.
	Run.state.room_cleared = false
	SaveManager.save_run()
	Run.active = false
	_check(Run.resume(SaveManager.load_run()), "ripresa di una stanza non superata")
	previous = get_tree().current_scene
	Game.change_room()
	resumed = await _wait_new_room(previous)
	_check(not resumed.cleared and resumed.waves.phase != WaveManager.Phase.DONE, "la stanza non superata si rigioca")
	resumed.waves.stop()
	SaveManager.reset_all()


func _wait_hub(previous: Node) -> Hub:
	while get_tree().current_scene == previous or not (get_tree().current_scene is Hub):
		await get_tree().process_frame
	await _frames(2)
	return get_tree().current_scene as Hub


func _test_hub() -> void:
	print("[Rifugio]")
	SaveManager.reset_all()
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene")
	_check(main_scene == HUB_SCENE, "il gioco si apre nel Rifugio")
	SaveManager.meta.currency = 150
	SaveManager.save_meta()
	var previous: Node = get_tree().current_scene
	Game.go_to_hub()
	var hub: Hub = await _wait_hub(previous)
	_check(hub.stations.size() == 2 and hub.portal != null and hub.portal.is_open, "Altare, Rastrelliera e Varco presenti")
	_check(hub.ui.currency.amount == 150 and hub.ui.class_label.text.contains("Guerriero"), "in alto Braci e classe scelta")
	var altar: HubStation = hub.stations[0]
	hub.player.global_position = altar.global_position + Vector2(0, 10)
	await _frames(4)
	_check(hub.ui.current_panel == HubUi.PANEL_SHOP and get_tree().paused, "avvicinandosi all'Altare si apre il negozio (gioco in pausa)")
	hub.ui.press("buy_vigore")
	_check(Meta.level_of(Meta.catalog.upgrade_by_id(&"vigore")) == 1 and hub.ui.currency.amount == 130, "acquisto dal negozio")
	_check(hub.player.stats.max_health == _class(&"guerriero").stats.max_health + 1, "il potenziamento vale subito anche nel Rifugio")
	hub.ui.press("close")
	_check(not hub.ui.is_open() and not get_tree().paused, "pannello chiuso, si torna a camminare")
	hub.player.global_position = hub.layout.cell_center(hub.layout.player_spawn)
	await _frames(3)
	var rack: HubStation = hub.stations[1]
	hub.player.global_position = rack.global_position + Vector2(0, 10)
	await _frames(4)
	_check(hub.ui.current_panel == HubUi.PANEL_CLASSES and hub.ui.buttons.size() == 4, "la Rastrelliera mostra le 3 classi")
	hub.ui.press("class_mago")
	_check(Meta.selected_class().id == &"mago" and Meta.currency() == 130 - _class(&"mago").unlock_cost, "Mago sbloccato con le Braci")
	_check(hub.player.sprite.visual == _class(&"mago").visual and hub.player.stats.primary_mode == PlayerStats.PrimaryMode.SHOT, "Samuele cambia aspetto e armi")
	hub.ui.press("close")
	hub.open_panel(HubUi.PANEL_PORTAL)
	_check(hub.ui.buttons.has("start") and not hub.ui.buttons.has("resume"), "il Varco propone una nuova run")
	hub.ui.press("start")
	var room: Room = await _wait_new_room(hub)
	_check(Run.active and Run.class_data.id == &"mago" and room.player.stats.max_health == _class(&"mago").stats.max_health + 1, "la run parte con la classe scelta e i potenziamenti")
	room.waves.stop()
	# Torna al Rifugio dal menu di pausa: la run resta in sospeso e si può riprendere.
	room.pause_menu.restart_button.pressed.emit()
	hub = await _wait_hub(room)
	_check(SaveManager.has_saved_run(), "tornando al Rifugio la run resta salvata")
	hub.open_panel(HubUi.PANEL_PORTAL)
	_check(hub.ui.buttons.has("resume") and hub.ui.buttons.has("abandon"), "il Varco propone di riprendere o abbandonare")
	hub.ui.press("abandon")
	_check(not SaveManager.has_saved_run() and SaveManager.meta.total_runs == 1 and hub.ui.buttons.has("start"), "run abbandonata")
	hub.ui.press("close")
	await _frames(2)


# --- M4 -------------------------------------------------------------------------

func _test_campaign() -> void:
	print("[Campagna a 5 biomi]")
	SaveManager.reset_all()
	Run.start_new_run(TEST_SEED)
	_check(Run.biome_count() == 5 and Run.state.floor_index == 0 and Run.config.resource_path.ends_with("crypts.tres"), "la run inizia nelle Cripte, 5 biomi in tutto")
	var names: Dictionary[String, bool] = {}
	var themes_ok: bool = true
	for f: FloorConfig in Run.campaign.floors:
		names[f.biome_name] = true
		themes_ok = themes_ok and f.tile_theme != null and f.boss_scene != null and not f.encounters.is_empty()
	_check(names.size() == 5 and themes_ok, "ogni bioma ha nome, grafica, incontri e boss")
	var room: Room = await _load_run_room(TEST_SEED, _boss_node_id())
	room.player.hurtbox.enabled = false
	room.player.health.take_damage(4)
	await _frames(2)
	var hp_before: int = Run.state.health
	room.boss.health.take_damage(999)
	await get_tree().create_timer(2.4, true, false, true).timeout
	_check(not Run.finished and room.passage != null and not room.end_screen.shown, "battuto il boss (non finale) compare il Passaggio, la run continua")
	_check(room.reward_pickup != null and room.reward_pickup.reward == FloorNode.REWARD_RELIC, "il boss lascia una reliquia")
	_check(Run.state.room_cleared and SaveManager.load_run().room_cleared, "il bioma superato è salvato")
	var crypts_graph: String = _graph_signature(Run.nodes)
	room.player.global_position = room.passage.global_position
	var next_room: Room = await _wait_new_room(room)
	_check(Run.state.floor_index == 1 and Run.config.resource_path.ends_with("forest.tres") and next_room.node.id == 0, "attraversato il Passaggio si entra nel Bosco di Ombrafonda")
	var healed: int = mini(Run.state.max_health, hp_before + ceili(float(Run.state.max_health) * Run.campaign.heal_between_biomes))
	_check(Run.state.health == healed and next_room.player.health.current == healed, "il Passaggio cura metà della salute (%d)" % healed)
	_check(_graph_signature(Run.nodes) != crypts_graph, "il nuovo bioma ha un piano diverso")
	_check(next_room.hud.wave_label.text.begins_with(Run.config.biome_name), "l'HUD mostra il bioma")
	next_room.waves.stop()
	# Ripresa nel secondo bioma.
	var forest_graph: String = _graph_signature(Run.nodes)
	SaveManager.save_run()
	Run.active = false
	var saved: RunState = SaveManager.load_run()
	_check(saved.floor_index == 1 and Run.resume(saved) and Run.config.resource_path.ends_with("forest.tres") and _graph_signature(Run.nodes) == forest_graph, "la ripresa rigenera lo stesso piano del bioma corrente")
	Run.state.floor_index = Run.biome_count() - 1
	_check(Run.is_last_biome(), "l'ultimo bioma è quello della vittoria")
	SaveManager.reset_all()


func _status(id: String) -> StatusData:
	return load("res://data/status/%s.tres" % id) as StatusData


func _relic(id: StringName) -> RelicData:
	return Relics.catalog.relic_by_id(id)


## Colpo di Samuele (fa scattare gli effetti "a colpo").
func _player_hit(room: Room, damage: int) -> HitData:
	var hit: HitData = _hit(damage)
	hit.source = room.player
	return hit


func _test_status_effects() -> void:
	print("[Stati alterati]")
	SaveManager.reset_all()
	var room: Room = await _load_room()
	room.player.hurtbox.enabled = false
	var center: Vector2 = room.feature_position()
	var burning: EnemyBase = await _spawn_skeleton(room, center + Vector2(60, 0))
	var hp: int = burning.health.current
	burning.status.apply(_status("fuoco"))
	_check(burning.status.has_status(&"fuoco") and burning.sprite.modulate != Color.WHITE, "fuoco applicato: il nemico è tinto")
	await _seconds(1.1)
	_check(burning.health.current == hp - 1, "il fuoco brucia a intervalli")
	await _seconds(2.2)
	_check(not burning.status.has_status(&"fuoco") and burning.sprite.modulate.r >= 0.99, "lo stato scade e la tinta sparisce")
	var poisoned: EnemyBase = await _spawn_skeleton(room, center + Vector2(-60, 0))
	for i: int in 5:
		poisoned.status.apply(_status("veleno"))
	_check(poisoned.status.stacks_of(&"veleno") == 3, "il veleno si cumula fino a 3")
	await _seconds(1.3)
	_check(poisoned.is_dead(), "3 cumuli di veleno uccidono uno scheletro (3 HP)")
	var frozen: EnemyBase = await _spawn_skeleton(room, center + Vector2(0, 60))
	frozen.status.apply(_status("gelo"))
	_check(is_equal_approx(frozen.status.speed_multiplier(), 0.5), "il gelo dimezza la velocità")
	frozen.status.apply(_status("fulmine"))
	var frozen_time: float = frozen._state_time
	await _seconds(0.3)
	_check(frozen.status.is_stunned() and frozen.status.speed_multiplier() == 0.0 and frozen._state_time == frozen_time, "la scossa stordisce: il nemico si ferma")
	await _seconds(0.6)
	_check(not frozen.status.is_stunned(), "lo stordimento finisce")
	var hit: HitData = _hit(1)
	hit.status = _status("veleno")
	frozen.hurtbox.receive_hit(hit)
	_check(frozen.status.has_status(&"veleno"), "un colpo può portare uno stato alterato")
	room.waves.stop()


func _test_relic_catalog() -> void:
	print("[Catalogo delle reliquie]")
	var catalog: RelicCatalog = Relics.catalog
	var ids: Dictionary[StringName, bool] = {}
	var valid: bool = true
	var with_effects: int = 0
	for r: RelicData in catalog.relics:
		ids[r.id] = true
		valid = valid and r.title != "" and r.description != "" and (not r.effects.is_empty() or not r.modifiers.is_empty())
		valid = valid and PixelIcons.PATTERNS.has(r.icon)
		if not r.effects.is_empty():
			with_effects += 1
		for e: RelicEffect in r.effects:
			if e.action == RelicEffect.Action.STATUS:
				valid = valid and e.status != null
	_check(catalog.relics.size() == 30 and ids.size() == 30, "30 reliquie con id diversi")
	_check(valid, "ogni reliquia ha titolo, descrizione, icona ed effetti o modificatori")
	_check(with_effects >= 20, "%d reliquie hanno effetti a innesco" % with_effects)
	var tags_ok: bool = catalog.synergies.size() == 6
	for s: SynergyData in catalog.synergies:
		var n: int = 0
		for r: RelicData in catalog.relics:
			if r.tags.has(s.tag):
				n += 1
		tags_ok = tags_ok and n >= s.required and n == 3
	_check(tags_ok, "6 sinergie, 3 reliquie per etichetta")


func _test_relics() -> void:
	print("[Reliquie e sinergie]")
	SaveManager.reset_all()
	Run.start_new_run(TEST_SEED)
	var speed: float = Run.player_stats.move_speed
	Run.add_relic(_relic(&"stivali_alati"))
	_check(Run.player_stats.move_speed > speed and Run.has_relic(_relic(&"stivali_alati")), "Stivali alati: più veloce")
	var max_hp: int = Run.state.max_health
	Run.add_relic(_relic(&"ampolla_di_vita"))
	_check(Run.state.max_health == max_hp + 2 and Run.state.health == max_hp + 2, "Ampolla di vita: +2 cuori")
	Run.state.health = 1
	Run.add_relic(_relic(&"patto_di_sangue"))
	_check(Run.state.max_health == max_hp + 1 and Run.state.health == 1 and Run.player_stats.attack_damage == Run.class_data.stats.attack_damage + 1, "Patto di sangue: +1 danno, -1 cuore (senza mai uccidere)")
	var activated: Array[SynergyData] = []
	var on_synergy: Callable = func(s: SynergyData) -> void: activated.append(s)
	Run.synergy_activated.connect(on_synergy)
	var cast_damage: int = Run.player_stats.cast_damage
	Run.add_relic(_relic(&"brace_eterna"))
	_check(Run.synergies.is_empty(), "una sola reliquia di Fuoco non basta")
	Run.add_relic(_relic(&"cuore_di_magma"))
	Run.synergy_activated.disconnect(on_synergy)
	_check(activated.size() == 1 and activated[0].id == &"incendio" and Run.synergies.size() == 1, "due reliquie di Fuoco attivano la sinergia Incendio")
	_check(Run.player_stats.cast_damage == cast_damage + 1, "Incendio: +1 danno all'abilità speciale")
	var offer_ok: bool = true
	for i: int in 20:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = i
		var offer: Array[RelicData] = Run.relic_offer(rng, 3)
		offer_ok = offer_ok and offer.size() == 3
		for r: RelicData in offer:
			offer_ok = offer_ok and not Run.has_relic(r)
	_check(offer_ok, "le offerte non ripropongono reliquie già possedute")
	# Salvataggio e ripresa conservano reliquie e sinergie.
	SaveManager.save_run()
	Run.active = false
	var saved: RunState = SaveManager.load_run()
	_check(Run.resume(saved) and Run.relics.size() == 5 and Run.synergies.size() == 1 and Run.player_stats.cast_damage == cast_damage + 1, "la ripresa ripristina reliquie e sinergie")

	# Effetti a innesco in una stanza vera.
	var room: Room = await _load_room()
	room.player.hurtbox.enabled = false
	var center: Vector2 = room.feature_position()
	_check(room.hud.relic_row.get_child_count() == 0, "HUD: nessuna reliquia a inizio run")
	Run.add_relic(_relic(&"cuore_di_magma"))
	await _frames(1)
	_check(room.hud.relic_row.get_child_count() == 1, "HUD: l'icona della reliquia compare")
	var first: EnemyBase = await _spawn_skeleton(room, center + Vector2(70, 0))
	var second: EnemyBase = await _spawn_skeleton(room, center + Vector2(90, 0))
	var hp: int = second.health.current
	first.hurtbox.receive_hit(_player_hit(room, 99))
	_check(first.is_dead() and second.status.has_status(&"fuoco") and second.health.current == hp - 1, "Cuore di magma: l'uccisione esplode e incendia i vicini")
	# Effetto "a colpo" con probabilità piena (reliquia di prova).
	var test_relic: RelicData = RelicData.new()
	test_relic.id = &"prova"
	var effect: RelicEffect = RelicEffect.new()
	effect.trigger = RelicEffect.Trigger.HIT
	effect.action = RelicEffect.Action.STATUS
	effect.status = _status("gelo")
	test_relic.effects.append(effect)
	Run.add_relic(test_relic)
	var target: EnemyBase = await _spawn_skeleton(room, center + Vector2(-80, 0))
	var no_proc: HitData = _player_hit(room, 0)
	no_proc.damage = 1
	no_proc.procs = false
	target.hurtbox.receive_hit(no_proc)
	_check(not target.status.has_status(&"gelo"), "i colpi delle reliquie non fanno scattare altri effetti")
	await _seconds(target.data.stun_time + 0.05)
	target.hurtbox.receive_hit(_player_hit(room, 1))
	_check(target.status.has_status(&"gelo"), "un colpo di Samuele fa scattare l'effetto")
	# Schivata: anello di pugnali.
	Run.add_relic(_relic(&"pugnali_nascosti"))
	await _seconds(0.4)
	var before: int = _player_bolts().size()
	await _tap(&"dodge")
	await _frames(2)
	var daggers: int = 0
	for bolt: MagicBolt in _player_bolts():
		if not bolt.procs:
			daggers += 1
	_check(_player_bolts().size() - before == 4 and daggers == 4, "Pugnali nascosti: la schivata lancia 4 pugnali")
	# Pausa: elenco di reliquie e sinergie.
	room.pause_menu.open()
	room.pause_menu.show_relics()
	await get_tree().process_frame
	var lines: int = room.pause_menu.relics_list.get_child_count()
	_check(room.pause_menu.relics_panel.visible and lines == Run.relics.size() + 1 + Relics.catalog.synergies.size(), "il menu di pausa elenca reliquie e sinergie")
	room.pause_menu.close()
	room.waves.stop()

	# Ricompensa: scelta di una reliquia fra 3.
	var count: int = Run.relics.size()
	room._on_reward_collected(FloorNode.REWARD_RELIC)
	_check(room.upgrade_choice.shown and room.upgrade_choice.cards.size() == 3 and get_tree().paused, "la ricompensa Reliquia propone 3 reliquie")
	room.upgrade_choice.pick_index(0)
	await _frames(2)
	_check(Run.relics.size() == count + 1 and not get_tree().paused and room.doors.all(func(d: Door) -> bool: return d.is_open), "scelta la reliquia, le porte si aprono")

	# Scudo all'ingresso della stanza.
	Run.start_new_run(TEST_SEED)
	Run.add_relic(_relic(&"velo_d_ombra"))
	var previous: Node = get_tree().current_scene
	get_tree().change_scene_to_file(ROOM_SCENE)
	var shielded: Room = await _wait_new_room(previous)
	_check(shielded.player.has_shield() and shielded.player.is_invulnerable(), "Velo d'ombra: scudo all'ingresso della stanza")
	await _seconds(2.1)
	_check(not shielded.player.has_shield(), "lo scudo dura 2 secondi")
	shielded.waves.stop()
	# Le stanze del tesoro danno una reliquia.
	var treasure_relic: bool = true
	for seed_value: int in 30:
		var nodes: Array[FloorNode] = FloorGenerator.generate(Run.config, RNG.derived(seed_value))
		for n: FloorNode in nodes:
			if n.kind == RoomTemplate.KIND_TREASURE:
				treasure_relic = treasure_relic and n.reward == FloorNode.REWARD_RELIC
	_check(treasure_relic, "le stanze del tesoro promettono una reliquia")
	SaveManager.reset_all()


func _spawn(room: Room, scene: PackedScene, pos: Vector2) -> EnemyBase:
	var enemy: EnemyBase = scene.instantiate() as EnemyBase
	enemy.position = pos
	room.entities.add_child(enemy)
	await _seconds(enemy.data.spawn_time + 0.05)
	return enemy


func _test_new_enemies() -> void:
	print("[Nemici dei biomi 2-5]")
	SaveManager.reset_all()
	var campaign: CampaignConfig = load(Run.CAMPAIGN_PATH) as CampaignConfig
	var crypt_scenes: Dictionary[String, bool] = {}
	for e: EncounterData in campaign.floors[0].encounters:
		for wave: EncounterWave in e.waves:
			for entry: EncounterEntry in wave.entries:
				crypt_scenes[entry.enemy.resource_path] = true
	var scenes: Dictionary[String, PackedScene] = {}
	var per_biome_ok: bool = true
	for i: int in range(1, campaign.floors.size()):
		var floor_config: FloorConfig = campaign.floors[i]
		var biome_scenes: Dictionary[String, bool] = {}
		for e: EncounterData in floor_config.encounters:
			for wave: EncounterWave in e.waves:
				for entry: EncounterEntry in wave.entries:
					biome_scenes[entry.enemy.resource_path] = true
					scenes[entry.enemy.resource_path] = entry.enemy
		per_biome_ok = per_biome_ok and biome_scenes.size() == 4 and floor_config.encounters.size() == 6
		for path: String in biome_scenes:
			per_biome_ok = per_biome_ok and not crypt_scenes.has(path)
	_check(scenes.size() == 16 and per_biome_ok, "16 nemici nuovi, 4 per bioma, con 6 incontri ciascuno (%d)" % scenes.size())
	# Ogni incontro copre le profondità dei livelli centrali.
	var depth_ok: bool = true
	for i: int in range(1, campaign.floors.size()):
		for depth: int in range(0, 4):
			var found: bool = false
			for e: EncounterData in campaign.floors[i].encounters:
				found = found or (depth >= e.min_depth and depth <= e.max_depth)
			depth_ok = depth_ok and found
	_check(depth_ok, "ogni livello di ogni bioma ha incontri possibili")

	var room: Room = await _load_room()
	room.player.hurtbox.enabled = false
	var center: Vector2 = room.feature_position()
	var all_ok: bool = true
	var data_ids: Dictionary[EnemyData, bool] = {}
	for path: String in scenes:
		var enemy: EnemyBase = await _spawn(room, scenes[path], center + Vector2(120, 0))
		data_ids[enemy.data] = true
		var has_sprite: bool = FileAccess.file_exists(enemy.data.visual.sprite_path) and enemy.sprite.sprite_frames != null and enemy.sprite.sprite_frames.has_animation(&"walk_down")
		all_ok = all_ok and has_sprite and enemy.state != EnemyBase.State.SPAWNING and enemy.status != null
		if not has_sprite:
			print("    sprite mancante: ", path)
		enemy.health.take_damage(999)
	await _seconds(1.0)
	_check(all_ok and data_ids.size() == 16, "tutti i nemici nuovi usano EnemyBase con un .tres diverso e uno sprite LPC")

	# Schianto: il troll colpisce tutto ciò che è nel cerchio.
	room.player.hurtbox.enabled = true
	room.player.global_position = center
	var hp: int = room.player.health.current
	var troll: EnemyBase = await _spawn(room, load("res://entities/enemies/CaveTroll.tscn") as PackedScene, center + Vector2(36, 0))
	var saw_windup: bool = false
	var saw_blast: bool = false
	for i: int in 120:
		await _frames(1)
		saw_windup = saw_windup or troll.state == EnemyBase.State.WINDUP
		saw_blast = saw_blast or (troll.state == EnemyBase.State.LUNGE and troll.attack_hitbox.active)
		if room.player.health.current < hp:
			break
	_check(troll.is_area() and saw_windup and saw_blast, "Schianto: preavviso a cerchio, poi onda d'urto")
	_check(room.player.health.current == hp - troll.data.attack_damage, "lo schianto ferisce Samuele dentro il cerchio")
	troll.health.take_damage(999)
	await _seconds(room.player.stats.hurt_invulnerability_time + 0.1)

	# Esplosivo: il bombarolo esplode ferendo Samuele, i nemici vicini e sé stesso.
	room.player.global_position = center
	hp = room.player.health.current
	var neighbour: EnemyBase = await _spawn_skeleton(room, center + Vector2(-20, 10))
	neighbour.status.apply(_status("fulmine")) # resta fermo dov'è
	var neighbour_hp: int = neighbour.health.current
	var bomber: EnemyBase = await _spawn(room, load("res://entities/enemies/GoblinBomber.tscn") as PackedScene, center + Vector2(-24, 0))
	for i: int in 150:
		await _frames(1)
		if bomber.is_dead():
			break
	_check(bomber.is_dead(), "Esplosivo: il bombarolo esplode e muore")
	_check(room.player.health.current < hp, "l'esplosione ferisce Samuele")
	_check(neighbour.health.current < neighbour_hp, "l'esplosione ferisce anche i nemici vicini")
	room.waves.stop()
	SaveManager.reset_all()


## Carica la stanza del boss del bioma `index` della campagna (campagna di un solo bioma).
func _load_boss_room(index: int) -> Room:
	var campaign: CampaignConfig = load(Run.CAMPAIGN_PATH) as CampaignConfig
	var floor_config: FloorConfig = campaign.floors[index]
	Run.start_new_run(TEST_SEED, floor_config)
	return await _load_run_room(TEST_SEED, _boss_node_id(), floor_config)


## Aspetta che il boss entri in `windup_state` e poi in `active_state`; restituisce la durata del preavviso.
func _wait_boss_attack(boss: Boss, windup_state: Boss.State, active_state: Boss.State, frames: int) -> float:
	var windup_frames: int = 0
	var reached: bool = false
	for i: int in frames:
		await _frames(1)
		if boss.state == windup_state:
			windup_frames += 1
		elif boss.state == active_state and windup_frames > 0:
			reached = true
			break
	return float(windup_frames) / float(Engine.physics_ticks_per_second) if reached else -1.0


func _test_new_bosses() -> void:
	print("[Boss dei biomi 2-5]")
	SaveManager.reset_all()
	var expected: Array[String] = ["Vharg", "Gorbad", "Sssarath", "Malvorn"]
	for index: int in range(1, 5):
		var room: Room = await _load_boss_room(index)
		var boss: Boss = room.boss
		_check(boss != null and boss.data.display_name.begins_with(expected[index - 1]) and FileAccess.file_exists(boss.data.visual.sprite_path), "%s compare nella stanza del boss del suo bioma" % boss.data.display_name)
		var player: Player = room.player
		await _seconds(boss.data.intro_time + 0.1)
		var d: BossData = boss.data
		var checks: Array[String] = []
		# Ogni attacco nuovo del boss: si forza il turno e si misura il preavviso.
		if d.charge_every > 0 and d.charge_phase == 1:
			boss._enter_state(Boss.State.CHASE)
			boss.attacks_done = d.charge_every - 1
			boss._cooldown_left = 0.0
			player.global_position = boss.global_position + Vector2(90, 0)
			player.health.current = player.health.max_health
			var hp: int = player.health.current
			var t: float = await _wait_boss_attack(boss, Boss.State.CHARGE_WINDUP, Boss.State.CHARGE, 120)
			await _seconds(d.charge_time)
			_check(t >= 0.5 and player.health.current < hp, "%s: carica con corsia di preavviso (%.2f s) che ferisce Samuele" % [d.display_name, t])
			checks.append("carica")
			await _seconds(1.2)
		if d.slam_every > 0 and d.slam_phase == 1:
			boss._enter_state(Boss.State.CHASE)
			boss.attacks_done = d.slam_every - 1
			boss._cooldown_left = 0.0
			player.global_position = boss.global_position + Vector2(40, 0)
			player.health.current = player.health.max_health
			var hp2: int = player.health.current
			var t2: float = await _wait_boss_attack(boss, Boss.State.SLAM_WINDUP, Boss.State.SLAM, 120)
			await _frames(3)
			_check(t2 >= 0.5 and player.health.current < hp2, "%s: schianto con cerchio di preavviso (%.2f s) che ferisce Samuele" % [d.display_name, t2])
			checks.append("schianto")
			await _seconds(1.2)
		if d.volley_every > 0 and d.volley_projectile != null:
			if d.volley_phase > 1:
				boss.health.take_damage(ceili(boss.health.max_health * (1.0 - d.phase2_threshold)) + 1)
				boss.hurtbox.receive_hit(_hit(1))
				await _seconds(d.phase_shift_time + 0.1)
			boss._enter_state(Boss.State.CHASE)
			boss.attacks_done = d.volley_every - 1
			boss._cooldown_left = 0.0
			player.global_position = boss.global_position + Vector2(0, 110)
			var t3: float = await _wait_boss_attack(boss, Boss.State.VOLLEY_WINDUP, Boss.State.VOLLEY, 120)
			await _frames(2)
			var shots: int = 0
			for child: Node in Pools.get_children():
				var shot: EnemyProjectile = child as EnemyProjectile
				if shot != null and shot.active:
					shots += 1
			_check(t3 >= 0.5 and shots >= d.volley_count, "%s: raffica di %d proiettili dopo la linea di mira (%.2f s)" % [d.display_name, shots, t3])
			checks.append("raffica")
		_check(not checks.is_empty(), "%s usa gli attacchi nuovi: %s" % [d.display_name, ", ".join(checks)])
		# Fase 2: i preavvisi restano leggibili.
		boss.phase = 2
		var min_windup: float = minf(minf(boss.windup(d.sweep_windup), boss.windup(d.charge_windup)), minf(boss.windup(d.slam_windup), boss.windup(d.volley_windup)))
		_check(min_windup >= 0.5, "%s: in fase 2 nessun preavviso sotto 0,5 s (%.2f)" % [d.display_name, min_windup])
		boss.health.take_damage(999)
		await _seconds(0.3)
		room.waves.stop()
	SaveManager.reset_all()


func _test_final_victory() -> void:
	print("[Vittoria dopo il quinto boss]")
	SaveManager.reset_all()
	_release_all_actions()
	Pools.release_all()
	Run.start_new_run(TEST_SEED)
	Run.state.floor_index = Run.biome_count() - 1
	Run._generate_floor()
	Run.state.current_node = Run.nodes.size() - 1
	var previous: Node = get_tree().current_scene
	get_tree().change_scene_to_file(ROOM_SCENE)
	var room: Room = await _wait_new_room(previous)
	_check(room.boss != null and room.boss.data.display_name.begins_with("Malvorn") and Run.is_last_biome(), "il quinto bioma finisce con Malvorn")
	room.player.hurtbox.enabled = false
	await _seconds(room.boss.data.intro_time + 0.1)
	room.boss.health.take_damage(999)
	await get_tree().create_timer(Game.feel.end_screen_delay + 1.2, true, false, true).timeout
	_check(Run.finished and Run.victory and room.end_screen.shown and room.passage == null, "sconfitto il quinto boss la run è vinta")
	SaveManager.reset_all()
