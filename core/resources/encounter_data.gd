class_name EncounterData
extends Resource
## Un incontro di combattimento: una o più ondate, con la profondità del piano in cui può comparire.

@export var id: StringName = &"encounter"
@export var min_depth: int = 0
@export var max_depth: int = 99
@export var weight: float = 1.0
@export var waves: Array[EncounterWave] = []
@export_group("Tempi")
@export var first_wave_delay: float = 0.8
@export var between_waves_delay: float = 1.2
@export var spawn_stagger: float = 0.25
@export var min_spawn_distance_from_player: float = 130.0
