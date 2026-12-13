class_name UpgradeChoice
extends CanvasLayer
## Scelta della Benedizione (o della reliquia): 3 carte, il gioco resta in pausa finché non se ne sceglie una.

signal chosen(upgrade: UpgradeData)
signal relic_chosen(relic: RelicData)

var shown: bool = false
var cards: Array[Button] = []

var _root: ColorRect
var _row: HBoxContainer
var _title: Label
var _offer: Array[UpgradeData] = []
var _relics: Array[RelicData] = []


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
	_title = Label.new()
	_title.text = "Scegli una Benedizione"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 22)
	_title.add_theme_color_override(&"font_color", Color(1, 0.88, 0.45))
	vbox.add_child(_title)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override(&"separation", 12)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_row)
	_root.hide()


func show_offer(offer: Array[UpgradeData]) -> void:
	_offer = offer
	_relics = []
	_title.text = "Scegli una Benedizione"
	_clear_cards()
	for upgrade: UpgradeData in offer:
		var stacks: int = Run.stacks_of(upgrade)
		var desc: String = upgrade.description + ("\n(livello %d)" % (stacks + 1) if stacks > 0 else "")
		_add_card(upgrade.title, desc, upgrade.color, "", &"").pressed.connect(_pick.bind(upgrade))
	_open()


## Scelta di una reliquia (stanze del tesoro, boss, porte con la reliquia).
func show_relics(offer: Array[RelicData]) -> void:
	_offer = []
	_relics = offer
	_title.text = "Scegli una Reliquia"
	_clear_cards()
	for relic: RelicData in offer:
		var tags: PackedStringArray = PackedStringArray()
		for tag: StringName in relic.tags:
			tags.append("%s %d/%d" % [tag, Run.tag_count(tag) + 1, _required_for(tag)])
		_add_card(relic.title, relic.description, relic.color, " · ".join(tags), relic.icon).pressed.connect(_pick_relic.bind(relic))
	_open()


func _required_for(tag: StringName) -> int:
	for synergy: SynergyData in Relics.catalog.synergies:
		if synergy.tag == tag:
			return synergy.required
	return 0


func _clear_cards() -> void:
	for card: Button in cards:
		card.queue_free()
	cards.clear()


func _add_card(title_text: String, description: String, color: Color, footer: String, icon: StringName) -> Button:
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
	stripe.color = color
	stripe.custom_minimum_size = Vector2(0, 4)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(stripe)
	if icon != &"":
		var icon_view: IconView = IconView.new()
		icon_view.icon = icon
		icon_view.color = color
		icon_view.custom_minimum_size = Vector2(0, 18)
		icon_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon_view)
	var name_label: Label = Label.new()
	name_label.text = title_text
	name_label.add_theme_color_override(&"font_color", color)
	name_label.add_theme_font_size_override(&"font_size", 17)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	var desc: Label = Label.new()
	desc.text = description
	desc.add_theme_font_size_override(&"font_size", 13)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(desc)
	if footer != "":
		var foot: Label = Label.new()
		foot.text = footer
		foot.add_theme_font_size_override(&"font_size", 12)
		foot.add_theme_color_override(&"font_color", Color(color, 0.9))
		foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(foot)
	card.add_child(box)
	_row.add_child(card)
	cards.append(card)
	return card


func _open() -> void:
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
	elif index >= 0 and index < _relics.size():
		_pick_relic(_relics[index])


func _pick(upgrade: UpgradeData) -> void:
	if not shown:
		return
	shown = false
	_root.hide()
	get_tree().paused = false
	chosen.emit(upgrade)


func _pick_relic(relic: RelicData) -> void:
	if not shown:
		return
	shown = false
	_root.hide()
	get_tree().paused = false
	relic_chosen.emit(relic)
