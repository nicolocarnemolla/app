class_name RelicEffect
extends Resource
## Effetto a innesco di una reliquia (o di una sinergia): quando accade `trigger`,
## con probabilità `chance` e al massimo una volta ogni `cooldown` secondi, esegue `action`.

enum Trigger { HIT, KILL, DODGE, HURT, CAST, ROOM_ENTER, ROOM_CLEAR }
enum Action { HEAL, NOVA, RING, STATUS, CURRENCY, SHIELD }

@export var trigger: Trigger = Trigger.HIT
@export_range(0.0, 1.0) var chance: float = 1.0
@export var cooldown: float = 0.0
@export var action: Action = Action.STATUS
## Cura, Braci, danno dell'onda e dei proiettili.
@export var amount: int = 1
## Numero di proiettili dell'anello.
@export var count: int = 6
## Raggio dell'onda di danno.
@export var radius: float = 48.0
## Durata dello scudo.
@export var duration: float = 1.0
## L'onda parte dal bersaglio (nemico colpito o ucciso) invece che da Samuele.
@export var at_target: bool = false
## Stato applicato dall'azione STATUS, dall'onda e dai proiettili (facoltativo).
@export var status: StatusData
@export var color: Color = Color(1, 0.85, 0.5)
