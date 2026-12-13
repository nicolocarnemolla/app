class_name HubUi
extends CanvasLayer
## Interfaccia del Rifugio: barra in alto (Braci, classe) e pannelli di negozio, classi e Varco.
## Mentre un pannello è aperto il gioco è in pausa.

signal start_run_requested
signal resume_run_requested
signal abandon_run_requested
signal closed

const PANEL_NONE: StringName = &""
const PANEL_SHOP: StringName = &"shop"
const PANEL_CLASSES: StringName = &"classes"
const PANEL_PORTAL: StringName = &"portal"

var current_panel: StringName = PANEL_NONE
## Run salvata da mostrare nel pannello del Varco (null se non c'è).
var saved_run: RunState = null

var currency: CurrencyLabel
var class_label: Label
## Pulsanti del pannello aperto (usati anche dai test): id -> Button.
var buttons: Dictionary[String, Button] = {}

var _root: ColorRect
var _panel: PanelContainer
var _content: VBoxContainer
var _message: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	var top: HBoxContainer = HBoxContainer.new()
	top.position = Vector2(12, 10)
	top.add_theme_constant_override(&"separation", 18)
	add_child(top)
	currency = CurrencyLabel.new()
	top.add_child(currency)
	class_label = Label.new()
	class_label.add_theme_font_size_override(&"font_size", 13)
	class_label.add_theme_constant_override(&"outline_size", 4)
	class_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	top.add_child(class_label)

	_root = ColorRect.new()
	_root.color = Color(0, 0, 0, 0.6)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_panel = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.085, 0.08, 0.96)
	style.border_color = Color(0.72, 0.58, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.set_content_margin_all(12)
	_panel.add_theme_stylebox_override(&"panel", style)
	center.add_child(_panel)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override(&"separation", 8)
	_panel.add_child(_content)
	_root.hide()
	refresh_top()


func refresh_top() -> void:
	currency.set_amount(Meta.currency())
	var chosen: ClassData = Meta.selected_class()
	class_label.text = "Classe: %s" % chosen.display_name
	class_label.add_theme_color_override(&"font_color", chosen.color)


func is_open() -> bool:
	return current_panel != PANEL_NONE


func open_panel(kind: StringName) -> void:
	current_panel = kind
	_rebuild()
	if not _root.visible:
		_root.show()
		_root.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(_root, "modulate:a", 1.0, 0.2)
	get_tree().paused = true


func close_panel() -> void:
	if current_panel == PANEL_NONE:
		return
	current_panel = PANEL_NONE
	_root.hide()
	get_tree().paused = false
	closed.emit()


func press(id: String) -> void:
	if buttons.has(id) and not buttons[id].disabled:
		buttons[id].pressed.emit()


func _rebuild() -> void:
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	buttons.clear()
	match current_panel:
		PANEL_SHOP:
			_build_shop()
		PANEL_CLASSES:
			_build_classes()
		PANEL_PORTAL:
			_build_portal()
	_message = _label("", 12, Color(1, 0.6, 0.45))
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_message)
	var close: Button = _button("close", "Chiudi")
	close.pressed.connect(close_panel)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(close)
	refresh_top()
	if not buttons.is_empty():
		var first: Button = buttons.values()[0]
		first.grab_focus()


func _build_shop() -> void:
	_content.add_child(_title("Altare della Fiamma"))
	_content.add_child(_label("Le Braci rafforzano Samuele per tutte le run.", 12, Color(0.8, 0.78, 0.72)))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 6)
	_content.add_child(grid)
	for upgrade: MetaUpgradeData in Meta.catalog.upgrades:
		var row: HBoxContainer = HBoxContainer.new()
		row.custom_minimum_size = Vector2(290, 0)
		row.add_theme_constant_override(&"separation", 8)
		var text: VBoxContainer = VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override(&"separation", 0)
		var level: int = Meta.level_of(upgrade)
		text.add_child(_label("%s  %s" % [upgrade.title, _pips(level, upgrade.max_level())], 13, upgrade.color))
		var desc: Label = _label(upgrade.description, 10, Color(0.85, 0.82, 0.76))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(170, 0)
		text.add_child(desc)
		row.add_child(text)
		var cost: int = Meta.next_cost(upgrade)
		var buy: Button = _button("buy_" + String(upgrade.id), "Max" if cost < 0 else "%d Braci" % cost)
		buy.custom_minimum_size = Vector2(96, 30)
		buy.disabled = not Meta.can_buy(upgrade)
		buy.pressed.connect(_on_buy.bind(upgrade))
		row.add_child(buy)
		grid.add_child(row)


