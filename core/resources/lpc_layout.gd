class_name LpcLayout
extends Resource
## Layout configurabile di uno spritesheet LPC (frame 64×64, 13 colonne nel formato standard).

@export var frame_size: Vector2i = Vector2i(64, 64)
@export var columns: int = 13
## Distanza in px tra i piedi del personaggio e il bordo inferiore del frame.
@export var feet_margin: int = 2
@export var animations: Array[LpcAnimation] = []

const DIRECTIONS: Array[StringName] = [&"up", &"left", &"down", &"right"]


## Numero minimo di righe richieste dal layout.
func required_rows() -> int:
	var rows: int = 0
	for anim: LpcAnimation in animations:
		var last_row: int = anim.row + (4 if anim.directional else 1)
		rows = maxi(rows, last_row)
	return rows


## Dimensione minima (px) che deve avere lo spritesheet.
func required_size() -> Vector2i:
	return Vector2i(columns * frame_size.x, required_rows() * frame_size.y)


func find(anim_name: StringName) -> LpcAnimation:
	for anim: LpcAnimation in animations:
		if anim.name == anim_name:
			return anim
	return null
