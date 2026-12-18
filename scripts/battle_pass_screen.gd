extends Control
## Battle pass screen: a tab per season (BattlePass), its current tier, XP
## toward the next one, and the track of rewards: the free reward of each
## tier, the premium one under it, and the button that buys the premium
## track with gems (two taps, so that a slip of the finger costs nothing).

const MENU_SCENE := "res://scenes/menu.tscn"
const CARD_SIZE := Vector2(200, 180)
const PREMIUM_CARD_SIZE := Vector2(200, 150)
const UNLOCKED_COLOR := Color(0.16, 0.83, 1.0)
const PREMIUM_COLOR := Color(1.0, 0.82, 0.25)
const TEST_XP := 1000

@onready var _tier_label: Label = $Top/Tier
@onready var _xp_label: Label = $Top/Xp
@onready var _xp_bar: ProgressBar = $Top/Bar
@onready var _scroll: ScrollContainer = $Scroll
@onready var _track: HBoxContainer = $Scroll/Track
## The season shown: the second by default once it exists.
var _season := 1
var _tabs := HBoxContainer.new()
var _premium_button := Button.new()
## The premium button was tapped once: the next tap buys.
var _confirming := false


func _ready() -> void:
	Music.play_track(Music.Track.PASS)
	TouchScroll.attach(_scroll)
	$Back.pressed.connect(get_tree().change_scene_to_file.bind(MENU_SCENE), CONNECT_DEFERRED)
	_tabs.anchor_left = 1.0
	_tabs.anchor_right = 1.0
	_tabs.offset_left = -360
	_tabs.offset_right = -24
	_tabs.offset_top = 20
	_tabs.offset_bottom = 76
	_tabs.alignment = BoxContainer.ALIGNMENT_END
	_tabs.add_theme_constant_override("separation", 10)
	add_child(_tabs)
	# Centered between the XP bar and the track.
	_premium_button.anchor_left = 0.5
	_premium_button.anchor_right = 0.5
	_premium_button.offset_left = -330
	_premium_button.offset_right = 330
	_premium_button.offset_top = 228
	_premium_button.offset_bottom = 280
	_premium_button.add_theme_font_size_override("font_size", 20)
	_premium_button.add_theme_color_override("font_color", PREMIUM_COLOR)
	_premium_button.pressed.connect(_on_premium_pressed)
	add_child(_premium_button)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)


func _unhandled_key_input(event: InputEvent) -> void:
	# Test shortcut (debug and web builds): F7 adds XP.
	if event.is_pressed() and (event as InputEventKey).keycode == KEY_F7 \
			and (OS.is_debug_build() or OS.has_feature("web")):
		BattlePass.add_xp(TEST_XP, _season)
		_refresh()


func _refresh() -> void:
	for child in _tabs.get_children():
		child.queue_free()
	for index in BattlePass.SEASON_NAMES.size():
		var tab := Button.new()
		tab.text = "SAISON %d" % (index + 1)
		tab.toggle_mode = true
		tab.button_pressed = index == _season
		tab.custom_minimum_size = Vector2(160, 56)
		tab.add_theme_font_size_override("font_size", 20)
		tab.pressed.connect(func() -> void:
			_season = index
			_confirming = false
			_refresh())
		_tabs.add_child(tab)
	var progress := BattlePass.progress(_season)
	var tier: int = progress.tier
	_tier_label.text = "%s  ·  PALIER %d / %d" % [BattlePass.SEASON_NAMES[_season], tier, BattlePass.rewards(_season).size()]
	if progress.needed == 0:
		_xp_label.text = "Passe terminé"
		_xp_bar.value = 100.0
	else:
		_xp_label.text = "%d / %d XP" % [progress.xp, progress.needed]
		_xp_bar.value = 100.0 * progress.xp / progress.needed
	_refresh_premium_button()

	for card in _track.get_children():
		_track.remove_child(card)
		card.queue_free()
	for i in BattlePass.rewards(_season).size():
		_track.add_child(_create_card(i + 1, tier))
	# Bring the next reward into view once the cards are laid out.
	_scroll.set_deferred("scroll_horizontal", int(maxf(tier - 1, 0) * (CARD_SIZE.x + 12)))


func _refresh_premium_button() -> void:
	if BattlePass.has_premium(_season):
		_premium_button.text = "PASSE PREMIUM ACTIF"
		_premium_button.disabled = true
	elif Wallet.gems() < BattlePass.PREMIUM_PRICE:
		_premium_button.text = "PASSE PREMIUM : %d GEMMES  (tu en as %d)" % [BattlePass.PREMIUM_PRICE, Wallet.gems()]
		_premium_button.disabled = true
	elif _confirming:
		_premium_button.text = "CONFIRMER ?  %d GEMMES" % BattlePass.PREMIUM_PRICE
		_premium_button.disabled = false
	else:
		_premium_button.text = "DÉBLOQUER LE PASSE PREMIUM : %d GEMMES  (tu en as %d)" % [BattlePass.PREMIUM_PRICE, Wallet.gems()]
		_premium_button.disabled = false


func _on_premium_pressed() -> void:
	if not _confirming:
		_confirming = true
		_refresh_premium_button()
		return
	_confirming = false
	BattlePass.buy_premium(_season)
	_refresh()


## A tier: its free reward, and its premium reward under it.
func _create_card(number: int, reached: int) -> Control:
	var unlocked := number <= reached
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	var reward := BattlePass.describe(BattlePass.rewards(_season)[number - 1])
	column.add_child(_reward_card(CARD_SIZE, "PALIER %d" % number, reward, unlocked,
			"OBTENU" if unlocked else "%d XP" % BattlePass.tier_cost(number), UNLOCKED_COLOR))
	var premium := BattlePass.has_premium(_season)
	var premium_reward := BattlePass.describe(BattlePass.premium_reward(_season, number))
	var status := "VERROUILLÉ"
	if premium:
		status = "OBTENU" if unlocked else "%d XP" % BattlePass.tier_cost(number)
	column.add_child(_reward_card(PREMIUM_CARD_SIZE, "PREMIUM", premium_reward, unlocked and premium, status, PREMIUM_COLOR))
	return column


func _reward_card(size: Vector2, heading: String, reward: Array, unlocked: bool, status: String, color: Color) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = size
	if color == PREMIUM_COLOR:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.14, 0.1, 0.02, 0.85)
		style.border_color = PREMIUM_COLOR
		style.set_border_width_all(2)
		style.set_corner_radius_all(6)
		card.add_theme_stylebox_override("panel", style)
	if not unlocked:
		card.modulate = Color(1, 1, 1, 0.6)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(_label(heading, 20, color if unlocked else Color.WHITE))
	# Long names get a smaller size so that words are not cut.
	var item_name: String = reward[0]
	box.add_child(_label(item_name, 26 if item_name.length() <= 7 else 18, Color.WHITE))
	box.add_child(_label(reward[1], 16, Color(0.7, 0.8, 1.0)))
	box.add_child(_label(status, 18, color if unlocked else Color(1.0, 0.24, 0.95)))
	return card


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
