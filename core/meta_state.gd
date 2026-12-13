class_name MetaState
extends RefCounted
## Progressione permanente: Braci, sblocchi, classe scelta, potenziamenti permanenti e statistiche.

var currency: int = 0
## Id delle classi sbloccate (quelle con costo 0 sono sempre disponibili).
var unlocks: Array[String] = []
var selected_class: String = ""
## id potenziamento permanente -> livello.
var meta_levels: Dictionary[String, int] = {}
var total_runs: int = 0
var total_wins: int = 0
var total_kills: int = 0
var total_currency: int = 0
## Profondità massima raggiunta (numero di stanze).
var best_depth: int = 0


func level_of(id: StringName) -> int:
	return meta_levels.get(String(id), 0)


func to_dict() -> Dictionary:
	return {
		"currency": currency,
		"unlocks": unlocks,
		"selected_class": selected_class,
		"meta_levels": meta_levels,
		"total_runs": total_runs,
		"total_wins": total_wins,
		"total_kills": total_kills,
		"total_currency": total_currency,
		"best_depth": best_depth,
	}


static func from_dict(data: Dictionary) -> MetaState:
	var state: MetaState = MetaState.new()
	state.currency = _int(data, "currency")
	var raw_unlocks: Array = data.get("unlocks", [])
	for item: Variant in raw_unlocks:
		state.unlocks.append(str(item))
	state.selected_class = str(data.get("selected_class", ""))
	var raw_levels: Dictionary = data.get("meta_levels", {})
	for key: Variant in raw_levels:
		var level: float = raw_levels[key]
		state.meta_levels[str(key)] = roundi(level)
	state.total_runs = _int(data, "total_runs")
	state.total_wins = _int(data, "total_wins")
	state.total_kills = _int(data, "total_kills")
	state.total_currency = _int(data, "total_currency")
	state.best_depth = _int(data, "best_depth")
	return state


## I numeri JSON arrivano come float.
static func _int(data: Dictionary, key: String) -> int:
	var value: float = data.get(key, 0)
	return roundi(value)
