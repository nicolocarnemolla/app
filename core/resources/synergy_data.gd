class_name SynergyData
extends Resource
## Sinergia: si attiva quando si possiedono almeno `required` reliquie con l'etichetta `tag`.

@export var id: StringName = &"synergy"
@export var title: String = ""
@export_multiline var description: String = ""
@export var tag: StringName = &""
@export var required: int = 2
@export var color: Color = Color(1, 0.85, 0.5)
@export var icon: StringName = &"relic"
@export var modifiers: Array[StatModifier] = []
@export var effects: Array[RelicEffect] = []


func apply_to(stats: PlayerStats) -> void:
	for modifier: StatModifier in modifiers:
		modifier.apply_to(stats)
