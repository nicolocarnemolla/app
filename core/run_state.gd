class_name RunState
extends RefCounted
## Stato della run corrente: si azzera a fine run.

var run_seed: int = 0
var rng_state: int = 0
var health: int = 0
var floor_index: int = 0
var room_index: int = 0


func to_dict() -> Dictionary:
	return {
		"run_seed": run_seed,
		"rng_state": rng_state,
		"health": health,
		"floor_index": floor_index,
		"room_index": room_index,
	}


static func from_dict(data: Dictionary) -> RunState:
	var state: RunState = RunState.new()
	state.run_seed = data.get("run_seed", 0)
	state.rng_state = data.get("rng_state", 0)
	state.health = data.get("health", 0)
	state.floor_index = data.get("floor_index", 0)
	state.room_index = data.get("room_index", 0)
	return state
