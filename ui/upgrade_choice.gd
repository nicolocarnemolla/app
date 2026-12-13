class_name UpgradeChoice
extends CanvasLayer
## Scelta della Benedizione: 3 carte, il gioco resta in pausa finché non se ne sceglie una.

signal chosen(upgrade: UpgradeData)

var shown: bool = false
var cards: Array[Button] = []

var _root: ColorRect
var _row: HBoxContainer
var _offer: Array[UpgradeData] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 12
	_root = ColorRect.new()
	_root.color = Color(0, 0, 0, 0.65)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 14)
	center.add_child(vbox)
	var title: Label = Label.new()
	title.text = "Scegli una Benedizione"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 22)
	title.add_theme_color_override(&"font_color", Color(1, 0.88, 0.45))
	vbox.add_child(title)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override(&"separation", 12)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_row)
	_root.hide()


func show_offer(offer: Array[UpgradeData]) -> void:
	_offer = offer
	for card: Button in cards:
		card.queue_free()
	cards.clear()
	for upgrade: UpgradeData in offer:
		var card: Button = Button.new()
		card.custom_minimum_size = Vector2(172, 150)
		card.clip_text = false
		card.text = ""
		var box: VBoxContainer = VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 10
		box.offset_right = -10
		box.offset_top = 10
		box.offset_bottom = -10
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override(&"separation", 6)
		var stripe: ColorRect = ColorRect.new()
		stripe.color = upgrade.color
		stripe.custom_minimum_size = Vector2(0, 4)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(stripe)
		var name_label: Label = Label.new()
		name_label.text = upgrade.title
		name_label.add_theme_color_override(&"font_color", upgrade.color)
		name_label.add_theme_font_size_override(&"font_size", 17)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(name_label)
		var desc: Label = Label.new()
		var stacks: int = Run.stacks_of(upgrade)
		desc.text = upgrade.description + ("\n(livello %d)" % (stacks + 1) if stacks > 0 else "")
		desc.add_theme_font_size_override(&"font_size", 13)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(desc)
		card.add_child(box)
		card.pressed.connect(_pick.bind(upgrade))
		_row.add_child(card)
		cards.append(card)
	shown = true
	_root.show()
	_root.modulate.a = 0.0
	get_tree().paused = true
	var tween: Tween = create_tween()
	tween.tween_property(_root, "modulate:a", 1.0, 0.25)
	if not cards.is_empty():
		cards[0].grab_focus()


func pick_index(index: int) -> void:
	if index >= 0 and index < _offer.size():
		_pick(_offer[index])


func _pick(upgrade: UpgradeData) -> void:
	if not shown:
		return
	shown = false
	_root.hide()
	get_tree().paused = false
	chosen.emit(upgrade)
