class_name Pets
## The pets: a companion that follows the hero, in the games and on the home
## screen, with one light help each ("perk"). The perks play in the waves,
## the co-op and the zone capture against bots; in the fight mode and in a
## capture against other players the pet is only there to be seen (fair play).
##
## Getting one: four are sold in the shop, three are tiers of the season 2
## battle pass (BattlePass.REWARDS_2), the others hatch from eggs. An egg comes
## with each boss beaten in the waves (EGG_MAX at most waiting) and with the
## three daily challenges done; the first egg hatches after HATCH_WAVES waves
## cleared, into a pet drawn by rarity. A pet hatched twice gives gems.
##
## Each pet: "model" (a 3D model, from Loadout.CHARACTER_DIR's sibling folders)
## or "build" (made by Pet: "drone", "shard"), its height, "fly" for the ones
## that hover, "turn" to face forward, "colors" (by material name: some of
## the pack's models lost theirs on export), "rarity" (Cards.Rarity), the "perk",
## "head" (where an accessory sits: height, forward, width, in units of
## "height"), and how it is had: "shop", "egg", or a pass tier (BattlePass).

const KEY := "pet"
const ACCESSORY_KEY := "pet_accessory"
## Chance that an egg holds an accessory (one of the "egg" ones) instead of a pet.
const EGG_ACCESSORY_CHANCE := 0.33
## Gems for an accessory hatched again.
const DUPLICATE_ACCESSORY_GEMS := 60
const EGGS_KEY := "pet_eggs"
const EGG_WAVES_KEY := "pet_egg_waves"
const HATCH_WAVES := 10
const EGG_MAX := 3
## Gems for a pet hatched again.
const DUPLICATE_GEMS := 100
## Chances of each rarity out of an egg (common, rare, epic, legendary).
const EGG_WEIGHTS := [60.0, 28.0, 10.0, 2.0]
const ANIMALS := "res://assets/models/quaternius/animals/"
const MONSTERS := "res://assets/models/quaternius/monsters/"

const NONE := {"id": "pet_none", "name": "Aucun", "perk": &"", "rarity": 0}

