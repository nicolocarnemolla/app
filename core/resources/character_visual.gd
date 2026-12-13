class_name CharacterVisual
extends Resource
## Come viene disegnato un personaggio: spritesheet LPC (se presente) oppure placeholder generato.

## Percorso dello spritesheet LPC (es. res://assets/sprites/samuele.png). Se il file non esiste si usa il placeholder.
@export_file("*.png") var sprite_path: String = ""
@export var layout: LpcLayout
## Livelli oversize opzionali (es. la spada durante lo slash). Se il file non esiste vengono ignorati.
@export var overlays: Array[LpcOverlay] = []
## Tinta applicata allo sprite (es. spettri semitrasparenti).
@export var tint: Color = Color(1, 1, 1, 1)
## Scala dello sprite (es. boss più grandi).
@export var scale: float = 1.0
@export_group("Placeholder")
@export var placeholder_body: Color = Color(0.25, 0.45, 0.85)
@export var placeholder_accent: Color = Color(1, 0.9, 0.4)
@export var placeholder_size: Vector2i = Vector2i(32, 48)
