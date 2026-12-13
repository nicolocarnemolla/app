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

## Pulsante e pannello con reliquie e sinergie della run (costruiti a codice).
var relics_button: Button
var relics_panel: PanelContainer
var relics_list: VBoxContainer
var _relics_close: Button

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
	_build_relics_panel()


func _build_relics_panel() -> void:
	relics_button = Button.new()
	relics_button.text = "Reliquie"
	relics_button.custom_minimum_size = Vector2(180, 34)
	var box: VBoxContainer = credits_button.get_parent() as VBoxContainer
	box.add_child(relics_button)
	box.move_child(relics_button, credits_button.get_index())
	relics_button.pressed.connect(show_relics)
	relics_panel = PanelContainer.new()
	relics_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	relics_panel.offset_left = 60
	relics_panel.offset_top = 20
	relics_panel.offset_right = -60
	relics_panel.offset_bottom = -20
	relics_panel.hide()
	overlay.add_child(relics_panel)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 6)
	relics_panel.add_child(vbox)
	var title: Label = Label.new()
	title.text = "Reliquie e sinergie"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 20)
	vbox.add_child(title)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	relics_list = VBoxContainer.new()
	relics_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relics_list.add_theme_constant_override(&"separation", 4)
	scroll.add_child(relics_list)
	_relics_close = Button.new()
	_relics_close.text = "Chiudi"
	_relics_close.custom_minimum_size = Vector2(140, 32)
	_relics_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(_relics_close)
	_relics_close.pressed.connect(_hide_relics)


## Elenco delle reliquie possedute e dello stato di ogni sinergia.
func show_relics() -> void:
	for child: Node in relics_list.get_children():
		child.queue_free()
	if Run.state == null or Run.relics.is_empty():
		_add_line(&"relic", Color(0.8, 0.8, 0.8), "Nessuna reliquia", "Si trovano nelle stanze del tesoro, dopo i boss e dietro alcune porte.")
	else:
		for relic: RelicData in Run.relics:
			var tag_text: String = " · ".join(PackedStringArray(relic.tags.map(func(t: StringName) -> String: return String(t))))
			_add_line(relic.icon, relic.color, relic.title + ("  [%s]" % tag_text if tag_text != "" else ""), relic.description)
	var header: Label = Label.new()
	header.text = "Sinergie"
	header.add_theme_font_size_override(&"font_size", 16)
	header.add_theme_color_override(&"font_color", Color(1, 0.88, 0.45))
	relics_list.add_child(header)
	for synergy: SynergyData in Relics.catalog.synergies:
		var have: int = Run.tag_count(synergy.tag) if Run.state != null else 0
		var active: bool = Run.synergies.has(synergy)
		var line: HBoxContainer = _add_line(synergy.icon, synergy.color,
			"%s  %d/%d%s" % [synergy.title, mini(have, synergy.required), synergy.required, "  ATTIVA" if active else ""],
			synergy.description)
		if not active:
			line.modulate = Color(1, 1, 1, 0.5)
	menu_panel.hide()
	relics_panel.show()
	_relics_close.grab_focus()


func _add_line(icon: StringName, color: Color, title_text: String, description: String) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 8)
	var view: IconView = IconView.new()
	view.icon = icon
	view.color = color
	view.custom_minimum_size = Vector2(20, 20)
	line.add_child(view)
	var text_box: VBoxContainer = VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override(&"separation", 0)
	var name_label: Label = Label.new()
	name_label.text = title_text
	name_label.add_theme_color_override(&"font_color", color)
	name_label.add_theme_font_size_override(&"font_size", 14)
	text_box.add_child(name_label)
	var desc: Label = Label.new()
	desc.text = description
	desc.add_theme_font_size_override(&"font_size", 12)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(desc)
	line.add_child(text_box)
	relics_list.add_child(line)
	return line


func _hide_relics() -> void:
	relics_panel.hide()
	menu_panel.show()
	relics_button.grab_focus()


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
	_hide_relics()
	overlay.hide()
	get_tree().paused = false
	pause_button.visible = enabled
