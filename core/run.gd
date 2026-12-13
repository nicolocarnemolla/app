extends Node
## Autoload "Run": gestisce la run corrente (grafo del piano, stanza attuale, HP, potenziamenti, statistiche).
## Lo stato serializzabile è in `state` (RunState); il resto si ricostruisce dal seed.

signal upgrades_changed
signal relics_changed
## Sinergia appena attivata da una nuova reliquia.
signal synergy_activated(synergy: SynergyData)
signal currency_changed(amount: int)
signal run_finished(victory: bool)

const ROOM_SCENE: String = "res://rooms/Room.tscn"
## Caricato a runtime (non preload) per evitare riferimenti ciclici tra script e dati.
const CAMPAIGN_PATH: String = "res://data/campaign.tres"
const HUB_SCENE: String = "res://hub/Hub.tscn"
## Salt del generatore del grafo (vedi RNG.derived).
const FLOOR_SALT: int = 1

var active: bool = false
var finished: bool = false
var victory: bool = false
## Biomi della run; `config` è quello corrente (campaign.floors[state.floor_index]).
var campaign: CampaignConfig = null
var config: FloorConfig = null
var nodes: Array[FloorNode] = []
## Classe con cui si gioca la run.
var class_data: ClassData = null
var state: RunState = null
## Statistiche effettive di Samuele (base + potenziamenti).
var player_stats: PlayerStats = null
var upgrades: Array[UpgradeData] = []
var relics: Array[RelicData] = []
## Sinergie attive (calcolate dalle etichette delle reliquie).
var synergies: Array[SynergyData] = []
## Effetti a innesco di reliquie e sinergie attive.
var effects: Array[RelicEffect] = []


func _process(delta: float) -> void:
	if active and not finished and not get_tree().paused:
		state.elapsed_seconds += delta


## Nuova run con la classe scelta al Rifugio (o quella indicata). Con seed 0 ne viene scelto uno casuale.
## Con `floor_config` la campagna è fatta da quel solo bioma (usato dai test).
func start_new_run(seed_value: int = 0, floor_config: FloorConfig = null, chosen: ClassData = null) -> void:
	RNG.start_run(seed_value)
	_load_campaign(floor_config)
	class_data = chosen if chosen != null else Meta.selected_class()
	state = RunState.new()
	_generate_floor()
	state.run_seed = RNG.run_seed
	state.class_id = String(class_data.id)
	upgrades.clear()
	relics.clear()
	_refresh_synergies()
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
	relics_changed.emit()


## Riprende una run salvata: il grafo si rigenera dal seed, il resto arriva dal RunState.
## Restituisce falso se il salvataggio non è coerente con i dati del gioco.
func resume(saved: RunState, floor_config: FloorConfig = null) -> bool:
	var saved_class: ClassData = Meta.catalog.class_by_id(StringName(saved.class_id))
	if saved_class == null:
		return false
	_load_campaign(floor_config)
	if saved.floor_index < 0 or saved.floor_index >= campaign.floors.size():
		return false
	RNG.start_run(saved.run_seed)
	var previous_state: RunState = state
	state = saved
	_generate_floor()
	state = previous_state
	if saved.current_node < 0 or saved.current_node >= nodes.size():
		return false
	class_data = saved_class
	state = saved
	upgrades.clear()
	for id: String in state.upgrade_ids:
		var found: UpgradeData = _upgrade_by_id(StringName(id))
		if found != null:
			upgrades.append(found)
	relics.clear()
	for id: String in state.relic_ids:
		var relic: RelicData = Relics.catalog.relic_by_id(StringName(id))
		if relic != null:
			relics.append(relic)
	_refresh_synergies()
	_rebuild_stats()
	state.max_health = maxi(state.max_health, 1)
	state.health = clampi(state.health, 1, state.max_health)
	RNG.set_state(state.rng_state)
	active = true
	finished = false
	victory = false
	SaveManager.run = state
	upgrades_changed.emit()
	relics_changed.emit()
	currency_changed.emit(state.currency)
	return true


## Abbandona la run salvata: vale come una sconfitta (le Braci raccolte si tengono).
func abandon(saved: RunState) -> void:
	Meta.bank_run(saved, false)
	SaveManager.clear_run()
	active = false
	finished = true


func _load_campaign(floor_config: FloorConfig) -> void:
	if floor_config != null:
		campaign = CampaignConfig.new()
		campaign.floors.append(floor_config)
	else:
		campaign = load(CAMPAIGN_PATH) as CampaignConfig


## Rigenera il grafo del bioma corrente (state.floor_index). Il primo bioma usa il salt storico.
func _generate_floor() -> void:
	config = campaign.floors[state.floor_index]
	nodes = FloorGenerator.generate(config, RNG.derived(FLOOR_SALT + state.floor_index * 1000))


func biome_count() -> int:
	return campaign.floors.size()


func is_last_biome() -> bool:
	return state.floor_index >= campaign.floors.size() - 1


