extends Node
## Data: loads the JSON game data extracted from the Phaser reference
## (build/base.html, build/upgrade.js, stages 14-20) and serves it to all systems.
## Textures are the original procedurally generated sprites, baked to PNG.

const EN_FR := {}
const TEX_DIR := "res://assets/tex/"

var cfg: Dictionary = {}
var el: Dictionary = {}
var order: Array = []
var beats: Dictionary = {}
var weak_mult := 1.75
var resist_mult := 0.5
var switch_cd := 1000

var items: Dictionary = {}
var slots: Array = []
var rar: Dictionary = {
	"common": {"n": "Common", "h": 0xb8bcc8, "css": "#b8bcc8"},
	"rare": {"n": "Rare", "h": 0x4aa8ff, "css": "#4aa8ff"},
	"epic": {"n": "Epic", "h": 0xb06cff, "css": "#b06cff"},
	"legendary": {"n": "Legendary", "h": 0xffb02e, "css": "#ffb02e"},
}
var types: Dictionary = {}
var type_keys: Array = []
var en_fr: Dictionary = {}
var en_rate: Dictionary = {}
var en_suf: Dictionary = {}
var en_boss_base: Dictionary = {}
var poses: Dictionary = {}
var gear: Dictionary = {}
var areas: Dictionary = {}
var dialogue: Dictionary = {}
var map_nodes: Array = []
var map_links: Array = []
# Stage 42: full Myravel world map (regions, planned areas, routes, landmarks).
var world_map: Dictionary = {}
var world_regions: Array = []
var world_locations: Array = []
var world_routes: Array = []
var world_landmarks: Array = []

# Boss animation tables from Stage 14 (Gloomroot) and Stage 15 (Ashen Warden).
var gl_fr := {"idle": 4, "move": 6, "prep_sweep": 3, "prep_slam": 3, "prep_fan": 3, "prep_erupt": 3, "prep_bloom": 3, "sweep": 4, "slam": 4, "fan": 3, "erupt": 3, "bloom": 4, "rec": 4, "hurt": 2, "phase": 4, "burrow": 5, "emerge": 5, "def": 6}
var gl_rate := {"idle": 4.5, "move": 8, "prep_sweep": 5, "prep_slam": 5, "prep_fan": 5, "prep_erupt": 5, "prep_bloom": 5, "sweep": 10, "slam": 10, "fan": 9, "erupt": 8, "bloom": 9, "rec": 3.5, "hurt": 10, "phase": 6, "burrow": 8, "emerge": 8, "def": 6}
var wd_fr := {"idle": 6, "move": 8, "prep_slam": 4, "prep_fan": 4, "prep_rain": 4, "prep_rush": 4, "prep_cataclysm": 5, "slam": 5, "fan": 4, "rain": 4, "rush": 6, "cataclysm": 6, "rec": 4, "rec_open": 4, "stagger": 4, "hurt": 2, "phase": 6, "def": 6}
var wd_rate := {"idle": 5, "move": 8, "prep_slam": 5, "prep_fan": 5, "prep_rain": 5, "prep_rush": 5, "prep_cataclysm": 4.5, "slam": 11, "fan": 10, "rain": 9, "rush": 12, "cataclysm": 8, "rec": 3.5, "rec_open": 3.5, "stagger": 4, "hurt": 10, "phase": 6, "def": 5}

var endings: Dictionary = {}
var ending_ids: Array = ["ending_earth", "ending_water", "ending_fire", "ending_wind"]
var wishes: Dictionary = {}
var stances: Dictionary = {}
var choice_defs: Dictionary = {}
var affinity_rules: Dictionary = {}
var seals: Dictionary = {}
var finds: Dictionary = {}
var finds16: Dictionary = {}
var plaques: Dictionary = {}
var routines: Dictionary = {}

const QUEST_META := {
	"flicker": {"n": "The First Flicker", "t": "Main", "d": "The Earth Well beneath Whisperwood is dark. Cleanse its corrupted guardian.", "rew": {"gold": 150, "item": "potion", "cnt": 2, "eq": "barkmail"}},
	"glow": {"n": "Glowleaf Gatherer", "t": "Side", "d": "Tobin needs Glowleaves from Whisperwood for the market lanterns.", "rew": {"gold": 60, "item": "potion", "cnt": 2, "eq": "ember_charm"}, "take": {"glowleaf": 3}},
	"secret": {"n": "Pip's Hidden Stash", "t": "Exploration", "d": "Pip swears there is a secret grotto behind vines in Whisperwood.", "rew": {"gold": 80, "item": "tonic", "cnt": 1, "eq": "signet"}},
	"trial": {"n": "Hask's Trial", "t": "Combat", "d": "Warden Hask wants proof you can fight.", "rew": {"gold": 100, "item": "tonic", "cnt": 1, "eq": "warden_helm"}},
	"pearls": {"n": "Echoes of the Deep", "t": "Exploration", "d": "Archivist Sera needs three Tide Pearls from the Sunken Ruins.", "rew": {"gold": 90, "item": "tonic", "cnt": 1, "eq": "tidecharm"}, "take": {"tidepearl": 3}},
	"embers": {"n": "Forge Embers", "t": "Side", "d": "Ashe can rekindle the cold forge with three Emberstones.", "rew": {"gold": 90, "item": "potion", "cnt": 2, "eq": "ashen_helm"}, "take": {"emberstone": 3}},
	"promises": {"n": "Promises of the Hollow", "t": "Main", "d": "Hear Maren's account of the old promise and answer what you will carry.", "rew": {"gold": 40, "item": "tonic", "cnt": 1}},
	"nooks": {"n": "The Hollow's Lost Things", "t": "Exploration", "d": "Pip lost the Lost Button Tin, the Cottage Stash and the Whetstone Stash.", "rew": {"gold": 50, "item": "potion", "cnt": 1, "eq": "pip_map"}},
	"garden": {"n": "Maren's Garden", "t": "Side", "d": "Wake Maren's herb bed with Water and Earth.", "rew": {"gold": 35, "eq": "pendant"}},
	"waterheart": {"n": "The Drowned Bell", "t": "Main", "d": "Quiet the Drowned Bell in Bell Deeps and bring back the Tidal Heart.", "rew": {"gold": 200, "item": "tidal_heart", "cnt": 1, "eq": "tidecaller_crest"}},
	"tidewatch": {"n": "Tidewatch Rising", "t": "Side", "d": "Recover Bram's three marked crates and relight the Tidewatch beacon with Fire.", "rew": {"gold": 70, "item": "potion", "cnt": 2, "eq": "tidewatch_compass"}},
	"locket": {"n": "The Tideworn Locket", "t": "Exploration", "d": "Find the Tideworn Locket in the Sunken Ruins and return it to Dockmaster Fen.", "rew": {"gold": 40, "item": "potion", "cnt": 1, "eq": "drowned_record"}},
	"bells": {"n": "Still the Small Bells", "t": "Side", "d": "Silence four lesser bell jars in the ruins and Bell Deeps for Sera.", "rew": {"gold": 80, "item": "tonic", "cnt": 2, "eq": "hushed_bell"}},
	"watchfire": {"n": "The Gatewatch's Embers", "t": "Side", "d": "Gatewatch Orrin keeps a cold watch over the Cinder Caverns. Relight the three old watch-braziers with Fire.", "rew": {"gold": 40, "item": "potion", "cnt": 1}},
	"fireheart": {"n": "The Fireheart", "t": "Main", "d": "The Ashen Warden's heart feeds an Order siphon. Quench the Warden, break the siphon and take back the Emberheart.", "rew": {"gold": 120, "item": "tonic", "cnt": 1}},
	"siphon": {"n": "Silence the Siphons", "t": "Side", "d": "Foreman Dalk wants the three Order siphon stones drowned with Water: in the caverns, the mine and the Overlook.", "rew": {"gold": 80, "item": "potion", "cnt": 2, "eq": "emberglass_charm"}},
	"miners": {"n": "The Miners' Tokens", "t": "Side", "d": "Rilla's crew dropped three warded tokens: two in Emberfall Mine and one in the Slag Vault.", "rew": {"gold": 90, "item": "tonic", "cnt": 1, "eq": "miners_lantern"}},
	"sr_hunt": {"n": "The Vanished Tidewarden", "t": "Main", "d": "Captain Orla wants three clues to Lady Mirelle's vanishing: Mira's market tale, Archivist Thal's chronicle and the harbor ledger.", "rew": {"gold": 80, "item": "potion", "cnt": 1}},
	"sr_market": {"n": "Tidewater Glass", "t": "Side", "d": "Mira Vell needs three shards of waterglass from old stone.", "rew": {"gold": 60, "item": "potion", "cnt": 2}},
	"sr_smith": {"n": "Sea-Iron for the Forge", "t": "Side", "d": "Brannoch needs three pieces of sea-iron: one in Oldwater, two in the Drowned Sanctum.", "rew": {"gold": 60, "item": "tonic", "cnt": 1}},
	"sr_lost": {"n": "Pell's Lost Things", "t": "Exploration", "d": "Little Pell lost a shell token, a ribbon and a lucky spoon around Nerathis.", "rew": {"gold": 40, "item": "potion", "cnt": 1}},
	"sr_salt": {"n": "Drain the Salt Fields", "t": "Side", "d": "Farmer Odo's three flooded fields need Earth to drain the salt crust.", "rew": {"gold": 60, "item": "potion", "cnt": 1}},
	"sr_pearls": {"n": "Black Pearls", "t": "Side", "d": "Broker Jessa wants three black pearls from Pearlhaven and the Saltwind Shallows.", "rew": {"gold": 80, "item": "tonic", "cnt": 1, "eq": "pearl_brooch"}},
	"sr_smuggle": {"n": "Stashed Caches", "t": "Exploration", "d": "Rook wants the locations of three stashed caches in the Hidden Quarter.", "rew": {"gold": 90, "item": "tonic", "cnt": 1}},
	"sr_water": {"n": "Calm the Tide Pools", "t": "Side", "d": "Keeper Maelin wants three restless tide pools calmed with Water.", "rew": {"gold": 90, "item": "potion", "cnt": 1}},
	"sr_sanctum": {"n": "The Drowned Sanctum", "t": "Main", "d": "Descend through the Drowned Sanctum, quiet the Coral Warden, pass the Gatekeeper and face the Drowned Sovereign.", "rew": {"gold": 150, "item": "tonic", "cnt": 1, "eq": "sovereign_crown"}},
	"sr_oldways": {"n": "The Old Ways", "t": "Side", "d": "Weaver Ysra wants the three memory stones of Oldwater woken with Water, Earth and Wind.", "rew": {"gold": 50, "item": "potion", "cnt": 1}},
	"vk_main": {"n": "The World Tree's Silence", "t": "Main", "d": "Investigate the World Tree's strange behavior in Aeloria.", "rew": {"gold": 120, "item": "tonic", "cnt": 1}},
	"vk_politics": {"n": "The Silent Decree", "t": "Side", "d": "Resolve the political tension in Aeloria's council.", "rew": {"gold": 80, "item": "potion", "cnt": 1}},
	"vk_grove": {"n": "Forgotten Grove", "t": "Exploration", "d": "Explore the Forgotten Grove and its ancient inscriptions.", "rew": {"gold": 70, "item": "tonic", "cnt": 1}},
	"vk_catacombs": {"n": "Rootbound Catacombs", "t": "Exploration", "d": "Descend the Rootbound Catacombs beneath the kingdom.", "rew": {"gold": 90, "item": "tonic", "cnt": 1}},
	"vk_thorn": {"n": "Thornhollow Hunt", "t": "Side", "d": "Help Thornhollow with strange creatures near the village.", "rew": {"gold": 60, "item": "potion", "cnt": 1}},
	"vk_moss": {"n": "Mossreach Knowledge", "t": "Side", "d": "Recover ancient knowledge in Mossreach.", "rew": {"gold": 60, "item": "potion", "cnt": 1}},
	"vk_briar": {"n": "Briarwatch Defense", "t": "Side", "d": "Defend Briarwatch's borders.", "rew": {"gold": 70, "item": "potion", "cnt": 1}},
	"vk_citadel": {"n": "Emerald Citadel", "t": "Main", "d": "Enter the Emerald Citadel and face the Verdant Warden.", "rew": {"gold": 150, "item": "tonic", "cnt": 1, "eq": "verdant_crown"}},
}
const QUEST_IDS := ["flicker", "glow", "secret", "trial", "pearls", "embers", "promises", "nooks", "garden", "waterheart", "tidewatch", "locket", "bells", "watchfire", "fireheart", "siphon", "miners", "sr_hunt", "sr_market", "sr_smith", "sr_lost", "sr_salt", "sr_pearls", "sr_smuggle", "sr_water", "sr_sanctum", "sr_oldways", "vk_main", "vk_politics", "vk_grove", "vk_catacombs", "vk_thorn", "vk_moss", "vk_briar", "vk_citadel"]
# Stage 41/42: only the six original promise quests gate the secret ending.
const PROMISE_QUESTS := ["flicker", "glow", "secret", "trial", "pearls", "embers"]

