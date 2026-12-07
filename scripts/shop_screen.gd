extends Control
## The shop: today's offers, the full catalog by kind, the gem packs and the
## one-time packs. Items are paid in credits or in gems (see Wallet); gems and
## packs are bought with real money through Google Play (see Billing). A
## bought item is equipped at once and stays in the armory.
##
## The offers are a grid of cards on the right (see ShopCard), each kind in
## its own color; the one picked shows on the stage, with its description and
## the buttons to buy it under it.

const MENU_SCENE := "res://scenes/menu.tscn"
const TAB_FONT_SIZE := 15
const TAB_HEIGHT := 46
## Characters that fit on one line of a card.
const CARD_LINE_LENGTH := 15
const BUTTON_HEIGHT := 60
const BUTTON_FONT_SIZE := 20
const BALANCE_FONT_SIZE := 22
const ODDS_FONT_SIZE := 13
const ODDS_COLOR := Color(0.6, 0.7, 0.9)
const DEAL := Color(0.3, 1.0, 0.5)
## Real-money purchases.
const MONEY := Color(0.35, 1.0, 0.55)
## The least of the screen's height the stage keeps.
const MIN_STAGE_HEIGHT := 0.25
const DISABLED_TEXT := Color(0.6, 0.65, 0.75)

const TABS := ["JOUR", "HÉROS", "ARMES", "SKINS", "VAISSEAUX", "DANSES", "ANIMAUX", "CARTES", "GEMMES", "PACKS"]
const KINDS := ["", "Personnage", "Arme", "Skin d'arme", "Vaisseau", "Danse", "Animal", "", "", ""]
const CARDS_TAB := 7
const GEMS_TAB := 8
const PACKS_TAB := 9
## The color of each tab and of its cards.
const TAB_COLORS: Array[Color] = [
	Color(1.0, 0.85, 0.3), Color(0.16, 0.83, 1.0), Color(1.0, 0.55, 0.15), Color(0.72, 0.5, 1.0), Color(0.2, 0.95, 0.8),
	Color(1.0, 0.45, 0.78), Color(0.5, 1.0, 0.4), Color(1.0, 0.4, 0.4), Color(0.4, 0.68, 1.0), Color(1.0, 0.72, 0.2),
]
## What a card says of its kind.
const KIND_TAGS := {"Personnage": "HÉROS", "Arme": "ARME", "Skin d'arme": "SKIN", "Vaisseau": "VAISSEAU",
		"Danse": "DANSE", "Animal": "ANIMAL", "Accessoire": "ACCESSOIRE"}
## Gems drawn on each gem pack's card, smallest pack first.
const GEM_PILES := [1, 3, 6]
## Overpowered items stand out in this color, with "ULTRA" in their detail.
const ULTRA := Color(1.0, 0.24, 0.95)
## Booster packs of collectible cards (see Cards), bought again and again.
const BOOSTERS: Array[Dictionary] = [
	{"booster": "standard", "name": "BOOSTER", "credits": 400, "gems": 30,
		"text": "3 cartes de toutes raretés."},
	{"booster": "rare", "name": "BOOSTER RARE", "credits": 1200, "gems": 90,
		"text": "5 cartes, dont une rare ou mieux."},
	{"booster": "legend", "name": "BOOSTER LÉGENDAIRE", "credits": 20000, "gems": 1500,
		"text": "7 cartes, dont une légendaire ou mieux une fois sur deux (sinon rare ou épique)."},
	{"booster": "mega", "name": "MÉGA", "credits": 6000, "gems": 450,
		"text": "15 cartes, dont une épique et une légendaire ou mieux garanties."},
	{"booster": "chroma", "name": "CHROMA", "credits": 0, "gems": 900,
		"text": "5 cartes, dont une chromatique garantie (la carte arc-en-ciel)."},
	{"booster": "theme_heroes", "name": "BOOSTER HÉROS", "credits": 1500, "gems": 110,
		"text": "5 cartes de héros (Héros, Mythiques, Passe S2), la dernière rare ou mieux."},
	{"booster": "theme_bosses", "name": "BOOSTER BOSS", "credits": 1500, "gems": 110,
		"text": "5 cartes de boss et d'ennemis, la dernière rare ou mieux."},
	{"booster": "theme_pets", "name": "BOOSTER ANIMAUX", "credits": 1500, "gems": 110,
		"text": "5 cartes de compagnons et d'accessoires, la dernière rare ou mieux."},
	{"booster": "theme_anime", "name": "BOOSTER ANIME", "credits": 1500, "gems": 110,
		"text": "5 cartes des épisodes de l'anime (saisons 1 à 4), la dernière rare ou mieux."},
	{"booster": "theme_gear", "name": "BOOSTER ARSENAL", "credits": 1500, "gems": 110,
		"text": "5 cartes d'armes, de lames, de skins et de vaisseaux, la dernière rare ou mieux."},
]
## The first tab shows this many offers; after the day's and the packs, these
## boosters (indexes in BOOSTERS) in this order.
const FEATURED_COUNT := 9
const FEATURED_BOOSTERS := [1, 3, 2]

