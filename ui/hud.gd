class_name Hud
extends CanvasLayer
## HUD: cuori in alto a sinistra, ondata in alto al centro, banner a inizio ondata.

## Contatore FPS per la verifica dei 60 fps sul telefono (M1).
@export var show_fps: bool = true

@onready var hearts: HeartsDisplay = $Root/TopLeft/Hearts
@onready var cast_icon: CooldownIcon = $Root/TopLeft/CastIcon
@onready var wave_label: Label = $Root/WaveLabel
@onready var banner: Label = $Root/Banner
@onready var fps_label: Label = $Root/FpsLabel

var boss_bar: BossBar
var currency: CurrencyLabel
## Icone delle reliquie possedute (sotto le Braci).
var relic_row: HFlowContainer

var _banner_tween: Tween


func _ready() -> void:
	banner.modulate.a = 0.0
	wave_label.text = ""
	fps_label.visible = show_fps
	boss_bar = BossBar.new()
	$Root.add_child(boss_bar)
	currency = CurrencyLabel.new()
	currency.position = Vector2(12, 34)
	$Root.add_child(currency)
	relic_row = HFlowContainer.new()
	relic_row.position = Vector2(10, 56)
	relic_row.size = Vector2(190, 40)
	relic_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	relic_row.add_theme_constant_override(&"h_separation", 2)
	relic_row.add_theme_constant_override(&"v_separation", 2)
	$Root.add_child(relic_row)


func _process(_delta: float) -> void:
	if show_fps:
		fps_label.text = "%d fps" % Engine.get_frames_per_second()


func bind_player(player: Player) -> void:
	player.health_changed.connect(hearts.set_health)
	hearts.set_health(player.health.current, player.health.max_health)


## Testo fisso in alto al centro (stanza corrente).
func set_room_label(text: String) -> void:
	wave_label.text = text


## Braci raccolte nella run.
func set_currency(amount: int) -> void:
	currency.set_amount(amount)


## Reliquie possedute: un'icona ciascuna; quelle che partecipano a una sinergia attiva hanno un riquadro.
func set_relics(relics: Array[RelicData], synergies: Array[SynergyData]) -> void:
	for child: Node in relic_row.get_children():
		child.queue_free()
	for relic: RelicData in relics:
		var holder: PanelContainer = PanelContainer.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.35)
		for synergy: SynergyData in synergies:
			if relic.tags.has(synergy.tag):
				style.border_color = synergy.color
				style.set_border_width_all(1)
		holder.add_theme_stylebox_override(&"panel", style)
		var view: IconView = IconView.new()
		view.icon = relic.icon
		view.color = relic.color
		view.custom_minimum_size = Vector2(18, 18)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(view)
		relic_row.add_child(holder)


func show_wave(wave_number: int, total: int) -> void:
	show_banner("Ondata %d / %d" % [wave_number, total])


func show_banner(text: String) -> void:
	banner.text = text
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	banner.modulate.a = 0.0
	banner.scale = Vector2.ONE * 1.3
	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(banner, "modulate:a", 1.0, 0.2)
	_banner_tween.tween_property(banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_property(banner, "modulate:a", 0.0, 0.5).set_delay(0.9)