const LORE_BASE := {
	"maren": {"topic": "the Wells", "lines": [
		["Four Wells, four lights: Earth beneath Whisperwood, Water beneath the Sunken Ruins, Fire beneath the Cinder Caverns, and Wind above the cliffs.", "I was a Wellkeeper once. We tended them with song, not swords."],
		["The thorns on the east and south paths have withered. The Ruins and the Caverns are open to you now.", "Each Well needs its guardian cleansed. Tread carefully, Ayla."]]},
	"tobin": {"topic": "the road", "lines": [
		["They say a scholar is camped at the Sunken Ruins, muttering to the water.", "And a forgekeeper in the Cinder Caverns hasn't left since the fires dimmed. Bring a coat. Or don't. It is hot."],
		["You have been past the thorns? Then you have seen the scholar and the forgekeeper. Both are good customers, if you ever find them a coat."]]},
	"pip": {"topic": "secrets", "lines": [
		["Chests aren't always where they look! Some only glimmer when you get close.", "Sealed ones need the right element: Water wakes runes, Earth breaks cracked walls, Fire burns vines. Don't tell Hask."]]},
	"hask": {"topic": "the Veil Order", "lines": [
		["Grey cloaks with a spiral eye. They came through two winters ago asking about the Wells.", "Orsolo Vane wore no mask. He looked like a man who hadn't slept since his daughter drowned. I almost pitied him. Almost."]]},
	"sera": {"topic": "the Ruins", "lines": [
		["A city of Wellkeepers, drowned when the Water Well was sealed in anger.", "The north gate is sealed from within. Whatever Orsolo wanted, he did not find it here. Yet."]]},
	"ashe": {"topic": "the Cinder Well", "lines": [
		["Fire is the first Well. Dim it and the others follow. That is why the Order came here first.", "The Gloomroot was only a test. The Veil Order wants all four."],
		["The Warden was the Fire Well's guardian before the Order's siphon grew into it. Quench it, break the siphon, and the Fire Well breathes free again."]]},
	"gatewatch_orrin": {"topic": "the Order's work", "lines": [
		["Grey cloaks came through here counting things that glow. They left three braziers dark and three stones humming.", "One siphon drinks in the deep, one drinks in the mine, one drinks on the overlook. They all bow to the same warden."],
		["You drowned their stones and the flame is still yours. Good. A gatewatch with nothing left to watch can finally rest."]]},
	"foreman_dalk": {"topic": "the forge crew", "lines": [
		["The crew came back the day the Emberstones did. The forge gave them a hearth, and a hearth gives them a reason to stay.", "We work the west face now. The deep stays sealed until someone with a cool head and a Water sigil clears it."],
		["Three shifts, three hammers, one warm forge. Take a rest at the anvil whenever the heat gets into your bones."]]},
	"rilla": {"topic": "the deep", "lines": [
		["My crew dug the Emberfall face for nine seasons. Then the rune seal woke, and the Slag Warden walked out of the vault road.", "The Slag Warden's plate is smith's work - old iron and hot temper. Water makes a crack in anything."],
		["You cleared the vault road. The crew owes you their tokens and their lanterns both."]]},
	"captain_orla": {"topic": "the Tidewarden", "lines": [["Lady Mirelle walked out of the palace three nights ago and did not come back.", "The tide has been wrong ever since. The Council calls it an accident; I call it a door left open."], ["Three clues pointed down. The tide pools are restless because something below them is awake."]]},
	"mira_vell": {"topic": "the market", "lines": [["I sell what the sea leaves behind. Waterglass is the fairest of it.", "I saw the Tidewarden that night: the water rose to meet her hand, and then she was gone."], ["Ask me about the night the Tidewarden vanished. I remember every customer."]]},
	"brannoch": {"topic": "sea-iron", "lines": [["The forge breathes again, thanks to the new tide-vent.", "Three pieces of sea-iron: one in Oldwater, two from the Drowned Sanctum."], ["Good iron, clean seams. The forge is warm and the guard will stand dry."]]},
	"little_pell": {"topic": "lost things", "lines": [["I am not supposed to run on the docks, but I did, and I lost three things.", "One by the canal steps, one by the east houses, one inside the library."], ["You are the best! I will draw you a picture of the city someday."]]},
	"farmer_odo": {"topic": "salt fields", "lines": [["Tidewatch soil grows the best salt-cabbage on the reach.", "When the sea stays in it, nothing grows at all."], ["Dry as an old slate. The furrows are drinking again."]]},
	"netmender_sila": {"topic": "the fish", "lines": [["The fish swim deeper every night, toward the old stair under Oldwater.", "My nets come up light and cold."], ["If the sea is pulling them somewhere, it is pulling them home."]]},
	"broker_jessa": {"topic": "pearls", "lines": [["I buy and sell pearls. Right now I need three black ones.", "You will know a black pearl when you see it. It throws no light at all."], ["No light at all, just as I said. These will fetch a fine price."]]},
	"hunter_rook": {"topic": "the Hidden Quarter", "lines": [["I am a treasure hunter. Some things belong to people who do not wish to be found.", "There is a Hidden Quarter behind the cracked sea-wall of the Nerathis harbor."], ["Three caches, all found. So the quarter is real and still standing."]]},
	"keeper_maelin": {"topic": "the old water", "lines": [["Oldwater remembers what Nerathis forgot.", "The pools have been turning all week, each one around a stone we laid."], ["The pools are still. You have the touch of an old keeper."]]},
	"weaver_ysra": {"topic": "the old ways", "lines": [["The old faith was kept in the weaving: water, earth and wind.", "Three memory stones stand in Oldwater."], ["The threads are whole again. A pattern is only lost when no one remembers."]]},
	"drummer_halden": {"topic": "the drum", "lines": [["Every full tide Oldwater beats the drum at the shore.", "The Tidewarden used to come down for it."], ["When the stones wake, we will beat a new rhythm."]]},
	"elder_nyx": {"topic": "the Quarter", "lines": [["We are the Quarter, and we have been here since before the palace was built.", "We mend what the tide brings and keep what the city has forgotten."], ["The Quarter is yours to walk. Do not sell what you find here."]]},
	"wren": {"topic": "the old stairs", "lines": [["Look at my goggles! Rook fixed them.", "They show the really old stairs under the harbor wall."], ["I am not scared of the dark. I just do not go in it after lunch."]]},
	"archivist_thal": {"topic": "Nerathis", "lines": [["Nerathis was not always under the water.", "When the Water Well dimmed and the sea came in, the Council sank the temple."], ["Every king since wore the Tide Crown. The last was Sovereign Nerath."]]},
	"chancellor_vessa": {"topic": "the Council", "lines": [["The Council of Nerathis governs a city of the living.", "The Tidewarden is our office, not our ruler."], ["Bring me proof before you bring me fear, Wellkeeper."]]},
	"king_aerandor": {"topic": "the World Tree", "lines": [["The World Tree has fallen silent. Its roots drink, but no song rises.", "I fear the corruption in the Emerald Citadel."], ["You have faced the Verdant Warden. The roots stir again."]]},
	"elyndra": {"topic": "the Citadel", "lines": [["The inscriptions point to the Emerald Citadel. The Verdant Warden guards the heart.", "Take care. The roots there are old and angry."], ["The Warden is quelled. The heart beats again."]]},
	"lord_vaelthor": {"topic": "the passage", "lines": [["The passages must be sealed. The king hides the truth.", "Aeloria must be safe."], ["The council's dispute is settled. The kingdom breathes."]]},
	"greenwood_captain": {"topic": "the borders", "lines": [["Hold the line. The borders are watched.", "Greenwood Guard stands."], ["The borders hold. The kingdom is safe."]]},
	"thorn_leader": {"topic": "the hunt", "lines": [["The forest stirs. Hunters stand ready.", "Strange tracks in the wood."], ["The corrupted creatures are hunted. The forest rests."]]},
	"moss_scholar": {"topic": "the lake", "lines": [["The lake remembers. Old inscriptions.", "Knowledge endures."], ["The ancient knowledge is recovered. The lake is still."]]},
	"briar_commander": {"topic": "the wall", "lines": [["Hold the wall. Briarwatch stands.", "No passage."], ["The borders are defended. Briarwatch holds."]]},
	"grove_keeper": {"topic": "the grove", "lines": [["The grove is old. Roots run deep.", "Silence here."], ["The inscriptions are read. The grove stirs."]]},
}

const NPC_BASE := {
	"maren": {"sp": 18, "leash": 34, "bark": ["Ah, Ayla... the lanterns, the lanterns.", "Mind the thorns out east, dear.", "Hollow has weathered worse. I think."]},
	"tobin": {"sp": 24, "leash": 46, "bark": ["Best prices in the Hollow! Only prices!", "Potions, tonics, dubious rumours!", "Psst... oil is short. Prices are not."]},
	"pip": {"sp": 54, "leash": 110, "bark": ["Catch me if you can!", "Found any secrets yet?", "Race you to the signpost!"], "hyper": 1},
	"hask": {"sp": 30, "leash": 70, "bark": ["Halt! ...Oh. It's you.", "I saw nothing. Nothing at all.", "Keep to the path, Ayla."], "patrol": 1},
	"sera": {"sp": 14, "leash": 28, "bark": ["Fascinating... truly.", "Mind the water. It remembers.", "Another pearl? Marvellous."], "read": 1},
	"ashe": {"sp": 14, "leash": 24, "bark": ["Cold... so very cold.", "The anvil's been silent too long.", "Bring me embers, spark."], "work": 1},
	"gatewatch_orrin": {"sp": 10, "leash": 18, "bark": ["I count, I do not sleep.", "Three braziers. Three dark nights.", "Your flame is your own. Prove it."]},
	"foreman_dalk": {"sp": 16, "leash": 30, "bark": ["Hammers down, heads up!", "The forge is warm. Keep it that way.", "Water cracks the ward. Remember that."]},
	"rilla": {"sp": 22, "leash": 40, "bark": ["Picks, tokens, lanterns - nothing goes past the seal.", "The Slag Warden does not blink. Bring Water.", "Did you hear something hum?"]},
	"bram_tidewatch": {"sp": 16, "leash": 30, "bark": ["Tidewatch was a landing once. It will be again.", "Mind the crates - the sea gives and the sea takes.", "A fair wind and a dry hold to you."]},
	"dockmaster_fen": {"sp": 14, "leash": 24, "bark": ["Ferry leaves on the low tide.", "Tides are wrong today.", "Saltmere is a long pull across open water."]},
	"nia": {"sp": 26, "leash": 52, "bark": ["I can hold my breath longer than you!", "Pearls like to hide in the shallows.", "Race you to the tide line!"], "hyper": 1},
	"captain_orla": {"sp": 12, "leash": 24, "bark": ["The quay is quiet without the Tidewarden's lantern.", "Keep your eyes on the water.", "Nerathis keeps its secrets close."]},
	"mira_vell": {"sp": 14, "leash": 28, "bark": ["Fresh stock, fair prices.", "Waterglass wanted: see me.", "I remember every customer."]},
	"brannoch": {"sp": 12, "leash": 24, "bark": ["The forge is warm. Bring me work.", "Sea-iron bites like a crab.", "Hammers down, heads up!"], "work": 1},
	"little_pell": {"sp": 24, "leash": 48, "bark": ["I am not supposed to run on the docks.", "I lost three things!", "It is fish."], "hyper": 1},
	"farmer_odo": {"sp": 12, "leash": 24, "bark": ["Salt air is good for cabbages.", "Salt water is not.", "Stubborn soil, stubborn farmer."]},
	"netmender_sila": {"sp": 10, "leash": 20, "bark": ["Nets are dry and the fish are shy.", "The sea pulls them home.", "Talk to Bram for work."]},
	"broker_jessa": {"sp": 12, "leash": 24, "bark": ["Fair trade for fair tides.", "Black pearls throw no light.", "Pearlhaven runs on trust."]},
	"hunter_rook": {"sp": 16, "leash": 32, "bark": ["Treasure is patient. So am I.", "I know the cracks in the sea-wall.", "Bring me a rumour."]},
	"keeper_maelin": {"sp": 10, "leash": 20, "bark": ["Oldwater remembers what Nerathis forgot.", "The stones remember.", "The sea forgets nothing."], "read": 1},
	"weaver_ysra": {"sp": 10, "leash": 20, "bark": ["Water, earth and wind: three threads.", "The old faith was kept in weaving.", "A pattern is only lost when no one remembers."], "work": 1},
	"drummer_halden": {"sp": 10, "leash": 20, "bark": ["Every full tide, the drum.", "The sea knows we are still here.", "Listen to the oldest song."]},
	"elder_nyx": {"sp": 8, "leash": 16, "bark": ["We were here before the palace.", "The sea keeps our doors.", "What is found here is shared."]},
	"wren": {"sp": 20, "leash": 40, "bark": ["Look at my goggles!", "The old stairs under the harbor wall.", "I am not scared of the dark."], "hyper": 1},
	"archivist_thal": {"sp": 8, "leash": 16, "bark": ["The chronicle is open.", "Nerathis was not always under water.", "Read the tablets."], "read": 1},
	"chancellor_vessa": {"sp": 8, "leash": 16, "bark": ["The Council keeps its patience.", "Bring answers, not fear.", "Nerathis is a city of the living."]},
	"king_aerandor": {"sp": 6, "leash": 12, "bark": ["The tree drinks silence.", "Roots remember what we forget.", "Aeloria endures."]},
	"elyndra": {"sp": 8, "leash": 16, "bark": ["The roots are waking.", "Old inscriptions speak.", "The World Tree listens."]},
	"lord_vaelthor": {"sp": 8, "leash": 16, "bark": ["The passages must be sealed.", "The king hides the truth.", "Aeloria must be safe."]},
	"greenwood_captain": {"sp": 12, "leash": 24, "bark": ["Hold the line.", "The borders are watched.", "Greenwood Guard stands."]},
	"thorn_leader": {"sp": 12, "leash": 24, "bark": ["The forest stirs.", "Hunters stand ready.", "Strange tracks in the wood."]},
	"moss_scholar": {"sp": 8, "leash": 16, "bark": ["The lake remembers.", "Old inscriptions.", "Knowledge endures."]},
	"briar_commander": {"sp": 10, "leash": 20, "bark": ["Hold the wall.", "Briarwatch stands.", "No passage."]},
	"grove_keeper": {"sp": 8, "leash": 16, "bark": ["The grove is old.", "Roots run deep.", "Silence here."]},
}
const NPC_FOOT := {"maren": 34, "tobin": 34, "pip": 36, "hask": 37, "sera": 37, "ashe": 37, "bram_tidewatch": 37, "dockmaster_fen": 37, "nia": 36, "gatewatch_orrin": 38, "foreman_dalk": 37, "rilla": 36, "captain_orla": 37, "mira_vell": 37, "brannoch": 37, "little_pell": 36, "farmer_odo": 37, "netmender_sila": 37, "broker_jessa": 37, "hunter_rook": 37, "keeper_maelin": 37, "weaver_ysra": 37, "drummer_halden": 37, "elder_nyx": 37, "wren": 36, "archivist_thal": 37, "chancellor_vessa": 37, "king_aerandor": 37, "elyndra": 37, "lord_vaelthor": 37, "greenwood_captain": 37, "thorn_leader": 37, "moss_scholar": 37, "briar_commander": 37, "grove_keeper": 37}

