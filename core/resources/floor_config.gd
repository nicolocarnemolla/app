class_name FloorConfig
extends Resource
## Configurazione di un piano/bioma: struttura del grafo, stanze, incontri, ricompense, boss.

@export var biome_name: String = "Le Cripte di Vel-Anor"
## Livelli del grafo, compresi falò e boss.
@export var depth: int = 6
## Titolo della schermata di vittoria se questo è l'ultimo bioma della campagna.
@export var victory_title: String = "Vittoria"
@export var min_nodes_per_layer: int = 2
@export var max_nodes_per_layer: int = 3
## Probabilità che un nodo intermedio sia una stanza del tesoro.
@export var treasure_chance: float = 0.15
## Probabilità di un secondo collegamento da un nodo al livello successivo.
@export var extra_edge_chance: float = 0.45
## Grafica di pavimenti, muri, colonne, decorazioni e porte (null = tile segnaposto).
@export var tile_theme: TileTheme
@export var templates: Array[RoomTemplate] = []
@export var encounters: Array[EncounterData] = []
@export var boss_scene: PackedScene
@export_group("Ricompense")
@export var upgrade_pool: Array[UpgradeData] = []
@export var reward_weight_upgrade: float = 0.55
@export var reward_weight_heal: float = 0.25
@export var reward_weight_max_hp: float = 0.2
## Porte che promettono una reliquia (le stanze del tesoro e i boss la danno sempre).
@export var reward_weight_relic: float = 0.0
@export var heal_amount: int = 2
@export var max_hp_amount: int = 2
@export var upgrade_choices: int = 3
@export_group("Braci")
## Braci per ogni stanza superata e per la sconfitta del boss (quelle dei nemici sono in EnemyData).
@export var currency_per_room: int = 3
@export var currency_boss: int = 25
@export_group("Falò")
## Frazione degli HP massimi curata dal falò.
@export var rest_heal_fraction: float = 1.0


func templates_for(kind: StringName) -> Array[RoomTemplate]:
	var result: Array[RoomTemplate] = []
	for t: RoomTemplate in templates:
		if t.kinds.has(kind):
			result.append(t)
	return result
