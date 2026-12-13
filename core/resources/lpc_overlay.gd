class_name LpcOverlay
extends Resource
## Livello aggiuntivo di uno sprite LPC con frame più grandi del normale (es. spada "oversize" 192×192
## nell'animazione slash). Viene riprodotto in sincronia con l'animazione omonima del personaggio.

@export_file("*.png") var sprite_path: String = ""
@export var frame_size: Vector2i = Vector2i(192, 192)
## Animazione coperta dall'overlay (nome, righe, frame, fps): il nome deve coincidere con quella del corpo.
@export var animation: LpcAnimation
## Disegnato dietro al personaggio (parte posteriore dell'arma).
@export var behind_character: bool = false


## Layout equivalente, per riusare il builder di SpriteFrames.
func to_layout() -> LpcLayout:
	var layout: LpcLayout = LpcLayout.new()
	layout.frame_size = frame_size
	layout.columns = animation.start_frame + animation.frame_count
	layout.animations = [animation]
	return layout