const PROLOGUE := ["Veyra was lit by four Aether Wells: Fire, Water, Earth and Wind. For a thousand years their glow kept Lumen Hollow warm. Tonight the lanterns flicker, and one by one go out.",
	"You are Ayla, the last apprentice Wellkeeper, and the only one who can still call every element. Whatever is dimming the wells has noticed you.",
	"Speak with Elder Maren. Move: stick or WASD. Talk and use: F or USE. Quest log: I. Map: M. Bag: B."]

const FAREWELL_EARTH := ["The First Flicker is answered, but the Veil Order has noticed you, and the wells keep dimming. More of Veyra opens in the next chapter."]
const WARDEN_EPILOGUE := ["The Warden's ember-core dims. The furnace wind settles, and the caverns fall quiet.", "You received the Warden Heart: +10% damage, +15 HP and +2 defense. In your bag the Fireheart beats slowly, warm as the first morning.", "The Emberheart Siphon is silent. Ashe can now rekindle the forge. The path ahead is yours to choose."]

# Stage 25: the final encounter at the Veil Gate.
const VEIL_EPILOGUE := ["Orsolo Vane sinks to one knee on the temple stair. The violet light of the veil drains out of his grey cloak like water out of a sieve.", "\"I only wanted her back,\" he says. \"The gate does not give back,\" Ayla answers. \"It only takes what we carry to it.\"", "The stair to the Skyward Temple opens. Above the clouds, four rings of light wait at the Wellheart Altar."]

var _tex_cache: Dictionary = {}

func _ready() -> void:
	_setup_input_map()
	_load_json()

# Stage 42: input action layer. Keyboard and controller share the same actions;
# touch keeps its own controls. Existing raw key checks stay in World.gd.
const INPUT_KEYS := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	"attack": [KEY_SPACE, KEY_J], "dodge": [KEY_SHIFT, KEY_K], "jump": [KEY_Z, KEY_C],
	"special": [KEY_E, KEY_L], "interact": [KEY_F], "switch": [KEY_Q],
	"heal": [KEY_H], "tonic": [KEY_T], "menu_map": [KEY_M], "menu_log": [KEY_I], "menu_bag": [KEY_B],
}
const INPUT_JOY_BUTTONS := {
	"attack": [JOY_BUTTON_A], "dodge": [JOY_BUTTON_B], "jump": [JOY_BUTTON_Y], "special": [JOY_BUTTON_X],
	"interact": [JOY_BUTTON_RIGHT_SHOULDER], "switch": [JOY_BUTTON_LEFT_SHOULDER],
	"heal": [JOY_BUTTON_DPAD_UP], "tonic": [JOY_BUTTON_DPAD_DOWN],
	"menu_map": [JOY_BUTTON_START], "menu_bag": [JOY_BUTTON_BACK],
}
const INPUT_JOY_AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0],
}

func _setup_input_map() -> void:
	for action in INPUT_KEYS.keys():
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.25)
		for key in INPUT_KEYS[action]:
			var ek := InputEventKey.new()
			ek.keycode = int(key)
			ek.physical_keycode = int(key)
			InputMap.action_add_event(action, ek)
	for action in INPUT_JOY_BUTTONS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for b in INPUT_JOY_BUTTONS[action]:
			var jb := InputEventJoypadButton.new()
			jb.button_index = int(b)
			InputMap.action_add_event(action, jb)
	for action in INPUT_JOY_AXES.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		var ax: Array = INPUT_JOY_AXES[action]
		var jm := InputEventJoypadMotion.new()
		jm.axis = int(ax[0])
		jm.axis_value = float(ax[1])
		InputMap.action_add_event(action, jm)

func input_actions() -> Array:
	return INPUT_KEYS.keys()

func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Data: cannot open " + path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}

func _load_json() -> void:
	var cfgj := _read("res://data/config.json")
	cfg = cfgj.get("CFG", {})
	el = cfgj.get("EL", {})
	order = cfgj.get("ORDER", [])
	beats = cfgj.get("BEATS", {})
	weak_mult = float(cfgj.get("WEAK_MULT", 1.75))
	resist_mult = float(cfgj.get("RESIST_MULT", 0.5))
	switch_cd = int(cfgj.get("SWITCH_CD", 1000))
	var itj := _read("res://data/items.json")
	items = itj.get("ITEMS", {})
	slots = itj.get("SLOTS", [])
	var enj := _read("res://data/enemies.json")
	types = enj.get("TYPES", {})
	type_keys = enj.get("TYPE_KEYS", [])
	en_fr = enj.get("EN_FR", {})
	en_rate = enj.get("EN_RATE", {})
	en_suf = enj.get("EN_SUF", {})
	en_boss_base = enj.get("EN_BOSS_BASE", {})
	areas = _read("res://data/areas.json").get("AREAS", {})
	poses = _read("res://data/poses.json")
	gear = _read("res://data/gear.json")
	dialogue = _read("res://data/script.json")
	var mj := _read("res://data/map.json")
	map_nodes = mj.get("MAP_NODES", [])
	map_links = mj.get("MAP_LINKS", [])
	world_map = _read("res://data/world_map.json")
	world_regions = world_map.get("REGIONS", [])
	world_locations = world_map.get("LOCATIONS", [])
	world_routes = world_map.get("ROUTES", [])
	world_landmarks = world_map.get("LANDMARKS", [])
	_init_stage_data()

