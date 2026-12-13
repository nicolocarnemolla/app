class_name TouchConfig
extends Resource
## Parametri dei controlli touch (in px della risoluzione base 640×360).

@export var joystick_radius: float = 60.0
## Zona morta in frazione del raggio.
@export var joystick_deadzone: float = 0.15
## Frazione della larghezza dello schermo riservata al joystick.
@export var joystick_zone_width: float = 0.5
@export var joystick_opacity: float = 0.45

@export var attack_button_radius: float = 34.0
@export var small_button_radius: float = 24.0
## Posizioni dei pulsanti misurate dall'angolo in basso a destra.
@export var attack_button_offset: Vector2 = Vector2(-62, -62)
@export var dodge_button_offset: Vector2 = Vector2(-128, -40)
@export var cast_button_offset: Vector2 = Vector2(-50, -138)
@export var button_opacity: float = 0.5
## Mostra i controlli touch anche senza touchscreen (utile per test con il mouse).
@export var force_visible: bool = false