var _tab := 0
## The offer shown in the detail panel (see Shop.catalog), a booster, a gem
## pack or a one-time pack.
var _viewed := {}
var _billing := Billing.new()
## A booster's chances by rarity, in small print under its description.
var _odds := Label.new()

@onready var _stage: CharacterStage = $Stage
@onready var _balance: HBoxContainer = $Right/Box/Header/Balance
@onready var _note: Label = $Right/Box/Note
@onready var _tab_bar: GridContainer = $Right/Box/Tabs
@onready var _grid: GridContainer = $Right/Box/Scroll/Grid
@onready var _name: Label = $Detail/Box/Name
@onready var _info: Label = $Detail/Box/Info
@onready var _buttons: HBoxContainer = $Detail/Box/Buttons


func _ready() -> void:
	Music.play_track(Music.Track.SHOP)
	TouchScroll.attach($Right/Box/Scroll)
	add_child(_billing)
	_billing.status_changed.connect(_refresh)
	_billing.gems_granted.connect(func(_gems: int) -> void: _refresh())
	_billing.pack_granted.connect(func(_product: String) -> void: _refresh())
	_stage.show_loadout()
	_odds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_odds.add_theme_font_size_override("font_size", ODDS_FONT_SIZE)
	_odds.add_theme_color_override("font_color", ODDS_COLOR)
	_info.add_sibling(_odds)
	# The stage ends where the detail starts, so that it never hides the hero.
	$Detail.item_rect_changed.connect(func() -> void:
		_stage.anchor_bottom = maxf($Detail.position.y / size.y, _stage.anchor_top + MIN_STAGE_HEIGHT))
	$Back.pressed.connect(get_tree().change_scene_to_file.bind(MENU_SCENE), CONNECT_DEFERRED)
	for i in TABS.size():
		var button := Button.new()
		button.text = TABS[i]
		button.add_theme_font_size_override("font_size", TAB_FONT_SIZE)
		button.toggle_mode = true
		button.custom_minimum_size.y = TAB_HEIGHT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_paint(button, TAB_COLORS[i], false)
		button.pressed.connect(_select_tab.bind(i))
		_tab_bar.add_child(button)
	_select_tab(0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)


func _unhandled_key_input(event: InputEvent) -> void:
	# Test shortcut (debug and web builds): F7 adds credits and gems.
	if event.is_pressed() and (event as InputEventKey).keycode == KEY_F7 \
			and (OS.is_debug_build() or OS.has_feature("web")):
		Wallet.add_credits(5000)
		Wallet.add_gems(300)
		_refresh()


func _select_tab(index: int) -> void:
	_tab = index
	for i in _tab_bar.get_child_count():
		(_tab_bar.get_child(i) as Button).button_pressed = i == index
	var offers := _offers()
	_viewed = offers[0] if not offers.is_empty() else {}
	_preview()
	_refresh()


