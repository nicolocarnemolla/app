class_name RunState
extends RefCounted
## Stato della run corrente: si azzera a fine run.

var run_seed: int = 0
var rng_state: int = 0
var health: int = 0
var max_health: int = 0
var floor_index: int = 0
## Stanze in cui si è entrati (compresa quella corrente).
var room_index: int = 0
var current_node: int = 0
var path: Array[int] = []
var upgrade_ids: Array[String] = []
var rooms_cleared: int = 0
var kills: int = 0
var elapsed_seconds: float = 0.0


func to_dict() -> Dictionary:
	return {
		"run_seed": run_seed,
		"rng_state": rng_state,
		"health": health,
		"max_health": max_health,
		"floor_index": floor_index,
		"room_index": room_index,
		"current_node": current_node,
		"path": path,
		"upgrade_ids": upgrade_ids,
		"rooms_cleared": rooms_cleared,
		"kills": kills,
		"elapsed_seconds": elapsed_seconds,
	}


static func from_dict(data: Dictionary) -> RunState:
	var state: RunState = RunState.new()
	state.run_seed = data.get("run_seed", 0)
	state.rng_state = data.get("rng_state", 0)
	state.health = data.get("health", 0)
	state.max_health = data.get("max_health", 0)
	state.floor_index = data.get("floor_index", 0)
	state.room_index = data.get("room_index", 0)
	state.current_node = data.get("current_node", 0)
	var raw_path: Array = data.get("path", [])
	for item: Variant in raw_path:
		var id: float = item
		state.path.append(roundi(id))
	var raw_upgrades: Array = data.get("upgrade_ids", [])
	for item: Variant in raw_upgrades:
		state.upgrade_ids.append(str(item))
	state.rooms_cleared = data.get("rooms_cleared", 0)
	state.kills = data.get("kills", 0)
	state.elapsed_seconds = data.get("elapsed_seconds", 0.0)
	return state
