extends Node
## Autoload "Run": gestisce la run corrente (grafo del piano, stanza attuale, HP, potenziamenti, statistiche).
## Lo stato serializzabile è in `state` (RunState); il resto si ricostruisce dal seed.

signal upgrades_changed
signal run_finished(victory: bool)

const ROOM_SCENE: String = "res://rooms/Room.tscn"
## Caricato a runtime (non preload) per evitare riferimenti ciclici tra script e dati.
const DEFAULT_FLOOR_PATH: String = "res://data/floors/crypts.tres"
const BASE_STATS: PlayerStats = preload("res://data/player/samuele_stats.tres")
## Salt del generatore del grafo (vedi RNG.derived).
const FLOOR_SALT: int = 1

var active: bool = false
var finished: bool = false
var victory: bool = false
var config: FloorConfig = null
var nodes: Array[FloorNode] = []
var state: RunState = null
## Statistiche effettive di Samuele (base + potenziamenti).
var player_stats: PlayerStats = null
var upgrades: Array[UpgradeData] = []


func _process(delta: float) -> void:
	if active and not finished and not get_tree().paused:
		state.elapsed_seconds += delta


## Nuova run. Con seed 0 ne viene scelto uno casuale.
func start_new_run(seed_value: int = 0, floor_config: FloorConfig = null) -> void:
	RNG.start_run(seed_value)
	config = floor_config if floor_config != null else load(DEFAULT_FLOOR_PATH) as FloorConfig
	nodes = FloorGenerator.generate(config, RNG.derived(FLOOR_SALT))
	state = RunState.new()
	state.run_seed = RNG.run_seed
	upgrades.clear()
	_rebuild_stats()
	state.max_health = player_stats.max_health
	state.health = state.max_health
	state.current_node = 0
	state.path = [0]
	state.room_index = 1
	active = true
	finished = false
	victory = false
	SaveManager.run = state
	upgrades_changed.emit()


func current_node() -> FloorNode:
	return nodes[state.current_node]


func next_nodes() -> Array[FloorNode]:
	var result: Array[FloorNode] = []
	for id: int in current_node().next:
		result.append(nodes[id])
	return result


func template_for(node: FloorNode) -> RoomTemplate:
	if node.template_index >= 0:
		return config.templates[node.template_index]
	return config.templates[0]


func encounter_for(node: FloorNode) -> EncounterData:
	if node.encounter_index >= 0:
		return config.encounters[node.encounter_index]
	return null


func total_depth() -> int:
	return config.depth


## Passa alla stanza scelta attraverso una porta.
func enter_node(id: int) -> void:
	assert(current_node().next.has(id), "Run: nodo %d non raggiungibile" % id)
	state.current_node = id
	state.path.append(id)
	state.room_index += 1
	Game.change_room()


func mark_room_cleared() -> void:
	state.rooms_cleared += 1


func record_kill() -> void:
	if active:
		state.kills += 1


func set_health(value: int) -> void:
	state.health = clampi(value, 0, state.max_health)


func heal(amount: int) -> void:
	set_health(state.health + amount)


func add_max_health(amount: int) -> void:
	state.max_health += amount
	state.health += amount


## Potenziamenti proponibili: quelli non ancora al massimo, in ordine casuale (RNG della stanza).
func upgrade_offer(rng: RandomNumberGenerator, count: int) -> Array[UpgradeData]:
	var pool: Array[UpgradeData] = []
	for u: UpgradeData in config.upgrade_pool:
		if stacks_of(u) < u.max_stacks:
			pool.append(u)
	var offer: Array[UpgradeData] = []
	while offer.size() < count and not pool.is_empty():
		var index: int = rng.randi_range(0, pool.size() - 1)
		offer.append(pool[index])
		pool.remove_at(index)
	return offer


func stacks_of(upgrade: UpgradeData) -> int:
	return state.upgrade_ids.count(String(upgrade.id))


func apply_upgrade(upgrade: UpgradeData) -> void:
	upgrades.append(upgrade)
	state.upgrade_ids.append(String(upgrade.id))
	var old_max: int = player_stats.max_health
	_rebuild_stats()
	if player_stats.max_health != old_max:
		add_max_health(player_stats.max_health - old_max)
	upgrades_changed.emit()


func finish(won: bool) -> void:
	if finished:
		return
	finished = true
	victory = won
	SaveManager.meta.total_runs += 1
	SaveManager.meta.total_kills += state.kills
	SaveManager.save_meta()
	SaveManager.clear_run()
	run_finished.emit(won)


## Righe di riepilogo per la schermata di fine run.
func summary_lines() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Stanze superate: %d" % state.rooms_cleared)
	lines.append("Nemici sconfitti: %d" % state.kills)
	lines.append("Benedizioni: %d" % state.upgrade_ids.size())
	var total: int = int(state.elapsed_seconds)
	lines.append("Tempo: %d:%02d" % [floori(total / 60.0), total % 60])
	lines.append("Seed: %d" % state.run_seed)
	return lines


func _rebuild_stats() -> void:
	player_stats = BASE_STATS.duplicate() as PlayerStats
	for u: UpgradeData in upgrades:
		u.apply_to(player_stats)
