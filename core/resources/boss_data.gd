class_name BossData
extends Resource
## Dati del boss: tutti i tempi di preavviso e i danni sono qui.

@export var display_name: String = "Boss"
@export var visual: CharacterVisual
@export var max_health: int = 60
@export var move_speed: float = 45.0
@export var knockback_multiplier: float = 0.15
@export var contact_damage: int = 1
@export var contact_knockback: float = 160.0
@export var intro_time: float = 1.4
@export var attack_cooldown: float = 0.45
## Durata dello stordimento subito dagli stati alterati (frazione di quella dei nemici).
@export_range(0.0, 1.0) var stun_multiplier: float = 0.35

@export_group("Fase 2")
## Sotto questa frazione di vita inizia la fase 2.
@export_range(0.0, 1.0) var phase2_threshold: float = 0.5
@export var phase2_speed_multiplier: float = 1.3
## Moltiplicatore dei tempi di preavviso in fase 2 (resta leggibile: mai sotto 0,5 s).
@export var phase2_windup_multiplier: float = 0.85
@export var phase_shift_time: float = 1.1

@export_group("Fendente")
@export var sweep_trigger_range: float = 72.0
@export var sweep_windup: float = 0.75
@export var sweep_radius: float = 66.0
@export var sweep_arc_degrees: float = 170.0
@export var sweep_active_time: float = 0.14
@export var sweep_recover: float = 0.65
@export var sweep_damage: int = 2
@export var sweep_knockback: float = 280.0
@export var sweep_step_speed: float = 120.0

@export_group("Evocazione")
@export var summon_scene: PackedScene
## Fase da cui il boss evoca.
@export var summon_phase: int = 1
@export var summon_count: int = 2
## Ogni quanti attacchi evoca (se i servitori vivi sono meno di max_minions).
@export var summon_every: int = 3
@export var max_minions: int = 3
@export var summon_windup: float = 1.0
@export var summon_distance: float = 70.0

@export_group("Anello di proiettili")
@export var ring_projectile: ProjectileData
## Fase da cui il boss usa l'anello (Morvath: solo in fase 2).
@export var ring_phase: int = 2
@export var ring_count: int = 12
@export var ring_waves: int = 2
@export var ring_wave_interval: float = 0.35
@export var ring_every: int = 2
@export var ring_windup: float = 0.8

## Gli attacchi seguenti sono disattivati con `*_every = 0`. Ognuno scatta quando il numero
## del prossimo attacco è multiplo di `*_every` e il boss è almeno nella fase `*_phase`.
@export_group("Carica")
@export var charge_every: int = 0
@export var charge_phase: int = 1
@export var charge_windup: float = 0.8
@export var charge_speed: float = 360.0
@export var charge_time: float = 0.6
@export var charge_width: float = 30.0
@export var charge_damage: int = 2
@export var charge_knockback: float = 300.0

@export_group("Raffica")
@export var volley_every: int = 0
@export var volley_phase: int = 1
@export var volley_projectile: ProjectileData
@export var volley_count: int = 5
@export var volley_spread_degrees: float = 50.0
@export var volley_shots: int = 1
@export var volley_interval: float = 0.25
@export var volley_windup: float = 0.75

@export_group("Schianto")
@export var slam_every: int = 0
@export var slam_phase: int = 1
@export var slam_windup: float = 0.9
@export var slam_radius: float = 80.0
@export var slam_damage: int = 2
@export var slam_knockback: float = 320.0
@export var slam_active_time: float = 0.15

@export_group("Morte")
@export var death_time: float = 1.6