const LIST := [
	NONE,
	{"id": "pet_dog", "head": [0.92, -0.6, 0.45], "name": "Chien", "model": ANIMALS + "Dog.fbx", "turn": PI / 2.0, "height": 0.55,
		"colors": {"Dog": Color(0.62, 0.45, 0.3)}, "rarity": 0, "perk": &"magnet", "egg": true},
	{"id": "pet_cat", "head": [0.75, -0.5, 0.4], "name": "Chat", "model": ANIMALS + "Cat.fbx", "turn": PI / 2.0, "height": 0.55,
		"colors": {"Grey": Color(0.25, 0.25, 0.28), "White": Color(0.95, 0.95, 0.95), "Pink": Color(1.0, 0.6, 0.8)}, "rarity": 0, "perk": &"luck", "egg": true},
	{"id": "pet_chick", "head": [0.95, -0.45, 0.45], "name": "Poussin", "model": ANIMALS + "Chick.fbx", "turn": PI / 2.0, "height": 0.35,
		"colors": {"Material.001": Color(1.0, 0.85, 0.3), "Material.002": Color(1.0, 0.55, 0.15)}, "rarity": 0, "perk": &"xp", "egg": true},
	{"id": "pet_sheep", "head": [0.9, -0.5, 0.45], "name": "Mouton", "model": ANIMALS + "Sheep.fbx", "height": 0.6, "rarity": 0, "perk": &"wool", "egg": true},
	{"id": "pet_fox", "head": [1.05, -1.4, 0.5], "name": "Renard", "model": ANIMALS + "RedFox.fbx", "height": 0.5,
		"colors": {"Material.001": Color(0.9, 0.42, 0.15), "Material.002": Color(0.97, 0.95, 0.9)}, "rarity": 1, "perk": &"swift", "egg": true},
	{"id": "pet_bat", "head": [0.95, -0.45, 0.45], "name": "Mini chauve-souris", "model": MONSTERS + "Bat.fbx", "height": 0.45, "fly": true, "rarity": 1, "perk": &"echo", "egg": true},
	{"id": "pet_pig", "head": [1.0, -1.3, 0.6], "name": "Cochon", "model": ANIMALS + "Pig.fbx", "height": 0.5, "rarity": 1, "perk": &"piggy", "shop": true},
	{"id": "pet_llama", "head": [1.0, -0.45, 0.35], "name": "Lama", "model": ANIMALS + "Llama.fbx", "height": 0.85, "rarity": 1, "perk": &"spit", "shop": true},
	{"id": "pet_pug", "head": [0.85, -0.5, 0.5], "name": "Carlin", "model": ANIMALS + "Pug.fbx", "height": 0.4, "rarity": 1, "perk": &"cuddle"},
	{"id": "pet_wolf", "head": [1.0, -1.2, 0.5], "name": "Loup", "model": ANIMALS + "Wolf.fbx", "turn": PI / 2.0, "height": 0.55,
		"colors": {"Wolf": Color(0.62, 0.64, 0.7)}, "rarity": 2, "perk": &"bite", "egg": true},
	{"id": "pet_slime", "head": [1.0, 0.0, 0.6], "name": "Mini slime", "model": MONSTERS + "Slime.fbx", "turn": PI, "height": 0.45, "rarity": 2, "perk": &"jelly", "shop": true},
	{"id": "pet_eagle", "head": [1.0, -1.6, 0.7], "name": "Aigle", "model": ANIMALS + "Eagle.fbx", "height": 0.22,
		"colors": {"Wings": Color(0.32, 0.18, 0.1), "Beak": Color(0.98, 0.75, 0.2), "Head": Color(0.97, 0.97, 0.95), "Claws": Color(0.98, 0.75, 0.2)}, "fly": true, "rarity": 2, "perk": &"dive"},
	{"id": "pet_drone", "head": [1.05, 0.0, 0.6], "name": "Drone", "build": "drone", "height": 0.4, "fly": true, "rarity": 2, "perk": &"turret", "shop": true},
	{"id": "pet_dragon", "head": [0.95, -0.5, 0.45], "name": "Dragonnet", "model": MONSTERS + "Dragon.fbx", "height": 0.6, "fly": true, "rarity": 3, "perk": &"breath", "egg": true},
	{"id": "pet_titan", "head": [1.0, 0.4, 0.4], "name": "Mini-Titan", "model": "res://assets/models/quaternius/mechs/George.fbx", "height": 0.8, "rarity": 3, "perk": &"shield"},
	{"id": "pet_calf", "head": [0.85, -1.0, 0.45], "name": "Veau", "model": ANIMALS + "Calf.fbx", "height": 0.6, "rarity": 3, "perk": &"ulti", "egg": true},
	# Le Créateur's: only through his code (PromoCodes), full power everywhere.
	{"id": "pet_capybara", "head": [0.85, -0.5, 0.5], "name": "Capybara", "build": "capybara", "height": 0.6, "rarity": 4, "perk": &"capy", "code": true},
	{"id": "pet_shard", "head": [1.05, 0.0, 0.45], "name": "Éclat de cristal", "build": "shard", "height": 0.5, "fly": true, "rarity": 3, "perk": &"song", "egg": true},
]

## The accessories a pet can wear (PetAccessory builds them): looks only, on
## whichever pet is out. "neck" ones go round the neck. Had from the shop
## ("event": Christmas only), eggs, the season 2 pass, or an achievement.
const ACCESSORY_NONE := {"id": "acc_none", "name": "Aucun"}
const ACCESSORIES := [
	ACCESSORY_NONE,
	{"id": "acc_santa", "name": "Bonnet de Noël", "shop": true, "event": "christmas"},
	{"id": "acc_scarf", "name": "Écharpe de Noël", "neck": true, "shop": true, "event": "christmas"},
	{"id": "acc_antlers", "name": "Bois de renne", "shop": true, "event": "christmas"},
	{"id": "acc_wings", "name": "Ailes d'ange", "neck": true, "shop": true, "event": "valentine"},
	{"id": "acc_roses", "name": "Couronne de roses", "shop": true, "event": "valentine"},
	{"id": "acc_sunglasses", "name": "Lunettes de soleil", "shop": true},
	{"id": "acc_bowtie", "name": "Nœud papillon", "neck": true, "shop": true},
	{"id": "acc_tophat", "name": "Haut-de-forme", "shop": true},
	{"id": "acc_party", "name": "Chapeau de fête", "shop": true},
	{"id": "acc_cap", "name": "Casquette", "shop": true},
	{"id": "acc_headphones", "name": "Casque audio", "shop": true},
	{"id": "acc_propeller", "name": "Casquette à hélice", "shop": true},
	{"id": "acc_pilot", "name": "Casque de pilote", "egg": true},
	{"id": "acc_halo", "name": "Auréole", "egg": true},
	{"id": "acc_horns", "name": "Cornes de diable", "egg": true},
	{"id": "acc_matrix", "name": "Casque à antennes", "egg": true},
	{"id": "acc_cowboy", "name": "Chapeau de cowboy"},
	{"id": "acc_crown", "name": "Couronne", "achievement": "breeder"},
]

