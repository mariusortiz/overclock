extends Node
## Directs the four-minute trailer: a showcase, with no fighting. It visits the
## arenas, parades their enemies and bosses, then scrolls past every weapon and
## every hero, then the shop's exclusive guns, heroes and dances, Le Créateur, the fight mode,
## the story, the races, the cards, the pets, then the survival mode, the battle
## royale, the raid, season 4 of the anime and the new cards, with title cards on top. Nothing of the game itself runs here:
## the director only borrows its scenes and models.
##
## Rendered by .github/workflows/trailer.yml with Godot's movie mode:
##   godot --write-movie trailer.avi --fixed-fps 30 res://scenes/tools/trailer.tscn
## The music is laid over the picture afterwards, by the same workflow.

const URL := "overclock.randomlabs.dev"
const DURATION := 258.4
## Room between two pets on their shot.
const PET_SPACING := 1.6
## The heroes of the story mode, for its shot.
const STORY_HEROES := ["kunoichi", "soldier", "sand_ghost", "ronin", "captain", "cowgirl"]
## The ships flown on the circuits: the ultra ones lead.
const RACE_SHIPS := ["ship_omega", "ship_reaper", "ship_aurora", "ship_falcon", "ship_hornet"]
const CIRCUIT_SHOT := 2.6
const TEXT_COLOR := Color(0.16, 0.9, 1.0)
const ACCENT := Color(1.0, 0.24, 0.95)
const FONT := preload("res://assets/ui/fonts/kenney_mini_square_mono.ttf")
const WORLD_LAYER := 1
## Share of the picture's height taken by each black bar.
const BAR_HEIGHT := 0.085

## The arenas in the order of the game, with the name of their enemies and the
## boss met there.
const ARENAS := [
	{"scene": "station", "enemies": "GARDES", "boss": Boss.Kind.COLOSSUS},
	{"scene": "desert", "enemies": "ASSASSINS DES SABLES", "boss": Boss.Kind.BRUTE},
	{"scene": "jungle", "enemies": "GOBELINS", "boss": Boss.Kind.ARTILLERY},
	{"scene": "volcano", "enemies": "ZOMBIES", "boss": Boss.Kind.SUMMONER},
	{"scene": "matrix", "enemies": "PROGRAMMES CORROMPUS", "boss": Boss.Kind.VIRUS},
	{"scene": "crystal", "enemies": "SENTINELLES DE CRISTAL", "boss": Boss.Kind.GUARDIAN},
	{"scene": "city", "enemies": "HOMMES EN COSTUME", "boss": Boss.Kind.TITAN},
]
const CITY := 6
## Bosses are shown twice the size of their model, as in the game.
const BOSS_SCALE := 2.0
## Where the parades take place: the clear ground around the player's spawn.
const PARADE := Vector3(0, 0.1, 15)
const BOSS_SPOT := Vector3(0, 0.1, 13)
## Enemies of a parade, relative to its leader (they walk toward +Z).
const FORMATION: Array[Vector3] = [
	Vector3(0, 0, 0), Vector3(-1.7, 0, -1.3), Vector3(1.7, 0, -1.3), Vector3(-3.4, 0, -2.6), Vector3(3.4, 0, -2.6),
]
const WALK_SPEED := 1.0

