class_name EnemyData
extends Resource
## Dati di un tipo di nemico. Un nuovo nemico che usa comportamenti esistenti richiede solo un nuovo .tres.

@export var display_name: String = "Nemico"

## Braci lasciate quando viene sconfitto.
@export var currency_reward: int = 1

@export_group("Aspetto")
@export var visual: CharacterVisual

@export_group("Salute")
@export var max_health: int = 3
## Stordimento dopo un colpo (s).
@export var stun_time: float = 0.3
## Moltiplicatore del knockback ricevuto (0 = immobile, 1 = pieno).
@export var knockback_multiplier: float = 1.0
## Se vero, un colpo interrompe il preavviso d'attacco.
@export var hit_interrupts_attack: bool = true

@export_group("Movimento")
@export var move_speed: float = 60.0
@export var wander_speed: float = 25.0
@export var wander_radius: float = 70.0
@export var wander_pause_min: float = 0.6
@export var wander_pause_max: float = 1.8
## Quanto il vagare tende verso il giocatore (0 = casuale, 1 = dritto verso di lui), così la stanza non si svuota di azione.
@export_range(0.0, 1.0) var wander_player_bias: float = 0.5
## Distanza entro cui inizia a inseguire il giocatore.
@export var engage_radius: float = 200.0
## Distanza oltre cui smette di inseguire (isteresi).
@export var disengage_radius: float = 280.0

@export_group("Comportamento")
## 0 = mischia (affondo), 1 = a distanza (proiettili), 2 = schianto (colpo ad area intorno a sé),
## 3 = esplosivo (si accende ed esplode, sé compreso). Un nemico nuovo con un comportamento esistente è solo un .tres.
@export_enum("Mischia:0", "Distanza:1", "Schianto:2", "Esplosivo:3") var behavior: int = 0
## Schianto ed Esplosivo: raggio del colpo ad area (cerchio di preavviso a terra).
@export var area_radius: float = 52.0
## A distanza: distanza ideale dal giocatore e distanza sotto cui indietreggia.
@export var preferred_distance: float = 140.0
@export var retreat_distance: float = 80.0
## A distanza: velocità di spostamento laterale mentre mantiene la distanza.
@export var strafe_speed: float = 22.0
@export var projectile: ProjectileData
@export var projectile_count: int = 1
@export var projectile_spread_degrees: float = 0.0
## Altezza (px sopra i piedi) da cui partono i proiettili.
@export var projectile_origin_height: float = 22.0

@export_group("Attacco")
## Distanza dal giocatore a cui inizia l'attacco.
@export var attack_range: float = 40.0
@export var attack_damage: int = 1
## Preavviso: lampeggio rosso + arretramento (s).
@export var windup_time: float = 0.4
@export var windup_backstep_speed: float = 22.0
@export var windup_blink_rate: float = 12.0
## Affondo.
@export var lunge_speed: float = 230.0
@export var lunge_time: float = 0.16
@export var recover_time: float = 0.55
## Animazione d'attacco (thrust, shoot, spellcast, slash) e frame tenuto fermo durante il preavviso.
@export var attack_animation: StringName = &"thrust"
@export var windup_frame: int = 1
## Disegna a terra la traiettoria dell'attacco durante il preavviso.
@export var telegraph_line: bool = false
@export var telegraph_width: float = 14.0
@export var telegraph_color: Color = Color(1, 0.15, 0.1, 0.45)
## Pausa minima tra due attacchi (s).
@export var attack_cooldown: float = 0.6
@export var attack_knockback: float = 170.0
## Dimensione dell'hitbox dell'affondo (px) e distanza dal centro.
@export var attack_hitbox_size: Vector2 = Vector2(26, 22)
@export var attack_hitbox_offset: float = 18.0

@export_group("Contatto")
@export var contact_damage: int = 1
@export var contact_knockback: float = 140.0

@export_group("Morte")
@export var death_anim_time: float = 0.5
@export var death_fade_time: float = 0.4

@export_group("Spawn")
## Durata dell'effetto di comparsa (s) prima che il nemico diventi attivo.
@export var spawn_time: float = 0.7
