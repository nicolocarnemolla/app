extends Node
## Autoload "Meta": regole della meta-progressione (classi, sblocchi, negozio, Braci).
## Lo stato è SaveManager.meta (MetaState); ogni modifica viene salvata subito.

const CATALOG_PATH: String = "res://data/meta_catalog.tres"

## Caricato subito alla creazione dell'autoload: la scena principale usa Meta già nel suo _enter_tree,
## che nel gioco esportato avviene prima del _ready degli autoload.
var catalog: MetaCatalog = load(CATALOG_PATH) as MetaCatalog


func state() -> MetaState:
	return SaveManager.meta


func currency() -> int:
	return state().currency


func is_unlocked(class_data: ClassData) -> bool:
	return class_data.unlock_cost <= 0 or state().unlocks.has(String(class_data.id))


## Classe scelta (quella predefinita se la scelta salvata non è valida o non è sbloccata).
func selected_class() -> ClassData:
	var chosen: ClassData = catalog.class_by_id(StringName(state().selected_class))
	if chosen == null or not is_unlocked(chosen):
		chosen = catalog.class_by_id(catalog.default_class)
	return chosen


func select_class(class_data: ClassData) -> bool:
	if not is_unlocked(class_data):
		return false
	state().selected_class = String(class_data.id)
	SaveManager.save_meta()
	return true


func unlock_class(class_data: ClassData) -> bool:
	if is_unlocked(class_data) or currency() < class_data.unlock_cost:
		return false
	state().currency -= class_data.unlock_cost
	state().unlocks.append(String(class_data.id))
	state().selected_class = String(class_data.id)
	SaveManager.save_meta()
	return true


func level_of(upgrade: MetaUpgradeData) -> int:
	return state().level_of(upgrade.id)


## Costo del prossimo livello (-1 se al massimo).
func next_cost(upgrade: MetaUpgradeData) -> int:
	return upgrade.cost_for(level_of(upgrade))


func can_buy(upgrade: MetaUpgradeData) -> bool:
	var cost: int = next_cost(upgrade)
	return cost >= 0 and currency() >= cost


func buy(upgrade: MetaUpgradeData) -> bool:
	if not can_buy(upgrade):
		return false
	state().currency -= next_cost(upgrade)
	state().meta_levels[String(upgrade.id)] = level_of(upgrade) + 1
	SaveManager.save_meta()
	return true


## Applica i potenziamenti permanenti comprati.
func apply_upgrades(stats: PlayerStats) -> void:
	for upgrade: MetaUpgradeData in catalog.upgrades:
		upgrade.apply_to(stats, level_of(upgrade))


## Deposita il risultato di una run.
func bank_run(run_state: RunState, won: bool) -> void:
	var meta: MetaState = state()
	meta.currency += run_state.currency
	meta.total_currency += run_state.currency
	meta.total_runs += 1
	meta.total_kills += run_state.kills
	meta.best_depth = maxi(meta.best_depth, run_state.room_index)
	if won:
		meta.total_wins += 1
	SaveManager.save_meta()
