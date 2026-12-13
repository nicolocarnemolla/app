class_name HitData
extends RefCounted
## Descrive un colpo: chi lo infligge, quanto danno e con che knockback.

var damage: int = 1
## Vettore del knockback (direzione × forza in px/s).
var knockback: Vector2 = Vector2.ZERO
var source_position: Vector2 = Vector2.ZERO
var source: Node = null
## Falso per i colpi generati dalle reliquie: non fanno scattare altri effetti "a colpo".
var procs: bool = true
## Stato alterato applicato al bersaglio (facoltativo).
var status: StatusData = null
