class_name HealthComponent
extends Node
## Punti vita condivisi da giocatore e nemici.

signal health_changed(current: int, maximum: int)
signal damaged(amount: int)
signal died

@export var max_health: int = 3

var current: int = 0
var is_dead: bool = false


func _ready() -> void:
	if current == 0:
		current = max_health


func setup(maximum: int) -> void:
	max_health = maximum
	current = maximum
	is_dead = false
	health_changed.emit(current, max_health)


## Applica danno e restituisce quanto ne è stato inflitto davvero.
func take_damage(amount: int) -> int:
	if is_dead or amount <= 0:
		return 0
	var dealt: int = mini(amount, current)
	current -= dealt
	damaged.emit(dealt)
	health_changed.emit(current, max_health)
	if current <= 0:
		is_dead = true
		died.emit()
	return dealt


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	current = mini(current + amount, max_health)
	health_changed.emit(current, max_health)
