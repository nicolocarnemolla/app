class_name PlayerStats
extends Resource

enum PrimaryMode { SLASH, SHOT }
## Parametri di gameplay di Samuele. Tutti i valori sono qui: nessun numero cablato in player.gd.

@export_group("Salute")
@export var max_health: int = 6
## Invulnerabilità dopo aver subito un colpo (s).
@export var hurt_invulnerability_time: float = 0.8
## Durata dello stordimento quando si subisce un colpo (s).
@export var hurt_stun_time: float = 0.2
## Frequenza del lampeggio durante l'invulnerabilità (lampeggi/s).
@export var invulnerability_blink_rate: float = 15.0
## Moltiplicatore del knockback ricevuto dai nemici.
@export var knockback_taken_multiplier: float = 1.0

@export_group("Movimento")
@export var move_speed: float = 110.0
## Tempo per raggiungere la velocità massima (s).
@export var acceleration_time: float = 0.06
## Tempo per fermarsi (s).
@export var deceleration_time: float = 0.05

@export_group("Attacco base")
## SLASH: fendente con combo e hitbox ad arco. SHOT: proiettile (freccia, dardo arcano...).
@export var primary_mode: PrimaryMode = PrimaryMode.SLASH
## Animazione LPC dell'attacco base (slash, thrust, shoot, spellcast).
@export var primary_animation: StringName = &"slash"
@export var attack_damage: int = 1
@export var attack_duration: float = 0.35
## Finestra in cui l'hitbox è attiva, in secondi dall'inizio dell'attacco.
@export var attack_active_start: float = 0.1
@export var attack_active_end: float = 0.22
## Ripremendo attacco negli ultimi N secondi dell'attacco parte il colpo successivo della combo.
@export var combo_window: float = 0.15
@export var combo_hits: int = 2
## Danno del colpo finale della combo.
@export var combo_finisher_damage: int = 1
## Raggio e ampiezza (gradi) dell'arco dell'hitbox.
@export var attack_radius: float = 34.0
@export var attack_arc_degrees: float = 130.0
## Altezza (px sopra i piedi) da cui parte l'arco.
@export var attack_origin_height: float = 16.0
## Piccolo passo in avanti durante l'attacco (px/s).
@export var attack_step_speed: float = 45.0
## Knockback inflitto (px/s iniziali): colpo normale e colpo finale.
@export var attack_knockback: float = 150.0
@export var combo_finisher_knockback: float = 230.0

@export_group("Attacco base a distanza (SHOT)")
## Il colpo parte a `attack_active_start`; dura `attack_duration`; danno `attack_damage`, knockback `attack_knockback`.
@export var shot_speed: float = 260.0
@export var shot_lifetime: float = 1.0
@export var shot_pierce: int = 0
@export var shot_count: int = 1
@export var shot_spread_degrees: float = 10.0
@export var shot_look: BoltLook

@export_group("Schivata")
@export var dodge_duration: float = 0.25
@export var dodge_speed: float = 280.0
@export var dodge_cooldown: float = 0.6
## Intervallo tra le "immagini fantasma" della schivata (s).
@export var dodge_ghost_interval: float = 0.04

@export_group("Abilità speciale")
## Animazione LPC dell'abilità speciale.
@export var cast_animation: StringName = &"spellcast"
## Aspetto dei proiettili dell'abilità (null = dardo magico).
@export var bolt_look: BoltLook
@export var cast_damage: int = 2
@export var cast_cooldown: float = 1.5
@export var cast_duration: float = 0.4
## Istante (s dall'inizio) in cui parte il proiettile.
@export var cast_release_time: float = 0.22
@export var bolt_speed: float = 220.0
@export var bolt_lifetime: float = 1.6
@export var bolt_knockback: float = 120.0
## Nemici che un dardo può attraversare prima di fermarsi.
@export var bolt_pierce: int = 0
## Dardi per lancio (a ventaglio).
@export var bolt_count: int = 1
@export var bolt_spread_degrees: float = 14.0

@export_group("Input")
## Un attacco o una schivata premuti entro questo tempo dalla fine dell'azione corrente vengono eseguiti.
@export var input_buffer_time: float = 0.1
