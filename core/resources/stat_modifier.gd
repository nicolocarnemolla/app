class_name StatModifier
extends Resource
## Modifica una proprietà di PlayerStats: nuovo valore = valore × multiply + add.

## Nome della proprietà di PlayerStats (es. "attack_damage", "cast_cooldown").
@export var stat: StringName = &""
@export var multiply: float = 1.0
@export var add: float = 0.0


func apply_to(stats: PlayerStats) -> void:
	if not stat in stats:
		push_warning("StatModifier: statistica sconosciuta %s" % stat)
		return
	var current: Variant = stats.get(stat)
	if typeof(current) == TYPE_INT:
		var as_int: int = current
		stats.set(stat, roundi(float(as_int) * multiply + add))
	else:
		var as_float: float = current
		stats.set(stat, as_float * multiply + add)
