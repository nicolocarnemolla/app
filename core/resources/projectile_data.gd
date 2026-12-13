class_name ProjectileData
extends Resource
## Proiettile nemico (frecce, sfere magiche, schegge d'osso).

@export var speed: float = 160.0
@export var damage: int = 1
@export var lifetime: float = 2.5
@export var radius: float = 4.0
@export var knockback: float = 120.0
## Gradi al secondo con cui insegue il giocatore (0 = dritto).
@export var homing_turn_rate: float = 0.0
## Disegnato come freccia (linea) invece che come sfera.
@export var is_arrow: bool = false
@export var color: Color = Color(1, 0.9, 0.7)
@export var glow_color: Color = Color(1, 0.4, 0.2, 0.5)