func _init_stage_data() -> void:
	endings = {
		"ending_earth": {"id": "ending_earth", "index": 1, "title": "The Rootbound Oath", "well": "earth", "element": "earth", "accent": 0xc8a15a, "color": "#e0c080",
			"motto": "What is tended with patience becomes shelter.", "themes": ["stewardship", "patience", "shelter"], "cast": ["maren", "hask", "tobin", "pip"],
			"worldTone": "roots woven through the village green, lanterns steady, gardens in full leaf", "sequelTag": "rootbound"},
		"ending_water": {"id": "ending_water", "index": 2, "title": "The Drowned Promise", "well": "water", "element": "water", "accent": 0x6fc8ff, "color": "#8fe0ff",
			"motto": "What is remembered is not lost.", "themes": ["memory", "mercy", "mourning"], "cast": ["sera", "maren"],
			"worldTone": "ruins pools still and clear, rain on the old gate, a name spoken at last", "sequelTag": "drowned"},
		"ending_fire": {"id": "ending_fire", "index": 3, "title": "The Ember Rekindled", "well": "fire", "element": "fire", "accent": 0xff9a5a, "color": "#ffb36a",
			"motto": "What burns bravely begins again.", "themes": ["courage", "renewal", "defiance"], "cast": ["ashe", "hask"],
			"worldTone": "forge warm, yard banners bright, sparks carried on the wind", "sequelTag": "ember"},
		"ending_wind": {"id": "ending_wind", "index": 4, "title": "The Unbound Gale", "well": "wind", "element": "wind", "accent": 0xa8f0c0, "color": "#a8f0c0",
			"motto": "What is free cannot be chained.", "themes": ["freedom", "change", "the open road"], "cast": ["pip", "tobin"],
			"worldTone": "lanterns in many colours, petals on the road east, shutters open", "sequelTag": "unbound"},
	}
	wishes = {
		"lanterns": {"label": "For the lanterns of Lumen Hollow", "accent": 0xffd27a, "tablet": "gold", "palette": [0xffd27a, 0xffe6a8, 0xffc46a, 0xfff0c0, 0xffd27a],
			"reply": "The water brightens gold, like a window lit at dusk. Somewhere in the Hollow, a lantern catches without a hand to touch it."},
		"tide": {"label": "For the lost and the remembered", "accent": 0x6fc8ff, "tablet": "blue", "palette": [0x9fe8ff, 0x6fc8ff, 0xbfe8ff, 0x8fd0ff, 0xdff8ff],
			"reply": "The water stills to a mirror. For a breath you see a drowned street, and faces that are not afraid."},
		"ember": {"label": "For the courage to begin again", "accent": 0xff9a5a, "tablet": "amber", "palette": [0xffb37a, 0xff9a5a, 0xffd27a, 0xffc46a, 0xffe6a8],
			"reply": "Warm light climbs the well stones. The old bucket rope smells of a forge, and your hands feel steady."},
		"wind": {"label": "For the road that opens ahead", "accent": 0xa8f0c0, "tablet": "green", "palette": [0xa8f0c0, 0xc8ffd8, 0x9fe8ff, 0xd8ffe6, 0xbff0d0],
			"reply": "The bucket swings though no wind blows. A green scent of far places drifts up from the dark water."},
	}
	stances = {
		"blade": {"label": "I will meet him steel to steel.", "short": "steel",
			"reply": "Maren nods slowly. \"Steel is honest. Make sure it is not the only thing you carry into that hall.\"",
			"maren": "You mean to meet Orsolo blade to blade. Steel is honest. Make sure it is not the only thing you carry into his hall."},
		"words": {"label": "I will try to reach the father before the magister.", "short": "words first",
			"reply": "Maren's eyes soften. \"His grief is real, Ayla. If anyone can speak past it, it may be you.\"",
			"maren": "You mean to reach the father before the magister. His grief is real. If anyone can speak past it, it may be you."},
		"truth": {"label": "I will show him what the Wells truly hold.", "short": "the truth",
			"reply": "Maren lowers her voice. \"Truth is a heavy lantern. Carry it low, so it lights the road and not just your own face.\"",
			"maren": "You mean to show him what the Wells truly hold. Truth is a heavy lantern. Carry it low."},
		"unsure": {"label": "I do not know yet. I will decide when I stand before him.", "short": "undecided",
			"reply": "Maren bows her head. \"That is an honest answer. Keep your lantern lit until you are sure.\"",
			"maren": "You have not decided what you will hold to when you face Orsolo. That is honest. Keep your lantern lit."},
	}
	choice_defs = {
		"well_wish": {"cat": "ancient", "label": "Wish made at the Aether Well", "area": "village", "options": ["lanterns", "tide", "ember", "wind"]},
		"vane_stance": {"cat": "story", "label": "Stance toward Orsolo Vane", "area": "village", "options": ["blade", "words", "truth", "unsure"]},
		"quest_flicker": {"cat": "quest", "label": "Answer to Maren's call", "options": ["accepted", "deferred"]},
		"quest_glow": {"cat": "quest", "label": "Answer to Tobin's Glowleaf request", "options": ["accepted", "deferred"]},
		"quest_secret": {"cat": "quest", "label": "Answer to Pip's hidden grotto", "options": ["accepted", "deferred"]},
		"quest_trial": {"cat": "quest", "label": "Answer to Hask's Trial", "options": ["accepted", "deferred"]},
		"quest_pearls": {"cat": "quest", "label": "Answer to Sera's Tide Pearl request", "options": ["accepted", "deferred"]},
		"quest_embers": {"cat": "quest", "label": "Answer to Ashe's Emberstone request", "options": ["accepted", "deferred"]},
		"quest_promises": {"cat": "quest", "label": "Answer to the old promise", "options": ["accepted", "deferred"]},
		"quest_nooks": {"cat": "quest", "label": "Answer to Pip's lost things", "options": ["accepted", "deferred"]},
		"quest_garden": {"cat": "quest", "label": "Answer to Maren's herb bed", "options": ["accepted", "deferred"]},
		"quest_waterheart": {"cat": "quest", "label": "Answer to Sera's Drowned Bell request", "options": ["accepted", "deferred"]},
		"quest_tidewatch": {"cat": "quest", "label": "Answer to Bram's Tidewatch request", "options": ["accepted", "deferred"]},
		"quest_locket": {"cat": "quest", "label": "Answer to Fen's locket request", "options": ["accepted", "deferred"]},
		"quest_bells": {"cat": "quest", "label": "Answer to Sera's small bells request", "options": ["accepted", "deferred"]},
		"quest_watchfire": {"cat": "quest", "label": "Answer to Orrin's watch-brazier request", "options": ["accepted", "deferred"]},
		"quest_fireheart": {"cat": "quest", "label": "Answer to Ashe's Fireheart request", "options": ["accepted", "deferred"]},
		"quest_siphon": {"cat": "quest", "label": "Answer to Dalk's siphon request", "options": ["accepted", "deferred"]},
		"quest_miners": {"cat": "quest", "label": "Answer to Rilla's token request", "options": ["accepted", "deferred"]},
	"quest_sr_hunt": {"cat": "quest", "label": "Answer to Orla's Tidewarden request", "options": ["accepted", "deferred"]},
	"quest_sr_market": {"cat": "quest", "label": "Answer to Mira's waterglass request", "options": ["accepted", "deferred"]},
	"quest_sr_smith": {"cat": "quest", "label": "Answer to Brannoch's sea-iron request", "options": ["accepted", "deferred"]},
	"quest_sr_lost": {"cat": "quest", "label": "Answer to Pell's lost things", "options": ["accepted", "deferred"]},
	"quest_sr_salt": {"cat": "quest", "label": "Answer to Odo's salt field request", "options": ["accepted", "deferred"]},
	"quest_sr_pearls": {"cat": "quest", "label": "Answer to Jessa's pearl request", "options": ["accepted", "deferred"]},
	"quest_sr_smuggle": {"cat": "quest", "label": "Answer to Rook's cache request", "options": ["accepted", "deferred"]},
	"quest_sr_water": {"cat": "quest", "label": "Answer to Maelin's tide pool request", "options": ["accepted", "deferred"]},
	"quest_sr_sanctum": {"cat": "quest", "label": "Answer to Maelin's sanctum request", "options": ["accepted", "deferred"]},
	"quest_sr_oldways": {"cat": "quest", "label": "Answer to Ysra's memory stone request", "options": ["accepted", "deferred"]},
	"quest_vk_main": {"cat": "quest", "label": "Answer to the King's World Tree request", "options": ["accepted", "deferred"]},
	"quest_vk_politics": {"cat": "quest", "label": "Answer to Vaelthor's passage request", "options": ["accepted", "deferred"]},
	"quest_vk_grove": {"cat": "quest", "label": "Answer to the Grove Keeper's inscription request", "options": ["accepted", "deferred"]},
	"quest_vk_catacombs": {"cat": "quest", "label": "Answer to the Captain's catacombs request", "options": ["accepted", "deferred"]},
	"quest_vk_thorn": {"cat": "quest", "label": "Answer to the Thorn Leader's hunt request", "options": ["accepted", "deferred"]},
	"quest_vk_moss": {"cat": "quest", "label": "Answer to the Scholar's knowledge request", "options": ["accepted", "deferred"]},
	"quest_vk_briar": {"cat": "quest", "label": "Answer to the Commander's defense request", "options": ["accepted", "deferred"]},
	"quest_vk_citadel": {"cat": "quest", "label": "Answer to Elyndra's citadel request", "options": ["accepted", "deferred"]},
		"maren_trust": {"cat": "story", "label": "Answer to Maren's old promise", "area": "village", "options": ["forgive", "together", "harsh"]},
	}
	affinity_rules = {
		"well_wish": {"lanterns": "ending_earth", "tide": "ending_water", "ember": "ending_fire", "wind": "ending_wind"},
		"vane_stance": {"blade": "ending_fire", "words": "ending_water", "truth": "ending_earth", "unsure": "ending_wind"},
		"quest_glow": {"accepted": "ending_earth"}, "quest_secret": {"accepted": "ending_wind"},
		"quest_trial": {"accepted": "ending_fire"}, "quest_pearls": {"accepted": "ending_water"},
		"quest_embers": {"accepted": "ending_fire"}, "quest_flicker": {"accepted": "ending_earth"},
		"quest_nooks": {"accepted": "ending_wind"}, "quest_garden": {"accepted": "ending_earth"},
		"quest_waterheart": {"accepted": "ending_water"}, "quest_tidewatch": {"accepted": "ending_earth"},
		"quest_locket": {"accepted": "ending_water"}, "quest_bells": {"accepted": "ending_water"},
		"quest_watchfire": {"accepted": "ending_fire"}, "quest_fireheart": {"accepted": "ending_fire"},
		"quest_siphon": {"accepted": "ending_water"}, "quest_miners": {"accepted": "ending_earth"},
	"quest_sr_hunt": {"accepted": "ending_water"}, "quest_sr_market": {"accepted": "ending_water"},
	"quest_sr_smith": {"accepted": "ending_water"}, "quest_sr_lost": {"accepted": "ending_water"},
	"quest_sr_salt": {"accepted": "ending_earth"}, "quest_sr_pearls": {"accepted": "ending_water"},
	"quest_sr_smuggle": {"accepted": "ending_water"}, "quest_sr_water": {"accepted": "ending_water"},
	"quest_sr_sanctum": {"accepted": "ending_water"}, 	"quest_sr_oldways": {"accepted": "ending_water"},
	"quest_vk_main": {"accepted": "ending_earth"}, "quest_vk_politics": {"accepted": "ending_earth"},
	"quest_vk_grove": {"accepted": "ending_earth"}, "quest_vk_catacombs": {"accepted": "ending_earth"},
	"quest_vk_thorn": {"accepted": "ending_earth"}, "quest_vk_moss": {"accepted": "ending_earth"},
	"quest_vk_briar": {"accepted": "ending_earth"}, "quest_vk_citadel": {"accepted": "ending_earth"},
		"maren_trust": {"forgive": "ending_earth", "together": "ending_water", "harsh": "ending_fire"},
	}
	seals = {
		"forest": {"id": "rootseal", "x": 1080, "y": 650, "el": "earth", "title": "Rootsealed Cache", "label": "Touch the rootsealed stone", "hint": "The rune smells of damp loam. Earth might wake it.", "rew": {"gold": 45, "items": {"tonic": 1}},
			"lines": ["Loam-green runes drink in the Earth sigil. The lid of the old cache stone grinds open.", "Inside, wrapped in oiled bark: a tonic and 45 gold, set aside for a traveller who could wake the roots."]},
		"ruins": {"id": "tideseal", "x": 700, "y": 580, "el": "water", "title": "Tidebound Cache", "label": "Touch the tidebound stone", "hint": "Blue water-runes shimmer on the socket. Water might wake them.", "rew": {"gold": 50, "items": {"tonic": 1}},
			"lines": ["The socket fills with a thin film of water that defies the air. The cache stone opens.", "Inside: a tonic and 50 gold, sealed away by the Tide Observers before the drowning."]},
		"caves": {"id": "emberseal", "x": 950, "y": 200, "el": "fire", "title": "Emberbound Cache", "label": "Touch the emberbound stone", "hint": "Ember-runes glow in the socket. Fire would wake them.", "rew": {"gold": 55, "items": {"potion": 1}},
			"lines": ["Ember-runes flare white-hot and the cache stone cracks neatly down its seam.", "Inside: a potion and 55 gold, still warm from the vent beneath the floor."]},
	}
	finds16 = {
		"village": [{"id": "village_nook", "x": 125.0, "y": 112.0, "name": "Cottage Stash", "label": "Search behind the old cottage", "rew": {"gold": 25, "items": {"potion": 1}}, "lines": ["Behind the old cottage, a small lantern case sits under a loose board.", "Inside: a sealed potion and 25 gold. Someone hid this for a rainy night."]}],
		"forest": [{"id": "forest_nook", "x": 220.0, "y": 80.0, "name": "Mossy Hollow Cache", "label": "Search the mossy hollow", "rew": {"gold": 35, "items": {"tonic": 1}}, "lines": ["A hollow beneath the roots holds a waxed bundle.", "Inside: a tonic and 35 gold, still dry after many seasons."]}],
		"ruins": [{"id": "ruins_nook", "x": 930.0, "y": 430.0, "name": "Drowned Offering", "label": "Inspect the drowned offering", "rew": {"gold": 45, "items": {"potion": 1}}, "lines": ["A small stone bowl rests in the wet grass, half sunk in the mud.", "Under it: a sealed potion and 45 gold left as an offering to the Water Well."]}],
		"caves": [{"id": "caves_nook", "x": 80.0, "y": 430.0, "name": "Ash-Sealed Nook", "label": "Search the ash-sealed nook", "rew": {"gold": 50, "items": {"tonic": 1}}, "lines": ["A narrow crack in the basalt wall hides a wrapped bundle.", "Inside: a tonic and 50 gold, warm from the nearby vents."]}],
		"yard": [{"id": "yard_nook", "x": 750.0, "y": 470.0, "name": "Whetstone Stash", "label": "Open the whetstone box", "rew": {"gold": 20, "items": {"potion": 1}}, "lines": ["A small wooden box sits behind the last fence post.", "Inside: a whetstone, a potion, and 20 gold in old coins."]}],
		"saltwind": [{"id": "saltwind_pearl_cave", "x": 610.0, "y": 162.0, "name": "Saltwind Pearl Caves", "label": "Search the low-tide pearl caves", "rew": {"gold": 40, "items": {"tonic": 1}}, "lines": ["Behind the chalk-marked rocks, the low tide has bared a shallow cave lined with old shells.", "Wedged in a crevice: a tonic and 40 gold, left by pearl divers who never came back for it."]}],
		"ashfall_overlook": [{"id": "ashfall_nook", "x": 200.0, "y": 540.0, "name": "Ashfall Nook", "label": "Search behind the rim stones", "rew": {"gold": 45, "items": {"tonic": 1}}, "lines": ["A hollow between two rim stones holds a soot-stained satchel.", "Inside: a tonic and 45 gold, stowed by a watcher who meant to come back."]}],
	}
	finds = {
		"village": [{"id": "button_tin", "x": 752, "y": 474, "title": "Lost Button Tin", "label": "Open the lost button tin", "rew": {"gold": 20, "items": {"potion": 1}},
			"lines": ["A dented tin sits in the grass beside the waystone, half hidden by clover.", "Inside: a sealed potion, 20 gold in old coins, and a child's collection of bright buttons. Someone will miss this."]}],
		"forest": [{"id": "moss_pouch", "x": 1030, "y": 96, "title": "Mossbound Pouch", "label": "Open the mossbound pouch", "rew": {"gold": 30, "items": {"potion": 1}},
			"lines": ["A waxed pouch lies wedged between two roots, green with moss but dry inside.", "Inside: a sealed potion and 30 gold. A scrap of paper reads: \"For the next Wellkeeper through.\""]}],
		"ruins": [{"id": "tide_locket", "x": 70, "y": 90, "title": "Tideworn Locket", "label": "Take the tideworn locket", "rew": {"gold": 35, "items": {"potion": 1}},
			"lines": ["A small silver locket lies in the wet grass, its chain long rusted away.", "The clasp gives easily. Inside: a tiny portrait worn smooth, and 35 gold folded behind it."]}],
		"caves": [{"id": "ash_satchel", "x": 700, "y": 90, "title": "Ash-covered Satchel", "label": "Open the ash-covered satchel", "rew": {"gold": 40, "items": {"tonic": 1}},
			"lines": ["A leather satchel sits against the basalt, dusted grey with ash.", "Inside: a tonic and 40 gold, along with a miner's tally of ember seams that no longer exist."]}],
		"yard": [{"id": "spar_token", "x": 466, "y": 444, "title": "Sparring Token", "label": "Pick up the sparring token", "rew": {"gold": 20, "items": {"potion": 1}},
			"lines": ["A brass token lies half buried in the sand, stamped with a crossed sword.", "The back reads \"ONE FREE BOUT\". Beneath it: a potion and 20 gold tucked into the sand for safekeeping."]}],
		"emberfall_mine": [
			{"id": "token_1", "x": 420, "y": 580, "title": "Miner's Token", "label": "Pick up the dropped miner's token", "rew": {"gold": 15, "items": {"potion": 1}},
				"lines": ["A flat iron token stamped with a pick and a number lies in the ash beside the old rails.", "A crew token. Rilla will want it back."]},
			{"id": "token_2", "x": 1010, "y": 610, "title": "Miner's Token", "label": "Pick up the dropped miner's token", "rew": {"gold": 15, "items": {"tonic": 1}},
				"lines": ["A second iron token lies past the east seal, half under a fallen roof beam.", "The number matches the mine's old tally board."]},
		],
		"slag_vault": [
			{"id": "token_3", "x": 300, "y": 180, "title": "Miner's Token", "label": "Pick up the dropped miner's token", "rew": {"gold": 20, "items": {"tonic": 1}},
				"lines": ["A third iron token sits on a ledge of cooled slag, warm from the vault's deep heat.", "This one was carried far past the seal. The crew will have questions."]},
		],
	}
	plaques = {
		"village": {"title": "Shrine Tablet of Lumen Hollow", "base": ["Four rings are cut into the stone: Fire, Water, Earth and Wind.", "The words beneath are worn soft by generations of Wellkeepers: \"Rest here. Remember the road.\""]},
		"forest": {"title": "Shrine Tablet of Whisperwood", "base": ["A spiral leaf marks the tablet, older than Lumen Hollow itself.", "The forest keeps its shrines clean. Moss has been brushed from the letters, though no hand is near."]},
		"ruins": {"title": "Shrine Tablet of the Sunken Ruins", "base": ["The letters are half drowned and ringed with salt.", "They read: \"The Deep remembers every traveller who stops to listen.\""]},
		"caves": {"title": "Shrine Tablet of the Cinder Caverns", "base": ["The tablet is warm, as if held near a hearth.", "Scratched into the back: \"The first Well was Fire. Keep it burning.\""]},
		"veilgate": {"title": "Shrine Tablet of the Veil Gate", "base": ["A shrine at the foot of the sky stair, older than the gate itself.", "The letters are cut backward, as if read from the other side: \"Rest here, Wellkeeper. The last road is short.\""]},
		"temple": {"title": "Shrine Tablet of the Skyward Temple", "base": ["Wind has polished the stone smooth.", "\"Four answers wait at the Wellheart. Carry the one you can live with.\""]},
	}
	routines = {
		"maren": {"spot": [332, 310], "bubble": "The lanterns remember you, Ayla.", "act": "quiet"},
		"tobin": {"spot": [552, 224], "bubble": "Fresh stock, honest prices!", "act": "trade"},
		"pip": {"spot": [314, 332], "bubble": "Race you to the signpost!", "act": "chase"},
		"hask": {"spot": [712, 300], "bubble": "All quiet on the east road.", "act": "patrol"},
	}

