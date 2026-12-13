class_name CampaignConfig
extends Resource
## La campagna di una run: i biomi in ordine. La run si vince battendo il boss dell'ultimo.

@export var floors: Array[FloorConfig] = []
## Frazione degli HP massimi recuperata attraversando il Passaggio verso il bioma successivo.
@export_range(0.0, 1.0) var heal_between_biomes: float = 0.5
