class_name UpgradeData
extends Resource
## Potenziamento della run ("Benedizione"): un insieme di modificatori alle statistiche di Samuele.

@export var id: StringName = &"upgrade"
@export var title: String = ""
@export_multiline var description: String = ""
@export var color: Color = Color(1, 0.85, 0.4)
@export var modifiers: Array[StatModifier] = []
## Quante volte si può prendere nella stessa run.
@export var max_stacks: int = 3


func apply_to(stats: PlayerStats) -> void:
	for modifier: StatModifier in modifiers:
		modifier.apply_to(stats)
