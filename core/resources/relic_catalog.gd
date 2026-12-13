class_name RelicCatalog
extends Resource
## Tutte le reliquie e le sinergie del gioco.

@export var relics: Array[RelicData] = []
@export var synergies: Array[SynergyData] = []
## Reliquie proposte in ogni scelta.
@export var choices: int = 3


func relic_by_id(id: StringName) -> RelicData:
	for r: RelicData in relics:
		if r.id == id:
			return r
	return null
