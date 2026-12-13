class_name RoomData
extends Resource
## Descrizione data-driven di una stanza (dimensioni in tile, ostacoli, ondate).

@export var tile_size: int = 32
## Dimensioni totali in tile, muri compresi (2×2 schermi da 640×360 ≈ 40×22 tile).
@export var size_tiles: Vector2i = Vector2i(40, 22)
## Ostacoli (colonne) come rettangoli in coordinate tile.
@export var obstacles: Array[Rect2i] = []
## Tile di partenza di Samuele.
@export var player_spawn: Vector2i = Vector2i(20, 11)
@export var waves: WaveConfig
## Probabilità che una tile di pavimento usi la variante.
@export var floor_variant_chance: float = 0.08
