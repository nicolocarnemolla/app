class_name FeelConfig
extends Resource
## Parametri di "game feel": regolabili senza toccare il codice.

@export_group("Hit-stop")
@export var hitstop_enabled: bool = true
## Durata dell'hit-stop quando Samuele colpisce (s): 50–70 ms.
@export var hitstop_on_enemy_hit: float = 0.055
@export var hitstop_on_enemy_kill: float = 0.075
@export var hitstop_on_player_hurt: float = 0.07
## Scala del tempo durante l'hit-stop (0 = fermo).
@export var hitstop_time_scale: float = 0.0

@export_group("Screen shake")
@export var shake_enabled: bool = true
## "Trauma" aggiunto (0–1); lo shake è proporzionale a trauma².
@export var shake_on_enemy_hit: float = 0.25
@export var shake_on_enemy_kill: float = 0.35
@export var shake_on_player_hurt: float = 0.6
@export var shake_on_cast: float = 0.1
@export var shake_max_offset: Vector2 = Vector2(8, 6)
@export var shake_max_roll_degrees: float = 0.0
@export var shake_decay: float = 2.2
@export var shake_noise_speed: float = 40.0

@export_group("Flash")
@export var hit_flash_color: Color = Color(1, 1, 1, 1)
@export var hit_flash_time: float = 0.12
@export var telegraph_flash_color: Color = Color(1, 0.15, 0.1, 1)
@export var telegraph_flash_strength: float = 0.75

@export_group("Knockback")
## Attrito che smorza il knockback (px/s²).
@export var knockback_friction: float = 900.0

@export_group("Particelle e numeri")
@export var hit_sparks_enabled: bool = true
@export var damage_numbers_enabled: bool = true
@export var damage_number_rise: float = 18.0
@export var damage_number_time: float = 0.55

@export_group("Schivata")
@export var dodge_ghost_enabled: bool = true
@export var dodge_ghost_fade_time: float = 0.2
@export var dodge_ghost_color: Color = Color(0.55, 0.8, 1.0, 0.6)

@export_group("Fine partita")
## Attesa prima di mostrare Game Over / Vittoria (s, tempo reale).
@export var end_screen_delay: float = 1.2
