class_name PauseMenu
extends CanvasLayer
## Pausa: pulsante touch in alto a destra ed Esc. Gira anche a gioco in pausa.

signal restart_requested

## File di testo con l'elenco degli autori (obbligatorio per le licenze CC-BY-SA/GPL degli asset LPC).
const CREDITS_PATH: String = "res://CREDITS.txt"

@onready var pause_button: Button = $PauseButton
@onready var overlay: Control = $Overlay
@onready var resume_button: Button = $Overlay/Center/Panel/VBox/Resume
@onready var restart_button: Button = $Overlay/Center/Panel/VBox/Restart
@onready var credits_button: Button = $Overlay/Center/Panel/VBox/Credits
@onready var menu_panel: Control = $Overlay/Center
@onready var credits_panel: Control = $Overlay/CreditsPanel
@onready var credits_text: Label = $Overlay/CreditsPanel/VBox/Scroll/Text
@onready var credits_close: Button = $Overlay/CreditsPanel/VBox/Close

var enabled: bool = true:
	set(value):
		enabled = value
		if is_node_ready():
			pause_button.visible = value and not get_tree().paused


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.hide()
	pause_button.pressed.connect(open)
	resume_button.pressed.connect(close)
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	credits_button.pressed.connect(_show_credits)
	credits_close.pressed.connect(_hide_credits)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"pause"):
		if overlay.visible:
			close()
		else:
			open()


func _show_credits() -> void:
	if FileAccess.file_exists(CREDITS_PATH):
		credits_text.text = FileAccess.get_file_as_string(CREDITS_PATH)
	else:
		credits_text.text = "File dei crediti non trovato."
	menu_panel.hide()
	credits_panel.show()
	credits_close.grab_focus()


func _hide_credits() -> void:
	credits_panel.hide()
	menu_panel.show()
	credits_button.grab_focus()


func open() -> void:
	if not enabled or get_tree().paused:
		return
	get_tree().paused = true
	overlay.show()
	pause_button.hide()
	resume_button.grab_focus()


func close() -> void:
	if not overlay.visible:
		return
	_hide_credits()
	overlay.hide()
	get_tree().paused = false
	pause_button.visible = enabled
