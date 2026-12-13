class_name BoltLook
extends Resource
## Aspetto di un proiettile di Samuele (dardo magico, freccia, ...). Solo grafica: i numeri sono in PlayerStats.

enum Style { ORB, ARROW }

@export var style: Style = Style.ORB
## Raggio del nucleo (orb) o mezza lunghezza (freccia), in px.
@export var radius: float = 4.0
@export var core_color: Color = Color(0.85, 0.95, 1.0, 1)
@export var glow_color: Color = Color(0.35, 0.6, 1.0, 0.55)
## Scia di particelle.
@export var trail: bool = true