## What the current tab lists.
func _offers() -> Array:
	if _tab == 0:
		return _featured()
	if _tab == CARDS_TAB:
		return BOOSTERS
	if _tab == GEMS_TAB:
		return Shop.GEM_PACKS
	if _tab == PACKS_TAB:
		return Shop.PACKS
	# The pets' tab shows their accessories too.
	return Shop.catalog().filter(func(offer: Dictionary) -> bool:
		return offer.kind == KINDS[_tab] or (KINDS[_tab] == "Animal" and offer.kind == "Accessoire"))


## The first tab: the day's offers, then the packs still to buy and boosters,
## to fill three rows.
func _featured() -> Array:
	var offers: Array = Shop.daily()
	offers.append_array(Shop.PACKS.filter(func(pack: Dictionary) -> bool: return not Shop.owns_pack(pack.product)))
	for index: int in FEATURED_BOOSTERS:
		if offers.size() < FEATURED_COUNT:
			offers.append(BOOSTERS[index])
	return offers


func _refresh() -> void:
	_show_balance()
	_note.visible = _tab == 0
	if _tab == 0:
		var left := Shop.seconds_to_refresh()
		@warning_ignore("integer_division")
		_note.text = "Offres du jour, la première à -%d %% · nouvelles dans %d h %02d" % [
				roundi(Shop.DAILY_DISCOUNT * 100), left / 3600, (left % 3600) / 60]
	for card in _grid.get_children():
		_grid.remove_child(card)
		card.queue_free()
	for offer: Dictionary in _offers():
		var card := ShopCard.create(_card_data(offer))
		card.button_pressed = _same(offer, _viewed)
		card.pressed.connect(_on_card_pressed.bind(offer))
		_grid.add_child(card)
	_show_detail()


func _show_balance() -> void:
	for child in _balance.get_children():
		_balance.remove_child(child)
		child.queue_free()
	_balance.add_child(ShopCard.price_row([
		[CurrencyIcon.Kind.COIN, str(Wallet.credits()), ShopCard.CREDITS],
		[CurrencyIcon.Kind.GEM, str(Wallet.gems()), ShopCard.GEMS],
	], BALANCE_FONT_SIZE, 26.0))


## The color of an offer: its kind's tab.
func _accent(offer: Dictionary) -> Color:
	if offer.has("booster"):
		return TAB_COLORS[CARDS_TAB]
	if offer.has("pack"):
		return TAB_COLORS[PACKS_TAB]
	if offer.has("product"):
		return TAB_COLORS[GEMS_TAB]
	# Accessories are sold with the pets.
	return TAB_COLORS[KINDS.find("Animal" if offer.kind == "Accessoire" else offer.kind)]


## What an offer's card shows (see ShopCard.create).
func _card_data(offer: Dictionary) -> Dictionary:
	var data := {"accent": _accent(offer)}
	if offer.has("booster"):
		data.tag = "BOOSTER"
		data.title = offer.name
		data.prices = _prices(offer)
	elif offer.has("pack"):
		data.tag = "ACHAT UNIQUE"
		data.title = offer.label
		data.prices = [_owned_price()] if Shop.owns_pack(offer.product) else [_store_price(offer)]
	elif offer.has("product"):
		data.tag = str(offer.label).to_upper()
		data.title = "%d GEMMES" % offer.gems
		data.gems_art = GEM_PILES[Shop.GEM_PACKS.find(offer)]
		data.prices = [_store_price(offer)]
	else:
		var item: Dictionary = offer.item
		data.tag = KIND_TAGS[offer.kind]
		# A long hyphenated name is split at the hyphen rather than mid-word.
		data.title = item.name
		if data.title.length() > CARD_LINE_LENGTH:
			data.title = data.title.replace("-", "-\n")
		if offer.discount:
			data.badge = "-%d %%" % roundi(Shop.DAILY_DISCOUNT * 100)
			data.badge_color = DEAL
		elif item.get("op", false):
			data.badge = "ULTRA"
			data.badge_color = ULTRA
		data.prices = [_owned_price()] if Wallet.owns(item.id) else _prices(offer)
	return data