# ------------------------------------------------------------------ textures
func tex(key: String) -> Texture2D:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var path := TEX_DIR + key + ".png"
	var t: Texture2D = null
	# ResourceLoader.exists can be unreliable on some platforms (e.g. Android exports),
	# so attempt a direct load even when exists() returns false.
	t = load(path)
	if t == null:
		push_warning("Data.tex: failed to load texture for key '%s' (path: %s)" % [key, path])
	_tex_cache[key] = t
	return t

func skin_tex(armor: String, key: String, nosword: bool = false) -> Texture2D:
	if not ["tunic", "leather", "barkmail", "tidal_mail"].has(armor):
		armor = "tunic"
	# Held spear/scythe use the reference frames drawn without the baked sword.
	var sub := "noweapon/" if nosword else ""
	var ck := "skin:" + armor + ":" + sub + key
	if _tex_cache.has(ck):
		return _tex_cache[ck]
	var path := TEX_DIR + "skins/" + armor + "/" + sub + key + ".png"
	var t: Texture2D = null
	t = load(path)
	if t == null:
		push_warning("Data.skin_tex: failed to load texture for armor '%s' key '%s' (path: %s)" % [armor, key, path])
	_tex_cache[ck] = t
	return t

func frame_list(prefix: String, count: int) -> Array:
	var out: Array = []
	for i in count:
		var key := prefix + str(i)
		var t := tex(key)
		if t != null:
			out.append(t)
	return out

func hero_frame_list(armor: String, dir: String, anim: String, nosword: bool = false) -> Array:
	var prefix := ""
	var count := 8
	match anim:
		"idle": prefix = "ayla_idle_" + dir + "_"; count = 12
		"walk": prefix = "ayla_" + dir + "_"; count = 8
		"run": prefix = "ayla_run_" + dir + "_"; count = 8
		"attack": prefix = "ayla_attack_" + dir + "_"; count = 4
		"dodge": prefix = "ayla_dodge_" + dir + "_"; count = 4
		"jump": prefix = "ayla_jump_" + dir + "_"; count = 4
		"hurt": prefix = "ayla_hurt_" + dir + "_"; count = 2
	var out: Array = []
	for i in count:
		var t := skin_tex(armor, prefix + str(i), nosword)
		if t != null:
			out.append(t)
	return out

# ------------------------------------------------------------------ worn gear overlays (Stage 23)
# Helmet and accessory art is baked per armor from the reference hero frame
# generator (tools/gear_bake.js) into one atlas PNG per item and armor, so it
# uses the same pose, facing and layering data as Ayla's body frames. Each atlas
# holds 168 cropped frames (4 facings x 7 actions, in GEAR_ACTIONS order) and
# data/gear.json stores the crop size, source offset in the 128x160 hero frame
# and grid layout. Warden Heart has no reference art, so it lives under "common".
const GEAR_DIRS := ["down", "up", "left", "right"]
const GEAR_ACTIONS := [["walk", 8], ["idle", 12], ["run", 8], ["attack", 4], ["dodge", 4], ["jump", 4], ["hurt", 2]]
var _gear_index: Dictionary = {}

func hero_frame_key(anim_name: String, dir: String, idx: int) -> String:
	match anim_name:
		"walk": return "ayla_%s_%d" % [dir, idx]
		"idle": return "ayla_idle_%s_%d" % [dir, idx]
		"run": return "ayla_run_%s_%d" % [dir, idx]
		"attack": return "ayla_attack_%s_%d" % [dir, idx]
		"dodge": return "ayla_dodge_%s_%d" % [dir, idx]
		"jump": return "ayla_jump_%s_%d" % [dir, idx]
		"hurt": return "ayla_hurt_%s_%d" % [dir, idx]
	return ""

func gear_frame_keys() -> Array:
	if _gear_index.is_empty():
		var i := 0
		for d in GEAR_DIRS:
			for act in GEAR_ACTIONS:
				for f in int(act[1]):
					_gear_index[hero_frame_key(str(act[0]), str(d), f)] = i
					i += 1
	return _gear_index.keys()

func gear_frame_index(key: String) -> int:
	if _gear_index.is_empty():
		gear_frame_keys()
	return int(_gear_index.get(key, -1))

func gear_frame_count() -> int:
	if _gear_index.is_empty():
		gear_frame_keys()
	return _gear_index.size()

func gear_meta(armor: String, item: String) -> Dictionary:
	var by_armor: Dictionary = gear.get(armor, {})
	if by_armor.has(item):
		return by_armor[item]
	return gear.get("common", {}).get(item, {})

func gear_has(item: String) -> bool:
	for a in ["tunic", "leather", "barkmail", "tidal_mail", "common"]:
		if gear.get(a, {}).has(item):
			return true
	return false

func gear_atlas_tex(armor: String, item: String) -> Texture2D:
	var meta := gear_meta(armor, item)
	if meta.is_empty():
		return null
	return tex("gear/" + str(meta.get("atlas", "")))

func gear_frame(armor: String, item: String, key: String) -> Texture2D:
	var idx := gear_frame_index(key)
	if idx < 0:
		return null
	var ck := "gearframe:%s:%s:%s" % [armor, item, key]
	if _tex_cache.has(ck):
		return _tex_cache[ck]
	var meta := gear_meta(armor, item)
	if meta.is_empty():
		return null
	var atlas := gear_atlas_tex(armor, item)
	if atlas == null:
		return null
	var fw := int(meta.get("fw", 0))
	var fh := int(meta.get("fh", 0))
	var cols: int = max(1, int(meta.get("cols", 1)))
	var pad := int(meta.get("pad", 0))
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = Rect2(float((idx % cols) * (fw + pad)), float(int(idx / cols) * (fh + pad)), float(fw), float(fh))
	at.filter_clip = true
	_tex_cache[ck] = at
	return at

func enemy_frames(type: String, elm: String) -> Dictionary:
	# returns anim -> Array[Texture2D]; keys follow the reference naming.
	var out := {}
	# Stage 44: the two sentinel mini-bosses have their own frame sets.
	if type == "bramble_sentinel" or type == "tidebound_sentinel":
		var pre_s := "bs" if type == "bramble_sentinel" else "ts"
		var base_s: Dictionary = en_fr.get("brute", {})
		for kind in base_s.keys():
			var arr_s: Array = []
			for i in int(base_s[kind]):
				var ts := tex(pre_s + "_" + kind + "_" + str(i))
				if ts != null:
					arr_s.append(ts)
			out[kind] = arr_s
		return out
	# Stage 46: Emberdeep mini-bosses own their frame sets, and the Order siphon is one static image.
	if type == "slagwarden" or type == "cinder_alpha":
		var pre_m := "sl" if type == "slagwarden" else "ca"
		var base_m: Dictionary = en_fr.get("brute", {})
		for kind in base_m.keys():
			var arr_m: Array = []
			for i in int(base_m[kind]):
				var tm := tex(pre_m + "_" + kind + "_" + str(i))
				if tm != null:
					arr_m.append(tm)
			out[kind] = arr_m
		return out
	# Stage 47: Sunken Ruins mini-bosses own their frame sets.
	if type == "coral_warden" or type == "abyssal_gatekeeper":
		var pre_sr := "cw" if type == "coral_warden" else "ag"
		var base_sr: Dictionary = en_fr.get("brute", {})
		for kind in base_sr.keys():
			var arr_sr: Array = []
			for i in int(base_sr[kind]):
				var tsr := tex(pre_sr + "_" + kind + "_" + str(i))
				if tsr != null:
					arr_sr.append(tsr)
			out[kind] = arr_sr
		return out
	if type == "tide_well":
		var tww := tex("sr_well_water")
		if tww != null:
			out["idle"] = [tww]
			out["def"] = [tww]
		return out
	if type == "tideking":
		for mood in ["m1", "m2", "m3"]:
			var md := {}
			for act in wd_fr.keys():
				md[act] = frame_list("tk_" + mood + "_" + act + "_", int(wd_fr[act]))
			out[mood] = md
		return out
	if type == "order_siphon":
		var tsip := tex("ed_siphon_broken" if State.data.get("flags", {}).get("ed_heart_siphon", false) else "ed_siphon")
		if tsip != null:
			out["idle"] = [tsip]
			out["def"] = [tsip]
		return out
	if type == "gloomroot" or type == "ashenwarden":
		var pre := "gl" if type == "gloomroot" else "wd"
		var frs: Dictionary = gl_fr if type == "gloomroot" else wd_fr
		for mood in ["m1", "m2", "m3"]:
			var md := {}
			for act in frs.keys():
				md[act] = frame_list(pre + "_" + mood + "_" + act + "_", int(frs[act]))
			out[mood] = md
		return out
	var art := str(Data.types.get(type, {}).get("art", type))
	var base := art + "_" + elm
	for kind in en_fr.get(art, {}).keys():
		var n := int(en_fr[art][kind])
		var arr: Array = []
		for i in n:
			var key := base
			if kind == "idle":
				if i > 0:
					key = base + "_i" + str(i)
			else:
				key = base + "_" + en_suf.get(kind, kind.substr(0, 1)) + str(i)
			var t := tex(key)
			if t != null:
				arr.append(t)
		out[kind] = arr
	return out

# Stage 44: each major boss owns its own frame atlas.
#   gl = Gloomroot, wd = Ashen Warden, vw = Veil Magister, db = Drowned Bell.
func boss_prefix(type: String) -> String:
	match type:
		"gloomroot":
			return "gl"
		"veilwarden":
			return "vw"
		"drownedbell":
			return "db"
		"tideking":
			return "tk"
	return "wd"

func boss_counts(type: String) -> Dictionary:
	if type == "tideking":
		return wd_fr
	return gl_fr if type == "gloomroot" else wd_fr

func boss_rates(type: String) -> Dictionary:
	if type == "tideking":
		return wd_rate
	return gl_rate if type == "gloomroot" else wd_rate

func enemy_counts(type: String) -> Dictionary:
	if en_fr.has(type):
		return en_fr[type]
	return en_fr.get(str(types.get(type, {}).get("art", type)), {})

func enemy_rates(type: String) -> Dictionary:
	if en_rate.has(type):
		return en_rate[type]
	return en_rate.get(str(types.get(type, {}).get("art", type)), {})

func boss_frame_list(type: String, mood: String, anim: String) -> Array:
	var pre := boss_prefix(type)
	var frs: Dictionary = boss_counts(type)
	if not frs.has(anim):
		return []
	return frame_list(pre + "_" + mood + "_" + anim + "_", int(frs[anim]))

# ------------------------------------------------------------------ quests
func quest_ids() -> Array:
	return QUEST_IDS.duplicate()

