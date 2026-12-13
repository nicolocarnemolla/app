class_name RoomTemplate
extends Resource
## Pianta di una stanza in ASCII (data-driven: una stanza nuova non richiede codice).
##   #  muro          .  pavimento     O  colonna
##   P  partenza       S  punto di spawn dei nemici
##   D  posto per una porta (su un muro)     F  punto speciale (ricompensa, falò, boss)
##   (spazio) vuoto fuori dalla stanza

const KIND_COMBAT: StringName = &"combat"
const KIND_TREASURE: StringName = &"treasure"
const KIND_REST: StringName = &"rest"
const KIND_BOSS: StringName = &"boss"
## Etichetta per la pianta della prima stanza del piano.
const TAG_START: StringName = &"start"

@export var id: StringName = &"room"
## Tipi di stanza che possono usare questa pianta.
@export var kinds: Array[StringName] = [KIND_COMBAT]
@export var tile_size: int = 32
@export_multiline var layout: String = ""
## Probabilità che una tile di pavimento usi la variante.
@export var floor_variant_chance: float = 0.08

var _parsed: RoomLayout = null


func parsed() -> RoomLayout:
	if _parsed == null:
		_parsed = RoomLayout.parse(layout, tile_size)
	return _parsed
