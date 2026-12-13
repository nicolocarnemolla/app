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
## Moltiplicatore dei tempi di preavviso in fase 2 (resta leggibile: mai sotto ~0.5 s).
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
@export var summon_count: int = 2
## Ogni quanti attacchi evoca (se i servitori vivi sono meno di max_minions).
@export var summon_every: int = 3
@export var max_minions: int = 3
@export var summon_windup: float = 1.0
@export var summon_distance: float = 70.0

@export_group("Anello di schegge (fase 2)")
@export var ring_projectile: ProjectileData
@export var ring_count: int = 12
@export var ring_waves: int = 2
@export var ring_wave_interval: float = 0.35
@export var ring_every: int = 2
@export var ring_windup: float = 0.8

@export_group("Morte")
@export var death_time: float = 1.6
