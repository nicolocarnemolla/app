class_name MetaUpgradeData
extends Resource
## Potenziamento permanente comprato al Rifugio con le Braci. I modificatori si applicano una volta per livello.

@export var id: StringName = &"meta"
@export var title: String = ""
@export_multiline var description: String = ""
@export var color: Color = Color(1, 0.7, 0.3)
## Costo di ogni livello (la lunghezza è il numero di livelli).
@export var costs: PackedInt32Array = PackedInt32Array([20])
@export var modifiers: Array[StatModifier] = []


func max_level() -> int:
	return costs.size()


## Costo del prossimo livello partendo da `level` (-1 se è già al massimo).
func cost_for(level: int) -> int:
	return costs[level] if level >= 0 and level < costs.size() else -1


func apply_to(stats: PlayerStats, level: int) -> void:
	for _i: int in clampi(level, 0, max_level()):
		for modifier: StatModifier in modifiers:
			modifier.apply_to(stats)