## An offer's prices in credits (when it has one) and in gems, for a card.
func _prices(offer: Dictionary) -> Array:
	var prices := []
	if offer.credits > 0:
		prices.append([CurrencyIcon.Kind.COIN, str(offer.credits), ShopCard.CREDITS])
	prices.append([CurrencyIcon.Kind.GEM, str(offer.gems), ShopCard.GEMS])
	return prices


func _owned_price() -> Array:
	return [-1, "POSSÉDÉ", ShopCard.OWNED]


## The price Google Play gave for a product ("" before it answers).
func _store_price(offer: Dictionary) -> Array:
	return [-1, _billing.prices.get(offer.product, ""), MONEY]


func _same(a: Dictionary, b: Dictionary) -> bool:
	if a.has("booster") or b.has("booster"):
		return a.get("booster", "") == b.get("booster", "")
	if a.has("product") or b.has("product"):
		return a.get("product", "") == b.get("product", "")
	return not b.is_empty() and a.item.id == b.item.id


func _on_card_pressed(offer: Dictionary) -> void:
	_viewed = offer
	_preview()
	# Deferred: the cards are rebuilt, and one of them is handling this click.
	_refresh.call_deferred()


## Shows the viewed item on the stage: the hero, or the gun with its finish.
func _preview() -> void:
	_stage.preview_pose = -1
	var shown := _viewed
	if _viewed.has("pack"):
		# A pack shows one of its items.
		shown = Loadout.find(_viewed.preview)
	if shown.is_empty() or shown.has("product") or shown.has("booster"):
		_stage.focus(CharacterStage.Focus.CHARACTER)
		_stage.show_loadout()
		return
	match shown.kind:
		"Personnage":
			_stage.focus(CharacterStage.Focus.CHARACTER)
			_stage.show_character(shown.item)
		"Arme":
			_stage.focus(CharacterStage.Focus.WEAPON)
			_stage.show_weapon(shown.item)
		"Skin d'arme":
			_stage.focus(CharacterStage.Focus.WEAPON)
			_stage.show_weapon(Loadout.selected_weapon(), shown.item)
		"Vaisseau":
			_stage.focus(CharacterStage.Focus.SHIP)
			_stage.show_ship(_viewed.item)
		"Animal":
			_stage.focus(CharacterStage.Focus.PET)
			_stage.show_pet(_viewed.item)
		"Accessoire":
			# On the pet out (the dog when there is none).
			_stage.focus(CharacterStage.Focus.PET)
			var wearer := Pets.selected() if Pets.selected().id != Pets.NONE.id else Pets.find("pet_dog")
			_stage.show_pet(wearer, _viewed.item)
		"Danse":
			# The hero dances it, on the spot.
			_stage.focus(CharacterStage.Focus.CHARACTER)
			_stage.show_loadout()
			_stage.preview_pose = Dances.LIST.find(_viewed.item)


