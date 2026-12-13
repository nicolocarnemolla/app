class_name EncounterWave
extends Resource
## Un'ondata: elenco di nemici.

@export var entries: Array[EncounterEntry] = []


func total() -> int:
	var n: int = 0
	for entry: EncounterEntry in entries:
		n += entry.count
	return n
