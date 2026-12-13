class_name EndScreen
extends CanvasLayer
## Schermata di fine run: vittoria sul boss o morte, con riepilogo e pulsanti "Nuova run" e "Torna al Rifugio".

signal restart_requested
signal hub_requested

@export var victory_color: Color = Color(0.98, 0.84, 0.45)
@export var defeat_color: Color = Color(0.9, 0.25, 0.22)

@onready var root: Control = $Root
@onready var title: Label = $Root/Center/Panel/VBox/Title
@onready var summary: Label = $Root/Center/Panel/VBox/Summary
@onready var restart_button: Button = $Root/Center/Panel/VBox/Restart
@onready var hub_button: Button = $Root/Center/Panel/VBox/Hub

## Vero quando la schermata è visibile.
var shown: bool = false
var victory: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.hide()
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	hub_button.pressed.connect(func() -> void: hub_requested.emit())


func show_victory(text: String, title_text: String = "Vittoria") -> void:
	_show(title_text, text, victory_color, true)


func show_game_over(text: String) -> void:
	_show("La run è finita", text, defeat_color, false)


func _show(title_text: String, summary_text: String, color: Color, is_victory: bool) -> void:
	shown = true
	victory = is_victory
	title.text = title_text
	title.add_theme_color_override(&"font_color", color)
	summary.text = summary_text
	root.show()
	root.modulate.a = 0.0
	get_tree().paused = true
	var tween: Tween = create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 0.35)
	hub_button.grab_focus()
