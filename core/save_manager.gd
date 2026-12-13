extends Node
## Autoload "SaveManager" — STUB per M1.
## Definisce già l'interfaccia definitiva: salvataggi JSON versionati in user://,
## MetaState salvato a ogni cambiamento, RunState all'ingresso delle stanze e quando
## Android mette in pausa o chiude l'app.

const SAVE_VERSION: int = 1
const META_PATH: String = "user://meta.json"
const RUN_PATH: String = "user://run.json"

## In M1 il salvataggio su disco è disattivato: i metodi vengono chiamati ma non scrivono.
const WRITE_ENABLED: bool = false

var meta: MetaState = MetaState.new()
var run: RunState = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_run()
		save_meta()


func save_meta() -> void:
	_write(META_PATH, meta.to_dict())


func save_run() -> void:
	if run == null:
		return
	run.rng_state = RNG.get_state()
	_write(RUN_PATH, run.to_dict())


func load_meta() -> void:
	var data: Dictionary = _read(META_PATH)
	if not data.is_empty():
		meta = MetaState.from_dict(_migrate(data))


func clear_run() -> void:
	run = null
	if WRITE_ENABLED and FileAccess.file_exists(RUN_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_PATH))


func _write(path: String, payload: Dictionary) -> void:
	if not WRITE_ENABLED:
		return
	var data: Dictionary = payload.duplicate()
	data["save_version"] = SAVE_VERSION
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: impossibile scrivere %s" % tmp_path)
		return
	file.store_string(JSON.stringify(data))
	file.close()
	# Scrittura atomica: si rinomina solo un file completo.
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), ProjectSettings.globalize_path(path))


func _read(path: String) -> Dictionary:
	if not WRITE_ENABLED or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		var result: Dictionary = parsed
		return result
	return {}


## Converte salvataggi di versioni precedenti al formato corrente.
func _migrate(data: Dictionary) -> Dictionary:
	var version: int = data.get("save_version", 0)
	if version < SAVE_VERSION:
		pass # Nessuna migrazione necessaria finché esiste solo la versione 1.
	return data
