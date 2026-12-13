class_name RunState
extends RefCounted
## Stato della run corrente: si azzera a fine run.

var run_seed: int = 0
## Classe con cui si gioca la run (ClassData.id).
var class_id: String = ""
var rng_state: int = 0
var health: int = 0
var max_health: int = 0
var floor_index: int = 0
## Stanze in cui si è entrati (compresa quella corrente).
var room_index: int = 0
var current_node: int = 0
var path: Array[int] = []
var upgrade_ids: Array[String] = []
var relic_ids: Array[String] = []
var rooms_cleared: int = 0
var kills: int = 0
var elapsed_seconds: float = 0.0
## Braci raccolte nella run (depositate nel MetaState a fine run).
var currency: int = 0
## La stanza corrente è già stata superata e la ricompensa presa (alla ripresa le porte sono aperte).
var room_cleared: bool = false


func to_dict() -> Dictionary:
	return {
		"run_seed": str(run_seed),
		"rng_state": str(rng_state),
		"health": health,
		"max_health": max_health,
		"floor_index": floor_index,
		"room_index": room_index,
		"current_node": current_node,
		"path": path,
		"upgrade_ids": upgrade_ids,
		"relic_ids": relic_ids,
		"rooms_cleared": rooms_cleared,
		"kills": kills,
		"elapsed_seconds": elapsed_seconds,
		"class_id": class_id,
		"currency": currency,
		"room_cleared": room_cleared,
	}


static func from_dict(data: Dictionary) -> RunState:
	var state: RunState = RunState.new()
	state.run_seed = _int(data, "run_seed")
	state.rng_state = _int(data, "rng_state")
	state.health = _int(data, "health")
	state.max_health = _int(data, "max_health")
	state.floor_index = _int(data, "floor_index")
	state.room_index = _int(data, "room_index")
	state.current_node = _int(data, "current_node")
	var raw_path: Array = data.get("path", [])
	for item: Variant in raw_path:
		var id: float = item
		state.path.append(roundi(id))
	var raw_upgrades: Array = data.get("upgrade_ids", [])
	for item: Variant in raw_upgrades:
		state.upgrade_ids.append(str(item))
	var raw_relics: Array = data.get("relic_ids", [])
	for item: Variant in raw_relics:
		state.relic_ids.append(str(item))
	state.rooms_cleared = _int(data, "rooms_cleared")
	state.kills = _int(data, "kills")
	state.elapsed_seconds = data.get("elapsed_seconds", 0.0)
	state.class_id = str(data.get("class_id", ""))
	state.currency = _int(data, "currency")
	state.room_cleared = data.get("room_cleared", false)
	return state


## JSON restituisce i numeri come float: i seed a 64 bit vanno salvati come stringhe (vedi to_dict).
static func _int(data: Dictionary, key: String) -> int:
	var value: Variant = data.get(key, 0)
	if typeof(value) == TYPE_STRING:
		var text: String = value
		return text.to_int()
	var number: float = value
	return roundi(number)