func quest_meta(id: String) -> Dictionary:
	return QUEST_META.get(id, {})

func quest_goal(id: String) -> Dictionary:
	var g: Dictionary = State.data
	var fl: Dictionary = g.get("flags", {})
	var items_d: Dictionary = g.get("items", {})
	var qs: Dictionary = g.get("quests", {})
	match id:
		"flicker":
			return {"text": "Defeat the Gloomroot (Whisperwood)", "ok": bool(fl.get("boss1", false))}
		"glow":
			return {"text": "Glowleaves %d/3" % min(3, int(items_d.get("glowleaf", 0))), "ok": int(items_d.get("glowleaf", 0)) >= 3}
		"secret":
			return {"text": "Find the hidden grotto", "ok": bool(fl.get("grotto", false))}
		"trial":
			var base_k := 0
			if qs.has("trial") and qs["trial"] is Dictionary:
				base_k = int(qs["trial"].get("base", 0))
			var k := int(g.get("kills", 0)) - base_k
			return {"text": "Defeat enemies %d/6" % min(6, k), "ok": k >= 6}
		"pearls":
			return {"text": "Tide Pearls %d/3" % min(3, int(items_d.get("tidepearl", 0))), "ok": int(items_d.get("tidepearl", 0)) >= 3}
		"embers":
			return {"text": "Emberstones %d/3" % min(3, int(items_d.get("emberstone", 0))), "ok": int(items_d.get("emberstone", 0)) >= 3}
		"promises":
			var pst := str(Timeline.get_choice("vane_stance"))
			var ptr := str(Timeline.get_choice("maren_trust"))
			return {"text": "Answer the old promise (stance %s, trust %s)" % ["set" if pst != "" else "needed", "set" if ptr != "" else "needed"], "ok": pst != "" and ptr != ""}
		"nooks":
			var nk := 0
			for key in ["s18_f_button_tin", "s16_village_nook", "s16_yard_nook"]:
				if bool(fl.get(key, false)):
					nk += 1
			return {"text": "Lost things found %d/3" % nk, "ok": nk >= 3}
		"garden":
			if not bool(fl.get("garden_watered", false)):
				return {"text": "Water the herb bed", "ok": false}
			if not bool(fl.get("garden_tilled", false)):
				return {"text": "Wake the soil with Earth", "ok": false}
			return {"text": "Return to Maren", "ok": true}
		"waterheart":
			return {"text": "Quiet the Drowned Bell (Bell Deeps)", "ok": bool(fl.get("tide_heart", false))}
		"tidewatch":
			var tide_crates := 0
			for key in ["tide_crate_1", "tide_crate_2", "tide_crate_3"]:
				if bool(fl.get(key, false)):
					tide_crates += 1
			if not bool(fl.get("tidewatch_beacon", false)):
				return {"text": "Salvage crates %d/3, beacon unlit (Fire)" % tide_crates, "ok": false}
			return {"text": "Salvage crates %d/3, beacon lit" % tide_crates, "ok": tide_crates >= 3}
		"locket":
			return {"text": "Find the Tideworn Locket (Sunken Ruins)", "ok": bool(fl.get("s18_f_tide_locket", false))}
		"bells":
			var bell_count := 0
			for key in ["small_bell_1", "small_bell_2", "small_bell_3", "small_bell_4"]:
				if bool(fl.get(key, false)):
					bell_count += 1
			return {"text": "Small bells stilled %d/4" % bell_count, "ok": bell_count >= 4}
		"watchfire":
			var watch_n := 0
			for key in ["ed_watch_1", "ed_watch_2", "ed_watch_3"]:
				if bool(fl.get(key, false)):
					watch_n += 1
			return {"text": "Watch-braziers lit %d/3" % watch_n, "ok": watch_n >= 3}
		"fireheart":
			if not bool(fl.get("boss2", false)):
				return {"text": "Quench the Ashen Warden (Cinder Caverns)", "ok": false}
			return {"text": "Break the Order siphon that feeds the Warden", "ok": bool(fl.get("ed_heart_siphon", false))}
		"siphon":
			var sip_n := 0
			for key in ["ed_siphon_1", "ed_siphon_2", "ed_siphon_3"]:
				if bool(fl.get(key, false)):
					sip_n += 1
			return {"text": "Order siphon stones drowned %d/3" % sip_n, "ok": sip_n >= 3}
		"miners":
			var tok_n := 0
			for key in ["s18_f_token_1", "s18_f_token_2", "s18_f_token_3"]:
				if bool(fl.get(key, false)):
					tok_n += 1
			return {"text": "Miner's tokens found %d/3" % tok_n, "ok": tok_n >= 3}
		"sr_hunt":
			var clue_n := 0
			for key in ["sr_clue_mira", "sr_clue_thal", "sr_clue_harbor"]:
				if bool(fl.get(key, false)):
					clue_n += 1
			return {"text": "Clues found %d/3" % min(3, clue_n), "ok": clue_n >= 3}
		"sr_market":
			return {"text": "Waterglass %d/3" % min(3, int(items_d.get("waterglass", 0))), "ok": int(items_d.get("waterglass", 0)) >= 3}
		"sr_smith":
			var si_n := 0
			for key in ["sr_sea_iron_1", "sr_sea_iron_2", "sr_sea_iron_3", "sea_iron"]:
				if bool(fl.get(key, false)):
					si_n += 1
			return {"text": "Sea-iron %d/3" % min(3, si_n), "ok": si_n >= 3}
		"sr_lost":
			var lost_n := 0
			for key in ["sr_lost_shell", "sr_lost_ribbon", "sr_lost_spoon", "sr_lost_1", "sr_lost_2", "sr_lost_3"]:
				if bool(fl.get(key, false)):
					lost_n += 1
			return {"text": "Lost things found %d/3" % min(3, lost_n), "ok": lost_n >= 3}
		"sr_salt":
			var salt_n := 0
			for key in ["sr_salt_1", "sr_salt_2", "sr_salt_3", "plot_1", "plot_2", "plot_3"]:
				if bool(fl.get(key, false)):
					salt_n += 1
			return {"text": "Salt fields drained %d/3" % min(3, salt_n), "ok": salt_n >= 3}
		"sr_pearls":
			return {"text": "Black pearls %d/3" % min(3, int(items_d.get("tidepearl", 0))), "ok": int(items_d.get("tidepearl", 0)) >= 3}
		"sr_smuggle":
			var cache_n := 0
			for key in ["sr_cache_1", "sr_cache_2", "sr_cache_3", "sr_smuggle_1", "sr_smuggle_2", "sr_smuggle_3"]:
				if bool(fl.get(key, false)):
					cache_n += 1
			return {"text": "Caches found %d/3" % min(3, cache_n), "ok": cache_n >= 3}
		"sr_water":
			var pool_n := 0
			for key in ["sr_tide_1", "sr_tide_2", "sr_tide_3", "tide_1", "tide_2", "tide_3"]:
				if bool(fl.get(key, false)):
					pool_n += 1
			return {"text": "Tide pools calmed %d/3" % min(3, pool_n), "ok": pool_n >= 3}
		"sr_sanctum":
			return {"text": "Face the Drowned Sovereign", "ok": bool(fl.get("tideking_down", false))}
		"sr_oldways":
			var stone_n := 0
			for key in ["sr_stone_1", "sr_stone_2", "sr_stone_3", "mem_1", "mem_2", "mem_3"]:
				if bool(fl.get(key, false)):
					stone_n += 1
			return {"text": "Memory stones woken %d/3" % min(3, stone_n), "ok": stone_n >= 3}
		"vk_main":
			return {"text": "Face the Verdant Warden", "ok": bool(fl.get("verdant_warden_down", false))}
		"vk_politics":
			return {"text": "Resolve the council dispute", "ok": bool(fl.get("council_resolved", false))}
		"vk_grove":
			return {"text": "Read the Forgotten Grove inscriptions", "ok": bool(fl.get("grove_inscriptions", false))}
		"vk_catacombs":
			return {"text": "Clear the Rootbound Catacombs", "ok": bool(fl.get("catacombs_cleared", false))}
		"vk_thorn":
			return {"text": "Hunt the corrupted creatures", "ok": bool(fl.get("thorn_hunt_done", false))}
		"vk_moss":
			return {"text": "Recover ancient knowledge", "ok": bool(fl.get("moss_knowledge", false))}
		"vk_briar":
			return {"text": "Defend Briarwatch's borders", "ok": bool(fl.get("briar_defended", false))}
		"vk_citadel":
			return {"text": "Face the Verdant Warden", "ok": bool(fl.get("verdant_warden_down", false))}
	return {"text": "", "ok": false}

func quest_done(id: String) -> bool:
	var qs: Dictionary = State.data.get("quests", {})
	return qs.has(id) and qs[id] is Dictionary and qs[id].get("s", "") == "done"

func all_quests_done() -> bool:
	# Stage 42: the secret ending still asks for the six original promise quests only.
	for id in PROMISE_QUESTS:
		if not quest_done(id):
			return false
	return true

func promise_quests_done() -> bool:
	return all_quests_done()

func nook_map_owned() -> bool:
	return int(State.data.get("inv", {}).get("pip_map", 0)) > 0

# Stage 43: the Tidecaller Crest adds one extra crest to the Water special.
func has_water_crest() -> bool:
	var g: Dictionary = State.data
	return int(g.get("items", {}).get("tidecaller_crest", 0)) > 0 or int(g.get("inv", {}).get("tidecaller_crest", 0)) > 0 or str(g.get("eq", {}).get("accessory", "")) == "tidecaller_crest"

# ------------------------------------------------------------------ dialogue
func after_lines(id: String) -> Array:
	var s: Dictionary = dialogue.get(id, {})
	var base: Array = s.get("after", []).duplicate()
	var fl: Dictionary = State.data.get("flags", {})
	var b1: bool = fl.get("boss1", false)
	var b2: bool = fl.get("boss2", false)
	# Stage 25: after an ending, the villagers speak about it first.
	var ending := str(fl.get("ending", ""))
	if ending != "" and endings.has(ending):
		var ew := ending_world_line(id, ending)
		if ew != "":
			return [ew]
	if b2:
		match id:
			"maren": return ["The forest is calm, the forge is warm...", "Whatever comes next, you will not face it as an apprentice."]
			"tobin": return ["Bright as noon, thanks to you!", "...a second stall by the ruins."]
			"pip": return ["Tell me every detail someday!", "...you settled the Ashen Warden too!"]
			"hask": return ["You swing like a Wellkeeper.", "I rang the yard bell when word came from the caverns..."]
			"sera": return ["The gate still hums. One day, Ayla.", "...the water has not been this still. I am writing all of it down."]
			"ashe": return ["The forge roars warm again..."]
	return base

func base_lore_lines(id: String) -> Array:
	var L: Dictionary = LORE_BASE.get(id, {})
	var arr: Array = L.get("lines", [])
	var fl: Dictionary = State.data.get("flags", {})
	var idx := 0
	if id == "maren" and bool(fl.get("boss1", false)):
		idx = 1
	elif id == "tobin" and (bool(State.data.get("disc", {}).get("ruins", false)) or bool(State.data.get("disc", {}).get("caves", false))):
		idx = 1
	if arr.is_empty():
		return []
	return arr[min(idx, arr.size() - 1)].duplicate()

func s18_lore_line(id: String) -> String:
	var fl: Dictionary = State.data.get("flags", {})
	var b1: bool = fl.get("boss1", false)
	var b2: bool = fl.get("boss2", false)
	match id:
		"maren":
			if b2: return "Both wells are quiet now. The Hollow's lanterns will burn through the night without a flicker."
			if b1 and fl.get("bramble_down", false): return "The Bramble Sentinel was an old warden of the Earth Well. It guarded the sealed path long after its keepers forgot it. Thank you for putting it to rest."
			if b1: return "The lanterns burn brighter since the Gloomroot fell. The Hollow remembers who cleansed it."
			if quest_done("glow"): return "Tobin's market glows like a festival since your Glowleaves arrived."
			if fl.get("wellBlessing", false): return "The old Aether Well sang when you made your wish. It has not done that in my lifetime."
		"tobin":
			if quest_done("glow"): return "See those lanterns? Your Glowleaves are still burning. Best advertisement a peddler could ask for."
			if b1: return "With the forest safe, my suppliers can travel again. Expect fresh stock and the same old prices."
			if fl.get("grotto", false): return "Pip says you found the grotto. That child cannot keep a secret to save her life."
		"pip":
			if quest_done("nooks"): return "My map is finished! Every hidden nook is on it, and you found them all."
			if fl.get("grotto", false): return "I still cannot believe you found the grotto! Tell me again how the vines burned."
			if b1: return "The forest feels different since you beat the Gloomroot. The sparkles move like they are happy."
		"hask":
			if quest_done("trial"): return "That helm suits you. Keep it dented-side out, Wellkeeper."
			if b2: return "Word is the Ashen Warden fell to your blade. The yard has a new standard to beat."
			if b1: return "The east gate is quiet now. I might even get a full night's watch."
		"sera":
			if fl.get("tide_heart", false): return "The Drowned Bell is quiet. The water has not been this still since the city drowned."
			if b2: return "The forge is warm again and the water reflects more light than it has in years. The Order chose poorly."
			if b1: return "The water is calmer since the forest was cleansed. It remembers more clearly now."
		"ashe":
			if b2: return "Warm. Truly warm. My forge sings again, and that is your doing."
			if b1: return "The coals catch quicker since the forest cleared. Bring me embers when you have them."
		"bram_tidewatch":
			if quest_done("tidewatch"): return "Beacon is lit, crates are in, and the bunkhouse has a roof. Tidewatch is a landing again."
			if fl.get("tide_heart", false): return "The bell has stopped. Families will come back across the water now - I mean to have a landing ready for them."
			return "Mind the tide tables. The sea does not forgive a careless step."
		"dockmaster_fen":
			if quest_done("locket"): return "The locket stays with me now. Some things should not be forgotten."
			if fl.get("tide_heart", false): return "The sea is calm enough for the Saltmere boat soon. I will keep the ferry ready."
			return "Tides are wrong today. They have been wrong since the Water Well went dark."
		"nia":
			if fl.get("tide_heart", false): return "I dove the Pearl Pools at low tide and the water felt friendly. Thank you, Wellkeeper."
			return "Sera says you can hold all four elements. Is it true? Show me a wave sometime!"
	return ""

