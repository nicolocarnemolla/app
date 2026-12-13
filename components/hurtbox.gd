class_name Hurtbox
extends Area2D
## Zona che può ricevere colpi. Non applica danno da sé: emette `hit_received` e il proprietario decide.

signal hit_received(hit: HitData)

## Quando è vero i colpi vengono ignorati (schivata, invulnerabilità dopo un colpo, spawn, morte).
var invulnerable: bool = false
var enabled: bool = true


func _ready() -> void:
	monitoring = false
	monitorable = true


func can_be_hit() -> bool:
	return enabled and not invulnerable


func receive_hit(hit: HitData) -> void:
	hit_received.emit(hit)
