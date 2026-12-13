class_name Fx
extends RefCounted
## Punto unico per generare gli effetti visivi (tutti in pool e regolabili da FeelConfig).

const HIT_SPARK: PackedScene = preload("res://fx/HitSpark.tscn")
const DAMAGE_NUMBER: PackedScene = preload("res://fx/DamageNumber.tscn")
const DODGE_GHOST: PackedScene = preload("res://fx/DodgeGhost.tscn")
const SPAWN_EFFECT: PackedScene = preload("res://fx/SpawnEffect.tscn")
const NOVA_EFFECT: PackedScene = preload("res://fx/NovaEffect.tscn")

const ENEMY_DAMAGE_COLOR: Color = Color(1, 1, 1, 1)
const PLAYER_DAMAGE_COLOR: Color = Color(1, 0.35, 0.3, 1)
const HEAL_COLOR: Color = Color(0.45, 1, 0.5, 1)


static func hit_spark(at: Vector2, dir: Vector2) -> void:
	if not Game.feel.hit_sparks_enabled:
		return
	var spark: HitSpark = Pools.acquire(HIT_SPARK) as HitSpark
	spark.play(at, dir)


static func damage_number(at: Vector2, amount: int, color: Color) -> void:
	if not Game.feel.damage_numbers_enabled:
		return
	var number: DamageNumber = Pools.acquire(DAMAGE_NUMBER) as DamageNumber
	number.play(at, amount, color)


static func dodge_ghost(tex: Texture2D, at: Vector2, sprite_offset: Vector2) -> void:
	var feel: FeelConfig = Game.feel
	if not feel.dodge_ghost_enabled or tex == null:
		return
	var ghost: DodgeGhost = Pools.acquire(DODGE_GHOST) as DodgeGhost
	ghost.play(tex, at, sprite_offset, feel.dodge_ghost_color, feel.dodge_ghost_fade_time)


static func spawn_effect(at: Vector2, duration: float) -> void:
	var effect: SpawnEffect = Pools.acquire(SPAWN_EFFECT) as SpawnEffect
	effect.play(at, duration)


static func nova(at: Vector2, radius: float, color: Color) -> void:
	var effect: NovaEffect = Pools.acquire(NOVA_EFFECT) as NovaEffect
	effect.play(at, radius, color)