func s20_lore_line(id: String) -> String:
	var fl: Dictionary = State.data.get("flags", {})
	var b1: bool = fl.get("boss1", false)
	var b2: bool = fl.get("boss2", false)
	var bothb := b1 and b2
	match id:
		"maren":
			if all_quests_done(): return "You have done a kindness for every soul in the Hollow. That, more than any blade, is what keeps a Well lit."
			if bothb: return "Gloomroot, then the Ashen Warden. The old stories only ever needed one Wellkeeper for one of them. You have done both."
		"tobin":
			if bothb: return "Two wells quiet and the roads safe! I have been saving my best stock for customers who come back alive."
		"pip":
			if bothb: return "I drew a map of everywhere you have been! It goes from the Hollow to the caverns... the paper ran out at the caverns."
		"hask":
			if bothb and quest_done("trial"): return "I rang the yard bell when word came from the caverns. First time in years. The road has never been this quiet."
			if bothb: return "Two guardians down. I will be honest, Ayla: I did not think the roads would ever be quiet again."
		"sera":
			if quest_done("pearls") and b2: return "The gate still will not open, but the water has not been this still since you quieted the caverns. I am writing all of it down."
		"ashe":
			if quest_done("embers") and b2: return "The forge is hot enough to mend the old bell chain. When you are next in the Training Yard, listen for it."
			if quest_done("embers"): return "The coals catch faster now. There is a small fire in the pit again."
	return ""

func _norm(s: String) -> String:
	return s.strip_edges().to_lower()

func lore_lines(id: String) -> Array:
	var out: Array = []
	var add := func(line: String) -> void:
		if line != "" and not out.any(func(x): return _norm(x) == _norm(line)):
			out.append(line)
	var ending := str(State.data.get("flags", {}).get("ending", ""))
	if ending != "" and endings.has(ending):
		add.call(ending_world_line(id, ending))
	for l in base_lore_lines(id): add.call(l)
	add.call(s18_lore_line(id))
	add.call(Timeline.npc_extra_line(id))
	add.call(s20_lore_line(id))
	return out

func npc_bark(id: String, idx: int) -> String:
	var fl: Dictionary = State.data.get("flags", {})
	var b1: bool = fl.get("boss1", false)
	var b2: bool = fl.get("boss2", false)
	var bothb := b1 and b2
	# Stage 20 state barks
	if bothb and id == "tobin":
		var arr := ["Two quiet wells and open roads! Best trade in years!", "I am saving my finest wares for the Wellkeeper."]
		return arr[idx % arr.size()]
	if bothb and id == "pip":
		var arr2 := ["I am drawing a map of all your adventures! The paper keeps running out!", "The Warden fell and the caverns are warm! I knew you could do it!"]
		return arr2[idx % arr2.size()]
	if all_quests_done() and id == "maren":
		var arr3 := ["Every lantern in the Hollow burns a little steadier tonight.", "You have given this village more than you know."]
		return arr3[idx % arr3.size()]
	# Stage 18 state barks
	var rep := ""
	match id:
		"maren":
			if b1: rep = "The lanterns burn brighter since the Gloomroot fell."
			elif fl.get("wellBlessing", false): rep = "The old Aether Well sang when you made your wish."
		"tobin":
			if quest_done("glow"): rep = "Your Glowleaves are still burning. Best advertisement a trader could ask for."
		"hask":
			if quest_done("trial"): rep = "That helm suits you. Keep it dented-side out."
			elif b1: rep = "The east gate is quiet now."
		"ashe":
			if b2: rep = "Warm. Truly warm. My forge sings again."
	var base: Array = NPC_BASE.get(id, {}).get("bark", ["Hello!"])
	if rep != "":
		return rep
	return str(base[idx % max(1, base.size())])

# ------------------------------------------------------------------ world map (Stage 24)
# Map nodes are [id, label, x, y, starts_locked, hidden_interior]. Interior nodes
# exist so every door target has a map entry, but the map does not draw them.
func map_hidden(id: String) -> bool:
	for n in map_nodes:
		if str(n[0]) == id:
			return n.size() > 5 and int(n[5]) == 1
	return false

func map_unlocked(id: String) -> bool:
	var fl: Dictionary = State.data.get("flags", {})
	match id:
		"ruins", "caves":
			return bool(fl.get("boss1", false))
		"emberfall_mine":
			return quest_done("embers")
		"slag_vault":
			return bool(fl.get("emberfall_cleared", false))
		"ashfall_overlook":
			return bool(fl.get("boss2", false))
		"bell_deeps":
			return quest_done("pearls") or bool(fl.get("tide_heart", false))
		"saltwind":
			return bool(fl.get("tide_heart", false))
		"veilgate":
			return bool(fl.get("veilgate_open", false))
		"temple":
			return bool(fl.get("boss3", false))
	return true

func map_lock_note(id: String) -> String:
	match id:
		"ruins", "caves":
			return "Cleanse the Gloomroot in Whisperwood first."
		"emberfall_mine":
			return "Rekindle the forge with Ashe's Emberstones first."
		"slag_vault":
			return "Defeat the Slag Warden in the Emberfall Mine first."
		"ashfall_overlook":
			return "Quell the Ashen Warden in the Cinder Caverns first."
		"bell_deeps":
			return "Bring three Tide Pearls to Archivist Sera first."
		"saltwind":
			return "Quiet the Drowned Bell in Bell Deeps first."
		"veilgate":
			return "The Sealed Gate in the Sunken Ruins must open first."
		"temple":
			return "Defeat the Veil Magister at the Veil Gate first."
	return ""

# ------------------------------------------------------------------ Veil Gate and endings (Stage 25)
const ENDING_SECRET := "ending_wind"

# The Veil Gate sign in the Sunken Ruins opens once the water is quiet, the fire is quelled
# and Sera's three pearls have woken the keystone.
func veilgate_ready() -> bool:
	var fl: Dictionary = State.data.get("flags", {})
	return bool(fl.get("boss1", false)) and bool(fl.get("boss2", false)) and quest_done("pearls")

func veilgate_missing() -> Array:
	var fl: Dictionary = State.data.get("flags", {})
	var out: Array = []
	if not fl.get("boss2", false):
		out.append("the Ashen Warden in the Cinder Caverns")
	if not quest_done("pearls"):
		out.append("three Tide Pearls for Archivist Sera")
	return out

func ending_role(id: String) -> String:
	return "secret" if id == ENDING_SECRET else "main"

func ending_title(id: String) -> String:
	return str(endings.get(id, {}).get("title", id))

# Stage 38: cinematic epilogue conversation for each ending. The cast line is
# spoken by a character from that ending's cast; the lines before it are the
# ending epilogue, so previous decisions still change what is shown.
const ENDING_CINE := {
	"ending_earth": {"char": "maren", "expr": "happy", "line": "Whatever comes next, Ayla, you will not face it as an apprentice. The Hollow will keep its lanterns lit."},
	"ending_water": {"char": "sera", "expr": "happy", "line": "Every name is written down now. The water is still, and I think it has finally stopped hurting."},
	"ending_fire": {"char": "ashe", "expr": "happy", "line": "The forge sings again. A hundred small fires, and every one of them yours."},
	"ending_wind": {"char": "pip", "expr": "surprised", "line": "You found the wind! I always knew there was one more secret behind the sky. Where do we go first?"},
}

func ending_cine(id: String) -> Dictionary:
	var e: Dictionary = endings.get(id, {})
	if e.is_empty():
		return {}
	var c: Dictionary = ENDING_CINE.get(id, {})
	var lines: Array = ending_epilogue(id).duplicate()
	if c.has("line"):
		lines.append(str(c["line"]))
	var title := str(e.get("title", id))
	if id == ENDING_SECRET:
		title += "  -  Secret Ending"
	return {
		"chapter": title, "char": str(c.get("char", "")),
		"expr": str(c.get("expr", "happy")), "accent": color_of(int(e.get("accent", 0xffffff))),
		"lines": lines,
	}

func ending_option_label(id: String) -> String:
	var e: Dictionary = endings.get(id, {})
	return str(e.get("title", id))

func seals_solved() -> int:
	var n := 0
	for k in Timeline.events_map().keys():
		if str(k).begins_with("seal_solved_"):
			n += 1
	return n

# The secret ending (The Unbound Gale) asks for an open road: the wish for the road,
# every seal remembered and every promise in the Hollow kept.
func secret_requirements() -> Dictionary:
	return {
		"wish": Timeline.get_choice("well_wish") == "wind",
		"seals": seals_solved() >= 3,
		"quests": all_quests_done(),
	}

func secret_unlocked() -> bool:
	var r := secret_requirements()
	return bool(r["wish"]) and bool(r["seals"]) and bool(r["quests"])

# Endings offered at the Wellheart Altar: the three main endings always, the secret
# ending only when its conditions are met.
func ending_options() -> Array:
	var out: Array = []
	for id in ending_ids:
		if id == ENDING_SECRET and not secret_unlocked():
			continue
		out.append([id, ending_option_label(id)])
	return out

func ending_epilogue(id: String) -> Array:
	var e: Dictionary = endings.get(id, {})
	var wish := Timeline.get_choice("well_wish")
	var stance := Timeline.get_choice("vane_stance")
	var lines: Array = []
	match id:
		"ending_earth":
			lines = ["Ayla lays her hand on the Wellheart and thinks of the Hollow. The Earth Well answers: roots climb the temple stair and carry warm green light to the village green.", "Orsolo Vane sets down his grey cloak. \"I wanted to bring her back,\" he says. \"The wells do not bargain with grief, Magister,\" Ayla answers. \"They only ask us to keep what we still have.\"", "In Lumen Hollow the gardens open into full leaf. Elder Maren lights the first lantern of a long, quiet season."]
		"ending_water":
			lines = ["Ayla thinks of the drowned city and of every name Sera wrote down. The Water Well answers: a slow, clear tide rises in the temple pools and carries the sound of rain.", "Vane weeps where he stands. \"You speak her name like you knew her,\" he says. \"I never did,\" Ayla says. \"I only know what it is to miss someone.\"", "The Sunken Ruins lie still at last, rain on the old gate. Somewhere, a name is spoken and remembered."]
		"ending_fire":
			lines = ["Ayla thinks of every road she walked with her shoulders squared. The Fire Well answers: a bright ember leaps from the altar and burns a clean gold through the temple hall.", "\"Steel or no steel, you came,\" Vane says. \"You did not let your grief do your fighting for you. I could not say the same.\"", "Ashe's forge roars warm again, and the Training Yard hangs new banners that catch the light like sparks."]
		_: # ending_wind - the secret ending
			lines = ["Ayla does not ask the Well for anything. She only thinks of the open road and the promise she kept to every soul in the Hollow. The Wind Well answers: the four seals of the temple turn at once, and a green gale lifts the roof of the sky.", "\"There is no bargain here,\" she tells Vane. \"Only the road ahead. You can walk it with us or keep standing where you are.\"", "The Veil Gate opens wide onto the cliffs, petals on the eastern road, every shutter in Lumen Hollow thrown open. The wind asks nothing more."]
	# choices change the epilogue (Stage 25)
	if stance == "blade":
		lines.append("Ayla met the Magister with the blade she promised. She kept her guard as steady as her word.")
	elif stance == "words":
		lines.append("She had hoped to reach the father before the magister. On the stair, for one moment, she did.")
	elif stance == "truth":
		lines.append("She showed him what the Wells truly hold. He looked away, but he listened.")
	if wish != "":
		lines.append("The wish she made at the Aether Well is kept: " + str(wishes[wish]["label"]).to_lower() + ".")
	if all_quests_done():
		lines.append("Every promise in the Hollow was kept before the last stair: Maren's call, Tobin's lanterns, Pip's secret, Hask's trial, Sera's pearls and Ashe's embers.")
	lines.append("Timeline recorded for Myravel II: Convergence - " + str(e.get("worldTone", "")) + ".")
	return lines

