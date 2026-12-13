class_name ClassData
extends Resource
## Classe giocabile di Samuele: statistiche, aspetto e costo di sblocco. Aggiungerne una non richiede codice.

@export var id: StringName = &"guerriero"
@export var display_name: String = ""
@export_multiline var description: String = ""
## Riga breve per attacco base e abilità speciale (pannello di scelta).
@export var primary_label: String = ""
@export var secondary_label: String = ""
@export var stats: PlayerStats
@export var visual: CharacterVisual
## Braci per sbloccarla (0 = disponibile da subito).
@export var unlock_cost: int = 0
@export var color: Color = Color(1, 0.85, 0.4)
