class_name TileTheme
extends Resource
## Grafica delle tile di un bioma. Ogni lista può avere più varianti (scelte a caso con il seed della stanza).
## Se il tema manca, RoomTiles usa le tile segnaposto generate a codice.

@export var floors: Array[Texture2D] = []
## Peso di ciascuna variante di pavimento (stessa lunghezza di floors; se vuoto pesano tutte uguale).
@export var floor_weights: Array[float] = []
## Pavimento speciale sotto il punto F nelle stanze tesoro, falò e boss.
@export var feature_floor: Texture2D
## Facciata del muro: usata quando sotto il muro c'è pavimento (muro visto di fronte).
@export var wall_faces: Array[Texture2D] = []
## Sommità del muro: tutti gli altri muri.
@export var wall_tops: Array[Texture2D] = []
@export var pillars: Array[Texture2D] = []
@export_group("Decorazioni")
## Decorazioni sparse sul pavimento (sfondo trasparente, nessuna collisione).
@export var decorations: Array[Texture2D] = []
@export_range(0.0, 1.0) var decoration_chance: float = 0.03
@export_group("Porte")
@export var door_closed: Texture2D
@export var door_open: Texture2D
