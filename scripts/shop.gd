class_name Shop
## What the shop sells and at what price: every Loadout item marked "shop",
## plus the gem packs and the one-time packs sold for real money (see Billing).
## Each day, six items are featured, the same for every player, one of them
## 30 % off.

const DAILY_COUNT := 6
const DAILY_DISCOUNT := 0.3

## Prices by kind of item: [credits, gems].
const PRICES := {
	"Personnage": [7500, 560],
	"Arme": [4500, 330],
	"Skin d'arme": [3000, 220],
	"Vaisseau": [10000, 750],
	"Danse": [2000, 150],
	"Animal": [5000, 375],
	"Accessoire": [2000, 150],
}
## Overpowered items ("op" in Loadout): this many times the price of their kind.
const OP_PRICE := 3.0

## Gem packs, as Play Console product ids (managed products, consumed when
## bought so that they can be bought again).
const GEM_PACKS: Array[Dictionary] = [
	{"product": "gems_100", "gems": 100, "label": "Poignée"},
	{"product": "gems_550", "gems": 550, "label": "Sac (+10 %)"},
	{"product": "gems_1200", "gems": 1200, "label": "Coffre (+20 %)"},
]

## Packs sold for real money, bought once (Play Console managed products,
## acknowledged and never consumed: Google Play gives them back after a
## reinstall). "items" are owned for good (see Wallet), "gems" are given once
## per save; "preview" is the item shown on the stage.
const PACKS: Array[Dictionary] = [
	{"product": "pack_founder", "pack": true, "label": "PACK FONDATEUR", "preview": "skin_founder",
		"items": ["skin_founder", "title_founder", "banner_founder"],
		"text": "Le skin Fondateur, le titre « Fondateur » et la bannière Fondateur, réservés à ceux qui soutiennent le jeu. Pour le style : aucun effet en jeu."},
	{"product": "pack_starter", "pack": true, "label": "PACK DE DÉMARRAGE", "preview": "kunoichi",
		"items": ["kunoichi"], "gems": 300,
		"text": "La Kunoichi, héros de la boutique (trois clones au lieu de deux), et 300 gemmes."},
]
## The packs already given to this save, by product id.
const PACKS_KEY := "packs"


static func find_pack(product: String) -> Dictionary:
	for pack in PACKS:
		if pack.product == product:
			return pack
	return {}


static func owns_pack(product: String) -> bool:
	return product in SaveData.load_progress(PACKS_KEY, [])


## Gives a pack's content, once per save. False when it was already given.
static func grant_pack(product: String) -> bool:
	var pack := find_pack(product)
	if pack.is_empty() or owns_pack(product):
		return false
	for id: String in pack.items:
		Wallet.give(id)
	Wallet.add_gems(pack.get("gems", 0))
	var given: Array = SaveData.load_progress(PACKS_KEY, [])
	given.append(product)
	SaveData.save_progress(PACKS_KEY, given)
	return true


## Every item for sale, as {"item", "kind", "credits", "gems"}.
static func catalog() -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	for group: Array in [["Personnage", Loadout.CHARACTERS], ["Arme", Loadout.WEAPONS], ["Skin d'arme", Loadout.SKINS], ["Vaisseau", Loadout.SHIPS], ["Danse", Dances.LIST], ["Animal", Pets.LIST], ["Accessoire", Pets.ACCESSORIES]]:
		for item: Dictionary in group[1]:
			# Event items are sold during their event only.
			if item.get("shop", false) and Events.is_on(item.get("event", "")):
				var price: Array = PRICES[group[0]]
				var factor := OP_PRICE if item.get("op", false) else 1.0
				offers.append({"item": item, "kind": group[0], "credits": roundi(price[0] * factor), "gems": roundi(price[1] * factor), "discount": false})
	return offers


## Today's featured items: the first one is discounted.
static func daily() -> Array[Dictionary]:
	var all := catalog()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("shop " + Time.get_date_string_from_system())
	# Fisher-Yates with the day's seed: everyone sees the same offers.
	for i in range(all.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := all[i]
		all[i] = all[j]
		all[j] = swap
	var featured := all.slice(0, DAILY_COUNT)
	var deal: Dictionary = featured[0].duplicate()
	deal.credits = roundi(deal.credits * (1.0 - DAILY_DISCOUNT))
	deal.gems = roundi(deal.gems * (1.0 - DAILY_DISCOUNT))
	deal.discount = true
	featured[0] = deal
	return featured


## Seconds until the offers change (local midnight).
static func seconds_to_refresh() -> int:
	var now := Time.get_time_dict_from_system()
	return 86400 - (now.hour * 3600 + now.minute * 60 + now.second)