## What each perk does, for the armory, the shop and the cards: [name, text].
const PERKS := {
	&"magnet": ["Rapporte", "Attire vers toi les bonus à moins de 10 m."],
	&"luck": ["Porte-bonheur", "Un ennemi a 10 % de chances en plus de lâcher un bonus."],
	&"xp": ["Piou", "+10 % d'XP à la fin de la partie."],
	&"wool": ["Laine", "Les coups reçus font 10 % de dégâts en moins."],
	&"swift": ["Vif", "Tu cours 6 % plus vite."],
	&"echo": ["Écho", "Lance une onde sur l'ennemi le plus proche toutes les 3 s (2 dégâts)."],
	&"piggy": ["Tirelire", "+10 % de crédits à la fin de la partie."],
	&"spit": ["Crachat", "Crache sur l'ennemi le plus proche toutes les 5 s : il ralentit."],
	&"cuddle": ["Câlin", "Rend 1 PV à chaque ennemi éliminé."],
	&"bite": ["Morsure", "Mord l'ennemi le plus proche à moins de 4 m toutes les 3 s (3 dégâts)."],
	&"jelly": ["Gelée", "Rend 1 PV toutes les 3 s."],
	&"dive": ["Piqué", "Plonge sur un ennemi à moins de 20 m toutes les 6 s (4 dégâts)."],
	&"turret": ["Tourelle", "Tire sur l'ennemi le plus proche toutes les 1,5 s (1 dégât)."],
	&"breath": ["Souffle", "Enflamme l'ennemi le plus proche toutes les 5 s."],
	&"shield": ["Bouclier", "Annule un coup reçu toutes les 20 s."],
	&"ulti": ["Petit créateur", "La jauge d'ulti se remplit 15 % plus vite."],
	&"song": ["Chant", "Toutes les 8 s, ralentit les ennemis à moins de 6 m."],
	&"capy": ["Mode dieu", "Tout ennemi ordinaire à moins de 10 m est éliminé, les boss à 25 m perdent 1,5 % de leurs PV "
			+ "toutes les 0,5 s, la foudre frappe 3 ennemis (20 dégâts) chaque seconde, rend 5 PV par seconde, dégâts reçus -90 %, "
			+ "+25 % de vitesse, ulti, XP, crédits et bonus +50 %. Partout, multijoueur compris."],
}
const RARITY_NAMES := ["Commun", "Rare", "Épique", "Légendaire", "Hacker"]
## Battle pass tiers (season 2) of the pets of the pass, for the texts.
const SHIELD_COOLDOWN := 20.0

## On while a game where the perks play is running (set by the game scenes).
static var enabled := false
## On during any game with a pet (perks or not): the capybara plays anyway.
static var in_game := false
static var _shield_ready_at := 0.0
## Test option (Main's "--pet="): this pet, owned or not.
static var forced := {}


static func find(id: String) -> Dictionary:
	for pet: Dictionary in LIST:
		if pet.id == id:
			return pet
	return {}


static func is_pet(item: Dictionary) -> bool:
	return str(item.get("id", "")).begins_with("pet_")


static func is_owned(pet: Dictionary) -> bool:
	if pet.id == NONE.id:
		return true
	if pet.get("shop", false) or pet.get("egg", false) or pet.get("code", false):
		return Wallet.owns(pet.id)
	return BattlePass.is_unlocked(pet.id)


static func unlock_text(pet: Dictionary) -> String:
	if pet.get("code", false):
		return "Uniquement avec le code du Créateur"
	if pet.get("shop", false):
		return "En vente à la boutique"
	if pet.get("egg", false):
		return "Sort d'un œuf (%s)" % RARITY_NAMES[pet.rarity].to_lower()
	return "Palier %d du passe saison 2" % BattlePass.required_tier(pet.id)


