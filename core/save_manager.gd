extends Node
## Autoload "SaveManager": salvataggi JSON versionati in user://.
## MetaState si salva a ogni cambiamento; RunState all'ingresso delle stanze, dopo le ricompense
## e quando Android mette in pausa o chiude l'app. Scrittura atomica (file temporaneo + rinomina).
## Un file illeggibile viene spostato in *.bak e si riparte da uno stato pulito.

signal meta_changed

const SAVE_VERSION: int = 1
const DEFAULT_META_PATH: String = "user://meta.json"
const DEFAULT_RUN_PATH: String = "user://run.json"

## Percorsi modificabili dai test, per non toccare i salvataggi veri.
var meta_path: String = DEFAULT_META_PATH
var run_path: String = DEFAULT_RUN_PATH
var write_enabled: bool = true

var meta: MetaState = MetaState.new()
## Run in corso da salvare (null fuori dalle run).
var run: RunState = null


## In _enter_tree e non in _ready: la scena principale legge il MetaState già nel suo _enter_tree.
func _enter_tree() -> void:
	load_meta()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_run()
		save_meta()


func save_meta() -> void:
	_write(meta_path, meta.to_dict())
	meta_changed.emit()


func save_run() -> void:
	if run == null:
		return
	run.rng_state = RNG.get_state()
	_write(run_path, run.to_dict())


func load_meta() -> void:
	var data: Dictionary = _read(meta_path)
	meta = MetaState.from_dict(_migrate(data)) if not data.is_empty() else MetaState.new()


## Run salvata su disco (null se non c'è o non è leggibile).
func load_run() -> RunState:
	var data: Dictionary = _read(run_path)
	if data.is_empty():
		return null
	var state: RunState = RunState.from_dict(_migrate(data))
	if state.run_seed == 0 or state.class_id == "":
		_quarantine(run_path, "run incompleta")
		return null
	return state


func has_saved_run() -> bool:
	return write_enabled and FileAccess.file_exists(run_path)


func clear_run() -> void:
	run = null
	if write_enabled and FileAccess.file_exists(run_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(run_path))


## Cancella tutti i progressi (usato dai test).
func reset_all() -> void:
	clear_run()
	meta = MetaState.new()
	if write_enabled and FileAccess.file_exists(meta_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(meta_path))
	meta_changed.emit()


func _write(path: String, payload: Dictionary) -> void:
	if not write_enabled:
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
	if not write_enabled or not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and typeof(json.data) == TYPE_DICTIONARY:
		var result: Dictionary = json.data
		return result
	_quarantine(path, "JSON non valido")
	return {}


## Sposta da parte un salvataggio rovinato, così il gioco riparte senza perderlo del tutto.
func _quarantine(path: String, reason: String) -> void:
	push_warning("SaveManager: %s (%s), spostato in .bak" % [path, reason])
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))


## Converte salvataggi di versioni precedenti al formato corrente.
func _migrate(data: Dictionary) -> Dictionary:
	var version: float = data.get("save_version", 0)
	if roundi(version) < SAVE_VERSION:
		pass # Nessuna migrazione necessaria finché esiste solo la versione 1.
	return data
