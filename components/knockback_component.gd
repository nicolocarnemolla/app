class_name KnockbackComponent
extends Node
## Spinta temporanea che si somma al movimento e si smorza con l'attrito definito in FeelConfig.

var velocity: Vector2 = Vector2.ZERO


func apply(impulse: Vector2) -> void:
	velocity = impulse


## Da chiamare a ogni frame di fisica: restituisce la velocità di knockback corrente.
func update(delta: float) -> Vector2:
	velocity = velocity.move_toward(Vector2.ZERO, Game.feel.knockback_friction * delta)
	return velocity


func clear() -> void:
	velocity = Vector2.ZERO
