class_name StatusData
extends Resource
## Stato alterato applicabile a nemici e boss (fuoco, veleno, gelo, fulmine).

@export var id: StringName = &"status"
@export var title: String = ""
## Colore della tinta sul bersaglio, dei numeri di danno e dell'indicatore sopra la testa.
@export var color: Color = Color.WHITE
## Durata in secondi; riapplicare lo stato la rinnova.
@export var duration: float = 3.0
## Danno periodico (0 = nessuno), moltiplicato per i cumuli.
@export var tick_damage: int = 0
@export var tick_interval: float = 1.0
## Rallentamento dei movimenti: 0 = nessuno, 0.5 = metà velocità.
@export_range(0.0, 0.9) var slow: float = 0.0
## Stordimento all'applicazione (secondi; i boss lo subiscono ridotto).
@export var stun_time: float = 0.0
@export var max_stacks: int = 1
