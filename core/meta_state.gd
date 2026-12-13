class_name MetaState
extends RefCounted
## Progressione permanente (valuta, sblocchi, storia, statistiche). In M1 contiene solo statistiche base.

var currency: int = 0
var unlocks: Array[String] = []
var total_runs: int = 0
var total_kills: int = 0


func to_dict() -> Dictionary:
	return {
		"currency": currency,
		"unlocks": unlocks,
		"total_runs": total_runs,
		"total_kills": total_kills,
	}


static func from_dict(data: Dictionary) -> MetaState:
	var state: MetaState = MetaState.new()
	state.currency = data.get("currency", 0)
	var raw_unlocks: Array = data.get("unlocks", [])
	for item: Variant in raw_unlocks:
		state.unlocks.append(str(item))
	state.total_runs = data.get("total_runs", 0)
	state.total_kills = data.get("total_kills", 0)
	return state
