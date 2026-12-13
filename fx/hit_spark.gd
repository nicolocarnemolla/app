class_name HitSpark
extends CPUParticles2D
## Scintille all'impatto (in pool).


func _ready() -> void:
	finished.connect(_on_finished)


func play(at: Vector2, dir: Vector2) -> void:
	global_position = at
	direction = dir if dir != Vector2.ZERO else Vector2.UP
	restart()


func _on_finished() -> void:
	Pools.release(self)
