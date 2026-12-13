class_name MetaCatalog
extends Resource
## Elenco dei contenuti della meta-progressione: classi giocabili e potenziamenti permanenti.

@export var classes: Array[ClassData] = []
@export var upgrades: Array[MetaUpgradeData] = []
## Classe scelta al primo avvio.
@export var default_class: StringName = &"guerriero"


func class_by_id(id: StringName) -> ClassData:
	for c: ClassData in classes:
		if c.id == id:
			return c
	return null


func upgrade_by_id(id: StringName) -> MetaUpgradeData:
	for u: MetaUpgradeData in upgrades:
		if u.id == id:
			return u
	return null
