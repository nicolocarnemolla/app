class_name FloorNode
extends RefCounted
## Un nodo (stanza) del grafo di un piano.

const REWARD_NONE: StringName = &"none"
const REWARD_UPGRADE: StringName = &"upgrade"
const REWARD_HEAL: StringName = &"heal"
const REWARD_MAX_HP: StringName = &"max_hp"
const REWARD_RELIC: StringName = &"relic"

var id: int = 0
var depth: int = 0
## RoomTemplate.KIND_*
var kind: StringName = RoomTemplate.KIND_COMBAT
## Ricompensa ottenuta completando la stanza (FloorNode.REWARD_*).
var reward: StringName = REWARD_NONE
## Indici in FloorConfig.templates / FloorConfig.encounters (-1 = nessuno).
var template_index: int = -1
var encounter_index: int = -1
var next: Array[int] = []
## Seed dedicato: rende la stanza identica a parità di seed della run.
var room_seed: int = 0