static func selected() -> Dictionary:
	if not forced.is_empty():
		return forced
	var pet := find(SaveData.load_value(KEY, NONE.id))
	return pet if not pet.is_empty() and is_owned(pet) else NONE


static func select(pet: Dictionary) -> void:
	SaveData.save_value(KEY, pet.id)


# --- Levels ------------------------------------------------------------------------

## Pet XP needed for levels 2 to 5. A pet earns a fifth of its owner's game XP.
const LEVELS := [400, 1200, 3000, 6000]
const MAX_LEVEL := 5
const XP_SHARE := 0.2
const LEVEL_KEY := "pet_xp"
const RARITY_COLORS := [Color(0.75, 0.8, 0.85), Color(0.3, 0.6, 1.0), Color(0.75, 0.35, 1.0), Color(1.0, 0.75, 0.2), Color(0.2, 1.0, 0.45)]


static func xp(pet: Dictionary) -> int:
	return int(SaveData.load_progress(LEVEL_KEY, {}).get(pet.id, 0))


static func level(pet: Dictionary) -> int:
	var reached := 1
	for goal: int in LEVELS:
		if xp(pet) >= goal:
			reached += 1
	return reached


## "Niv. 3 · 1500 / 3000 XP" (or "Niv. 5 · max").
static func level_text(pet: Dictionary) -> String:
	var current := level(pet)
	if current >= MAX_LEVEL:
		return "Niv. %d · max" % current
	return "Niv. %d · %d / %d XP" % [current, xp(pet), LEVELS[current - 1]]


## The equipped pet earns its share of a game's XP. Returns true when it
## reached a new level.
static func add_xp(game_xp: int) -> bool:
	var pet := selected()
	if pet.id == NONE.id or not forced.is_empty():
		return false
	var before := level(pet)
	var saved: Dictionary = SaveData.load_progress(LEVEL_KEY, {})
	saved[pet.id] = int(saved.get(pet.id, 0)) + roundi(game_xp * XP_SHARE)
	SaveData.save_progress(LEVEL_KEY, saved)
	return level(pet) > before


## How strong the equipped pet's perk is: 1.0 at level 1, +10 % a level.
static func power() -> float:
	return 1.0 + 0.1 * (level(selected()) - 1)


## The perk playing now: the pet's, while perks are on (the capybara's
## always, in a game: like Le Créateur, full power everywhere).
static func perk() -> StringName:
	var pet := selected()
	return pet.perk if enabled or (in_game and pet.perk == &"capy") else &""


## The capybara is Le Créateur's: whoever has him gets it too (his code
## gave it later than him).
static func sync_creator() -> void:
	if Wallet.owns("createur"):
		Wallet.give("pet_capybara")


static func perk_text(pet: Dictionary) -> String:
	if pet.perk == &"":
		return ""
	var info: Array = PERKS[pet.perk]
	return "%s : %s" % [info[0], info[1]]


# --- Perks read by the game ----------------------------------------------------

## Extra chance of a power-up from an enemy (luck).
static func drop_bonus() -> float:
	return 0.1 * power() if perk() == &"luck" else (0.5 if perk() == &"capy" else 0.0)


## A hit on the player, after the pet: lighter (wool), or none at all
## (shield, once in a while).
static func filter_damage(amount: int) -> int:
	match perk():
		&"capy":
			return maxi(roundi(amount * 0.1), 1)
		&"wool":
			return maxi(roundi(amount * (1.0 - 0.1 * power())), 1)
		&"shield":
			var now := Time.get_ticks_msec() / 1000.0
			if now >= _shield_ready_at:
				_shield_ready_at = now + SHIELD_COOLDOWN / power()
				return 0
	return amount


static func speed_factor() -> float:
	if perk() == &"capy":
		return 1.25
	return 1.0 + 0.06 * power() if perk() == &"swift" else 1.0


static func charge_factor() -> float:
	if perk() == &"capy":
		return 1.5
	return 1.0 + 0.15 * power() if perk() == &"ulti" else 1.0


static func xp_factor() -> float:
	if perk() == &"capy":
		return 1.5
	return 1.0 + 0.1 * power() if perk() == &"xp" else 1.0