func ending_world_line(id: String, ending: String) -> String:
	match ending:
		"ending_earth":
			match id:
				"maren": return "The old Well sang again the night the sky opened. The Hollow keeps its lanterns lit - all of them."
				"tobin": return "Roads are safe, skies are clear, and I hear the Hollow has four quiet wells. Best trade in years."
				"pip": return "The roads go on past the sky now! I am drawing the new map in green ink."
				"hask": return "You kept your guard steady, Wellkeeper. I will hold the yard in your name."
				"sera": return "The gate is open and the water is still. I have so much to write down."
				"ashe": return "The forge burns bright, and every lantern in the Hollow is lit from it."
		"ending_water":
			match id:
				"maren": return "Water on the old gate, and rain on the roofs. I slept well for the first time in years."
				"tobin": return "Grey cloak gave up his cloak. His coin still spends, and his story is worth two drinks."
				"pip": return "You spoke her name like you knew her. That is the bravest thing in your whole story."
				"hask": return "You reached the man before the magister. I did not think it could be done."
				"sera": return "Every name is written down now. The Deep remembers, and so do we."
				"ashe": return "Rain on the forge roof. The fire does not mind, and neither do I."
		"ending_fire":
			match id:
				"maren": return "The lanterns burn so bright the whole green looks like noon. You began again, and so did we."
				"tobin": return "Banners! Sparks! I sold every ribbon in stock the night the sky opened."
				"pip": return "The sky was on fire and it was not scary at all! It was like a thousand lanterns."
				"hask": return "Blade to blade and still standing. That is the only lesson this yard ever needed."
				"sera": return "The temple hall burns gold in my notes. I keep reading the page twice."
				"ashe": return "Now the forge sings. A hundred small fires, and every one of them yours."
		_:
			match id:
				"maren": return "The wind came through the Hollow and every shutter opened. You wished for the road, and the road came home."
				"tobin": return "The wind scattered my price list across the green. Worth it. I have never seen the road so open."
				"pip": return "You found the wind! I always knew there was one more secret behind the sky."
				"hask": return "You left the Magister standing with a choice. That is harder than a fight. Well done."
				"sera": return "The seals turned on their own, all three at once. I watched the wind write the rest."
				"ashe": return "Roof is gone, and the forge burns better for the sky. The fire does not ask for walls."
	return ""

func sign_lines(area: String, title: String, base: Array) -> Array:
	var fl: Dictionary = State.data.get("flags", {})
	var b1: bool = fl.get("boss1", false)
	var b2: bool = fl.get("boss2", false)
	var out: Array = []
	match area + "|" + title:
		"village|Notice Board":
			if fl.get("ended", false):
				return ["LANTERN WATCH: ALL WELLS QUIET. The sky road is open and the watch is stood down for good. The Hollow thanks its Wellkeeper.", "FOUND: one very large slime-print behind the Warden's post. Hask still denies everything."]
			if b2 and quest_done("glow"):
				return ["LANTERN WATCH: WELLS QUIET. Both guardians are fallen and the lantern oil is restored. The watch is stood down.", "FOUND: one very large slime-print behind the Warden's post. Hask still denies everything."]
			if b1:
				out = ["LANTERN WATCH: EAST ROAD OPEN. The Gloomroot is cleansed; the Ruins and Caverns roads are clear. " + ("Oil restored - see Tobin." if quest_done("glow") else "Oil is still short. See Tobin."), str(base[1]) if base.size() > 1 else ""]
				return out
		"forest|Old Waystone":
			if b1:
				return ["East: the Sunken Ruins. South: the Cinder Caverns. Both ways are open now; the old roots rest.", "Where thorns once grew, moss and small white flowers have taken hold."]
		"ruins|The Sealed Gate":
			if fl.get("veilgate_open", false):
				return ["The Veil Gate stands open. Cold air and the smell of rain drift down the stair from the sky.", "Spiral scratches mar the keystone - and below them, fresh marks where a Wellkeeper's own hand woke the gate."]
			out = base.duplicate()
			if quest_done("pearls"): out.append("The three pearls' song has woken a little light in the keystone. The Veil Order's scratches look newer up close.")
			if b2: out.append("The caverns' guardian is quiet. The water across the gate lies still as glass.")
			if veilgate_ready(): out.append("The keystone glows steady now. Touch the gate to wake it.")
			elif not veilgate_missing().is_empty(): out.append("The seal still needs " + " and ".join(veilgate_missing()) + ".")
			return out
		"caves|Cold Forge":
			var embers := quest_done("embers")
			if b2 and embers:
				return ["An anvil beside a forge pit. The forge is warm again; small orange flames move under the coals.", "Ashe's hammer rings in the next chamber. The caverns are quiet enough to hear it."]
			if embers:
				return ["An anvil beside a forge pit. A small steady fire burns in the pit now.", "Warm to the touch, though the Warden's heat still lingers deeper in the caverns."]
			if b2:
				return ["An anvil beside a pit of grey coals. The Warden's fall has cooled the caverns, but no flame burns here yet.", "Ashe is waiting for Emberstones to rekindle it."]
		"tidewatch|Tidewatch Salvage Board":
			out = base.duplicate()
			if fl.get("tide_heart", false): out.append("Fresh chalk: BEACON RELIT - thank you, Wellkeeper. Families are returning.")
			else: out.append("Fresh chalk: Drowned Bell still tolling. No ferry from Saltmere until the water is quiet.")
			return out
		"bell_deeps|Drowned Belfry":
			if fl.get("tide_heart", false):
				return ["The great bell hangs still above the cistern. Its bronze is cold, and the water below lies flat as a mirror.", "The stair back to the Sunken Ruins is quiet. Somewhere above, a beacon burns."]
			out = base.duplicate()
			if fl.get("tidebound_down", false): out.append("The Sentinel's shell lies split and quiet. The stair down is open.")
			else: out.append("A bronze shape guards the stair. Its runes flash when Earth is near.")
			return out
		"saltwind|Low-Tide Marks":
			out = base.duplicate()
			if fl.get("tide_heart", false): out.append("Fresh chalk: TIDE IS QUIET. The vault runes are awake again.")
			else: out.append("Fresh chalk: STAY OUT. The bell is still ringing under the ruins.")
			return out
		"caves|The Gatewatch's Warning":
			out = base.duplicate()
			if fl.get("boss2", false): out.append("A fresh mark in the slate corner: three braziers lit, one siphon broken. Orrin's count is done.")
			elif fl.get("ed_watch_1", false) and fl.get("ed_watch_2", false) and fl.get("ed_watch_3", false): out.append("All three braziers are lit. Orrin watches them with something like relief.")
			elif fl.get("ed_watch_1", false) or fl.get("ed_watch_2", false) or fl.get("ed_watch_3", false): out.append("One of the old watch-braziers burns again. Two still wait for Fire.")
			return out
		"ember_forge|Miners' Board":
			out = base.duplicate()
			if quest_done("embers"): out.append("Fresh chalk: FORGE LIT. Day shift back on the west face. Deep shaft stays sealed.")
			if fl.get("boss2", false): out.append("Fresh chalk: WARDEN QUIET. All faces open. Mind the vent rules.")
			return out
		"emberfall_mine|Miner's Tally":
			out = base.duplicate()
			if fl.get("ed_vent_order", false): out.append("The three pylons glow steady, blue then green then white. The east seal is open.")
			else: out.append("The pylons hum in the east chamber. A wrong touch only wakes them again.")
			return out
		"slag_vault|Old Tally":
			out = base.duplicate()
			if fl.get("ed_tally_lock", false): out.append("The three sockets glow steady, green then blue then white. The vault gate stands open.")
			else: out.append("The sockets hum beside the sealed vault gate. The tally reads: stone, steel, dust.")
			return out
		"ashfall_overlook|Ashfall Overlook":
			out = base.duplicate()
			if fl.get("boss2", false): out.append("Below, the caverns glitter with quiet fire. The rim is still warm, and the Warden's breath is gone from it.")
			return out
	return base

func plaque_lines(area: String, tablet: Dictionary) -> Array:
	var fl: Dictionary = State.data.get("flags", {})
	var out: Array = tablet.get("base", []).duplicate()
	out.append("The stone has been rested at %d times." % int(fl.get("s18_rests", 0)))
	if area == "caves":
		if bool(fl.get("boss2", false)):
			out.append("Fresh cuts below the old line: \"The Warden is quenched. The Fire Well breathes. The gatewatch keeps its count no longer.\"")
		elif quest_done("embers"):
			out.append("A new line, scratched by a traveller: \"The forge burns again. The Warden still wakes below.\"")
	if area == "village":
		var wish: String = str(Timeline.get_choice("well_wish"))
		var st: String = str(Timeline.get_choice("vane_stance"))
		var w := ("a ring of %s light circles the old rim on the Well green" % wish) if wish != "" else "no wish has yet been made at the Well"
		var s := ("the mark you chose: %s" % str(stances.get(st, {}).get("short", st))) if st != "" else "no mark yet for what you will hold to"
		out.append("A newer line, freshly cut: %s; %s." % [w, s])
	return out

# ------------------------------------------------------------------ condition service (Stage 42)
# A string is one flag name, except "quest_<id>" (quest complete) and "all:a,b,c"
# (every flag or quest token true). A dictionary accepts all, any, not, flags,
# quests, choices and items. Existing door "req" strings keep working.
func cond_met(cond) -> bool:
	if cond == null:
		return true
	if cond is String:
		var c := str(cond)
		if c == "":
			return true
		if c.begins_with("all:"):
			for part in c.substr(4).split(",", false):
				if not cond_met(part.strip_edges()):
					return false
			return true
		if c.begins_with("quest_"):
			return quest_done(c.substr(6))
		return bool(State.data.get("flags", {}).get(c, false))
	if cond is Dictionary:
		var d: Dictionary = cond
		if d.has("all"):
			for x in d["all"]:
				if not cond_met(x):
					return false
		if d.has("any"):
			var any_ok := false
			for x in d["any"]:
				if cond_met(x):
					any_ok = true
					break
			if not any_ok:
				return false
		if d.has("not") and cond_met(d["not"]):
			return false
		for f in d.get("flags", []):
			if not bool(State.data.get("flags", {}).get(str(f), false)):
				return false
		for q in d.get("quests", []):
			if not quest_done(str(q)):
				return false
		for k in d.get("choices", {}).keys():
			if str(Timeline.get_choice(str(k))) != str(d["choices"][k]):
				return false
		for k in d.get("items", {}).keys():
			if int(State.data.get("items", {}).get(str(k), 0)) < int(d["items"][k]):
				return false
		return true
	return bool(cond)

# ------------------------------------------------------------------ world map data (Stage 42)
func world_region(id: String) -> Dictionary:
	for r in world_regions:
		if str(r.get("id", "")) == id:
			return r
	return {}

func world_location(id: String) -> Dictionary:
	for l in world_locations:
		if str(l.get("id", "")) == id:
			return l
	return {}

func world_region_name(id: String) -> String:
	return str(world_region(id).get("name", ""))

func world_display_locations() -> Array:
	var out: Array = []
	for l in world_locations:
		if not bool(l.get("hidden", false)):
			out.append(l)
	return out

func world_playable_count() -> int:
	var n := 0
	for l in world_display_locations():
		if bool(l.get("implemented", false)):
			n += 1
	return n

func world_location_req(id: String) -> String:
	var l := world_location(id)
	if bool(l.get("implemented", false)):
		return "" if map_unlocked(id) else map_lock_note(id)
	var req = l.get("req", "")
	if req is Dictionary:
		return str(l.get("deny", "A later chapter opens this place."))
	return str(l.get("deny", ""))

# ------------------------------------------------------------------ misc mapping
func dir_name(angle: float) -> String:
	if abs(cos(angle)) < 0.45:
		return "up" if sin(angle) < 0 else "down"
	return "left" if cos(angle) < 0 else "right"

func color_of(hex: int, a: float = 1.0) -> Color:
	return Color(((hex >> 16) & 0xff) / 255.0, ((hex >> 8) & 0xff) / 255.0, (hex & 0xff) / 255.0, a)

func rgb_str(hex: int) -> String:
	return "#" + ("%06x" % hex)

func calc_stats(g: Dictionary) -> Dictionary:
	var s := {"atk": 0, "def": 0, "hp": 0, "dm": 0, "regen": 0}
	var eq: Dictionary = g.get("eq", {})
	for sl in slots:
		var it: Dictionary = items.get(str(eq.get(sl, "")), {})
		for k in s.keys():
			s[k] += float(it.get(k, 0))
	var base_atk := float(cfg.get("attackDamage", 10))
	# Stage 22 progression: each level adds +4% damage (and +8 max HP in State.max_hp).
	var lvl: int = max(1, int(g.get("lvl", 1)))
	s["lvl"] = lvl
	s["mul"] = (base_atk + s["atk"]) / base_atk * (1.0 + s["dm"]) * (1.0 + 0.04 * float(lvl - 1))
	s["regen"] = 1.0 + s["regen"]
	return s
