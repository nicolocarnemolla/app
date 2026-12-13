class_name RelicData
extends Resource
## Reliquia: oggetto passivo che dura tutta la run. Può modificare le statistiche e avere effetti a innesco.

@export var id: StringName = &"relic"
@export var title: String = ""
@export_multiline var description: String = ""
@export var color: Color = Color(0.9, 0.8, 0.5)
## Icona di PixelIcons.
@export var icon: StringName = &"relic"
## Etichette per le sinergie (Fuoco, Gelo, Veleno, Tempesta, Sangue, Ombra).
@export var tags: Array[StringName] = []
@export var modifiers: Array[StatModifier] = []
@export var effects: Array[RelicEffect] = []


func apply_to(stats: PlayerStats) -> void:
	for modifier: StatModifier in modifiers:
		modifier.apply_to(stats)
