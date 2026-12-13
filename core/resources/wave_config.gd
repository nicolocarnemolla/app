class_name WaveConfig
extends Resource
## Ondate di una stanza.

## Numero di nemici per ondata.
@export var wave_sizes: Array[int] = [3, 5, 7]
@export var enemy_scene: PackedScene
## Pausa prima della prima ondata e tra un'ondata e l'altra (s).
@export var first_wave_delay: float = 1.0
@export var between_waves_delay: float = 1.8
## Intervallo tra la comparsa di un nemico e il successivo nella stessa ondata (s).
@export var spawn_stagger: float = 0.25
## Distanza minima dal giocatore per un punto di spawn (px).
@export var min_spawn_distance_from_player: float = 140.0
## Distanza dai muri dei punti di spawn (in tile, verso l'interno).
@export var spawn_margin_tiles: int = 2