const GUN_SPACING := 2.3
const GUN_LENGTH := 1.3
const GUN_HEIGHT := 1.3
const GUN_MAX_HEIGHT := 0.5
const HERO_SPACING := 2.1
const BLADE_SPACING := 2.3
const ENEMY_SCENE := "res://scenes/enemy.tscn"
## The kill montage: where its row of enemies starts, their spacing, and the
## time between two falls.
const MONTAGE_START := Vector3(0, 0, 0)
const MONTAGE_MODEL := "res://assets/models/quaternius/characters/BlueSoldier_Male.fbx"
const MONTAGE_SPACING := 2.0
const MONTAGE_STEP := 0.72
const BLADE_HEIGHT := 1.35
## Size of the logo on the title cards, in the units of the 1280 x 720 screen.
const LOGO_SIZE := Vector2(860, 180)
## A narrow band of light, slanted, that moves along X: it makes each item it
## crosses gleam. Added on top of the item's own material.
const GLINT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float sweep_x = 0.0;
varying vec3 world_position;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float band = 1.0 - smoothstep(0.0, 0.14, abs(world_position.x + world_position.y * 0.5 - sweep_x));
	ALBEDO = vec3(1.0, 0.97, 0.9) * band * 0.9;
	ALPHA = band;
}
"""
const GRAIN_SHADER := """
shader_type canvas_item;
float noise(vec2 point) {
	return fract(sin(dot(point, vec2(12.9898, 78.233))) * 43758.5453);
}
void fragment() {
	float grain = noise(floor(FRAGCOORD.xy / 2.0) + fract(TIME * 7.0) * 100.0);
	COLOR = vec4(vec3(grain), 0.05);
}
"""
## The glint crosses this many meters of the hall, around the camera, per pass.
const GLINT_SPAN := 7.0
const GLINT_SPEED := 4.5
const EMBER_COLOR := Color(1.0, 0.55, 0.15)
const COUNT_TIME := 0.8

enum Shot { ORBIT, DOLLY, RIDE }

var _clock := 0.0
## The circuit on stage, its ships flying, and the one the camera rides behind.
var _circuit: RaceTrack
var _racers: Array[RaceShip] = []
var _ride: RaceShip
## The collectible cards and the booster, over the picture.
var _cards_layer := CanvasLayer.new()
## Everything on screen for the current chapter: freed when the next one starts.
var _set := Node3D.new()
var _camera := Camera3D.new()
var _shot := Shot.ORBIT
var _center := Vector3.ZERO
var _radius := 10.0
var _height := 4.0
var _angle := 0.0
var _speed := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _look_from := Vector3.ZERO
var _look_to := Vector3.ZERO
var _shot_start := 0.0
var _shot_length := 1.0
var _guarded := false

## [character, holder, along_arm]: items kept in a hand, frame after frame.
var _held: Array[Array] = []
## Models on stage (their pivots), those of them that walk, and the guns on show.
var _actors: Array[Node3D] = []
var _walkers: Array[Node3D] = []
var _floaters: Array[Node3D] = []
## Blades on show: they turn on themselves.
var _spinners: Array[Node3D] = []
## [model, dance, time offset]: heroes dancing in the line-up.
var _dancers: Array[Array] = []
var _inspection := Inspection.new()
var _fov_tween: Tween
## Camera shake, in meters of offset; it settles by itself.
var _shake := 0.0
## Light rays behind the trophy, turned to face the camera every frame.
var _rays: Node3D
var _end_sparks := CPUParticles2D.new()
## Sparks drawn in to the middle of the screen, where the logo then appears.
var _logo_sparks := CPUParticles2D.new()
## Embers drifting in front of the lens during the boss shots.
var _embers := CPUParticles3D.new()
## Mirror world under the hall's floor: a copy of each item on show, flipped.
var _mirror: Node3D
## The survival shot's island, and its sky and sun (night falls on them).
var _survival: SurvivalWorld
var _survival_sky: ProceduralSkyMaterial
var _survival_environment: Environment
var _survival_sun: DirectionalLight3D
## Item on show -> its reflection, which copies its movement every frame.
var _twins := {}
## Light band sweeping over the items on show (see GLINT_SHADER).
var _glint := ShaderMaterial.new()
var _wipe := Control.new()
var _cta := Label.new()
var _cta_tween: Tween
var _flock: Node3D

var _shade := ColorRect.new()
var _logo := Logo.new()
var _blink_rect := ColorRect.new()
var _subtitle := Label.new()
var _kicker := Label.new()
var _caption := Label.new()
var _caption_tween: Tween


func _ready() -> void:
	Music.stop()
	add_child(_set)
	add_child(_camera)
	_camera.fov = 60.0
	_camera.far = 400.0
	_camera.make_current()
	_camera.add_child(_inspection)
	var glint_shader := Shader.new()
	glint_shader.code = GLINT_SHADER
	_glint.shader = glint_shader
	_build_embers()
	_cards_layer.layer = 50
	add_child(_cards_layer)
	_build_overlay()
	_run.call_deferred()


# --- Timeline ---------------------------------------------------------------
# The music starts quiet and kicks in 16 s into the film: the opening and the
# quick tour of the arenas fill the quiet part.

func _run() -> void:
	_load_arena(0)
	_orbit(Vector3(0, 1, 0), 34.0, 13.0, 0.6, 0.16)
	_fade_shade(0.0, 1.5)
	await _until(1.5)
	_show_title("SHOOTER D'ARÈNE · 3D LOW-POLY", 5.0)
	await _until(7.0)

	# Every arena at a glance.
	for index in ARENAS.size():
		_load_arena(index)
		_orbit(Vector3(0, 1, 0), 30.0, 8.0 + index, 1.1 * index, 0.3)
		_blink()
		_show_caption("ARÈNE %d / %d" % [index + 1, ARENAS.size()], _arena().display_name, 1.5)
		await _until(7.0 + 1.25 * (index + 1))

	# Each arena again, slowly, with those who live there. The city keeps its
	# boss for the end.
	var start := 16.0
	for index in ARENAS.size():
		var info: Dictionary = ARENAS[index]
		_load_arena(index)
		_flash()
		_orbit(Vector3(0, 1.5, 0), 36.0, 12.0, 2.2 + index, 0.14)
		_show_caption("ARÈNE %d / %d" % [index + 1, ARENAS.size()], _arena().display_name, 3.0)
		await _until(start + 3.5)
		_parade(_arena())
		_blink()
		_show_caption("ENNEMIS", info.enemies, 3.5)
		await _until(start + 7.7)
		if index == CITY:
			start += 8.0
			await _until(start)
			break
		_clear_actors()
		var boss_kind: Boss.Kind = info.boss
		_present_boss(boss_kind, 4.3)
		_blink()
		_show_caption("BOSS", Boss.INFO[boss_kind].name, 3.6)
		start += 12.0
		await _until(start)

	# 96 s: they fly, too.
	_load_arena(1)
	_flash()
	_release_bats()
	_dolly(Vector3(-5, 1.2, 15), Vector3(5, 2.2, 12), Vector3(0, 6, 0), Vector3(0, 6.5, 0), 5.0)
	_show_caption("DANS LES AIRS AUSSI", "CHAUVES-SOURIS", 4.0)
	await _until(101.0)

	# 101.0 s: thirteen skins, thirteen ways to fall.
	await _kill_montage(101.0)

	# 112.0 s: the armory.
	_build_showroom()
	_flash()
	var guns := _base(Loadout.WEAPONS)
	_line_up_guns(guns, _base(Loadout.SKINS))
	var last_gun := (guns.size() - 1) * GUN_SPACING
	_dolly(Vector3(-1.5, 1.2, 3.3), Vector3(last_gun + 1.5, 1.2, 3.3),
			Vector3(-1.5, 1.05, 0), Vector3(last_gun + 1.5, 1.05, 0), 15.0)
	_show_caption("ARSENAL", "%%d ARMES · %d SKINS" % _base(Loadout.SKINS).size(), 13.5, guns.size())
	await _until(127.0)

	# 127.0 s: the blades, then the butterfly knife flipping in the hand.
	_build_showroom()
	_flash()
	_line_up_blades()
	var last_blade := (Loadout.MELEE.size() - 1) * BLADE_SPACING
	_dolly(Vector3(-1.2, 1.25, 3.4), Vector3(last_blade + 1.2, 1.25, 3.4),
			Vector3(-1.2, 1.15, 0), Vector3(last_blade + 1.2, 1.15, 0), 7.0)
	_show_caption("CORPS À CORPS", "%%d LAMES · %d SKINS" % _base(Loadout.SKINS).size(), 6.0, _base(Loadout.MELEE).size())
	await _until(134.0)
	_build_showroom()
	_blink()
	_dolly(Vector3(0, 1.3, 3.0), Vector3(0, 1.3, 2.6), Vector3(0, 1.3, 0), Vector3(0, 1.3, 0), 3.6)
	_inspection.start_melee(Loadout.find("butterfly").item, Loadout.find("skin_neon").item)
	_show_caption("NOUVEAU", "INSPECTE TES ARMES", 3.0)
	await _until(137.6)
	_inspection.cancel()

	# 137.6 s: the heroes, dancing.
	_build_showroom()
	_flash()
	var heroes := _base(Loadout.CHARACTERS)
	_line_up_heroes(heroes)
	var last_hero := (heroes.size() - 1) * HERO_SPACING
	_dolly(Vector3(-1.0, 1.5, 4.9), Vector3(last_hero + 1.0, 1.5, 4.9),
			Vector3(-1.0, 1.45, 0), Vector3(last_hero + 1.0, 1.45, 0), 12.0)
	_show_caption("CHACUN SON ULTI · ET SES DANSES", "%d HÉROS", 10.5, heroes.size())
	await _until(149.6)

	# 149.6 s: the shop. Exotic guns in animated finishes, then the exclusive
	# heroes, showered with gold.
	_build_showroom()
	_flash()
	var exotic := _shop(Loadout.WEAPONS)
	var animated := _shop(Loadout.SKINS)
	_line_up_guns(exotic, animated)
	var last_exotic := (exotic.size() - 1) * GUN_SPACING
	_dolly(Vector3(-1.2, 1.25, 3.0), Vector3(last_exotic + 1.2, 1.25, 3.0),
			Vector3(-1.2, 1.1, 0), Vector3(last_exotic + 1.2, 1.1, 0), 5.0)
	_show_caption("NOUVEAU · BOUTIQUE", "%%d ARMES · %d SKINS ANIMÉS" % animated.size(), 4.6, exotic.size())
	await _until(154.6)
	_build_showroom()
	_blink()
	var exclusive := _shop(Loadout.CHARACTERS)
	_line_up_heroes(exclusive)
	for index in exclusive.size():
		_add_sparkles(Vector3(index * HERO_SPACING, 0.1, 0))
	var last_exclusive := (exclusive.size() - 1) * HERO_SPACING
	_dolly(Vector3(-0.8, 1.5, 4.6), Vector3(last_exclusive + 0.8, 1.5, 4.6),
			Vector3(-0.8, 1.45, 0), Vector3(last_exclusive + 0.8, 1.45, 0), 5.0)
	_show_caption("%d HÉROS EXCLUSIFS" % exclusive.size(), "ULTIS BOOSTÉES", 4.6)
	await _until(159.6)

	# 159.6 s: the shop's dances, one hero dancing each.
	_build_showroom()
	_flash()
	var shop_dances := _shop(Dances.LIST)
	var dancers: Array = []
	for dance in shop_dances:
		dancers.append(Loadout.find("soldier").item)
	_line_up_heroes(dancers, shop_dances)
	var last_dancer := (dancers.size() - 1) * HERO_SPACING
	_dolly(Vector3(-0.8, 1.5, 4.8), Vector3(last_dancer + 0.8, 1.5, 4.8),
			Vector3(-0.8, 1.45, 0), Vector3(last_dancer + 0.8, 1.45, 0), 5.0)
	_show_caption("NOUVEAU · BOUTIQUE", "%d DANSES", 4.6, shop_dances.size())
	await _until(164.6)

	# 164.6 s: Le Créateur, his gun, his sword, his card.
	_build_showroom()
	_flash()
	_present_creator()
	_show_caption("LE CRÉATEUR · SAISON 2 DE L'ANIME", "RARETÉ HACKER", 6.6)
	await _until(171.6)
	for child in _cards_layer.get_children():
		child.queue_free()

	# 171.6 s: the fight mode, two fighters of the computer in the Matrice.
	_clear()
	_flash()
	_show_caption("NOUVEAU · MODE COMBAT", "SPÉCIAUX · ARCADE", 6.6)
	var fight := _start_fight()
	await _until(178.6)
	fight.queue_free()
	_camera.make_current()

	# 178.6 s: the story mode, the season's heroes.
	_build_showroom()
	_flash()
	var cast: Array = []
	for id: String in STORY_HEROES:
		cast.append(Loadout.find(id).item)
	_line_up_heroes(cast)
	for index in cast.size():
		_add_sparkles(Vector3(index * HERO_SPACING, 0.1, 0))
	var last_cast := (cast.size() - 1) * HERO_SPACING
	_dolly(Vector3(last_cast + 0.8, 1.5, 4.8), Vector3(-0.8, 1.5, 4.6),
			Vector3(last_cast + 0.8, 1.45, 0), Vector3(-0.8, 1.45, 0), 7.6)
	_show_caption("NOUVEAU · MODE HISTOIRE", "3 SAISONS · %d CHAPITRES", 7.0, Story.CHAPTERS.size())
	await _until(186.6)

	# 186.6 s: the five circuits, their item boxes, the ultra ships.
	for index in RaceTrack.CIRCUITS.size():
		_load_circuit(index)
		if index == 0:
			_flash()
		else:
			_blink()
		match index:
			0:
				_show_caption("NOUVEAU · %d CIRCUITS" % RaceTrack.CIRCUITS.size(), RaceTrack.CIRCUITS[0].name.to_upper(), CIRCUIT_SHOT)
			3:
				_show_caption("POWER-UPS SUR LA PISTE", "TURBO · MISSILE · BOUCLIER", CIRCUIT_SHOT)
			4:
				_show_caption("VAISSEAUX ULTRA", "OMÉGA · FAUCHEUSE · AURORE", CIRCUIT_SHOT)
			_:
				_show_caption("CIRCUIT", RaceTrack.CIRCUITS[index].name.to_upper(), CIRCUIT_SHOT)
		await _until(186.6 + CIRCUIT_SHOT * (index + 1))
	_clear()

	# 199.6 s: the collectible cards, then a booster torn open.
	_build_showroom()
	_flash()
	_dolly(Vector3(0, 1.4, 6), Vector3(0, 1.4, 5.5), Vector3(0, 1.2, 0), Vector3(0, 1.2, 0), 7.0)
	_show_cards()
	_show_caption("CARTES À COLLECTIONNER", "%d CARTES · 6 RARETÉS", 3.8, Cards.CATALOG.size())
	await _until(203.6)
	_tear_booster()
	_show_caption("BOOSTER LÉGENDAIRE", "%d CARTES · 50 %% LÉGENDAIRE", 2.8, Cards.cards_in("legend"))
	await _until(206.6)
	for child in _cards_layer.get_children():
		child.queue_free()

	# 206.6 s: Christmas, the snow village and its Père Glaçon.
	_clear()
	var village: Node3D = load("res://scenes/arenas/snow.tscn").instantiate()
	village.name = "Arena"
	_set.add_child(village)
	_flash()
	_present_boss(Boss.Kind.FROST, 5.6)
	_set_embers(false)
	_show_caption("NOËL · DU 1ER DÉCEMBRE AU 6 JANVIER", "LE PÈRE GLAÇON", 5.2)
	await _until(212.6)

	# 212.6 s: the last boss, and what beating it earns.
	_load_arena(CITY)
	_flash()
	_present_boss(Boss.Kind.TITAN, 4.6)
	_show_caption("AU BOUT DE LA VILLE", "LE TITAN", 3.8)
	await _until(217.2)
	_clear_actors()
	_blink()
	_celebrate()
	_show_caption("BATS-LE", "GAGNE LE SKIN CHAMPION", 3.8)
	await _until(221.6)

	# 221.6 s: the pets, in a row on the mirror floor.
	_build_showroom()
	_flash()
	var shown := ["pet_dog", "pet_fox", "pet_drone", "pet_dragon", "pet_calf", "pet_shard"]
	for index in shown.size():
		var pet := Pets.find(shown[index])
		var at := Vector3(index * PET_SPACING, 0.5 if pet.get("fly", false) else 0.0, 0)
		for parent: Node3D in [_set, _mirror]:
			var model := Pet.build_model(pet)
			parent.add_child(model)
			model.position = at
			model.rotation.y = PI + 0.5
			Pet.play_idle(model)
		_label(str(pet.name).to_upper(), Vector3(at.x, 1.35, 0), Color.WHITE, 34)
	_dolly(Vector3(-1.2, 1.1, 3.6), Vector3(PET_SPACING * 5 + 1.2, 1.0, 3.4), Vector3(0, 0.5, 0), Vector3(PET_SPACING * 5, 0.5, 0), 4.4)
	_show_caption("NOUVEAU · ANIMAUX DE COMPAGNIE", "%d COMPAGNONS" % (Pets.LIST.size() - 1), 4.0)
	await _until(226.0)

	# 226.0 s: the survival mode. A camp on the island by day, then the night
	# and its shadows.
	var camp := _load_survival()
	_flash()
	_dolly(_above(camp, Vector3(5, 3.6, 6.5)), _above(camp, Vector3(3.6, 2.6, 5.0)), camp + Vector3(-1, 0.8, 0), camp + Vector3(-0.5, 1.0, 0), 7.0)
	_show_caption("NOUVEAU · MODE SURVIE", "RÉCOLTE · CRAFT · CONSTRUIS", 3.3)
	await _until(229.5)
	_survival_night(1.2)
	_shadows(camp)
	_show_caption("JOUR 10 MIN · NUIT 4 MIN", "TIENS LA NUIT", 3.3)
	await _until(233.0)

	# 233.0 s: the battle royale, its island and the storm closing in.
	_clear()
	var island: Node3D = load("res://scenes/arenas/island.tscn").instantiate()
	island.name = "Arena"
	_set.add_child(island)
	var storm := StormZone.new()
	_set.add_child(storm)
	storm.set_physics_process(false)
	storm.create_tween().tween_property(storm, "scale", Vector3(20, 1, 20), 5.0).from(Vector3(46, 1, 46)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flash()
	_orbit(Vector3(0, 0, 0), 16.0, 44.0, 0.5, 0.12)
	_show_caption("NOUVEAU · BATTLE ROYALE", "24 COMBATTANTS · UNE ZONE", 4.6)
	await _until(238.0)

	# 238.0 s: the raid's Léviathan, in the abyss.
	_load_scene("abyss")
	_flash()
	_present_boss(Boss.Kind.LEVIATHAN, 4.8)
	_show_caption("NOUVEAU · RAID", "LE LÉVIATHAN", 4.4)
	await _until(243.0)

	# 243.0 s: season 4 of the anime: the squad meets its doubles, Le Reflet
	# behind them.
	_load_scene("mirror")
	_flash()
	_face_doubles()
	_show_caption("ANIME · SAISON 4", "LES MIROIRS", 4.6)
	await _until(248.0)

	# 248.0 s: the cards in their new finishes.
	_build_showroom()
	_flash()
	_dolly(Vector3(0, 1.4, 6), Vector3(0, 1.4, 5.5), Vector3(0, 1.2, 0), Vector3(0, 1.2, 0), 5.0)
	_show_variant_cards()
	_show_caption("NOUVEAU · CARTES CHROMATIQUES", "RARETÉ COSMIQUE · FUSION", 4.6)
	await _until(253.0)
	for child in _cards_layer.get_children():
		child.queue_free()

	# End card.
	_fade_shade(1.0, 0.9)
	await _until(254.1)
	_end_sparks.emitting = true
	_show_title("%s\nSUR ANDROID ET DANS LE NAVIGATEUR\n\nHISTOIRE · SURVIE · BATTLE ROYALE · RAID · COOP WI-FI\n%d ARMES · %d HÉROS · %d CARTES" % [
			URL, Loadout.WEAPONS.size(), Loadout.CHARACTERS.size(), Cards.CATALOG.size()], 4.3, true)
	await _until(DURATION)
	get_tree().quit()


## Circuit `index` of the races, ships flying on it, the camera riding
## behind the first one.
func _load_circuit(index: int) -> void:
	_clear()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.6, 0.8)
	environment.ambient_light_energy = 0.9
	environment.glow_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	_set.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 40, 0)
	_set.add_child(sun)
	_circuit = RaceTrack.new()
	_circuit.build(index)
	_set.add_child(_circuit)
	environment.background_color = _circuit.circuit.sky
	if _circuit.circuit.has("fog"):
		environment.fog_enabled = true
		environment.fog_light_color = _circuit.circuit.fog
		environment.fog_density = 0.0015
	_camera.far = 2500.0
	# Start a little before a row of item boxes, so that they fly through it.
	var start: float = _circuit.boxes[0][0] - 60.0 if not _circuit.boxes.is_empty() else 0.0
	for i in RACE_SHIPS.size():
		var ship := RaceShip.new()
		ship.configure(Loadout.find(RACE_SHIPS[(i + index) % RACE_SHIPS.size()]).item)
		ship.distance = start - 4.0 * i
		ship.offset = Vector2((i % 3 - 1) * 4.0, 0)
		_set.add_child(ship)
		ship.speed = RaceShip.BASE_SPEED
		ship.fly(0.0, Vector2.ZERO, _circuit)
		_racers.append(ship)
	_racers[0].boost(CIRCUIT_SHOT)
	_ride = _racers[1]
	_shot = Shot.RIDE
	_reset_lens()
	_camera.fov = 72.0


## Six cards, one per rarity, fanned out over the picture, shimmering.
func _show_cards() -> void:
	var picks := {Cards.Rarity.HACKER: Cards.find("card_createur")}
	for card: Dictionary in Cards.CATALOG:
		if not picks.has(card.rarity) or card.id in ["card_kunoichi", "card_ship_nova", "card_volcano", "card_paladin", "card_titan_mk2"]:
			picks[card.rarity] = card
	var screen := get_viewport().get_visible_rect().size
	var card_size := Vector2(240, 240 / CardView.ASPECT)
	for rarity in 6:
		var view := CardView.new(picks[rarity], true, 0)
		view.size = card_size
		view.pivot_offset = card_size / 2.0
		var slot := rarity - 2.5
		view.position = Vector2(screen.x / 2.0 - card_size.x / 2.0 + slot * 190.0, screen.y * 0.4 - card_size.y / 2.0 + absf(slot) * 22.0)
		view.rotation = slot * 0.1
		view.modulate.a = 0.0
		_cards_layer.add_child(view)
		var tween := view.create_tween()
		tween.tween_interval(0.15 * rarity)
		tween.tween_property(view, "modulate:a", 1.0, 0.3)
		tween.parallel().tween_property(view, "position:y", view.position.y, 0.4).from(view.position.y + 120.0) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A card of each new finish fanned out: chromatic, gold, and the cosmic
## ones under their stars.
func _show_variant_cards() -> void:
	var shown := [["card_kunoichi", "chroma"], ["card_cosmic_titan", ""], ["card_titan_mk2", "gold"],
			["card_cosmic_squad", "chroma"], ["card_volcano", "chroma"]]
	var screen := get_viewport().get_visible_rect().size
	var card_size := Vector2(250, 250 / CardView.ASPECT)
	for index in shown.size():
		var view := CardView.new(Cards.find(shown[index][0]), true, 0, shown[index][1])
		view.size = card_size
		view.pivot_offset = card_size / 2.0
		var slot := index - 2.0
		view.position = Vector2(screen.x / 2.0 - card_size.x / 2.0 + slot * 215.0, screen.y * 0.4 - card_size.y / 2.0 + absf(slot) * 24.0)
		view.rotation = slot * 0.1
		view.modulate.a = 0.0
		_cards_layer.add_child(view)
		var tween := view.create_tween()
		tween.tween_interval(0.18 * index)
		tween.tween_property(view, "modulate:a", 1.0, 0.3)
		tween.parallel().tween_property(view, "position:y", view.position.y, 0.4).from(view.position.y + 120.0) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The cards make way for a booster, which tears open.
func _tear_booster() -> void:
	for child in _cards_layer.get_children():
		var out := (child as Control).create_tween()
		out.tween_property(child, "modulate:a", 0.0, 0.3)
	var screen := get_viewport().get_visible_rect().size
	var pack := BoosterPack.new("legend")
	pack.size = Vector2(320, 450)
	pack.position = (screen - pack.size) / 2.0
	_cards_layer.add_child(pack)
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(pack):
		pack._set_progress(0.4)
		await get_tree().create_timer(0.35).timeout
	if is_instance_valid(pack):
		pack._tear()


## Le Créateur on stage, his gun in hand and his sword turning beside him, in
## green sparks; his card comes up on the right.
func _present_creator() -> void:
	var matrix: Dictionary = Loadout.find("skin_matrix").item
	var scene: PackedScene = load(Loadout.CHARACTER_DIR + str(Loadout.find("createur").item.model))
	for parent: Node3D in [_set, _mirror]:
		var hero := _actor(scene, 1.9, 0.0, Vector3.ZERO, PI, &"idle", parent)
		_hold(hero, Loadout.instantiate_weapon(Loadout.find("source_code").item, matrix), false)
	var sword := _blade_on_show(Loadout.find("ctrl_alt_del").item, matrix, 0, _set)
	sword.position.x = -1.5
	_spinners.append(sword)
	_twins[sword] = _blade_on_show(Loadout.find("ctrl_alt_del").item, matrix, 0, _mirror)
	_add_sparkles(Vector3(0, 0.1, 0), Color(0.2, 1.0, 0.45))
	_dolly(Vector3(-0.6, 1.4, 4.4), Vector3(0.6, 1.5, 3.4), Vector3(-0.3, 1.2, 0), Vector3(0.2, 1.3, 0), 7.0)
	await get_tree().create_timer(2.6).timeout
	var screen := get_viewport().get_visible_rect().size
	var card_size := Vector2(250, 250 / CardView.ASPECT)
	var view := CardView.new(Cards.find("card_createur"), true, 0)
	view.size = card_size
	view.pivot_offset = card_size / 2.0
	view.position = Vector2(screen.x * 0.78 - card_size.x / 2.0, screen.y * 0.42 - card_size.y / 2.0)
	view.rotation = 0.08
	_cards_layer.add_child(view)
	var tween := view.create_tween()
	tween.tween_property(view, "scale", Vector2.ONE, 0.45).from(Vector2.ONE * 0.2) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The fight mode (scenes/fight.tscn) played by the computer on both sides,
## its camera and its HUD over the picture; the supers come out mid-way.
func _start_fight() -> Node:
	FightSetup.mode = "ai"
	FightSetup.heroes.assign(["kunoichi", "viking"])
	FightSetup.arena = 4
	FightSetup.difficulty = 2
	var fight: Node = load(FightSetup.SCENE).instantiate()
	add_child(fight)
	fight.set("_sources", [FightAI.new(fight.fighters[0], 2), FightAI.new(fight.fighters[1], 2)])
	# No pause button in a film.
	for button: Button in fight.find_children("*", "Button", true, false):
		button.visible = false
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if is_instance_valid(fight):
			for fighter: Fighter in fight.fighters:
				fighter.meter = Fighter.METER_MAX)
	return fight


## The items of `items` earned by playing (the battle pass), and those sold
## in the shop.
func _base(items: Array) -> Array:
	return items.filter(func(item: Dictionary) -> bool: return not item.get("shop", false) and not item.get("code", false))


func _shop(items: Array) -> Array:
	return items.filter(func(item: Dictionary) -> bool: return item.get("shop", false))


func _until(time: float) -> void:
	while _clock < time:
		await get_tree().process_frame
	# Marks the log, so that an error can be placed on the timeline.
	print("TRAILER %.1f s" % time)


# --- Sets -------------------------------------------------------------------

func _clear() -> void:
	_clear_actors()
	for child in _set.get_children():
		child.queue_free()
	_circuit = null
	_racers.clear()
	_ride = null
	_camera.far = 400.0


## Frees the models on stage and keeps the set.
func _clear_actors() -> void:
	for node in _actors + _floaters + _spinners:
		if is_instance_valid(node):
			node.queue_free()
	_actors.clear()
	_dancers.clear()
	_twins.clear()
	_floaters.clear()
	_spinners.clear()
	_walkers.clear()
	_held.clear()
	if is_instance_valid(_flock):
		_flock.queue_free()
	_flock = null


func _load_arena(index: int) -> void:
	_clear()
	var scene: PackedScene = load("res://scenes/arenas/%s.tscn" % ARENAS[index].scene)
	var arena := scene.instantiate()
	arena.name = "Arena"
	_set.add_child(arena)


## An arena scene that is not in ARENAS (`scene_name`.tscn), moved so that
## its boss's spot is where the trailer shows bosses (BOSS_SPOT).
func _load_scene(scene_name: String) -> void:
	_clear()
	var arena: Node3D = load("res://scenes/arenas/%s.tscn" % scene_name).instantiate()
	arena.name = "Arena"
	var spot := arena.get_node_or_null("BossSpawn") as Node3D
	if spot:
		arena.position = BOSS_SPOT - Vector3(spot.position.x, 0.0, spot.position.z)
	_set.add_child(arena)


## The survival mode's island (seed 42, as in episode 42), its sky and sun,
## and a small camp built on it. Returns the camp's middle, on the ground.
func _load_survival() -> Vector3:
	_clear()
	_survival = SurvivalWorld.new()
	_survival.setup(42)
	_set.add_child(_survival)
	var home := _survival.find_spawn()
	_survival.build_around(home)
	_survival_sky = ProceduralSkyMaterial.new()
	_survival_sky.sky_top_color = Color(0.25, 0.5, 0.88)
	_survival_sky.sky_horizon_color = Color(0.75, 0.85, 0.95)
	var sky := Sky.new()
	sky.sky_material = _survival_sky
	_survival_environment = Environment.new()
	_survival_environment.background_mode = Environment.BG_SKY
	_survival_environment.sky = sky
	_survival_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_survival_environment.ambient_light_color = Color(0.85, 0.85, 0.8)
	_survival_environment.ambient_light_energy = 0.5
	_survival_environment.fog_enabled = true
	_survival_environment.fog_density = 0.006
	_survival_environment.fog_light_color = Color(0.55, 0.65, 0.78)
	var world := WorldEnvironment.new()
	world.environment = _survival_environment
	_set.add_child(world)
	_survival_sun = DirectionalLight3D.new()
	_survival_sun.rotation = Vector3(-0.9, deg_to_rad(30), 0)
	_survival_sun.light_energy = 0.9
	_set.add_child(_survival_sun)
	var camp := _on_ground(home + Vector3(0, 0, -2))
	# Walls on three sides of the camp (open toward the camera, a door at the
	# back), a fire and a turret inside.
	var cell := SurvivalPiece.CELL
	for side: int in [0, 1, 3]:
		for offset in range(-1, 2):
			var facing: float = side * PI / 2.0
			var at := camp + Vector3(offset * cell, 0, -cell * 1.5).rotated(Vector3.UP, facing)
			_survival_piece("door" if side == 0 and offset == 0 else "wall", "wood" if side == 0 else "stone", _on_ground(at), facing)
	_survival_piece("campfire", "wood", camp, 0.0)
	_survival_piece("turret", "metal", _on_ground(camp + Vector3(cell * 0.6, 0, -cell * 0.6)), 0.0)
	var heroes := ["soldier", "kunoichi", "captain"]
	for index in heroes.size():
		var hero: Dictionary = Loadout.find(heroes[index]).item
		var at := _on_ground(camp + Vector3(-1.6 + 1.6 * index, 0, 1.2))
		_actor(load(Loadout.CHARACTER_DIR + str(hero.model)), 1.75, 0.0, at, PI + 0.4 - 0.4 * index, &"idle")
	return camp


func _survival_piece(type: String, piece_material: String, at: Vector3, facing: float) -> void:
	var piece := SurvivalPiece.new()
	piece.configure(type, piece_material)
	piece.position = at
	piece.rotation.y = facing
	_set.add_child(piece)


func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, _survival.height_at(at.x, at.z), at.z)


## A camera spot `offset` from `at`, kept above the ground under it.
func _above(at: Vector3, offset: Vector3) -> Vector3:
	var spot := at + offset
	return Vector3(spot.x, maxf(_survival.height_at(spot.x, spot.z), at.y) + offset.y, spot.z)


## Night falls over the island in `seconds`.
func _survival_night(seconds: float) -> void:
	var tween := _survival_sun.create_tween().set_parallel()
	tween.tween_property(_survival_sun, "light_energy", 0.45, seconds)
	tween.tween_property(_survival_sun, "light_color", Color(0.35, 0.45, 0.85), seconds)
	tween.tween_property(_survival_sky, "sky_top_color", Color(0.02, 0.03, 0.1), seconds)
	tween.tween_property(_survival_sky, "sky_horizon_color", Color(0.06, 0.07, 0.16), seconds)
	tween.tween_property(_survival_environment, "ambient_light_color", Color(0.45, 0.5, 0.85), seconds)
	tween.tween_property(_survival_environment, "fog_light_color", Color(0.05, 0.06, 0.14), seconds)


## Three night shadows walking on the camp: black, with a violet sheen.
func _shadows(camp: Vector3) -> void:
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.03, 0.02, 0.05)
	var sheen := StandardMaterial3D.new()
	sheen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheen.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sheen.albedo_color = Color(0.2, 0.05, 0.35)
	for index in 3:
		var start := camp + Vector3(-7.5 - index, 0, 0.5 + 1.8 * index)
		var shadow := _actor(load(Loadout.CHARACTER_DIR + "Zombie_Male.fbx"), 1.8, 0.0, _on_ground(start), PI, &"walk")
		for mesh: MeshInstance3D in shadow.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = body
			mesh.material_overlay = sheen
		var pivot := shadow.get_parent() as Node3D
		pivot.look_at(Vector3(camp.x, pivot.position.y, camp.z))
		var goal := _on_ground(start.lerp(camp, 0.5))
		pivot.create_tween().tween_property(pivot, "position", goal, 3.5)


## The squad face to face with its doubles in the mirror world, Le Reflet
## standing behind them.
func _face_doubles() -> void:
	var sheen := StandardMaterial3D.new()
	sheen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheen.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheen.albedo_color = Color(0.4, 0.15, 0.75, 0.55)
	var heroes := ["soldier", "kunoichi", "captain", "cowgirl"]
	for index in heroes.size():
		var scene: PackedScene = load(Loadout.CHARACTER_DIR + str(Loadout.find(heroes[index]).item.model))
		var x := -2.4 + 1.6 * index
		_actor(scene, 1.75, 0.0, BOSS_SPOT + Vector3(x, 0, 2.2), 0.0, &"idle")
		var double := _actor(scene, 1.75, 0.0, BOSS_SPOT + Vector3(x, 0, -2.2), PI, &"idle")
		for mesh: MeshInstance3D in double.find_children("*", "MeshInstance3D", true, false):
			mesh.material_overlay = sheen
	var reflect := _actor(load(Boss.MODEL_DIR + str(Boss.INFO[Boss.Kind.REFLECT].model)), 3.4, 0.0, BOSS_SPOT + Vector3(0, 0, -7), PI, &"idle")
	Boss.dress_reflect(reflect)
	_dolly(BOSS_SPOT + Vector3(-2.6, 3.6, 7.6), BOSS_SPOT + Vector3(-1.4, 3.2, 6.6),
			BOSS_SPOT + Vector3(0, 1.2, -2.2), BOSS_SPOT + Vector3(0, 1.8, -4.0), 5.0)


## The arena on stage (the one just loaded: the previous one is on its way out).
func _arena() -> Arena:
	for child in _set.get_children():
		if child is Arena and not child.is_queued_for_deletion():
			return child as Arena
	return null


## A dark hall with two neon lines at the back, for the line-ups.
func _build_showroom() -> void:
	_clear()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.03, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.65, 0.85)
	environment.ambient_light_energy = 0.9
	environment.glow_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	_set.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 20, 0)
	sun.light_energy = 1.1
	_set.add_child(sun)

	# The floor lets the mirror world under it show through, dimmed: a reflection.
	_mirror = Node3D.new()
	_mirror.scale = Vector3(1, -1, 1)
	_set.add_child(_mirror)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.05, 0.06, 0.15, 0.82)
	floor_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	floor_material.metallic = 0.5
	floor_material.roughness = 0.35
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(400, 40)
	floor_mesh.material = floor_material
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	_set.add_child(ground)

	for line: Array in [[TEXT_COLOR, -2.2], [ACCENT, -4.5]]:
		var color: Color = line[0]
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.5
		var mesh := BoxMesh.new()
		mesh.size = Vector3(400, 0.04, 0.1)
		mesh.material = material
		var strip := MeshInstance3D.new()
		strip.mesh = mesh
		strip.position = Vector3(0, 0.02, line[1])
		_set.add_child(strip)
	_add_sparks()


## Small lights rising through the hall.
func _add_sparks() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = TEXT_COLOR
	material.emission_enabled = true
	material.emission = TEXT_COLOR
	material.emission_energy_multiplier = 3.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.035
	mesh.material = material
	var sparks := CPUParticles3D.new()
	sparks.mesh = mesh
	sparks.amount = 500
	sparks.lifetime = 5.0
	sparks.preprocess = 5.0
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(60, 0.1, 3.5)
	sparks.position = Vector3(45, 0, -1.5)
	sparks.direction = Vector3.UP
	sparks.spread = 12.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.3
	sparks.initial_velocity_max = 0.9
	sparks.scale_amount_min = 0.4
	_set.add_child(sparks)


# --- Actors -----------------------------------------------------------------

## Puts an animated model on stage, feet at `at`, turned by `facing` (0 looks
## toward -Z). Returns the model; its parent is the node to move around.
func _actor(scene: PackedScene, height: float, hover: float, at: Vector3, facing: float,
		action: StringName, parent: Node3D = null) -> CharacterModel:
	var pivot := Node3D.new()
	if parent == null:
		parent = _set
	parent.add_child(pivot)
	_actors.append(pivot)
	pivot.position = at
	pivot.rotation.y = facing
	var model: Node3D = scene.instantiate()
	model.set_script(CharacterModel)
	var character := model as CharacterModel
	character.target_height = height
	character.hover_height = hover
	pivot.add_child(character)
	character.play(action)
	return character


## Gives `character` something to hold in its right hand.
func _hold(character: CharacterModel, item: Node3D, along_arm: bool) -> void:
	var holder := Node3D.new()
	character.get_parent().add_child(holder)
	holder.add_child(item)
	_held.append([character, holder, along_arm])


## The arena's enemies walk toward the camera, armed as in the game.
func _parade(arena: Arena) -> void:
	var found := Loadout.find(arena.enemy_weapon)
	for offset in FORMATION:
		var enemy := _actor(arena.enemy_model, 1.75, 0.0, PARADE + offset, PI, &"walk")
		_walkers.append(enemy.get_parent() as Node3D)
		if arena.corrupted:
			Loadout.glow(enemy, Enemy.VIRUS_COLOR)
		elif arena.enemy_glow.a > 0.0:
			Loadout.glow(enemy, Color(arena.enemy_glow, 1.0))
		if found.is_empty():
			continue
		var item: Dictionary = found.item
		if found.kind == "Arme":
			_hold(enemy, Loadout.instantiate_weapon(item, Loadout.SKINS[0]), false)
		else:
			_hold(enemy, Loadout.instantiate_melee(item), true)
	var travel := Vector3(0, 0, WALK_SPEED * 4.2)
	_dolly(PARADE + Vector3(-2.8, 1.5, 6.5), PARADE + Vector3(2.8, 1.25, 6.0) + travel,
			PARADE + Vector3(0, 1.1, -0.6), PARADE + Vector3(0, 1.1, -0.6) + travel, 4.2, true)


## A boss alone in front of the camera, seen from below; it strikes once.
func _present_boss(kind: Boss.Kind, seconds: float) -> void:
	var info: Dictionary = Boss.INFO[kind]
	var scene: PackedScene = load(Boss.MODEL_DIR + str(info.model))
	var height: float = float(info.height) * BOSS_SCALE
	var hover: float = float(info.hover) * BOSS_SCALE
	# The skeleton's face is on its other side: the Père Glaçon turns to the camera.
	var boss := _actor(scene, height, hover, BOSS_SPOT, 0.0 if kind == Boss.Kind.FROST else PI, &"idle")
	if kind == Boss.Kind.TITAN:
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(Boss.TITAN_TEXTURE)
		for mesh: MeshInstance3D in boss.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = material
	if kind == Boss.Kind.VIRUS:
		var body := StandardMaterial3D.new()
		body.albedo_color = Color(0.08, 0.12, 0.09)
		body.albedo_texture = load(Boss.TITAN_TEXTURE)
		for mesh: MeshInstance3D in boss.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = body
		Loadout.glow(boss, Boss.VIRUS_COLOR)
	if kind == Boss.Kind.FROST:
		Boss.dress_frost(boss)
	if kind == Boss.Kind.GUARDIAN:
		Boss.dress_guardian(boss)
	if kind == Boss.Kind.LEVIATHAN:
		Boss.dress_leviathan(boss)
	if kind == Boss.Kind.REFLECT:
		Boss.dress_reflect(boss)
	var look := BOSS_SPOT + Vector3.UP * (hover + height * 0.55)
	_dolly(BOSS_SPOT + Vector3(-height * 1.1, height * 0.25, height * 2.1),
			BOSS_SPOT + Vector3(height * 1.0, height * 0.4, height * 1.7), look, look, seconds, true)
	# The lens closes in on the boss while it is on screen.
	_fov_tween = create_tween()
	_fov_tween.tween_property(_camera, "fov", 44.0, seconds).from(64.0)
	# It lands: a shock wave runs along the ground, and the frame jolts.
	_ground_ring(BOSS_SPOT, EMBER_COLOR, height * 3.0, 0.8)
	_shake = 0.1
	_set_embers(true)
	_strike_later(boss, seconds * 0.3)
	_strike_later(boss, seconds * 0.68)


func _strike_later(boss: CharacterModel, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if is_instance_valid(boss) and not boss.is_queued_for_deletion():
		boss.play(&"shoot", true)
		# The blow lands: a light jolt, and dust flies.
		await get_tree().create_timer(0.25).timeout
		_shake = 0.12
		Effects.burst(_set, BOSS_SPOT + Vector3.UP * 0.3, Color(0.85, 0.75, 0.6), 40)


## The trophy rises with everything a victory deserves: a flash, a ring
## sweeping the ground, golden rays turning behind it, confetti, sparkles,
## and the Champion skin on a rifle and a katana floating beside it.
func _celebrate() -> void:
	var trophy := Trophy.new()
	_set.add_child(trophy)
	trophy.position = BOSS_SPOT
	var top := BOSS_SPOT + Vector3.UP * 2.6
	_dolly(BOSS_SPOT + Vector3(-1.5, 1.2, 8.5), BOSS_SPOT + Vector3(1.2, 2.2, 5.6), top, top + Vector3.DOWN * 0.3, 4.4)
	_shake = 0.18
	_blink()

	var gold := Color(1.0, 0.8, 0.25)
	_rays = Node3D.new()
	_rays.position = top
	_set.add_child(_rays)
	# Turning, and growing in; _rays itself only faces the camera.
	var fan := Node3D.new()
	fan.position = Vector3.BACK * 0.6  # behind the trophy
	_rays.add_child(fan)
	# Bound to the fan: it stops when the set is cleared (a later shot).
	fan.create_tween().set_loops().tween_property(fan, "rotation:z", TAU, 10.0).from(0.0)
	var ray_material := StandardMaterial3D.new()
	ray_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ray_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ray_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ray_material.albedo_color = Color(gold, 0.22)
	for index in 10:
		var ray := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.35 + 0.25 * (index % 3), 9.0, 0.01)
		mesh.material = ray_material
		ray.mesh = mesh
		var holder := Node3D.new()
		holder.rotation.z = TAU * index / 10.0
		ray.position = Vector3.UP * 4.5
		holder.add_child(ray)
		fan.add_child(holder)
	create_tween().tween_property(fan, "scale", Vector3.ONE, 0.8).from(Vector3.ONE * 0.01) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var light := OmniLight3D.new()
	light.light_color = gold
	light.light_energy = 6.0
	light.omni_range = 12.0
	light.position = top
	_set.add_child(light)

	_ground_ring(BOSS_SPOT, gold, 9.0, 0.9)

	_add_confetti(top + Vector3.UP * 2.5)
	_add_sparkles(BOSS_SPOT)

	# The Champion skin, on a rifle and a katana.
	var skin: Dictionary = Loadout.find(Loadout.CHAMPION_SKIN_ID).item
	var rifle := Loadout.instantiate_weapon(Loadout.find("heavy").item, skin)
	rifle.scale = Vector3.ONE * 3.0
	rifle.position.z = 1.1
	var katana := Loadout.instantiate_melee(Loadout.find("katana").item, skin)
	katana.scale = Vector3.ONE * 1.8
	katana.position.y = -1.2
	for pair: Array in [[rifle, -1.9], [katana, 1.9]]:
		_shine(pair[0])
		var holder := Node3D.new()
		holder.position = BOSS_SPOT + Vector3(pair[1], 2.4, 1.6)
		holder.add_child(pair[0])
		_set.add_child(holder)
		_spinners.append(holder)


## A ring that sweeps out along the ground from `at`, to `size` meters across.
func _ground_ring(at: Vector3, color: Color, size: float, seconds: float) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	torus.material = material
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.position = at + Vector3.UP * 0.1
	_set.add_child(ring)
	var sweep := create_tween()
	sweep.tween_property(ring, "scale", Vector3(size, 1, size), seconds).from(Vector3(0.3, 1, 0.3)).set_ease(Tween.EASE_OUT)
	sweep.parallel().tween_property(material, "albedo_color:a", 0.0, seconds)
	sweep.tween_callback(ring.queue_free)


## Glowing embers floating just in front of the lens; they travel with it.
func _build_embers() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = EMBER_COLOR
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 0.025
	mesh.material = material
	_embers.mesh = mesh
	_embers.local_coords = true
	_embers.amount = 45
	_embers.lifetime = 3.0
	_embers.preprocess = 3.0
	_embers.position = Vector3(0, -0.2, -1.4)
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(1.6, 0.6, 0.8)
	_embers.direction = Vector3(0.3, 1, 0)
	_embers.spread = 30.0
	_embers.gravity = Vector3(0, 0.15, 0)
	_embers.initial_velocity_min = 0.1
	_embers.initial_velocity_max = 0.35
	_embers.scale_amount_min = 0.5
	_embers.scale_amount_max = 1.6
	_camera.add_child(_embers)
	_set_embers(false)


func _set_embers(on: bool) -> void:
	_embers.visible = on
	_embers.emitting = on


## Paper squares in the game's colors, raining down for a few seconds.
func _add_confetti(at: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.12, 0.07)
	mesh.material = material
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	colors.colors = PackedColorArray([TEXT_COLOR, ACCENT, Color(1.0, 0.85, 0.3), Color.WHITE])
	var confetti := CPUParticles3D.new()
	confetti.mesh = mesh
	confetti.amount = 260
	confetti.lifetime = 4.0
	confetti.explosiveness = 0.6
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	confetti.emission_sphere_radius = 0.4
	confetti.direction = Vector3.UP
	confetti.spread = 70.0
	confetti.initial_velocity_min = 4.0
	confetti.initial_velocity_max = 8.0
	confetti.gravity = Vector3(0, -3.0, 0)
	confetti.damping_min = 1.5
	confetti.damping_max = 3.0
	confetti.angle_max = 360.0
	confetti.angular_velocity_min = -400.0
	confetti.angular_velocity_max = 400.0
	confetti.particle_flag_rotate_y = true
	confetti.color_initial_ramp = colors
	confetti.position = at
	_set.add_child(confetti)
	confetti.emitting = true


## Golden sparkles rising around the trophy.
func _add_sparkles(at: Vector3, color := Color(1.0, 0.9, 0.5)) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 0.06
	mesh.material = material
	var sparkles := CPUParticles3D.new()
	sparkles.mesh = mesh
	sparkles.amount = 120
	sparkles.lifetime = 2.5
	sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparkles.emission_ring_axis = Vector3.UP
	sparkles.emission_ring_radius = 1.8
	sparkles.emission_ring_inner_radius = 0.6
	sparkles.emission_ring_height = 0.2
	sparkles.direction = Vector3.UP
	sparkles.spread = 10.0
	sparkles.gravity = Vector3.ZERO
	sparkles.initial_velocity_min = 0.8
	sparkles.initial_velocity_max = 1.8
	sparkles.scale_amount_min = 0.5
	sparkles.scale_amount_max = 1.5
	sparkles.position = at
	_set.add_child(sparkles)


## A row of enemies falling one after the other, each the way one skin
## kills; its name comes up as it falls. `start` is the time it begins.
func _kill_montage(start: float) -> void:
	# In the dark hall: nothing in the way, and the floor reflects the effects.
	_build_showroom()
	_flash()
	var enemy_scene: PackedScene = load(ENEMY_SCENE)
	var model: PackedScene = load(MONTAGE_MODEL)
	var skins := _base(Loadout.SKINS)
	var count := skins.size()
	var enemies: Array[Enemy] = []
	for index in count:
		var enemy: Enemy = enemy_scene.instantiate()
		enemy.model_scene = model
		enemy.weapon_id = ""
		enemy.drop_chance = 0.0
		enemy.show_hit_info = false
		enemy.position = MONTAGE_START + Vector3(index * MONTAGE_SPACING, 0, 0)
		enemy.rotation.y = PI
		_set.add_child(enemy)
		# The hall's floor has no collision: they stand still where they are.
		enemy.set_physics_process(false)
		enemy._model.play(&"idle")
		enemies.append(enemy)
	var last := (count - 1) * MONTAGE_SPACING
	var aim := MONTAGE_START + Vector3.UP * 1.1
	_dolly(MONTAGE_START + Vector3(-2.0, 1.6, 5.5), MONTAGE_START + Vector3(last + 2.0, 1.6, 5.5),
			aim + Vector3(-1.0, 0, 0), aim + Vector3(last + 1.0, 0, 0), MONTAGE_STEP * count + 0.8)
	for index in count:
		await _until(start + 0.6 + MONTAGE_STEP * index)
		var skin: Dictionary = skins[index]
		var enemy := enemies[index]
		if is_instance_valid(enemy):
			enemy.set_kill_effect(skin.kill, skin.shot)
			enemy.take_damage(9999)
		_show_caption("%d SKINS · %d ÉLIMINATIONS" % [count, count], str(skin.name).to_upper(), MONTAGE_STEP + 0.2)
	await _until(start + 0.6 + MONTAGE_STEP * count + 0.6)


## A ring of bats turning in the sky.
func _release_bats() -> void:
	_flock = Node3D.new()
	_set.add_child(_flock)
	for index in 12:
		var angle := TAU * index / 12.0
		var radius := 4.5 + 2.5 * (index % 3)
		var at := Vector3(cos(angle) * radius, 5.0 + 1.2 * (index % 4), sin(angle) * radius)
		# Turned along the circle they fly on.
		_actor(WaveManager.FLYING_MODEL, 1.0, 0.0, at, -angle, &"idle", _flock)


## `guns` in a row, each with one of `skins` in turn (its finish, scope and
## silencer, scaled to the gun), turning slowly.
func _line_up_guns(guns: Array, skins: Array) -> void:
	for index in guns.size():
		var item: Dictionary = guns[index]
		var skin: Dictionary = skins[index % skins.size()]
		var holder := _gun_on_show(item, skin, index, _set)
		_shine(holder)
		_floaters.append(holder)
		_twins[holder] = _gun_on_show(item, skin, index, _mirror)
		var skin_color: Color = skin.shot
		_label(str(item.name).to_upper(), Vector3(index * GUN_SPACING, 0.78, 0), Color.WHITE, 26)
		_label(str(skin.name).to_upper(), Vector3(index * GUN_SPACING, 0.62, 0), skin_color, 22)


## One gun of the line-up, side-on, under `parent`.
func _gun_on_show(item: Dictionary, skin: Dictionary, index: int, parent: Node3D) -> Node3D:
	var gun := Loadout.instantiate_weapon(item, skin)
	var length: float = item.length
	# Every gun as long as the others. The exotic guns are stockier (the
	# flamethrower): they stay no taller than GUN_MAX_HEIGHT.
	var size := GUN_LENGTH / length
	if item.get("shop", false):
		var data: Dictionary = WeaponModels.DATA[item.model]
		var model_size: Vector3 = data.max - data.min
		size = minf(size, GUN_MAX_HEIGHT / (length * model_size.y / model_size.x))
	gun.scale = Vector3.ONE * size
	# The grip is at the gun's origin: slide it back to turn around its middle.
	gun.position.z = length * size * 0.4
	var holder := Node3D.new()
	holder.position = Vector3(index * GUN_SPACING, GUN_HEIGHT, 0)
	holder.add_child(gun)
	parent.add_child(holder)
	return holder


## One blade of the line-up, under `parent`.
func _blade_on_show(item: Dictionary, skin: Dictionary, index: int, parent: Node3D) -> Node3D:
	var bounds := Loadout.melee_bounds(item)
	var size := minf(BLADE_HEIGHT / bounds.size.y, 2.6)
	var blade := Loadout.instantiate_melee(item, skin)
	blade.scale = Vector3.ONE * size
	# Held by the handle: lower it so that it turns around its middle.
	blade.position.y = -bounds.get_center().y * size
	var holder := Node3D.new()
	holder.position = Vector3(index * BLADE_SPACING, 1.3, 0)
	holder.add_child(blade)
	parent.add_child(holder)
	return holder


## Lets the glint pass over every mesh of `item`.
func _shine(item: Node) -> void:
	for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = _glint


## Every melee weapon in a row, each with a finish, turning on itself.
func _line_up_blades() -> void:
	var blades := _base(Loadout.MELEE)
	for index in blades.size():
		var item: Dictionary = blades[index]
		var skins := _base(Loadout.SKINS)
		var skin: Dictionary = skins[(index * 3 + 1) % skins.size()]
		var holder := _blade_on_show(item, skin, index, _set)
		_shine(holder)
		_spinners.append(holder)
		_twins[holder] = _blade_on_show(item, skin, index, _mirror)
		var skin_color: Color = skin.shot
		_label(str(item.name).to_upper(), Vector3(index * BLADE_SPACING, 0.42, 0), Color.WHITE, 26)
		_label(str(skin.name).to_upper(), Vector3(index * BLADE_SPACING, 0.26, 0), skin_color, 22)


## `heroes` side by side, dancing, with the name of their ultimate (and its
## boost, for the shop's).
func _line_up_heroes(heroes: Array, dances: Array = []) -> void:
	for index in heroes.size():
		var item: Dictionary = heroes[index]
		var at := Vector3(index * HERO_SPACING, 0, 0)
		var scene: PackedScene = load(Loadout.CHARACTER_DIR + str(item.model))
		# Each hero dances one of the dances; the reflection dances along.
		var dance: Dictionary = dances[index] if index < dances.size() else Dances.LIST[index % Dances.LIST.size()]
		for parent: Node3D in [_set, _mirror]:
			var hero := _actor(scene, 1.75, 0.0, at, PI, dance.get("animation", &"idle"), parent)
			if dance.has("animation"):
				hero.set_looping(dance.animation)
				hero.play(dance.animation, true)
			hero.pose.weight = 1.0
			_dancers.append([hero, dance, index * 0.37])
		if index < dances.size():
			_label(str(dance.name).to_upper(), at + Vector3(0, 2.7, 0), ACCENT, 40)
			continue
		var ultimate: Dictionary = Ultimate.INFO[item.ulti]
		_label(str(item.name).to_upper(), at + Vector3(0, 2.85, 0), Color.WHITE, 40)
		var ulti_text := str(ultimate.name).to_upper()
		if item.has("boost"):
			ulti_text += " ×%s" % String.num(item.boost, 2)
		_label(ulti_text, at + Vector3(0, 2.62, 0), ACCENT, 30)


func _label(text: String, at: Vector3, color: Color, font_size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = FONT
	label.font_size = font_size
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = color
	label.position = at
	_set.add_child(label)


# --- Camera -----------------------------------------------------------------

## Circles `center`, starting at `angle` (radians).
func _orbit(center: Vector3, radius: float, height: float, angle: float, speed: float) -> void:
	_shot = Shot.ORBIT
	_center = center
	_radius = radius
	_height = height
	_angle = angle
	_speed = speed
	_guarded = false
	_reset_lens()
	_place_camera()


## Travels in a straight line while its aim moves from `look_from` to `look_to`.
## `guarded`: steps in front of any wall that would hide the subject.
func _dolly(from: Vector3, to: Vector3, look_from: Vector3, look_to: Vector3, seconds: float,
		guarded := false) -> void:
	_shot = Shot.DOLLY
	_from = from
	_to = to
	_look_from = look_from
	_look_to = look_to
	_shot_start = _clock
	_shot_length = seconds
	_guarded = guarded
	_reset_lens()
	_place_camera()


func _reset_lens() -> void:
	_set_embers(false)
	if _fov_tween:
		_fov_tween.kill()
	_camera.fov = 60.0


func _place_camera() -> void:
	var at := Vector3.ZERO
	var look := _center
	if _shot == Shot.RIDE and is_instance_valid(_ride):
		var frame := _ride.global_transform
		_camera.look_at_from_position(frame * Vector3(1.2, 2.2, 7.5), frame * Vector3(0, 0.4, -18.0), frame.basis.y)
		return
	if _shot == Shot.ORBIT:
		at = _center + Vector3(cos(_angle), 0, sin(_angle)) * _radius + Vector3.UP * _height
	else:
		var progress := clampf((_clock - _shot_start) / _shot_length, 0.0, 1.0)
		at = _from.lerp(_to, progress)
		look = _look_from.lerp(_look_to, progress)
		if _guarded:
			at = look + _clear_of_walls(look, at - look)
	at += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
	_camera.look_at_from_position(at, look)


## Shortens the camera's offset so that no wall stands between it and its subject.
func _clear_of_walls(subject: Vector3, offset: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(subject, subject + offset, WORLD_LAYER)
	var hit := _camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return offset
	var hit_position: Vector3 = hit.position
	var free := maxf(subject.distance_to(hit_position) - 0.6, 2.0)
	return offset.normalized() * free


# --- Every frame ------------------------------------------------------------

func _process(delta: float) -> void:
	_clock += delta
	_shake = move_toward(_shake, 0.0, (_shake * 3.0 + 0.05) * delta)
	if is_instance_valid(_rays):
		# +Z toward the camera, so that the fan behind it stays flat to the view.
		_rays.look_at(_camera.global_position, Vector3.UP, true)
	for pivot in _walkers:
		if is_instance_valid(pivot):
			pivot.position.z += WALK_SPEED * delta
	for index in _floaters.size():
		var floater := _floaters[index]
		if is_instance_valid(floater):
			# Guns: side-on to the camera, swaying, bobbing.
			floater.rotation.y = PI / 2.0 + sin(_clock * 1.3 + index * 0.8) * 0.6
			floater.position.y = GUN_HEIGHT + sin(_clock * 1.7 + index) * 0.05
	for index in _spinners.size():
		var spinner := _spinners[index]
		if is_instance_valid(spinner):
			spinner.rotation = Vector3(0.25, _clock * 1.5 + index * 0.9, 0)
	if is_instance_valid(_flock):
		_flock.rotation.y += 0.45 * delta
	for entry: Array in _dancers:
		var dancer := entry[0] as CharacterModel
		if is_instance_valid(dancer):
			var time: float = _clock + entry[2]
			dancer.pose.targets = Dances.pose_at(entry[1], time)
			var pivot := dancer.get_parent() as Node3D
			pivot.position.y = Dances.bounce_at(entry[1], time)
	for item: Node3D in _twins:
		var twin: Node3D = _twins[item]
		if is_instance_valid(item) and is_instance_valid(twin):
			twin.transform = item.transform
	_glint.set_shader_parameter("sweep_x",
			_camera.global_position.x - GLINT_SPAN / 2.0 + fmod(_clock * GLINT_SPEED, GLINT_SPAN))
	for entry: Array in _held:
		var character := entry[0] as CharacterModel
		if is_instance_valid(character):
			character.place_in_hand(entry[1] as Node3D, "R", entry[2] as bool)
	if _shot == Shot.ORBIT:
		_angle += _speed * delta
	for index in _racers.size():
		var ship := _racers[index]
		if is_instance_valid(ship) and _circuit:
			# They weave a little, each its own way.
			var goal := Vector2(sin(_clock * 0.8 + index * 1.7) * RaceTrack.HALF_WIDTH * 0.6, cos(_clock * 0.6 + index) * 1.5)
			ship.fly(delta, (goal - ship.offset).limit_length(1.0), _circuit)
	_place_camera()


# --- Titles -----------------------------------------------------------------

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	# Cinema bars: they start closed, meeting in the middle, and open up.
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 0.5
		bar.anchor_bottom = 0.5 if top else 1.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(bar)
		var opening := create_tween()
		opening.tween_interval(0.4)
		opening.tween_property(bar, "anchor_bottom" if top else "anchor_top", BAR_HEIGHT if top else 1.0 - BAR_HEIGHT, 1.3) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	# A light film grain over everything.
	var grain_shader := Shader.new()
	grain_shader.code = GRAIN_SHADER
	var grain_material := ShaderMaterial.new()
	grain_material.shader = grain_shader
	var grain := ColorRect.new()
	grain.material = grain_material
	grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(grain)
	# Darker corners, to pull the eye to the middle of the picture.
	var falloff := Gradient.new()
	falloff.set_color(0, Color(0, 0, 0, 0))
	falloff.set_color(1, Color(0, 0, 0, 0.6))
	falloff.set_offset(0, 0.55)
	var vignette_texture := GradientTexture2D.new()
	vignette_texture.gradient = falloff
	vignette_texture.fill = GradientTexture2D.FILL_RADIAL
	vignette_texture.fill_from = Vector2(0.5, 0.5)
	vignette_texture.fill_to = Vector2(1.0, 1.0)
	var vignette := TextureRect.new()
	vignette.texture = vignette_texture
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(vignette)
	layer.move_child(vignette, 0)
	_blink_rect.color = Color(1, 1, 1, 0)
	_blink_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blink_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_blink_rect)
	_setup_label(layer, _kicker, 24, ACCENT, 0.745, HORIZONTAL_ALIGNMENT_LEFT)
	_setup_label(layer, _caption, 54, Color.WHITE, 0.815, HORIZONTAL_ALIGNMENT_LEFT)
	# The bar of the slide transitions: dark, with a cyan edge on its left.
	_wipe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wipe_body := ColorRect.new()
	wipe_body.color = Color(0.02, 0.04, 0.16)
	wipe_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wipe_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe.add_child(wipe_body)
	var wipe_edge := ColorRect.new()
	wipe_edge.color = TEXT_COLOR
	wipe_edge.anchor_bottom = 1.0
	wipe_edge.offset_left = -18.0
	wipe_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe.add_child(wipe_edge)
	_wipe.position.x = 99999.0  # off screen until the first cut
	layer.add_child(_wipe)
	_shade.color = Color.BLACK
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_shade)
	var ramp := Gradient.new()
	ramp.set_color(0, TEXT_COLOR)
	ramp.set_color(1, ACCENT)
	_end_sparks.color_initial_ramp = ramp
	_end_sparks.emitting = false
	_end_sparks.amount = 140
	_end_sparks.lifetime = 4.5
	_end_sparks.position = Vector2(640, 760)
	_end_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_end_sparks.emission_rect_extents = Vector2(700, 10)
	_end_sparks.direction = Vector2.UP
	_end_sparks.spread = 15.0
	_end_sparks.gravity = Vector2(0, -15)
	_end_sparks.initial_velocity_min = 60.0
	_end_sparks.initial_velocity_max = 170.0
	_end_sparks.scale_amount_min = 2.0
	_end_sparks.scale_amount_max = 5.0
	layer.add_child(_end_sparks)
	_logo_sparks.color_initial_ramp = ramp
	_logo_sparks.emitting = false
	_logo_sparks.one_shot = true
	_logo_sparks.explosiveness = 0.85
	_logo_sparks.amount = 220
	_logo_sparks.lifetime = 0.6
	_logo_sparks.position = Vector2(640, 245)
	_logo_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_logo_sparks.emission_rect_extents = Vector2(680, 330)
	_logo_sparks.gravity = Vector2.ZERO
	_logo_sparks.radial_accel_min = -3400.0
	_logo_sparks.radial_accel_max = -2800.0
	_logo_sparks.scale_amount_min = 3.0
	_logo_sparks.scale_amount_max = 6.0
	layer.add_child(_logo_sparks)
	_logo.anchor_left = 0.5
	_logo.anchor_right = 0.5
	_logo.anchor_top = 0.34
	_logo.anchor_bottom = 0.34
	_logo.offset_left = -LOGO_SIZE.x / 2.0
	_logo.offset_right = LOGO_SIZE.x / 2.0
	_logo.offset_top = -LOGO_SIZE.y / 2.0
	_logo.offset_bottom = LOGO_SIZE.y / 2.0
	_logo.pivot_offset = LOGO_SIZE / 2.0
	_logo.modulate.a = 0.0
	layer.add_child(_logo)
	_setup_label(layer, _cta, 52, ACCENT, 0.56, HORIZONTAL_ALIGNMENT_CENTER)
	_cta.text = "JOUEZ MAINTENANT"
	_setup_label(layer, _subtitle, 30, Color.WHITE, 0.71, HORIZONTAL_ALIGNMENT_CENTER)


func _setup_label(layer: CanvasLayer, label: Label, font_size: int, color: Color, anchor_y: float,
		alignment: HorizontalAlignment) -> void:
	label.anchor_left = 0.055 if alignment == HORIZONTAL_ALIGNMENT_LEFT else 0.0
	label.anchor_right = 1.0
	label.anchor_top = anchor_y
	label.anchor_bottom = anchor_y
	label.grow_vertical = Control.GROW_DIRECTION_BOTH
	label.horizontal_alignment = alignment
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 12)
	label.modulate.a = 0.0
	layer.add_child(label)


func _fade_shade(alpha: float, seconds: float) -> void:
	create_tween().tween_property(_shade, "color:a", alpha, seconds)


## A short dip to black that opens a chapter.
func _flash() -> void:
	# The new shot is under a bar that slides off to the right, led by a
	# cyan edge.
	var width := get_viewport().get_visible_rect().size.x
	_wipe.position.x = 0.0
	var tween := create_tween()
	tween.tween_property(_wipe, "position:x", width * 1.1, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


## A white flash on a cut, in time with the music.
func _blink() -> void:
	_blink_rect.color.a = 0.55
	create_tween().tween_property(_blink_rect, "color:a", 0.0, 0.3)


## The logo lands on the screen with lines under it, for `seconds`. With
## `end_card`, sparks first rush in to make it, and "JOUEZ MAINTENANT" pulses.
func _show_title(subtitle: String, seconds: float, end_card := false) -> void:
	_subtitle.text = subtitle
	_logo.scale = Vector2.ONE * 1.5
	var tween := create_tween()
	if end_card:
		_logo_sparks.restart()
		_logo_sparks.emitting = true
		tween.tween_interval(0.55)
	tween.tween_property(_logo, "modulate:a", 1.0, 0.35)
	tween.parallel().tween_property(_logo, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# It lands with a flash and a jolt.
	tween.parallel().tween_callback(_blink).set_delay(0.3 if not end_card else 0.0)
	tween.parallel().tween_callback(func() -> void: _shake = 0.12).set_delay(0.3)
	tween.parallel().tween_property(_subtitle, "modulate:a", 1.0, 0.6).set_delay(0.5)
	if end_card:
		tween.parallel().tween_callback(_pulse_cta).set_delay(0.4)
	# It keeps growing a little while it stays.
	tween.tween_property(_logo, "scale", Vector2.ONE * 1.06, seconds - 1.7 - (0.55 if end_card else 0.0))
	tween.tween_property(_logo, "modulate:a", 0.0, 0.6)
	tween.parallel().tween_property(_subtitle, "modulate:a", 0.0, 0.6)


## "JOUEZ MAINTENANT" appears, then beats: it swells and brightens in a loop.
func _pulse_cta() -> void:
	_cta.pivot_offset = _cta.size / 2.0
	create_tween().tween_property(_cta, "modulate:a", 1.0, 0.3)
	_cta_tween = create_tween().set_loops()
	_cta_tween.tween_property(_cta, "scale", Vector2.ONE * 1.08, 0.35).set_trans(Tween.TRANS_SINE)
	_cta_tween.parallel().tween_property(_cta, "self_modulate", Color(1.5, 1.5, 1.5), 0.35)
	_cta_tween.tween_property(_cta, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	_cta_tween.parallel().tween_property(_cta, "self_modulate", Color.WHITE, 0.45)


## Two lines at the bottom left: a small one over a large one.
## With `count`, `text` holds a %d that counts up from 0 to it.
func _show_caption(kicker: String, text: String, seconds: float, count := -1) -> void:
	if _caption_tween:
		_caption_tween.kill()
	_kicker.text = kicker
	_caption.text = text % 0 if count >= 0 else text
	_kicker.modulate.a = 0.0
	_caption.modulate.a = 0.0
	_caption_tween = create_tween()
	_caption_tween.tween_property(_kicker, "modulate:a", 1.0, 0.25)
	_caption_tween.parallel().tween_property(_caption, "modulate:a", 1.0, 0.25)
	# They slide in from the left.
	for label: Label in [_kicker, _caption]:
		_caption_tween.parallel().tween_property(label, "offset_left", 0.0, 0.35).from(-70.0) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if count >= 0:
		_caption_tween.parallel().tween_method(func(value: float) -> void: _caption.text = text % roundi(value),
				0.0, float(count), COUNT_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_caption_tween.tween_interval(maxf(seconds - 0.6, 0.1))
	_caption_tween.tween_property(_kicker, "modulate:a", 0.0, 0.35)
	_caption_tween.parallel().tween_property(_caption, "modulate:a", 0.0, 0.35)