func _build_classes() -> void:
	_content.add_child(_title("Rastrelliera"))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	_content.add_child(row)
	var chosen: ClassData = Meta.selected_class()
	for class_data: ClassData in Meta.catalog.classes:
		var card: VBoxContainer = VBoxContainer.new()
		card.custom_minimum_size = Vector2(150, 0)
		card.add_theme_constant_override(&"separation", 3)
		var portrait: TextureRect = TextureRect.new()
		portrait.texture = _portrait(class_data.visual)
		portrait.custom_minimum_size = Vector2(64, 64)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.add_child(portrait)
		var name_label: Label = _label(class_data.display_name, 16, class_data.color)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(name_label)
		for line: String in [class_data.description, "Attacco: " + class_data.primary_label, "Speciale: " + class_data.secondary_label]:
			var l: Label = _label(line, 10, Color(0.86, 0.83, 0.77))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(150, 0)
			card.add_child(l)
		var id: String = "class_" + String(class_data.id)
		var button: Button
		if not Meta.is_unlocked(class_data):
			button = _button(id, "Sblocca: %d Braci" % class_data.unlock_cost)
			button.disabled = Meta.currency() < class_data.unlock_cost
			button.pressed.connect(_on_unlock.bind(class_data))
		elif class_data == chosen:
			button = _button(id, "Scelta")
			button.disabled = true
		else:
			button = _button(id, "Scegli")
			button.pressed.connect(_on_select.bind(class_data))
		card.add_child(button)
		row.add_child(card)


func _build_portal() -> void:
	_content.add_child(_title("Varco delle Cripte"))
	var meta: MetaState = Meta.state()
	if saved_run != null:
		var saved_class: ClassData = Meta.catalog.class_by_id(StringName(saved_run.class_id))
		var class_name_text: String = saved_class.display_name if saved_class != null else "?"
		_content.add_child(_label("Una run è rimasta in sospeso:\n%s, stanza %d, %d Braci raccolte." % [class_name_text, saved_run.room_index, saved_run.currency], 13, Color(0.9, 0.86, 0.78)))
		var resume: Button = _button("resume", "Riprendi la run")
		resume.pressed.connect(func() -> void: resume_run_requested.emit())
		_content.add_child(resume)
		var abandon: Button = _button("abandon", "Abbandona (tieni le Braci)")
		abandon.pressed.connect(func() -> void: abandon_run_requested.emit())
		_content.add_child(abandon)
	else:
		_content.add_child(_label("Oltre il Varco attendono le Cripte di Vel-Anor.\nClasse: %s" % Meta.selected_class().display_name, 13, Color(0.9, 0.86, 0.78)))
		var start: Button = _button("start", "Entra nelle Cripte")
		start.pressed.connect(func() -> void: start_run_requested.emit())
		_content.add_child(start)
	_content.add_child(_label("Run: %d   Vittorie: %d   Nemici sconfitti: %d" % [meta.total_runs, meta.total_wins, meta.total_kills], 10, Color(0.7, 0.68, 0.62)))


func _on_buy(upgrade: MetaUpgradeData) -> void:
	if Meta.buy(upgrade):
		Audio.play(Audio.CAST)
	_rebuild()


func _on_unlock(class_data: ClassData) -> void:
	if Meta.unlock_class(class_data):
		Audio.play(Audio.CAST)
	_rebuild()


func _on_select(class_data: ClassData) -> void:
	Meta.select_class(class_data)
	_rebuild()


func show_message(text: String) -> void:
	if _message != null:
		_message.text = text


static func _pips(level: int, maximum: int) -> String:
	return "liv. %d/%d" % [level, maximum]


## Primo frame della camminata verso il basso dello spritesheet della classe.
static func _portrait(visual: CharacterVisual) -> Texture2D:
	if visual == null or not ResourceLoader.exists(visual.sprite_path):
		return null
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = load(visual.sprite_path) as Texture2D
	var anim: LpcAnimation = visual.layout.find(&"walk")
	var row: int = anim.row + 2 if anim != null else 10
	atlas.region = Rect2(0, row * visual.layout.frame_size.y, visual.layout.frame_size.x, visual.layout.frame_size.y)
	return atlas


func _title(text: String) -> Label:
	var l: Label = _label(text, 20, Color(1, 0.86, 0.45))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _label(text: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l


func _button(id: String, text: String) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.add_theme_font_size_override(&"font_size", 13)
	buttons[id] = b
	return b
