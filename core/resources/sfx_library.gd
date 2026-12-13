class_name SfxLibrary
extends Resource
## Associa un identificatore di suono a uno stream. Le voci senza file sono ammesse (nessun suono).

@export var streams: Dictionary[StringName, AudioStream] = {}
@export var volume_db: Dictionary[StringName, float] = {}
