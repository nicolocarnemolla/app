class_name LpcAnimation
extends Resource
## Una animazione dentro uno spritesheet LPC.

## Nome base (es. "walk"): se direzionale diventa "walk_up", "walk_left", "walk_down", "walk_right".
@export var name: StringName = &"walk"
## Prima riga dello spritesheet. Per le animazioni direzionali le 4 righe successive sono su, sinistra, giù, destra.
@export var row: int = 0
@export var directional: bool = true
## Primo frame (colonna) e numero di frame.
@export var start_frame: int = 0
@export var frame_count: int = 1
@export var fps: float = 10.0
@export var loop: bool = false
