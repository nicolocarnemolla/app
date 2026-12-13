class_name Hitbox
extends Area2D
## Zona che infligge colpi alle Hurtbox che la sovrappongono mentre è attiva.
## - non continua: colpisce ogni Hurtbox al massimo una volta per attivazione (attacchi);
## - continua: colpisce ogni volta che la Hurtbox è colpibile (danno da contatto; il ritmo lo dà l'invulnerabilità).

signal hit_landed(hurtbox: Hurtbox, hit: HitData)

@export var damage: int = 1
@export var knockback_force: float = 150.0
@export var continuous: bool = false

## Se diversa da zero, direzione fissa del knockback; altrimenti dal centro dell'hitbox verso il bersaglio.
var knockback_direction: Vector2 = Vector2.ZERO
## Chi infligge il colpo.
var source: Node = null
## Vedi HitData.procs e HitData.status.
var procs: bool = true
var status: StatusData = null
var active: bool = false:
	set(value):
		if value and not active:
			_already_hit.clear()
		active = value

var _already_hit: Dictionary[Hurtbox, bool] = {}


func _ready() -> void:
	monitoring = true
	monitorable = false


func _physics_process(_delta: float) -> void:
	if not active:
		return
	for area: Area2D in get_overlapping_areas():
		var hurtbox: Hurtbox = area as Hurtbox
		if hurtbox == null or not hurtbox.can_be_hit():
			continue
		if not continuous and _already_hit.has(hurtbox):
			continue
		var hit: HitData = _make_hit(hurtbox)
		_already_hit[hurtbox] = true
		hurtbox.receive_hit(hit)
		hit_landed.emit(hurtbox, hit)
		if not active:
			return


func _make_hit(hurtbox: Hurtbox) -> HitData:
	var hit: HitData = HitData.new()
	hit.damage = damage
	hit.source = source if source != null else self
	hit.source_position = global_position
	hit.procs = procs
	hit.status = status
	var dir: Vector2 = knockback_direction
	if dir == Vector2.ZERO:
		dir = global_position.direction_to(hurtbox.global_position)
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
	hit.knockback = dir.normalized() * knockback_force
	return hit