static func credits_factor() -> float:
	if perk() == &"capy":
		return 1.5
	return 1.0 + 0.1 * power() if perk() == &"piggy" else 1.0


# --- Eggs ------------------------------------------------------------------------

static func eggs() -> int:
	return SaveData.load_progress(EGGS_KEY, 0)


## Waves cleared toward hatching the first egg.
static func egg_waves() -> int:
	return SaveData.load_progress(EGG_WAVES_KEY, 0)


## One more egg (up to EGG_MAX waiting). True if it was kept.
static func give_egg() -> bool:
	if eggs() >= EGG_MAX:
		return false
	SaveData.save_progress(EGGS_KEY, eggs() + 1)
	return true


## A wave cleared: the first egg warms up.
static func add_wave() -> void:
	if eggs() > 0 and egg_waves() < HATCH_WAVES:
		SaveData.save_progress(EGG_WAVES_KEY, egg_waves() + 1)


static func can_hatch() -> bool:
	return eggs() > 0 and egg_waves() >= HATCH_WAVES


## Hatches the first egg: {"pet", "new"} (a pet had already gives gems).
static func hatch(rng := RandomNumberGenerator.new()) -> Dictionary:
	if not can_hatch():
		return {}
	SaveData.save_progress(EGGS_KEY, eggs() - 1)
	SaveData.save_progress(EGG_WAVES_KEY, 0)
	# Sometimes an accessory instead of a pet.
	if rng.randf() < EGG_ACCESSORY_CHANCE:
		var hats := ACCESSORIES.filter(func(item: Dictionary) -> bool: return item.get("egg", false))
		var accessory: Dictionary = hats[rng.randi() % hats.size()]
		var got := Wallet.give(accessory.id)
		if not got:
			Wallet.add_gems(DUPLICATE_ACCESSORY_GEMS)
		return {"accessory": accessory, "new": got}
	var pool := LIST.filter(func(pet: Dictionary) -> bool: return pet.get("egg", false))
	var rarity := 0
	var roll := rng.randf() * 100.0
	for index in EGG_WEIGHTS.size():
		roll -= EGG_WEIGHTS[index]
		if roll < 0.0:
			rarity = index
			break
	var options := pool.filter(func(pet: Dictionary) -> bool: return pet.rarity == rarity)
	var pet: Dictionary = options[rng.randi() % options.size()]
	var fresh := Wallet.give(pet.id)
	if not fresh:
		Wallet.add_gems(DUPLICATE_GEMS)
	return {"pet": pet, "new": fresh}


# --- Accessories -------------------------------------------------------------------

static func is_accessory(item: Dictionary) -> bool:
	return str(item.get("id", "")).begins_with("acc_")


static func find_accessory(id: String) -> Dictionary:
	for accessory: Dictionary in ACCESSORIES:
		if accessory.id == id:
			return accessory
	return {}


static func accessory_owned(accessory: Dictionary) -> bool:
	if accessory.id == ACCESSORY_NONE.id:
		return true
	if accessory.get("shop", false) or accessory.get("egg", false) or accessory.has("achievement"):
		return Wallet.owns(accessory.id)
	return BattlePass.is_unlocked(accessory.id)


static func accessory_text(accessory: Dictionary) -> String:
	if accessory.get("event", "") == "christmas":
		return "Boutique de Noël (1er décembre – 6 janvier)"
	if accessory.get("event", "") == "valentine":
		return "Boutique de la Saint-Valentin (7 – 21 février)"
	if accessory.get("shop", false):
		return "En vente à la boutique"
	if accessory.get("egg", false):
		return "Sort d'un œuf"
	if accessory.has("achievement"):
		return "Succès « Éleveur » : 10 animaux"
	return "Palier %d du passe saison 2" % BattlePass.required_tier(accessory.id)


static func selected_accessory() -> Dictionary:
	var accessory := find_accessory(SaveData.load_value(ACCESSORY_KEY, ACCESSORY_NONE.id))
	return accessory if not accessory.is_empty() and accessory_owned(accessory) else ACCESSORY_NONE


## How many pets the player has (the "none" one left out).
static func owned_count() -> int:
	var count := 0
	for pet: Dictionary in LIST.slice(1):
		if is_owned(pet):
			count += 1
	return count
