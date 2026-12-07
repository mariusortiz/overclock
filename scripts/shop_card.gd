class_name ShopCard
extends Button
## One offer of the shop's grid, in the color of its kind: a tag, a name, and
## its prices with their icons (see CurrencyIcon). ShopScreen decides what
## goes on it.

const CARD_SIZE := Vector2(214, 122)
const BASE := Color(0.03, 0.05, 0.15)
const INK := Color(0.03, 0.05, 0.15)
const CREDITS := Color(1.0, 0.85, 0.3)
const GEMS := Color(0.45, 0.9, 1.0)
const OWNED := Color(0.4, 1.0, 0.55)
const TAG_FONT_SIZE := 13
const TITLE_FONT_SIZE := 17
const PRICE_FONT_SIZE := 17
const ICON_SIZE := 20.0
const ART_SIZE := 56.0


## `data`: "accent" (Color), "tag", "title", "badge" and "badge_color" (top
## right, optional), "prices" (each [CurrencyIcon.Kind or -1 for no icon,
## text, color]), "gems_art" (gems of the picture left of the title, optional).
static func create(data: Dictionary) -> ShopCard:
	var card := ShopCard.new()
	var accent: Color = data.accent
	card.custom_minimum_size = CARD_SIZE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.toggle_mode = true
	card.add_theme_stylebox_override("normal", flat(BASE.lerp(accent, 0.16), Color(accent, 0.75), 2, 8))
	card.add_theme_stylebox_override("hover", flat(BASE.lerp(accent, 0.26), accent, 2, 8))
	for state: String in ["pressed", "hover_pressed"]:
		card.add_theme_stylebox_override(state, flat(BASE.lerp(accent, 0.42), Color.WHITE, 3, 8))
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	card.add_child(margin)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	margin.add_child(box)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	var tag := text_label(data.get("tag", ""), TAG_FONT_SIZE, accent)
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.clip_text = true
	top.add_child(tag)
	if data.get("badge", "") != "":
		top.add_child(text_label(data.badge, TAG_FONT_SIZE, data.get("badge_color", Color.WHITE)))

	var middle := HBoxContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 10)
	box.add_child(middle)
	if data.has("gems_art"):
		middle.add_child(CurrencyIcon.create(CurrencyIcon.Kind.GEM, ART_SIZE, data.gems_art))
	var title := text_label(data.title, TITLE_FONT_SIZE, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	middle.add_child(title)

	box.add_child(price_row(data.get("prices", []), PRICE_FONT_SIZE, ICON_SIZE))
	return card


## Prices side by side, each [CurrencyIcon.Kind or -1 for no icon, text, color].
static func price_row(prices: Array, font_size: int, icon_size: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	for index in prices.size():
		var price: Array = prices[index]
		if index > 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 6
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(gap)
		if price[0] >= 0:
			row.add_child(CurrencyIcon.create(price[0], icon_size))
		row.add_child(text_label(price[1], font_size, price[2]))
	return row


static func text_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func flat(fill: Color, border: Color, border_width: int, radius: int, skew := 0.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.skew = Vector2(skew, 0)
	style.set_content_margin_all(10)
	return style

