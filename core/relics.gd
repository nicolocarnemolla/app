extends Node
## Autoload "Relics": catalogo di reliquie e sinergie ed esecuzione dei loro effetti a innesco.
## Ascolta gli eventi di combattimento di Game; gli effetti attivi sono in Run.effects.

const CATALOG_PATH: String = "res://data/relic_catalog.tres"
const BOLT_SCENE: PackedScene = preload("res://entities/projectiles/MagicBolt.tscn")
const RING_SPEED: float = 210.0
const RING_LIFETIME: float = 0.7
const RING_KNOCKBACK: float = 90.0

## Caricato nell'inizializzatore: le scene possono usarlo già nel loro _enter_tree.
var catalog: RelicCatalog = load(CATALOG_PATH) as RelicCatalog

## Ricarica residua per effetto.
var _cooldowns: Dictionary[RelicEffect, float] = {}


func _ready() -> void:
	Game.enemy_hit.connect(_on_enemy_hit)
	Game.enemy_killed.connect(func(target: Node2D) -> void: trigger(RelicEffect.Trigger.KILL, target))
	Game.player_dodged.connect(func() -> void: trigger(RelicEffect.Trigger.DODGE))
	Game.player_hurt.connect(func(_amount: int) -> void: trigger(RelicEffect.Trigger.HURT))
	Game.player_cast.connect(func() -> void: trigger(RelicEffect.Trigger.CAST))
	Game.room_entered.connect(_on_room_entered)
	Game.room_cleared.connect(func() -> void: trigger(RelicEffect.Trigger.ROOM_CLEAR))


func _physics_process(delta: float) -> void:
	if _cooldowns.is_empty():
		return
	for effect: RelicEffect in _cooldowns.keys():
		var left: float = _cooldowns[effect] - delta
		if left <= 0.0:
			_cooldowns.erase(effect)
		else:
			_cooldowns[effect] = left


func reset_cooldowns() -> void:
	_cooldowns.clear()


## Esegue gli effetti attivi con questo innesco. `target` è il nemico colpito o ucciso (se c'è).
func trigger(kind: RelicEffect.Trigger, target: Node2D = null) -> void:
	if not Run.active or Run.finished:
		return
	var player: Player = Game.player
	if player == null or not is_instance_valid(player) or player.is_dead():
		return
	for effect: RelicEffect in Run.effects:
		if effect.trigger != kind or _cooldowns.has(effect):
			continue
		if effect.chance < 1.0 and not RNG.chance(effect.chance):
			continue
		if effect.cooldown > 0.0:
			_cooldowns[effect] = effect.cooldown
		execute(effect, player, target)


func execute(effect: RelicEffect, player: Player, target: Node2D) -> void:
	var has_target: bool = target != null and is_instance_valid(target)
	match effect.action:
		RelicEffect.Action.HEAL:
			var before: int = player.health.current
			player.health.heal(effect.amount)
			var healed: int = player.health.current - before
			if healed > 0:
				Fx.damage_number(player.global_position + Vector2(0, -36), healed, Fx.HEAL_COLOR)
		RelicEffect.Action.NOVA:
			var center: Vector2 = target.global_position if effect.at_target and has_target else player.global_position
			nova(center, effect.radius, effect.amount, effect.status, effect.color)
		RelicEffect.Action.RING:
			ring(player, effect.count, effect.amount, effect.status, effect.color)
		RelicEffect.Action.STATUS:
			if has_target:
				var effects: StatusEffects = status_of(target)
				if effects != null:
					effects.apply(effect.status, maxi(1, effect.amount))
		RelicEffect.Action.CURRENCY:
			Run.add_currency(effect.amount)
			Fx.damage_number(player.global_position + Vector2(0, -36), effect.amount, PixelIcons.COLORS[&"ember"])
		RelicEffect.Action.SHIELD:
			player.grant_shield(effect.duration)


## Onda di danno: colpisce (e altera) tutti i nemici entro il raggio.
func nova(center: Vector2, radius: float, damage: int, status: StatusData, color: Color) -> void:
	Fx.nova(center, radius, color)
	Game.shake(0.12)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or enemy.global_position.distance_to(center) > radius:
			continue
		if status != null:
			var effects: StatusEffects = status_of(enemy)
			if effects != null:
				effects.apply(status)
		if damage > 0:
			if enemy is EnemyBase:
				(enemy as EnemyBase).take_effect_damage(damage, color)
			elif enemy is Boss:
				(enemy as Boss).take_effect_damage(damage, color)


## Anello di proiettili intorno a Samuele (non fanno scattare effetti "a colpo").
func ring(player: Player, count: int, damage: int, status: StatusData, color: Color) -> void:
	var origin: Vector2 = player.global_position + Vector2(0, -player.stats.attack_origin_height)
	var n: int = maxi(1, count)
	var look: BoltLook = BoltLook.new()
	look.core_color = Color(1, 1, 1).lerp(color, 0.3)
	look.glow_color = Color(color, 0.55)
	look.radius = 3.0
	for i: int in n:
		var dir: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / float(n))
		var bolt: MagicBolt = Pools.acquire(BOLT_SCENE) as MagicBolt
		bolt.pierce = 0
		bolt.look = look
		bolt.procs = false
		bolt.status = status
		bolt.launch(origin, dir, RING_SPEED, damage, RING_KNOCKBACK, RING_LIFETIME, player)


## Stati alterati di un nemico o di un boss (null per altri nodi).
static func status_of(node: Node) -> StatusEffects:
	if node is EnemyBase:
		return (node as EnemyBase).status
	if node is Boss:
		return (node as Boss).status
	return null


func _on_enemy_hit(target: Node2D, _hit: HitData, _dealt: int) -> void:
	trigger(RelicEffect.Trigger.HIT, target)


func _on_room_entered() -> void:
	reset_cooldowns()
	trigger(RelicEffect.Trigger.ROOM_ENTER)