func _show_detail() -> void:
	for button in _buttons.get_children():
		_buttons.remove_child(button)
		button.queue_free()
	_odds.visible = _viewed.has("booster")
	if _viewed.is_empty():
		_name.text = ""
		_info.text = ""
		return
	_name.add_theme_color_override("font_color", _accent(_viewed))
	if _viewed.has("booster"):
		_name.text = _viewed.name
		var waiting: int = Cards.boosters().get(_viewed.booster, 0)
		_info.text = "%s À ouvrir dans CARTES, depuis l'accueil.%s" % [_viewed.text, " (%d en attente)" % waiting if waiting > 0 else ""]
		_odds.text = Cards.odds_text(_viewed.booster)
		if _viewed.credits > 0:
			var by_credits := _add_button(str(_viewed.credits), ShopCard.CREDITS, CurrencyIcon.Kind.COIN,
					Wallet.credits() >= _viewed.credits)
			by_credits.pressed.connect(_buy_booster.bind(Wallet.CREDITS_KEY))
		var by_gems := _add_button(str(_viewed.gems), ShopCard.GEMS, CurrencyIcon.Kind.GEM, Wallet.gems() >= _viewed.gems)
		by_gems.pressed.connect(_buy_booster.bind(Wallet.GEMS_KEY))
		return
	if _viewed.has("pack"):
		_name.text = _viewed.label
		_info.text = "%s\nAchat unique : Google Play le rend si tu réinstalles le jeu ou changes de téléphone (en ouvrant la boutique)." % _viewed.text
		if Shop.owns_pack(_viewed.product):
			_add_button("POSSÉDÉ", Color.WHITE, -1, false)
			return
		_add_store_button()
		return
	if _viewed.has("product"):
		_name.text = "%d GEMMES" % _viewed.gems
		_info.text = "Les gemmes achètent tout le contenu de la boutique. On en gagne aussi en jeu : %d par boss vaincu, %d pour tous les défis du jour.\nElles sont enregistrées sur cet appareil : désinstaller le jeu ou changer de téléphone les fait perdre." % [
				Wallet.GEMS_PER_BOSS, Wallet.GEMS_FOR_ALL_CHALLENGES]
		_add_store_button()
		return
	var item: Dictionary = _viewed.item
	_name.text = item.name
	_info.text = "%s exclusif" % _viewed.kind.to_lower() if _viewed.kind != "Arme" else "Arme exotique"
	if _viewed.kind == "Animal":
		_info.text = "Animal de compagnie"
	elif _viewed.kind == "Accessoire":
		_info.text = "Accessoire d'animal"
	if _viewed.kind == "Danse":
		_info.text = "Danse exclusive"
	_info.text += "\n" + _description(item, _viewed.kind)
	if Wallet.owns(item.id):
		if _viewed.kind == "Danse":
			_add_button("POSSÉDÉE · DANS LA ROUE", Color.WHITE, -1, false)
			return
		if _is_equipped(item):
			_add_button("POSSÉDÉ · ÉQUIPÉ", Color.WHITE, -1, false)
		else:
			_add_button("ÉQUIPER", Color.WHITE).pressed.connect(_equip.bind(item))
		return
	var with_credits := _add_button(str(_viewed.credits), ShopCard.CREDITS, CurrencyIcon.Kind.COIN,
			Wallet.credits() >= _viewed.credits)
	with_credits.pressed.connect(_buy.bind(Wallet.CREDITS_KEY, _viewed.credits))
	var with_gems := _add_button(str(_viewed.gems), ShopCard.GEMS, CurrencyIcon.Kind.GEM, Wallet.gems() >= _viewed.gems)
	with_gems.pressed.connect(_buy.bind(Wallet.GEMS_KEY, _viewed.gems))


## The button that opens Google Play's payment sheet for the viewed product.
func _add_store_button() -> void:
	var price: String = _billing.prices.get(_viewed.product, "")
	var button := _add_button("ACHETER  %s" % price if _billing.available else _billing.status, MONEY, -1, _billing.available)
	button.pressed.connect(_billing.buy.bind(_viewed.product))


## What makes the item special, in one or two lines.
func _description(item: Dictionary, kind: String) -> String:
	var text := _traits(item, kind)
	if item.get("op", false):
		text = "ULTRA · " + text
	if item.has("fair"):
		text += "\nEn multijoueur, revient au niveau des autres."
	return text


