class_name FloorGenerator
extends RefCounted
## Genera il grafo di un piano a partire da FloorConfig e da un RNG con seed.
## Struttura: livello 0 = un combattimento; livelli intermedi = 2–3 nodi; penultimo = falò; ultimo = boss.


static func generate(config: FloorConfig, rng: RandomNumberGenerator) -> Array[FloorNode]:
	var layers: Array[Array] = []
	var nodes: Array[FloorNode] = []
	var last: int = config.depth - 1
	for depth: int in config.depth:
		var count: int = 1
		if depth > 0 and depth < last - 1:
			count = rng.randi_range(config.min_nodes_per_layer, config.max_nodes_per_layer)
		var layer: Array[FloorNode] = []
		var treasure_used: bool = false
		for i: int in count:
			var node: FloorNode = FloorNode.new()
			node.id = nodes.size()
			node.depth = depth
			node.room_seed = rng.randi()
			if depth == last:
				node.kind = RoomTemplate.KIND_BOSS
			elif depth == last - 1 and depth > 0:
				node.kind = RoomTemplate.KIND_REST
			elif depth > 0 and not treasure_used and count > 1 and rng.randf() < config.treasure_chance:
				node.kind = RoomTemplate.KIND_TREASURE
				treasure_used = true
			else:
				node.kind = RoomTemplate.KIND_COMBAT
			_assign_content(node, config, rng)
			layer.append(node)
			nodes.append(node)
		layers.append(layer)
	for depth: int in config.depth - 1:
		_connect(layers[depth], layers[depth + 1], config, rng)
	return nodes


static func _assign_content(node: FloorNode, config: FloorConfig, rng: RandomNumberGenerator) -> void:
	var templates: Array[RoomTemplate] = config.templates_for(node.kind)
	# La prima stanza usa, se esiste, una pianta marcata "start" (arena aperta).
	if node.depth == 0 and not config.templates_for(RoomTemplate.TAG_START).is_empty():
		templates = config.templates_for(RoomTemplate.TAG_START)
	if not templates.is_empty():
		var chosen: RoomTemplate = templates[rng.randi_range(0, templates.size() - 1)]
		node.template_index = config.templates.find(chosen)
	match node.kind:
		RoomTemplate.KIND_COMBAT:
			node.encounter_index = _pick_encounter(node.depth, config, rng)
			node.reward = FloorNode.REWARD_UPGRADE if node.depth == 0 else _pick_reward(config, rng)
		RoomTemplate.KIND_TREASURE:
			node.reward = FloorNode.REWARD_RELIC
		_:
			node.reward = FloorNode.REWARD_NONE


static func _pick_encounter(depth: int, config: FloorConfig, rng: RandomNumberGenerator) -> int:
	var total: float = 0.0
	for e: EncounterData in config.encounters:
		if depth >= e.min_depth and depth <= e.max_depth:
			total += e.weight
	if total <= 0.0:
		return 0 if not config.encounters.is_empty() else -1
	var roll: float = rng.randf() * total
	for i: int in config.encounters.size():
		var e: EncounterData = config.encounters[i]
		if depth >= e.min_depth and depth <= e.max_depth:
			roll -= e.weight
			if roll <= 0.0:
				return i
	return config.encounters.size() - 1


static func _pick_reward(config: FloorConfig, rng: RandomNumberGenerator) -> StringName:
	var total: float = config.reward_weight_upgrade + config.reward_weight_heal + config.reward_weight_max_hp + config.reward_weight_relic
	var roll: float = rng.randf() * total
	if roll < config.reward_weight_upgrade:
		return FloorNode.REWARD_UPGRADE
	roll -= config.reward_weight_upgrade
	if roll < config.reward_weight_heal:
		return FloorNode.REWARD_HEAL
	roll -= config.reward_weight_heal
	if roll < config.reward_weight_max_hp:
		return FloorNode.REWARD_MAX_HP
	return FloorNode.REWARD_RELIC


## Collega due livelli senza incroci: ogni nodo ha almeno un'uscita e ogni nodo successivo almeno un'entrata.
static func _connect(from: Array[FloorNode], to: Array[FloorNode], config: FloorConfig, rng: RandomNumberGenerator) -> void:
	var n: int = from.size()
	var m: int = to.size()
	for i: int in n:
		var target: int = 0 if n == 1 else roundi(float(i) * float(m - 1) / float(n - 1))
		if n == 1:
			# Un solo nodo: si collega a tutti i successivi (massimo 3 porte).
			for j: int in mini(m, 3):
				_link(from[i], to[j])
			continue
		_link(from[i], to[target])
		if rng.randf() < config.extra_edge_chance:
			var other: int = target + (1 if rng.randf() < 0.5 else -1)
			if other >= 0 and other < m:
				_link(from[i], to[other])
	for j: int in m:
		var has_incoming: bool = false
		for node: FloorNode in from:
			if node.next.has(to[j].id):
				has_incoming = true
		if not has_incoming:
			var source: int = 0 if m == 1 else roundi(float(j) * float(n - 1) / float(m - 1))
			_link(from[source], to[j])
	for node: FloorNode in from:
		node.next.sort()


static func _link(a: FloorNode, b: FloorNode) -> void:
	if not a.next.has(b.id):
		a.next.append(b.id)
