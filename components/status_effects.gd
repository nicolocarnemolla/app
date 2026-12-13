class_name StatusEffects
extends Node2D
## Stati alterati attivi su un nemico o un boss: danno periodico, rallentamento, stordimento.
## Disegna un indicatore colorato per ogni stato sopra la testa e tinge lo sprite del bersaglio.

## Danno periodico da applicare al proprietario.
signal tick_damage(amount: int, color: Color)

## Altezza degli indicatori sopra i piedi.
@export var head_height: float = 40.0
## Moltiplicatore della durata dello stordimento (i boss lo subiscono ridotto).
var stun_multiplier: float = 1.0
## Sprite da tingere con il colore dello stato più recente.
var tint_target: CanvasItem = null
## Falso dopo la morte del proprietario.
var enabled: bool = true

var _entries: Array[Entry] = []
var _stun_left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	z_index = 30


## Applica (o rinnova e cumula) uno stato.
func apply(status: StatusData, stacks: int = 1) -> void:
	if not enabled or status == null:
		return
	var entry: Entry = _find(status.id)
	if entry == null:
		entry = Entry.new()
		entry.data = status
		entry.tick_left = status.tick_interval
		_entries.append(entry)
	else:
		# L'ultimo stato applicato è quello che tinge lo sprite.
		_entries.erase(entry)
		_entries.append(entry)
	entry.stacks = mini(entry.stacks + stacks, maxi(1, status.max_stacks))
	entry.time_left = status.duration
	if status.stun_time > 0.0:
		_stun_left = maxf(_stun_left, status.stun_time * stun_multiplier)
	_update_tint()
	queue_redraw()


func has_status(id: StringName) -> bool:
	return _find(id) != null


func stacks_of(id: StringName) -> int:
	var entry: Entry = _find(id)
	return entry.stacks if entry != null else 0


func active_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: Entry in _entries:
		ids.append(entry.data.id)
	return ids


func speed_multiplier() -> float:
	var result: float = 1.0
	for entry: Entry in _entries:
		result *= 1.0 - entry.data.slow
	return 0.0 if is_stunned() else result


func is_stunned() -> bool:
	return _stun_left > 0.0


func clear() -> void:
	enabled = false
	_entries.clear()
	_stun_left = 0.0
	_update_tint()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _entries.is_empty() and _stun_left <= 0.0:
		return
	_time += delta
	_stun_left = maxf(0.0, _stun_left - delta)
	var expired: bool = false
	for entry: Entry in _entries.duplicate():
		entry.time_left -= delta
		if entry.data.tick_damage > 0:
			entry.tick_left -= delta
			if entry.tick_left <= 0.0:
				entry.tick_left += entry.data.tick_interval
				tick_damage.emit(entry.data.tick_damage * entry.stacks, entry.data.color)
				if not enabled:
					return
		if entry.time_left <= 0.0:
			_entries.erase(entry)
			expired = true
	if expired:
		_update_tint()
	queue_redraw()


func _update_tint() -> void:
	if tint_target == null or not is_instance_valid(tint_target):
		return
	var tint: Color = Color.WHITE
	if not _entries.is_empty():
		tint = Color.WHITE.lerp(_entries[-1].data.color, 0.45)
	tint.a = tint_target.modulate.a
	tint_target.modulate = tint


func _draw() -> void:
	var n: int = _entries.size()
	var top: Vector2 = Vector2(0, -head_height)
	for i: int in n:
		var entry: Entry = _entries[i]
		var pos: Vector2 = top + Vector2((float(i) - float(n - 1) * 0.5) * 7.0, sin(_time * 4.0 + float(i)) * 1.0)
		var blink: float = 1.0 if entry.time_left > 0.6 or fmod(_time * 8.0, 1.0) < 0.5 else 0.3
		draw_circle(pos, 3.0, Color(0, 0, 0, 0.6 * blink))
		draw_circle(pos, 2.0, Color(entry.data.color, blink))
		if entry.stacks > 1:
			draw_circle(pos + Vector2(2.5, -2.5), 1.2, Color(1, 1, 1, blink))
	if is_stunned():
		# Stelline che girano intorno alla testa.
		for k: int in 3:
			var a: float = _time * 7.0 + TAU * float(k) / 3.0
			var p: Vector2 = top + Vector2(0, 6) + Vector2(cos(a) * 9.0, sin(a) * 3.0)
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(1, 0.95, 0.4))


func _find(id: StringName) -> Entry:
	for entry: Entry in _entries:
		if entry.data.id == id:
			return entry
	return null


class Entry:
	var data: StatusData
	var stacks: int = 0
	var time_left: float = 0.0
	var tick_left: float = 0.0