## Dopo il boss: si passa al bioma successivo recuperando parte della salute.
func advance_biome() -> void:
	assert(not is_last_biome(), "Run: non c'è un bioma successivo")
	state.floor_index += 1
	_generate_floor()
	state.current_node = 0
	state.path = [0]
	state.room_index += 1
	state.room_cleared = false
	heal(ceili(float(state.max_health) * campaign.heal_between_biomes))
	Game.change_room()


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
	state.room_cleared = false
	Game.change_room()


func mark_room_cleared() -> void:
	state.rooms_cleared += 1
	add_currency(config.currency_per_room)


## Stanza superata e ricompensa presa: salvato, così riprendendo la run non la si ripete.
func mark_reward_taken() -> void:
	state.room_cleared = true
	SaveManager.save_run()


func record_kill(enemy: EnemyBase = null) -> void:
	if not active or finished:
		return
	state.kills += 1
	if enemy != null and enemy.data != null:
		add_currency(enemy.data.currency_reward)


func add_currency(amount: int) -> void:
	if not active or finished or amount <= 0:
		return
	state.currency += amount
	currency_changed.emit(state.currency)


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
		if stacks_of(u) < u.max_stacks and u.allowed_for(class_data.id):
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
	_sync_max_health(old_max)
	upgrades_changed.emit()


## Reliquie proponibili: quelle non ancora possedute, in ordine casuale (RNG della stanza).
func relic_offer(rng: RandomNumberGenerator, count: int) -> Array[RelicData]:
	var pool: Array[RelicData] = []
	for r: RelicData in Relics.catalog.relics:
		if not has_relic(r):
			pool.append(r)
	var offer: Array[RelicData] = []
	while offer.size() < count and not pool.is_empty():
		var index: int = rng.randi_range(0, pool.size() - 1)
		offer.append(pool[index])
		pool.remove_at(index)
	return offer


func has_relic(relic: RelicData) -> bool:
	return state.relic_ids.has(String(relic.id))


func add_relic(relic: RelicData) -> void:
	if has_relic(relic):
		return
	relics.append(relic)
	state.relic_ids.append(String(relic.id))
	var before: Array[SynergyData] = synergies.duplicate()
	_refresh_synergies()
	var old_max: int = player_stats.max_health
	_rebuild_stats()
	_sync_max_health(old_max)
	relics_changed.emit()
	for s: SynergyData in synergies:
		if not before.has(s):
			synergy_activated.emit(s)


## Quante reliquie possedute hanno l'etichetta `tag`.
func tag_count(tag: StringName) -> int:
	var n: int = 0
	for r: RelicData in relics:
		if r.tags.has(tag):
			n += 1
	return n


func _refresh_synergies() -> void:
	synergies.clear()
	effects.clear()
	for r: RelicData in relics:
		effects.append_array(r.effects)
	for s: SynergyData in Relics.catalog.synergies:
		if tag_count(s.tag) >= s.required:
			synergies.append(s)
			effects.append_array(s.effects)


## Gli HP massimi cambiati da Benedizioni o reliquie: un aumento cura della stessa quantità,
## una diminuzione non può mai uccidere.
func _sync_max_health(old_max: int) -> void:
	var diff: int = player_stats.max_health - old_max
	if diff == 0:
		return
	state.max_health = maxi(1, state.max_health + diff)
	state.health = clampi(state.health + maxi(diff, 0), 1, state.max_health)


func finish(won: bool) -> void:
	if finished:
		return
	finished = true
	victory = won
	Meta.bank_run(state, won)
	SaveManager.clear_run()
	run_finished.emit(won)


## Righe di riepilogo per la schermata di fine run.
func summary_lines() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Classe: %s" % class_data.display_name)
	lines.append("Bioma raggiunto: %d / %d (%s)" % [state.floor_index + 1, biome_count(), config.biome_name])
	lines.append("Braci guadagnate: %d" % state.currency)
	lines.append("Stanze superate: %d" % state.rooms_cleared)
	lines.append("Nemici sconfitti: %d" % state.kills)
	lines.append("Benedizioni: %d" % state.upgrade_ids.size())
	lines.append("Reliquie: %d" % state.relic_ids.size())
	var total: int = int(state.elapsed_seconds)
	lines.append("Tempo: %d:%02d" % [floori(total / 60.0), total % 60])
	lines.append("Seed: %d" % state.run_seed)
	return lines


## Classe → potenziamenti permanenti → Benedizioni della run.
func _rebuild_stats() -> void:
	player_stats = class_data.stats.duplicate() as PlayerStats
	Meta.apply_upgrades(player_stats)
	for u: UpgradeData in upgrades:
		u.apply_to(player_stats)
	for r: RelicData in relics:
		r.apply_to(player_stats)
	for s: SynergyData in synergies:
		s.apply_to(player_stats)


func _upgrade_by_id(id: StringName) -> UpgradeData:
	for floor_config: FloorConfig in campaign.floors:
		for u: UpgradeData in floor_config.upgrade_pool:
			if u.id == id:
				return u
	return null
