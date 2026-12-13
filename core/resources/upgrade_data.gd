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
## Classi a cui può essere proposto (vuoto = tutte).
@export var classes: Array[StringName] = []


func allowed_for(class_id: StringName) -> bool:
	return classes.is_empty() or classes.has(class_id)


func apply_to(stats: PlayerStats) -> void:
	for modifier: StatModifier in modifiers:
		modifier.apply_to(stats)