func _traits(item: Dictionary, kind: String) -> String:
	match kind:
		"Personnage":
			var ulti: Dictionary = Ultimate.INFO[item.ulti]
			return "%s · %s : %s" % [Ultimate.boost_text(item.boost), ulti.name, ulti.text]
		"Arme":
			var traits: Array[String] = []
			if item.get("pierce", false):
				traits.append("transperce les ennemis")
			if item.get("beam", false):
				traits.append("rayon continu")
			if item.has("blast_radius"):
				traits.append("explose (%s m)" % str(item.blast_radius).trim_suffix(".0"))
			if item.has("ignite"):
				traits.append("enflamme, portée %d m" % item.range)
			if item.has("pellets"):
				traits.append("%d projectiles par tir" % item.pellets)
			traits.append("cadence %s/s · dégâts %d · chargeur %d" % [str(item.fire_rate).trim_suffix(".0"), item.damage, item.magazine])
			return ", ".join(traits)
		"Danse":
			return "Se lance en jeu avec DANSE (touche B), dans la roue des danses."
		"Animal":
			return "%s · %s" % [Pets.RARITY_NAMES[item.rarity], Pets.perk_text(item)]
		"Accessoire":
			return "Se porte sur tous les animaux. Pour le style : aucun effet en jeu."
		"Vaisseau":
			var special: Array = Loadout.SHIP_SPECIALS[item.special]
			return "%s : %s · vitesse %d %%, maniabilité %d %%, bouclier %d, tir x%s" % [special[0], special[1],
					roundi(item.velocity * 100), roundi(item.handling * 100), item.shield, str(item.fire)]
		_:
			return "Finition animée · élimination : %s" % Loadout.KILL_NAMES.get(item.kill, "")


## A button filled with `color`, with the icon of a currency before its text;
## grey (the theme's disabled button) when not `enabled`.
func _add_button(text: String, color: Color, icon := -1, enabled := true) -> Button:
	var button := Button.new()
	button.disabled = not enabled
	button.custom_minimum_size.y = BUTTON_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paint(button, color, true)
	# The text is a label over the button, for the icon to sit beside it.
	var row := ShopCard.price_row([[icon, text, ShopCard.INK if enabled else DISABLED_TEXT]], BUTTON_FONT_SIZE, 26.0)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(row)
	_buttons.add_child(button)
	return button


## Colors a button: filled when `filled` (dark text), else outlined, filled
## once pressed (the tabs).
func _paint(button: Button, color: Color, filled: bool) -> void:
	var skew := 0.18
	var dark := ShopCard.BASE.lerp(color, 0.14)
	button.add_theme_stylebox_override("normal", ShopCard.flat(color if filled else dark, color.lightened(0.5) if filled else color, 2, 3, skew))
	button.add_theme_stylebox_override("hover", ShopCard.flat(color.lightened(0.25) if filled else ShopCard.BASE.lerp(color, 0.3), Color.WHITE, 2, 3, skew))
	for state: String in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, ShopCard.flat(color.darkened(0.2) if filled else color, Color.WHITE, 2, 3, skew))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, ShopCard.INK)


func _buy_booster(currency: String) -> void:
	var price: int = _viewed.credits if currency == Wallet.CREDITS_KEY else _viewed.gems
	if Wallet.spend(price, currency):
		Cards.give_booster(_viewed.booster)
	_refresh.call_deferred()


func _buy(currency: String, price: int) -> void:
	var item: Dictionary = _viewed.item
	if Wallet.buy(item.id, price, currency) and _viewed.kind != "Danse":
		_equip(item)
	else:
		_refresh.call_deferred()


func _equip(item: Dictionary) -> void:
	Loadout.select(_key(_viewed.kind), item)
	_preview()
	_refresh.call_deferred()


func _is_equipped(item: Dictionary) -> bool:
	match _viewed.kind:
		"Personnage":
			return Loadout.selected_character().id == item.id
		"Arme":
			return Loadout.selected_weapon().id == item.id
		"Vaisseau":
			return Loadout.selected_ship().id == item.id
		"Animal":
			return Pets.selected().id == item.id
		"Accessoire":
			return Pets.selected_accessory().id == item.id
	return Loadout.selected_skin().id == item.id


func _key(kind: String) -> String:
	match kind:
		"Personnage":
			return Loadout.CHARACTER_KEY
		"Arme":
			return Loadout.WEAPON_KEY
		"Vaisseau":
			return Loadout.SHIP_KEY
		"Animal":
			return Pets.KEY
		"Accessoire":
			return Pets.ACCESSORY_KEY
	return Loadout.SKIN_KEY
