class_name PortraitArt
extends RefCounted
## Stage 38: original MYRAVEL character portraits for the cinematic dialogue view.
## Portraits are drawn in vector art at runtime (no external art files), in the same
## visual language as the parchment interface and the sprites of Lumen Hollow.
## Local space: origin at the bottom-centre of the bust, 340 wide x 430 tall
## (x in -170..170, y in -430..0). Multiply by `s` and add `o` to place it.
##
## Supported speakers: Ayla, Elder Maren, Tobin, Pip, Warden Hask, Archivist Sera,
## Ashe the Forgekeeper, Orsolo Vane, The Ashen Warden, and a generic traveller
## portrait for any future NPC name that is not yet in the table.
## Expressions: neutral, happy, sad, angry, surprised, worried, serious.

const EXPRESSIONS := ["neutral", "happy", "sad", "angry", "surprised", "worried", "serious"]

const CHARS := {
	"ayla": {
		"name": "Ayla", "kind": "ayla", "def": "serious",
		"skin": Color(0.96, 0.79, 0.64), "skin2": Color(0.84, 0.64, 0.49), "hair": Color(0.43, 0.26, 0.15), "hair2": Color(0.29, 0.16, 0.09),
		"eye": Color(0.40, 0.25, 0.11), "outfit": Color(0.21, 0.36, 0.63), "outfit2": Color(0.13, 0.24, 0.45),
		"trim": Color(0.91, 0.77, 0.40), "accent": Color(0.80, 0.23, 0.25),
	},
	"maren": {
		"name": "Elder Maren", "kind": "maren", "def": "serious",
		"skin": Color(0.94, 0.81, 0.69), "skin2": Color(0.82, 0.67, 0.55), "hair": Color(0.86, 0.88, 0.94), "hair2": Color(0.64, 0.68, 0.80),
		"eye": Color(0.34, 0.30, 0.46), "outfit": Color(0.47, 0.35, 0.67), "outfit2": Color(0.32, 0.23, 0.48),
		"trim": Color(0.94, 0.88, 0.72), "accent": Color(0.95, 0.80, 0.42),
	},
	"tobin": {
		"name": "Tobin", "kind": "tobin", "def": "happy",
		"skin": Color(0.94, 0.77, 0.59), "skin2": Color(0.82, 0.63, 0.46), "hair": Color(0.40, 0.26, 0.15), "hair2": Color(0.28, 0.17, 0.09),
		"eye": Color(0.31, 0.21, 0.12), "outfit": Color(0.52, 0.34, 0.17), "outfit2": Color(0.36, 0.22, 0.10),
		"trim": Color(0.94, 0.78, 0.38), "accent": Color(0.86, 0.66, 0.30),
	},
	"pip": {
		"name": "Pip", "kind": "pip", "def": "happy",
		"skin": Color(0.97, 0.83, 0.69), "skin2": Color(0.86, 0.68, 0.54), "hair": Color(0.41, 0.27, 0.16), "hair2": Color(0.29, 0.18, 0.10),
		"eye": Color(0.24, 0.42, 0.72), "outfit": Color(0.20, 0.43, 0.77), "outfit2": Color(0.12, 0.29, 0.56),
		"trim": Color(0.88, 0.34, 0.25), "accent": Color(0.95, 0.46, 0.34),
	},
	"hask": {
		"name": "Warden Hask", "kind": "hask", "def": "serious",
		"skin": Color(0.91, 0.75, 0.59), "skin2": Color(0.78, 0.62, 0.47), "hair": Color(0.60, 0.63, 0.69), "hair2": Color(0.42, 0.46, 0.53),
		"eye": Color(0.26, 0.32, 0.45), "outfit": Color(0.42, 0.47, 0.56), "outfit2": Color(0.27, 0.31, 0.39),
		"trim": Color(0.94, 0.78, 0.38), "accent": Color(0.72, 0.78, 0.88),
	},
	"sera": {
		"name": "Archivist Sera", "kind": "sera", "def": "serious",
		"skin": Color(0.93, 0.83, 0.75), "skin2": Color(0.81, 0.70, 0.62), "hair": Color(0.17, 0.15, 0.36), "hair2": Color(0.10, 0.09, 0.24),
		"eye": Color(0.26, 0.31, 0.48), "outfit": Color(0.25, 0.35, 0.68), "outfit2": Color(0.16, 0.23, 0.48),
		"trim": Color(0.94, 0.88, 0.72), "accent": Color(0.95, 0.80, 0.42),
	},
	"ashe": {
		"name": "Ashe the Forgekeeper", "kind": "ashe", "def": "worried",
		"skin": Color(0.91, 0.72, 0.56), "skin2": Color(0.79, 0.59, 0.44), "hair": Color(0.54, 0.23, 0.14), "hair2": Color(0.38, 0.15, 0.09),
		"eye": Color(0.62, 0.36, 0.12), "outfit": Color(0.63, 0.27, 0.17), "outfit2": Color(0.44, 0.17, 0.11),
		"trim": Color(0.96, 0.72, 0.30), "accent": Color(1.0, 0.56, 0.20),
	},
	"vane": {
		"name": "Orsolo Vane", "kind": "vane", "def": "serious",
		"skin": Color(0.87, 0.83, 0.85), "skin2": Color(0.72, 0.67, 0.72), "hair": Color(0.17, 0.15, 0.22), "hair2": Color(0.09, 0.08, 0.14),
		"eye": Color(0.63, 0.36, 0.85), "outfit": Color(0.26, 0.27, 0.35), "outfit2": Color(0.15, 0.16, 0.23),
		"trim": Color(0.72, 0.56, 0.96), "accent": Color(0.62, 0.40, 0.92),
	},
	"warden": {
		"name": "The Ashen Warden", "kind": "warden", "def": "angry",
		"skin": Color(0.44, 0.42, 0.47), "skin2": Color(0.30, 0.29, 0.34), "hair": Color(0.36, 0.34, 0.40), "hair2": Color(0.20, 0.19, 0.24),
		"eye": Color(1.0, 0.58, 0.22), "outfit": Color(0.32, 0.30, 0.36), "outfit2": Color(0.20, 0.19, 0.25),
		"trim": Color(0.95, 0.60, 0.26), "accent": Color(1.0, 0.54, 0.20),
	},
	"traveller": {
		"name": "Traveller", "kind": "traveller", "def": "neutral",
		"skin": Color(0.92, 0.78, 0.64), "skin2": Color(0.79, 0.64, 0.51), "hair": Color(0.36, 0.27, 0.19), "hair2": Color(0.24, 0.17, 0.11),
		"eye": Color(0.30, 0.24, 0.18), "outfit": Color(0.36, 0.40, 0.30), "outfit2": Color(0.24, 0.27, 0.20),
		"trim": Color(0.86, 0.74, 0.44), "accent": Color(0.80, 0.62, 0.32),
	},
	"bram_tidewatch": {
		"name": "Bram Tidewatch", "kind": "bram", "def": "serious",
		"skin": Color(0.85, 0.65, 0.49), "skin2": Color(0.72, 0.53, 0.39), "hair": Color(0.78, 0.80, 0.83), "hair2": Color(0.58, 0.60, 0.64),
		"eye": Color(0.24, 0.32, 0.34), "outfit": Color(0.23, 0.48, 0.41), "outfit2": Color(0.14, 0.32, 0.27),
		"trim": Color(0.85, 0.69, 0.38), "accent": Color(0.76, 0.60, 0.32),
	},
	"dockmaster_fen": {
		"name": "Dockmaster Fen", "kind": "fen", "def": "neutral",
		"skin": Color(0.78, 0.59, 0.44), "skin2": Color(0.65, 0.47, 0.34), "hair": Color(0.48, 0.42, 0.35), "hair2": Color(0.32, 0.27, 0.22),
		"eye": Color(0.22, 0.28, 0.30), "outfit": Color(0.42, 0.29, 0.20), "outfit2": Color(0.28, 0.19, 0.13),
		"trim": Color(0.18, 0.40, 0.45), "accent": Color(0.24, 0.46, 0.52),
	},
	"nia": {
		"name": "Nia", "kind": "nia", "def": "happy",
		"skin": Color(0.91, 0.71, 0.55), "skin2": Color(0.79, 0.59, 0.44), "hair": Color(0.23, 0.16, 0.13), "hair2": Color(0.14, 0.09, 0.07),
		"eye": Color(0.20, 0.34, 0.38), "outfit": Color(0.88, 0.42, 0.33), "outfit2": Color(0.68, 0.28, 0.21),
		"trim": Color(0.94, 0.90, 0.82), "accent": Color(0.94, 0.78, 0.29),
	},
	"gatewatch_orrin": {
		"name": "Gatewatch Orrin", "kind": "orrin", "def": "serious",
		"skin": Color(0.80, 0.62, 0.49), "skin2": Color(0.66, 0.49, 0.37), "hair": Color(0.66, 0.64, 0.66), "hair2": Color(0.46, 0.44, 0.48),
		"eye": Color(0.62, 0.36, 0.14), "outfit": Color(0.30, 0.27, 0.30), "outfit2": Color(0.18, 0.16, 0.19),
		"trim": Color(0.78, 0.58, 0.30), "accent": Color(0.95, 0.60, 0.26),
	},
	"foreman_dalk": {
		"name": "Foreman Dalk", "kind": "dalk", "def": "serious",
		"skin": Color(0.88, 0.68, 0.52), "skin2": Color(0.74, 0.54, 0.40), "hair": Color(0.30, 0.20, 0.15), "hair2": Color(0.18, 0.11, 0.08),
		"eye": Color(0.34, 0.26, 0.16), "outfit": Color(0.52, 0.30, 0.18), "outfit2": Color(0.36, 0.19, 0.11),
		"trim": Color(0.92, 0.70, 0.32), "accent": Color(0.95, 0.56, 0.24),
	},
	"rilla": {
		"name": "Rilla", "kind": "rilla", "def": "neutral",
		"skin": Color(0.93, 0.76, 0.60), "skin2": Color(0.80, 0.62, 0.47), "hair": Color(0.44, 0.22, 0.14), "hair2": Color(0.30, 0.13, 0.08),
		"eye": Color(0.24, 0.36, 0.34), "outfit": Color(0.34, 0.40, 0.34), "outfit2": Color(0.22, 0.27, 0.22),
		"trim": Color(0.90, 0.74, 0.36), "accent": Color(0.88, 0.62, 0.28),
	},
	"captain_orla": {"name": "Captain Orla", "kind": "traveller", "def": "serious", "skin": Color(0.86, 0.66, 0.50), "skin2": Color(0.73, 0.54, 0.39), "hair": Color(0.46, 0.34, 0.24), "hair2": Color(0.30, 0.22, 0.16), "eye": Color(0.22, 0.30, 0.34), "outfit": Color(0.24, 0.34, 0.52), "outfit2": Color(0.16, 0.22, 0.36), "trim": Color(0.82, 0.70, 0.40), "accent": Color(0.70, 0.56, 0.30)},
	"mira_vell": {"name": "Mira Vell", "kind": "traveller", "def": "happy", "skin": Color(0.92, 0.74, 0.58), "skin2": Color(0.79, 0.61, 0.46), "hair": Color(0.52, 0.30, 0.18), "hair2": Color(0.36, 0.20, 0.12), "eye": Color(0.26, 0.34, 0.30), "outfit": Color(0.46, 0.30, 0.40), "outfit2": Color(0.30, 0.19, 0.26), "trim": Color(0.88, 0.72, 0.42), "accent": Color(0.80, 0.52, 0.34)},
	"brannoch": {"name": "Brannoch", "kind": "traveller", "def": "neutral", "skin": Color(0.84, 0.64, 0.48), "skin2": Color(0.71, 0.52, 0.38), "hair": Color(0.30, 0.20, 0.14), "hair2": Color(0.20, 0.13, 0.09), "eye": Color(0.30, 0.22, 0.16), "outfit": Color(0.40, 0.26, 0.18), "outfit2": Color(0.26, 0.17, 0.11), "trim": Color(0.90, 0.70, 0.34), "accent": Color(0.86, 0.56, 0.24)},
	"little_pell": {"name": "Little Pell", "kind": "traveller", "def": "happy", "skin": Color(0.97, 0.82, 0.68), "skin2": Color(0.85, 0.68, 0.54), "hair": Color(0.40, 0.26, 0.16), "hair2": Color(0.28, 0.17, 0.10), "eye": Color(0.24, 0.40, 0.68), "outfit": Color(0.30, 0.52, 0.72), "outfit2": Color(0.19, 0.35, 0.50), "trim": Color(0.90, 0.40, 0.30), "accent": Color(0.94, 0.50, 0.36)},
	"farmer_odo": {"name": "Farmer Odo", "kind": "traveller", "def": "neutral", "skin": Color(0.80, 0.62, 0.47), "skin2": Color(0.67, 0.50, 0.37), "hair": Color(0.56, 0.42, 0.28), "hair2": Color(0.38, 0.28, 0.19), "eye": Color(0.24, 0.30, 0.22), "outfit": Color(0.44, 0.36, 0.24), "outfit2": Color(0.29, 0.24, 0.16), "trim": Color(0.82, 0.68, 0.38), "accent": Color(0.72, 0.56, 0.30)},
	"netmender_sila": {"name": "Netmender Sila", "kind": "traveller", "def": "neutral", "skin": Color(0.82, 0.64, 0.49), "skin2": Color(0.69, 0.52, 0.39), "hair": Color(0.60, 0.52, 0.42), "hair2": Color(0.42, 0.36, 0.28), "eye": Color(0.22, 0.30, 0.34), "outfit": Color(0.34, 0.46, 0.40), "outfit2": Color(0.22, 0.30, 0.26), "trim": Color(0.80, 0.70, 0.40), "accent": Color(0.66, 0.56, 0.32)},
	"broker_jessa": {"name": "Broker Jessa", "kind": "traveller", "def": "happy", "skin": Color(0.90, 0.72, 0.56), "skin2": Color(0.77, 0.59, 0.44), "hair": Color(0.24, 0.16, 0.14), "hair2": Color(0.15, 0.10, 0.08), "eye": Color(0.26, 0.32, 0.38), "outfit": Color(0.38, 0.30, 0.46), "outfit2": Color(0.25, 0.19, 0.30), "trim": Color(0.88, 0.74, 0.42), "accent": Color(0.78, 0.56, 0.34)},
	"hunter_rook": {"name": "Hunter Rook", "kind": "traveller", "def": "serious", "skin": Color(0.78, 0.60, 0.46), "skin2": Color(0.65, 0.48, 0.36), "hair": Color(0.18, 0.14, 0.12), "hair2": Color(0.11, 0.08, 0.07), "eye": Color(0.20, 0.26, 0.30), "outfit": Color(0.26, 0.34, 0.30), "outfit2": Color(0.17, 0.22, 0.20), "trim": Color(0.80, 0.68, 0.40), "accent": Color(0.68, 0.52, 0.30)},
	"keeper_maelin": {"name": "Keeper Maelin", "kind": "traveller", "def": "serious", "skin": Color(0.88, 0.72, 0.58), "skin2": Color(0.75, 0.59, 0.46), "hair": Color(0.72, 0.70, 0.66), "hair2": Color(0.52, 0.50, 0.46), "eye": Color(0.24, 0.32, 0.38), "outfit": Color(0.28, 0.40, 0.48), "outfit2": Color(0.18, 0.26, 0.32), "trim": Color(0.84, 0.76, 0.44), "accent": Color(0.64, 0.56, 0.34)},
	"weaver_ysra": {"name": "Weaver Ysra", "kind": "traveller", "def": "neutral", "skin": Color(0.90, 0.74, 0.58), "skin2": Color(0.77, 0.61, 0.46), "hair": Color(0.44, 0.26, 0.18), "hair2": Color(0.30, 0.17, 0.12), "eye": Color(0.26, 0.30, 0.34), "outfit": Color(0.42, 0.34, 0.48), "outfit2": Color(0.28, 0.22, 0.32), "trim": Color(0.88, 0.72, 0.42), "accent": Color(0.76, 0.54, 0.34)},
	"drummer_halden": {"name": "Drummer Halden", "kind": "traveller", "def": "happy", "skin": Color(0.84, 0.66, 0.50), "skin2": Color(0.71, 0.54, 0.39), "hair": Color(0.36, 0.24, 0.16), "hair2": Color(0.24, 0.16, 0.10), "eye": Color(0.22, 0.28, 0.30), "outfit": Color(0.40, 0.30, 0.24), "outfit2": Color(0.26, 0.20, 0.16), "trim": Color(0.84, 0.68, 0.40), "accent": Color(0.74, 0.56, 0.30)},
	"elder_nyx": {"name": "Elder Nyx", "kind": "traveller", "def": "serious", "skin": Color(0.74, 0.58, 0.45), "skin2": Color(0.61, 0.46, 0.35), "hair": Color(0.84, 0.84, 0.86), "hair2": Color(0.62, 0.62, 0.64), "eye": Color(0.20, 0.26, 0.30), "outfit": Color(0.30, 0.34, 0.40), "outfit2": Color(0.20, 0.22, 0.27), "trim": Color(0.80, 0.72, 0.42), "accent": Color(0.66, 0.56, 0.34)},
	"wren": {"name": "Wren", "kind": "traveller", "def": "happy", "skin": Color(0.94, 0.76, 0.60), "skin2": Color(0.81, 0.63, 0.48), "hair": Color(0.20, 0.14, 0.12), "hair2": Color(0.12, 0.08, 0.07), "eye": Color(0.24, 0.40, 0.68), "outfit": Color(0.50, 0.36, 0.26), "outfit2": Color(0.34, 0.24, 0.17), "trim": Color(0.86, 0.70, 0.40), "accent": Color(0.78, 0.58, 0.32)},
	"archivist_thal": {"name": "Archivist Thal", "kind": "traveller", "def": "serious", "skin": Color(0.86, 0.70, 0.54), "skin2": Color(0.73, 0.57, 0.43), "hair": Color(0.30, 0.22, 0.18), "hair2": Color(0.20, 0.14, 0.11), "eye": Color(0.22, 0.28, 0.36), "outfit": Color(0.24, 0.30, 0.46), "outfit2": Color(0.16, 0.20, 0.30), "trim": Color(0.84, 0.74, 0.42), "accent": Color(0.68, 0.56, 0.34)},
	"chancellor_vessa": {"name": "Chancellor Vessa", "kind": "traveller", "def": "serious", "skin": Color(0.88, 0.72, 0.56), "skin2": Color(0.75, 0.59, 0.44), "hair": Color(0.52, 0.40, 0.30), "hair2": Color(0.36, 0.27, 0.20), "eye": Color(0.24, 0.30, 0.36), "outfit": Color(0.32, 0.36, 0.46), "outfit2": Color(0.21, 0.24, 0.30), "trim": Color(0.86, 0.74, 0.42), "accent": Color(0.74, 0.60, 0.34)},
}

const EXPR := {
	"neutral": {"mode": "open", "brow_in": 0.0, "brow_out": 0.0, "mouth": "smile", "blush": false, "tear": false, "sweat": false, "spark": false},
	"happy": {"mode": "arc", "brow_in": -0.15, "brow_out": -0.15, "mouth": "grin", "blush": true, "tear": false, "sweat": false, "spark": true},
	"sad": {"mode": "half", "brow_in": -0.85, "brow_out": 0.25, "mouth": "frown", "blush": false, "tear": true, "sweat": false, "spark": false},
	"angry": {"mode": "narrow", "brow_in": 0.95, "brow_out": -0.30, "mouth": "snarl", "blush": false, "tear": false, "sweat": false, "spark": false, "vein": true},
	"surprised": {"mode": "wide", "brow_in": -0.75, "brow_out": -0.60, "mouth": "o", "blush": false, "tear": false, "sweat": false, "spark": false},
	"worried": {"mode": "open", "brow_in": -0.75, "brow_out": 0.15, "mouth": "wavy", "blush": false, "tear": false, "sweat": true, "spark": false},
	"serious": {"mode": "open", "brow_in": 0.35, "brow_out": -0.10, "mouth": "line", "blush": false, "tear": false, "sweat": false, "spark": false},
}

const HAPPY_WORDS := ["marvelous", "thank you", "you're the bravest", "brave", "bright as noon", "welcome", "wonderful", "glad", "warm again", "paid in full", "take this", "here, a little", "well done", "splendid", "good news", "best prices", "the bravest"]
const SAD_WORDS := ["lost a daughter", "lost", "drowned", "gone cold", "sorry", "farewell", "goodbye", "weeps", "grief", "farewell", "it only takes", "sinks to one knee", "far too long", "never left", "miss her"]
const WORRIED_WORDS := ["scared", "afraid", "gone dark", "rotting", "twisted", "draining", "dimming", "flicker", "fading", "danger", "careful", "mind the", "warning", "it sleeps", "too scared", "will not open", "went cold", "drained", "no stroll"]
const ANGRY_WORDS := ["fools", "dare", "hate", "destroy", "swore", "curse", "furious", "give her back", "i only wanted", "steel to steel", "spiral eye", "veil order means", "magister"]
const SURPRISED_WORDS := ["?!", "what?", "you found", "you carry", "the earthheart", "impossible", "really?", "you did it"]

static func expressions() -> Array:
	return EXPRESSIONS.duplicate()

static func default_expr(char_id: String) -> String:
	return str(CHARS.get(char_id, {}).get("def", "neutral"))

static func display_name(char_id: String) -> String:
	return str(CHARS.get(char_id, {}).get("name", char_id.capitalize()))

# Maps a dialogue title or speaker name to a portrait id. Returns "" for narration
# and for places or objects that have no character portrait.
static func char_for_title(title: String) -> String:
	var t := title.strip_edges().to_lower()
	if t == "":
		return ""
	if t.contains("prologue") or t.begins_with("chapter"):
		return ""
	if t.contains("maren") or t.contains("elder"):
		return "maren"
	if t.contains("tobin") or t.contains("peddler"):
		return "tobin"
	if t.contains("pip"):
		return "pip"
	if t.contains("ashen warden"):
		return "warden"
	if t.contains("hask") or t.contains("warden hask"):
		return "hask"
	if t.contains("sera") or t.contains("archivist"):
		return "sera"
	if t.contains("ashe") or t.contains("forgekeeper"):
		return "ashe"
	if t.contains("bram"):
		return "bram_tidewatch"
	if t.contains("dockmaster") or t.contains("fen"):
		return "dockmaster_fen"
	if t.contains("nia"):
		return "nia"
	if t.contains("orrin") or t.contains("gatewatch"):
		return "gatewatch_orrin"
	if t.contains("dalk") or t.contains("foreman"):
		return "foreman_dalk"
	if t.contains("rilla"):
		return "rilla"
	if t.contains("orsolo") or t.contains("vane") or t.contains("magister"):
		return "vane"
	if t.contains("ayla"):
		return "ayla"
	if t.contains("orla") or t.contains("captain"):
		return "captain_orla"
	if t.contains("mira"):
		return "mira_vell"
	if t.contains("brannoch"):
		return "brannoch"
	if t.contains("pell"):
		return "little_pell"
	if t.contains("odo"):
		return "farmer_odo"
	if t.contains("sila"):
		return "netmender_sila"
	if t.contains("jessa"):
		return "broker_jessa"
	if t.contains("rook"):
		return "hunter_rook"
	if t.contains("maelin"):
		return "keeper_maelin"
	if t.contains("ysra"):
		return "weaver_ysra"
	if t.contains("halden"):
		return "drummer_halden"
	if t.contains("nyx"):
		return "elder_nyx"
	if t.contains("wren"):
		return "wren"
	if t.contains("thal"):
		return "archivist_thal"
	if t.contains("vessa"):
		return "chancellor_vessa"
	return ""

static func _has_any(t: String, words: Array) -> bool:
	for w in words:
		if t.contains(str(w)):
			return true
	return false

# Picks a fitting expression from the spoken text when a dialogue event does not
# name one explicitly.
static func expr_from_text(char_id: String, text: String) -> String:
	var t := text.to_lower()
	if _has_any(t, SURPRISED_WORDS):
		return "surprised"
	if _has_any(t, ANGRY_WORDS):
		return "angry"
	if _has_any(t, SAD_WORDS):
		return "sad"
	if _has_any(t, WORRIED_WORDS):
		return "worried"
	if _has_any(t, HAPPY_WORDS):
		return "happy"
	return default_expr(char_id)

static func resolve_expr(requested: String) -> String:
	return requested if requested in EXPRESSIONS else "neutral"

# ------------------------------------------------------------------ paint helpers
static func _pt(o: Vector2, s: float, x: float, y: float) -> Vector2:
	return o + Vector2(x, y) * s

static func _poly(ci: CanvasItem, o: Vector2, s: float, pts: Array, col: Color) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		var v: Vector2 = p
		arr.append(o + v * s)
	ci.draw_colored_polygon(arr, col)

static func _ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, n: int = 22) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, col)

static func _shade(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f + (f - 1.0) * 0.05, 0.0, 1.0), clampf(c.g * f + (f - 1.0) * 0.05, 0.0, 1.0), clampf(c.b * f + (f - 1.0) * 0.05, 0.0, 1.0), c.a)

# ------------------------------------------------------------------ main entry
static func draw_bust(ci: CanvasItem, o: Vector2, s: float, char_id: String, expr: String, accent: Color = Color(0, 0, 0, 0)) -> void:
	var cid: String = char_id if CHARS.has(char_id) else "traveller"
	var c: Dictionary = CHARS[cid]
	var kind := str(c["kind"])
	var skin: Color = c["skin"]
	var skin2: Color = c["skin2"]
	var hair: Color = c["hair"]
	var hair2: Color = c["hair2"]
	var outfit: Color = c["outfit"]
	var outfit2: Color = c["outfit2"]
	var trim: Color = c["trim"]
	var accent_c: Color = c["accent"] if accent.a <= 0.0 else accent
	var ex: String = resolve_expr(expr)
	var e: Dictionary = EXPR[ex]
	var eye_c: Color = c["eye"]

	# soft back glow (ending colour if given, else the character accent)
	var glow: Color = accent_c if accent.a > 0.0 else trim
	ci.draw_circle(_pt(o, s, 0.0, -270.0), 176.0 * s, Color(glow.r, glow.g, glow.b, 0.10))
	ci.draw_circle(_pt(o, s, 0.0, -270.0), 132.0 * s, Color(glow.r, glow.g, glow.b, 0.08))

	# hair / hood behind the head
	match kind:
		"ayla":
			ci.draw_circle(_pt(o, s, 0.0, -304.0), 88.0 * s, hair2)
			_poly(ci, o, s, [Vector2(-92, -300), Vector2(-124, -220), Vector2(-132, -150), Vector2(-96, -150), Vector2(-78, -230), Vector2(-66, -290)], hair2)
		"maren":
			ci.draw_circle(_pt(o, s, 0.0, -312.0), 94.0 * s, hair2)
			_poly(ci, o, s, [Vector2(-96, -300), Vector2(-126, -226), Vector2(-118, -176), Vector2(-84, -176), Vector2(-72, -244), Vector2(-66, -290)], hair2)
			_poly(ci, o, s, [Vector2(96, -300), Vector2(126, -226), Vector2(118, -176), Vector2(84, -176), Vector2(72, -244), Vector2(66, -290)], hair2)
		"ashe":
			ci.draw_circle(_pt(o, s, 0.0, -312.0), 90.0 * s, hair2)
			ci.draw_circle(_pt(o, s, 0.0, -398.0), 36.0 * s, hair2)
			_poly(ci, o, s, [Vector2(-92, -300), Vector2(-104, -206), Vector2(-80, -196), Vector2(-70, -262)], hair2)
		"sera":
			ci.draw_circle(_pt(o, s, 0.0, -300.0), 104.0 * s, outfit2)
			_poly(ci, o, s, [Vector2(-104, -296), Vector2(-134, -150), Vector2(-96, -110), Vector2(-70, -200)], outfit2)
		"vane":
			ci.draw_circle(_pt(o, s, 0.0, -304.0), 86.0 * s, hair2)
		"pip":
			_poly(ci, o, s, [Vector2(-110, -300), Vector2(-136, -396), Vector2(-62, -344), Vector2(-20, -366), Vector2(20, -366), Vector2(62, -344), Vector2(136, -396), Vector2(110, -300), Vector2(70, -262), Vector2(-70, -262)], outfit2)
		"bram":
			# short grey hair and the raised collar of a sea-captain's coat
			ci.draw_circle(_pt(o, s, 0.0, -302.0), 86.0 * s, hair2)
			_poly(ci, o, s, [Vector2(-156, -8), Vector2(-140, -58), Vector2(-96, -92), Vector2(-70, -70), Vector2(-86, -26), Vector2(-104, -4)], outfit2)
			_poly(ci, o, s, [Vector2(156, -8), Vector2(140, -58), Vector2(96, -92), Vector2(70, -70), Vector2(86, -26), Vector2(104, -4)], outfit2)
		"fen":
			# cropped grey-brown hair and a coiled dock rope behind the shoulder
			ci.draw_circle(_pt(o, s, 0.0, -304.0), 84.0 * s, hair2)
			ci.draw_arc(_pt(o, s, 126.0, -88.0), 42.0 * s, 0.0, TAU, 24, Color(0.66, 0.54, 0.34), 11.0 * s, true)
			ci.draw_arc(_pt(o, s, 126.0, -88.0), 28.0 * s, 0.0, TAU, 20, Color(0.52, 0.42, 0.26), 8.0 * s, true)
		"nia":
			# dark hair with a high, wind-swept ponytail behind the head
			ci.draw_circle(_pt(o, s, 0.0, -300.0), 88.0 * s, hair2)
			_poly(ci, o, s, [Vector2(58, -366), Vector2(122, -404), Vector2(164, -352), Vector2(146, -274), Vector2(112, -238), Vector2(118, -306), Vector2(98, -352)], hair2)
			_poly(ci, o, s, [Vector2(70, -356), Vector2(122, -390), Vector2(152, -344), Vector2(132, -292), Vector2(116, -332)], hair)
		"traveller":
			ci.draw_circle(_pt(o, s, 0.0, -296.0), 106.0 * s, outfit2)
			_poly(ci, o, s, [Vector2(-106, -290), Vector2(-140, -130), Vector2(-90, -96), Vector2(-66, -190)], outfit2)
			_poly(ci, o, s, [Vector2(106, -290), Vector2(140, -130), Vector2(90, -96), Vector2(66, -190)], outfit2)
		_:
			ci.draw_circle(_pt(o, s, 0.0, -304.0), 88.0 * s, Color(hair.r * 0.75, hair.g * 0.75, hair.b * 0.75, 1.0))

	# shoulders and robe
	_poly(ci, o, s, [Vector2(-176, 0), Vector2(-162, -92), Vector2(-110, -158), Vector2(-40, -186), Vector2(40, -186), Vector2(110, -158), Vector2(162, -92), Vector2(176, 0)], outfit)
	_poly(ci, o, s, [Vector2(-176, 0), Vector2(-166, -70), Vector2(-120, -130), Vector2(-96, -110), Vector2(-104, -40), Vector2(-112, 0)], outfit2)
	_poly(ci, o, s, [Vector2(176, 0), Vector2(166, -70), Vector2(120, -130), Vector2(96, -110), Vector2(104, -40), Vector2(112, 0)], outfit2)
	# collar shadow and trims
	_poly(ci, o, s, [Vector2(-40, -186), Vector2(0, -150), Vector2(40, -186), Vector2(22, -196), Vector2(0, -170), Vector2(-22, -196)], outfit2)
	ci.draw_line(_pt(o, s, -142, -74), _pt(o, s, -104, -158), trim, 7.0 * s, true)
	ci.draw_line(_pt(o, s, 142, -74), _pt(o, s, 104, -158), trim, 7.0 * s, true)
	ci.draw_line(_pt(o, s, -142, -74), _pt(o, s, -118, 0), Color(trim.r, trim.g, trim.b, 0.55), 4.0 * s, true)
	ci.draw_line(_pt(o, s, 142, -74), _pt(o, s, 118, 0), Color(trim.r, trim.g, trim.b, 0.55), 4.0 * s, true)

	# kind-specific clothing details
	match kind:
		"ayla":
			# blue scarf + gold clasp
			_poly(ci, o, s, [Vector2(-66, -170), Vector2(0, -138), Vector2(66, -170), Vector2(58, -128), Vector2(0, -104), Vector2(-58, -128)], Color(0.30, 0.56, 0.86))
			ci.draw_line(_pt(o, s, -52, -152), _pt(o, s, 0, -122), Color(0.62, 0.80, 0.96, 0.8), 4.0 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -126.0), 11.0 * s, trim)
			ci.draw_circle(_pt(o, s, 0.0, -126.0), 5.5 * s, Color(0.30, 0.56, 0.86))
		"maren":
			# cream shawl with a gold lantern brooch
			_poly(ci, o, s, [Vector2(-74, -172), Vector2(0, -132), Vector2(74, -172), Vector2(64, -116), Vector2(0, -88), Vector2(-64, -116)], trim)
			ci.draw_line(_pt(o, s, -64, -116), _pt(o, s, 0, -92), Color(0.72, 0.62, 0.44, 0.8), 3.5 * s, true)
			ci.draw_line(_pt(o, s, 64, -116), _pt(o, s, 0, -92), Color(0.72, 0.62, 0.44, 0.8), 3.5 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -120.0), 13.0 * s, Color(0.70, 0.52, 0.18))
			ci.draw_circle(_pt(o, s, 0.0, -120.0), 9.5 * s, Color(0.99, 0.84, 0.42))
			ci.draw_circle(_pt(o, s, 0.0, -120.0), 4.0 * s, Color(1.0, 0.97, 0.82))
		"tobin":
			_poly(ci, o, s, [Vector2(-36, -172), Vector2(0, -132), Vector2(36, -172), Vector2(26, -100), Vector2(0, -86), Vector2(-26, -100)], trim)
			for i in 3:
				ci.draw_circle(_pt(o, s, 0.0, -108.0 - float(i) * 26.0), 6.0 * s, Color(0.96, 0.82, 0.44))
		"pip":
			# big red scarf and a small satchel strap
			_poly(ci, o, s, [Vector2(-76, -168), Vector2(0, -132), Vector2(76, -168), Vector2(70, -116), Vector2(0, -92), Vector2(-70, -116)], trim)
			_poly(ci, o, s, [Vector2(40, -132), Vector2(72, -118), Vector2(80, -64), Vector2(54, -76)], Color(0.74, 0.26, 0.20))
			ci.draw_line(_pt(o, s, -98, -60), _pt(o, s, 88, -8), Color(0.62, 0.42, 0.22), 9.0 * s, true)
			ci.draw_circle(_pt(o, s, -26.0, -96.0), 8.5 * s, trim)
		"hask":
			# steel pauldrons with gold buckles
			_poly(ci, o, s, [Vector2(-172, -34), Vector2(-152, -106), Vector2(-96, -150), Vector2(-78, -104), Vector2(-96, -60), Vector2(-120, -18)], Color(0.62, 0.67, 0.76))
			_poly(ci, o, s, [Vector2(172, -34), Vector2(152, -106), Vector2(96, -150), Vector2(78, -104), Vector2(96, -60), Vector2(120, -18)], Color(0.62, 0.67, 0.76))
			ci.draw_line(_pt(o, s, -148, -90), _pt(o, s, -100, -132), trim, 6.0 * s, true)
			ci.draw_line(_pt(o, s, 148, -90), _pt(o, s, 100, -132), trim, 6.0 * s, true)
			ci.draw_line(_pt(o, s, 0, -150), _pt(o, s, 0, -20), Color(0.24, 0.28, 0.36), 8.0 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -92.0), 10.0 * s, trim)
		"sera":
			# cream stole and a book corner
			_poly(ci, o, s, [Vector2(-34, -176), Vector2(34, -176), Vector2(24, -30), Vector2(-24, -30)], trim)
			ci.draw_line(_pt(o, s, 0, -160), _pt(o, s, 0, -46), Color(0.62, 0.52, 0.36, 0.6), 3.0 * s, true)
			ci.draw_rect(Rect2(_pt(o, s, 76, -86), Vector2(66, 82) * s), Color(0.42, 0.26, 0.16))
			ci.draw_rect(Rect2(_pt(o, s, 82, -80), Vector2(54, 68) * s), Color(0.93, 0.86, 0.70))
			ci.draw_line(_pt(o, s, 88, -62), _pt(o, s, 130, -62), Color(0.52, 0.42, 0.28, 0.7), 3.0 * s, true)
			ci.draw_line(_pt(o, s, 88, -46), _pt(o, s, 126, -46), Color(0.52, 0.42, 0.28, 0.7), 3.0 * s, true)
		"ashe":
			# leather apron with ember-gold straps and a warm ember orb
			_poly(ci, o, s, [Vector2(-46, -150), Vector2(46, -150), Vector2(58, -14), Vector2(-58, -14)], Color(0.30, 0.18, 0.12))
			ci.draw_line(_pt(o, s, -40, -146), _pt(o, s, -70, -184), Color(0.30, 0.18, 0.12), 8.0 * s, true)
			ci.draw_line(_pt(o, s, 40, -146), _pt(o, s, 70, -184), Color(0.30, 0.18, 0.12), 8.0 * s, true)
			ci.draw_circle(_pt(o, s, 122.0, -74.0), 26.0 * s, Color(0.55, 0.22, 0.10))
			ci.draw_circle(_pt(o, s, 122.0, -74.0), 19.0 * s, accent_c)
			ci.draw_circle(_pt(o, s, 122.0, -74.0), 10.0 * s, Color(1.0, 0.86, 0.52))
			ci.draw_arc(_pt(o, s, 122.0, -74.0), 28.0 * s, 0.0, TAU, 20, Color(1.0, 0.84, 0.5, 0.55), 3.0 * s, true)
		"vane":
			# tall grey collar and the spiral-eye brooch
			_poly(ci, o, s, [Vector2(-86, -178), Vector2(-46, -136), Vector2(-30, -200), Vector2(-72, -212)], outfit2)
			_poly(ci, o, s, [Vector2(86, -178), Vector2(46, -136), Vector2(30, -200), Vector2(72, -212)], outfit2)
			ci.draw_line(_pt(o, s, 0, -160), _pt(o, s, 0, 0), Color(0.52, 0.42, 0.74, 0.55), 6.0 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -108.0), 21.0 * s, Color(0.12, 0.10, 0.16))
			ci.draw_arc(_pt(o, s, 0.0, -108.0), 15.0 * s, 0.0, PI * 1.7, 22, accent_c, 4.0 * s, true)
			ci.draw_arc(_pt(o, s, 0.0, -108.0), 8.0 * s, PI * 0.6, PI * 2.2, 16, accent_c, 3.0 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -108.0), 3.2 * s, Color(0.95, 0.90, 1.0))
		"warden":
			# magma-cracked plate and a burning core
			_poly(ci, o, s, [Vector2(-170, -40), Vector2(-142, -122), Vector2(-84, -160), Vector2(-62, -106), Vector2(-88, -58), Vector2(-112, -16)], Color(0.42, 0.40, 0.47))
			_poly(ci, o, s, [Vector2(170, -40), Vector2(142, -122), Vector2(84, -160), Vector2(62, -106), Vector2(88, -58), Vector2(112, -16)], Color(0.42, 0.40, 0.47))
			for i in 4:
				var off: float = -140.0 + float(i) * 82.0
				ci.draw_line(_pt(o, s, off, -58), _pt(o, s, off + 14, -30), accent_c, 4.0 * s, true)
				ci.draw_line(_pt(o, s, off + 14, -30), _pt(o, s, off + 4, -6), Color(1.0, 0.80, 0.42), 3.0 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -106.0), 26.0 * s, Color(0.16, 0.12, 0.12))
			ci.draw_circle(_pt(o, s, 0.0, -106.0), 18.0 * s, accent_c)
			ci.draw_circle(_pt(o, s, 0.0, -106.0), 9.0 * s, Color(1.0, 0.90, 0.62))
		"bram":
			# double-breasted teal coat, white cravat, brass buttons and a compass
			_poly(ci, o, s, [Vector2(-72, -170), Vector2(0, -128), Vector2(72, -170), Vector2(60, -120), Vector2(0, -96), Vector2(-60, -120)], Color(0.90, 0.88, 0.80))
			ci.draw_line(_pt(o, s, 0, -152), _pt(o, s, 0, -96), trim, 7.0 * s, true)
			for k in 3:
				for bx: float in [-36.0, 36.0]:
					ci.draw_circle(_pt(o, s, bx, -142.0 + k * 30.0), 8.0 * s, Color(0.72, 0.54, 0.20))
					ci.draw_circle(_pt(o, s, bx, -144.0 + k * 30.0), 4.4 * s, Color(1.0, 0.90, 0.62))
			# compass pendant
			ci.draw_circle(_pt(o, s, 0.0, -112.0), 15.0 * s, Color(0.70, 0.52, 0.20))
			ci.draw_circle(_pt(o, s, 0.0, -112.0), 10.5 * s, trim)
			_draw_star(ci, _pt(o, s, 0.0, -112.0), 8.0 * s, Color(0.80, 0.26, 0.20))
			ci.draw_line(_pt(o, s, -110, -70), _pt(o, s, -92, -160), trim, 6.0 * s, true)
			ci.draw_line(_pt(o, s, 110, -70), _pt(o, s, 92, -160), trim, 6.0 * s, true)
		"fen":
			# leather dock vest, teal neckerchief, rope coil and a brass bell badge
			_poly(ci, o, s, [Vector2(-68, -168), Vector2(0, -126), Vector2(68, -168), Vector2(56, -112), Vector2(0, -88), Vector2(-56, -112)], trim)
			ci.draw_line(_pt(o, s, -52, -150), _pt(o, s, 0, -120), Color(0.24, 0.46, 0.52, 0.85), 5.0 * s, true)
			ci.draw_line(_pt(o, s, 52, -150), _pt(o, s, 0, -120), Color(0.24, 0.46, 0.52, 0.85), 5.0 * s, true)
			ci.draw_line(_pt(o, s, 0, -150), _pt(o, s, 0, -96), trim, 7.0 * s, true)
			for k in 4:
				ci.draw_circle(_pt(o, s, 0.0, -138.0 + k * 20.0), 5.0 * s, Color(0.24, 0.18, 0.12))
			# rope coil across the chest
			for k in 2:
				ci.draw_arc(_pt(o, s, -86.0, -82.0 + k * 12.0), 30.0 * s, 0.1, PI * 0.95, 18, Color(0.66, 0.54, 0.34), 7.0 * s, true)
			# small harbour bell badge
			_poly(ci, o, s, [Vector2(64, -128), Vector2(82, -116), Vector2(82, -98), Vector2(62, -98), Vector2(62, -116)], Color(0.72, 0.54, 0.20))
			ci.draw_line(_pt(o, s, 72, -128), _pt(o, s, 72, -134), Color(0.72, 0.54, 0.20), 4.0 * s, true)
			ci.draw_circle(_pt(o, s, 72.0, -94.0), 3.6 * s, Color(0.94, 0.82, 0.48))
		"nia":
			# coral sleeveless top with white trim, pearl necklace and a satchel strap
			_poly(ci, o, s, [Vector2(-70, -168), Vector2(0, -130), Vector2(70, -168), Vector2(58, -108), Vector2(0, -84), Vector2(-58, -108)], trim)
			ci.draw_line(_pt(o, s, -60, -150), _pt(o, s, 0, -124), Color(0.72, 0.28, 0.22, 0.7), 4.0 * s, true)
			ci.draw_line(_pt(o, s, 60, -150), _pt(o, s, 0, -124), Color(0.72, 0.28, 0.22, 0.7), 4.0 * s, true)
			ci.draw_line(_pt(o, s, 0, -132), _pt(o, s, 0, -86), trim, 6.0 * s, true)
			# pearl necklace
			for k in 5:
				var pa: float = -0.5 + k * 0.25
				ci.draw_circle(_pt(o, s, -50.0 + k * 25.0, -142.0 + cos(pa * 2.2) * 14.0), 4.4 * s, Color(0.98, 0.94, 0.88))
				ci.draw_circle(_pt(o, s, -51.4 + k * 25.0, -143.4 + cos(pa * 2.2) * 14.0), 1.8 * s, Color(1.0, 1.0, 1.0))
			# diagonal satchel strap and satchel on the hip
			ci.draw_line(_pt(o, s, -112, -66), _pt(o, s, 92, -10), Color(0.52, 0.34, 0.20), 11.0 * s, true)
			ci.draw_rect(Rect2(_pt(o, s, 58, -56), Vector2(62, 56) * s), Color(0.46, 0.30, 0.18))
			ci.draw_rect(Rect2(_pt(o, s, 64, -50), Vector2(50, 44) * s), Color(0.60, 0.42, 0.26))
			ci.draw_circle(_pt(o, s, 89.0, -28.0), 8.0 * s, trim)
			ci.draw_circle(_pt(o, s, 89.0, -28.0), 3.6 * s, Color(0.46, 0.30, 0.18))
			# shell pin on the strap
			ci.draw_circle(_pt(o, s, -30.0, -96.0), 7.0 * s, Color(0.98, 0.92, 0.84))
			ci.draw_arc(_pt(o, s, -30.0, -96.0), 4.0 * s, 0.0, PI, 8, Color(0.80, 0.66, 0.58), 2.0 * s, true)
		"traveller":
			# simple leather strap and cloak clasp
			ci.draw_line(_pt(o, s, -140, -80), _pt(o, s, 120, 0), Color(0.50, 0.36, 0.22), 12.0 * s, true)
			ci.draw_circle(_pt(o, s, -66.0, -146.0), 12.0 * s, trim)
			ci.draw_circle(_pt(o, s, -66.0, -146.0), 6.0 * s, outfit2)
		_:
			pass

	# neck
	_poly(ci, o, s, [Vector2(-24, -232), Vector2(24, -232), Vector2(28, -168), Vector2(0, -150), Vector2(-28, -168)], skin2)

	# ears + head
	ci.draw_circle(_pt(o, s, -74.0, -288.0), 13.0 * s, skin2)
	ci.draw_circle(_pt(o, s, 74.0, -288.0), 13.0 * s, skin2)
	_ellipse(ci, _pt(o, s, 0.0, -288.0), 76.0 * s, 84.0 * s, skin)
	# cheek/chin shadow and warm highlight
	_ellipse(ci, _pt(o, s, 0.0, -236.0), 42.0 * s, 22.0 * s, Color(skin2.r, skin2.g, skin2.b, 0.35))
	_ellipse(ci, _pt(o, s, -24.0, -322.0), 34.0 * s, 22.0 * s, Color(1.0, 1.0, 1.0, 0.10))

	# face: cheeks, eyes, brows, nose, mouth
	_draw_face(ci, o, s, c, e, ex, eye_c, hair2)

	# hair / headwear in front of the head
	match kind:
		"ayla":
			# swept fringe, side tail lock and red ribbon bow
			_poly(ci, o, s, [Vector2(-78, -316), Vector2(-72, -368), Vector2(-30, -380), Vector2(26, -378), Vector2(70, -356), Vector2(80, -310), Vector2(58, -336), Vector2(24, -352), Vector2(-14, -344), Vector2(-44, -332)], hair)
			_poly(ci, o, s, [Vector2(-48, -350), Vector2(-28, -372), Vector2(18, -378), Vector2(42, -356), Vector2(10, -364), Vector2(-20, -360)], Color(hair.r + 0.10, hair.g + 0.08, hair.b + 0.05, 1.0))
			_poly(ci, o, s, [Vector2(-78, -330), Vector2(-100, -244), Vector2(-82, -232), Vector2(-66, -300)], hair)
			# ribbon bow
			_poly(ci, o, s, [Vector2(-74, -352), Vector2(-124, -374), Vector2(-114, -336)], accent_c)
			_poly(ci, o, s, [Vector2(-74, -352), Vector2(-118, -316), Vector2(-92, -326), Vector2(-70, -338)], _shade(accent_c, 0.86))
			ci.draw_circle(_pt(o, s, -74.0, -350.0), 9.0 * s, _shade(accent_c, 1.10))
		"maren":
			# pale centre-parted hair, side waves and a high bun
			ci.draw_circle(_pt(o, s, 0.0, -402.0), 34.0 * s, hair)
			ci.draw_arc(_pt(o, s, 0.0, -402.0), 22.0 * s, PI * 0.2, PI * 1.5, 18, hair2, 4.0 * s, true)
			_poly(ci, o, s, [Vector2(-82, -310), Vector2(-76, -372), Vector2(-26, -388), Vector2(0, -368), Vector2(26, -388), Vector2(76, -372), Vector2(82, -310), Vector2(62, -338), Vector2(18, -360), Vector2(0, -342), Vector2(-18, -360), Vector2(-62, -338)], hair)
			_poly(ci, o, s, [Vector2(-84, -314), Vector2(-112, -250), Vector2(-110, -206), Vector2(-86, -200), Vector2(-74, -260)], hair)
			_poly(ci, o, s, [Vector2(84, -314), Vector2(112, -250), Vector2(110, -206), Vector2(86, -200), Vector2(74, -260)], hair)
			ci.draw_line(_pt(o, s, 0, -386), _pt(o, s, 0, -344), hair2, 4.0 * s, true)
			# small gold hairpin
			ci.draw_line(_pt(o, s, 46, -360), _pt(o, s, 74, -344), c["accent"], 4.0 * s, true)
			ci.draw_circle(_pt(o, s, 46.0, -360.0), 6.0 * s, c["accent"])
		"tobin":
			# wide brimmed hat with gold band, and a moustache
			_ellipse(ci, _pt(o, s, 0.0, -344.0), 156.0 * s, 30.0 * s, Color(0.46, 0.30, 0.15))
			_ellipse(ci, _pt(o, s, 0.0, -350.0), 148.0 * s, 22.0 * s, Color(0.56, 0.38, 0.20))
			_poly(ci, o, s, [Vector2(-78, -350), Vector2(-66, -424), Vector2(-28, -440), Vector2(28, -440), Vector2(66, -424), Vector2(78, -350)], Color(0.50, 0.33, 0.17))
			_poly(ci, o, s, [Vector2(-80, -366), Vector2(80, -366), Vector2(78, -346), Vector2(-78, -346)], trim)
			ci.draw_line(_pt(o, s, -70, -408), _pt(o, s, -58, -358), Color(0.62, 0.44, 0.24, 0.7), 5.0 * s, true)
			_poly(ci, o, s, [Vector2(-46, -252), Vector2(-18, -264), Vector2(0, -256), Vector2(18, -264), Vector2(46, -252), Vector2(26, -242), Vector2(0, -248), Vector2(-26, -242)], hair)
		"pip":
			# blue cat-ear hood with a gold button and brown fringe
			_poly(ci, o, s, [Vector2(-116, -296), Vector2(-140, -404), Vector2(-58, -346), Vector2(-30, -376), Vector2(30, -376), Vector2(58, -346), Vector2(140, -404), Vector2(116, -296), Vector2(84, -330), Vector2(0, -344), Vector2(-84, -330)], outfit)
			_poly(ci, o, s, [Vector2(-108, -310), Vector2(-126, -382), Vector2(-70, -340)], Color(0.86, 0.62, 0.72))
			_poly(ci, o, s, [Vector2(108, -310), Vector2(126, -382), Vector2(70, -340)], Color(0.86, 0.62, 0.72))
			_poly(ci, o, s, [Vector2(-76, -310), Vector2(-64, -352), Vector2(-18, -362), Vector2(26, -356), Vector2(72, -334), Vector2(76, -308), Vector2(44, -326), Vector2(4, -336), Vector2(-34, -328)], hair)
			ci.draw_circle(_pt(o, s, 0.0, -388.0), 8.0 * s, trim)
			# freckles
			for fx: float in [-52.0, -40.0, 40.0, 52.0]:
				ci.draw_circle(_pt(o, s, fx, -268.0), 2.6 * s, Color(0.72, 0.48, 0.32, 0.75))
		"hask":
			# steel helm with two points, gold brow band and cheek guards
			_poly(ci, o, s, [Vector2(-86, -300), Vector2(-112, -352), Vector2(-84, -410), Vector2(-40, -432), Vector2(0, -438), Vector2(40, -432), Vector2(84, -410), Vector2(112, -352), Vector2(86, -300), Vector2(64, -330), Vector2(0, -342), Vector2(-64, -330)], Color(0.62, 0.67, 0.76))
			_poly(ci, o, s, [Vector2(-80, -306), Vector2(-96, -356), Vector2(-74, -360), Vector2(-62, -322)], Color(0.48, 0.53, 0.62))
			_poly(ci, o, s, [Vector2(80, -306), Vector2(96, -356), Vector2(74, -360), Vector2(62, -322)], Color(0.48, 0.53, 0.62))
			_poly(ci, o, s, [Vector2(-84, -346), Vector2(84, -346), Vector2(80, -326), Vector2(-80, -326)], trim)
			ci.draw_line(_pt(o, s, 0, -430), _pt(o, s, 0, -350), Color(0.50, 0.55, 0.64), 6.0 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -398.0), 10.0 * s, trim)
			# short beard along the jaw
			_poly(ci, o, s, [Vector2(-70, -258), Vector2(-50, -220), Vector2(-24, -204), Vector2(24, -204), Vector2(50, -220), Vector2(70, -258), Vector2(48, -244), Vector2(24, -234), Vector2(0, -230), Vector2(-24, -234), Vector2(-48, -244)], hair)
		"sera":
			# indigo hood framing the face, and gold-rimmed glasses
			ci.draw_arc(_pt(o, s, 0.0, -296.0), 104.0 * s, PI * 0.92, PI * 2.08, 24, outfit2, 26.0 * s, true)
			_poly(ci, o, s, [Vector2(-108, -304), Vector2(-92, -368), Vector2(-34, -396), Vector2(34, -396), Vector2(92, -368), Vector2(108, -304), Vector2(86, -330), Vector2(40, -358), Vector2(-40, -358), Vector2(-86, -330)], outfit)
			_poly(ci, o, s, [Vector2(-82, -322), Vector2(-58, -350), Vector2(-32, -356), Vector2(-46, -330)], hair)
			_poly(ci, o, s, [Vector2(82, -322), Vector2(58, -350), Vector2(32, -356), Vector2(46, -330)], hair)
			ci.draw_circle(_pt(o, s, -31.0, -290.0), 21.0 * s, Color(0.94, 0.90, 0.78, 0.18))
			ci.draw_circle(_pt(o, s, 31.0, -290.0), 21.0 * s, Color(0.94, 0.90, 0.78, 0.18))
			ci.draw_arc(_pt(o, s, -31.0, -290.0), 19.0 * s, 0.0, TAU, 20, trim, 4.0 * s, true)
			ci.draw_arc(_pt(o, s, 31.0, -290.0), 19.0 * s, 0.0, TAU, 20, trim, 4.0 * s, true)
			ci.draw_line(_pt(o, s, -13, -292), _pt(o, s, 13, -292), trim, 4.0 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -376.0), 7.0 * s, trim)
		"ashe":
			# auburn bun (drawn again in front so it sits on top), side strands and forge goggles on the brow
			ci.draw_circle(_pt(o, s, 0.0, -398.0), 34.0 * s, hair)
			ci.draw_arc(_pt(o, s, 0.0, -398.0), 22.0 * s, PI * 0.2, PI * 1.5, 18, hair2, 4.0 * s, true)
			_poly(ci, o, s, [Vector2(-80, -314), Vector2(-72, -368), Vector2(-24, -384), Vector2(24, -384), Vector2(72, -368), Vector2(80, -314), Vector2(56, -338), Vector2(18, -350), Vector2(-18, -350), Vector2(-56, -338)], hair)
			_poly(ci, o, s, [Vector2(-80, -314), Vector2(-98, -238), Vector2(-80, -226), Vector2(-66, -294)], hair)
			ci.draw_line(_pt(o, s, -64, -340), _pt(o, s, -6, -352), Color(0.34, 0.22, 0.16), 9.0 * s, true)
			ci.draw_line(_pt(o, s, 64, -340), _pt(o, s, 6, -352), Color(0.34, 0.22, 0.16), 9.0 * s, true)
			ci.draw_circle(_pt(o, s, -36.0, -346.0), 13.0 * s, trim)
			ci.draw_circle(_pt(o, s, -36.0, -346.0), 8.0 * s, accent_c)
			ci.draw_circle(_pt(o, s, 36.0, -346.0), 13.0 * s, trim)
			ci.draw_circle(_pt(o, s, 36.0, -346.0), 8.0 * s, accent_c)
		"vane":
			# swept dark hair with a grey streak
			_poly(ci, o, s, [Vector2(-80, -312), Vector2(-76, -366), Vector2(-36, -390), Vector2(20, -392), Vector2(70, -366), Vector2(82, -314), Vector2(56, -344), Vector2(14, -358), Vector2(-24, -344), Vector2(-52, -328)], hair)
			_poly(ci, o, s, [Vector2(14, -358), Vector2(44, -386), Vector2(68, -366), Vector2(58, -344)], Color(0.70, 0.68, 0.76))
			ci.draw_line(_pt(o, s, -34, -386), _pt(o, s, -8, -392), hair2, 5.0 * s, true)
		"orrin":
			# iron gatewatch hood and a short grey beard, with a soot-rimmed brow band
			_poly(ci, o, s, [Vector2(-88, -300), Vector2(-90, -372), Vector2(-48, -404), Vector2(0, -412), Vector2(48, -404), Vector2(90, -372), Vector2(88, -300), Vector2(62, -336), Vector2(20, -356), Vector2(-20, -356), Vector2(-62, -336)], outfit2)
			_poly(ci, o, s, [Vector2(-86, -330), Vector2(86, -330), Vector2(80, -308), Vector2(-80, -308)], outfit)
			ci.draw_line(_pt(o, s, -60, -332), _pt(o, s, 60, -332), trim, 5.0 * s, true)
			_poly(ci, o, s, [Vector2(-66, -254), Vector2(-50, -224), Vector2(-24, -210), Vector2(24, -210), Vector2(50, -224), Vector2(66, -254), Vector2(44, -238), Vector2(0, -230), Vector2(-44, -238)], hair)
			ci.draw_circle(_pt(o, s, 0.0, -344.0), 8.0 * s, accent_c)
		"dalk":
			# leather forge cap and heavy brows, with a dark soot-streaked beard
			_poly(ci, o, s, [Vector2(-84, -344), Vector2(-72, -400), Vector2(-30, -420), Vector2(30, -420), Vector2(72, -400), Vector2(84, -344)], outfit2)
			_poly(ci, o, s, [Vector2(-92, -346), Vector2(92, -346), Vector2(96, -330), Vector2(-96, -330)], outfit)
			_poly(ci, o, s, [Vector2(-64, -252), Vector2(-48, -220), Vector2(-22, -206), Vector2(22, -206), Vector2(48, -220), Vector2(64, -252), Vector2(40, -236), Vector2(0, -228), Vector2(-40, -236)], hair)
			ci.draw_line(_pt(o, s, -22, -252), _pt(o, s, 0, -258), hair2, 5.0 * s, true)
			ci.draw_line(_pt(o, s, 22, -252), _pt(o, s, 0, -258), hair2, 5.0 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -370.0), 9.0 * s, trim)
		"rilla":
			# red headscarf tied at the side, with a brass lantern clasp on the brow
			_poly(ci, o, s, [Vector2(-84, -310), Vector2(-80, -372), Vector2(-36, -396), Vector2(36, -396), Vector2(80, -372), Vector2(84, -310), Vector2(56, -338), Vector2(16, -354), Vector2(-16, -354), Vector2(-56, -338)], outfit)
			_poly(ci, o, s, [Vector2(-84, -318), Vector2(-120, -346), Vector2(-108, -302), Vector2(-76, -290)], outfit2)
			ci.draw_line(_pt(o, s, -84, -326), _pt(o, s, -116, -326), trim, 5.0 * s, true)
			ci.draw_circle(_pt(o, s, 0.0, -372.0), 8.0 * s, accent_c)
		"warden":
			# iron helm with horns and a glowing ember slit
			_poly(ci, o, s, [Vector2(-84, -296), Vector2(-118, -346), Vector2(-140, -438), Vector2(-84, -398), Vector2(-44, -432), Vector2(0, -442), Vector2(44, -432), Vector2(84, -398), Vector2(140, -438), Vector2(118, -346), Vector2(84, -296), Vector2(62, -322), Vector2(0, -336), Vector2(-62, -322)], Color(0.36, 0.34, 0.40))
			_poly(ci, o, s, [Vector2(-70, -330), Vector2(70, -330), Vector2(60, -300), Vector2(30, -286), Vector2(-30, -286), Vector2(-60, -300)], Color(0.20, 0.19, 0.24))
			ci.draw_line(_pt(o, s, -56, -310), _pt(o, s, 56, -310), accent_c, 7.0 * s, true)
			ci.draw_line(_pt(o, s, -56, -310), _pt(o, s, 56, -310), Color(1.0, 0.86, 0.56, 0.7), 3.0 * s, true)
			ci.draw_line(_pt(o, s, -118, -346), _pt(o, s, -136, -430), Color(1.0, 0.62, 0.26), 5.0 * s, true)
			ci.draw_line(_pt(o, s, 118, -346), _pt(o, s, 136, -430), Color(1.0, 0.62, 0.26), 5.0 * s, true)
			_poly(ci, o, s, [Vector2(-58, -324), Vector2(-76, -272), Vector2(-44, -240), Vector2(-30, -282)], Color(0.42, 0.40, 0.47))
			_poly(ci, o, s, [Vector2(58, -324), Vector2(76, -272), Vector2(44, -240), Vector2(30, -282)], Color(0.42, 0.40, 0.47))
		"bram":
			# swept grey hair, sideburns, short beard and a weathered moustache
			_poly(ci, o, s, [Vector2(-80, -310), Vector2(-74, -364), Vector2(-32, -382), Vector2(24, -380), Vector2(72, -356), Vector2(82, -310), Vector2(58, -338), Vector2(20, -352), Vector2(-16, -344), Vector2(-48, -328)], hair)
			_poly(ci, o, s, [Vector2(-80, -312), Vector2(-94, -250), Vector2(-76, -238), Vector2(-66, -300)], hair)
			_poly(ci, o, s, [Vector2(80, -312), Vector2(94, -250), Vector2(76, -238), Vector2(66, -300)], hair)
			_poly(ci, o, s, [Vector2(-68, -256), Vector2(-52, -222), Vector2(-24, -208), Vector2(24, -208), Vector2(52, -222), Vector2(68, -256), Vector2(44, -238), Vector2(18, -232), Vector2(0, -236), Vector2(-18, -232), Vector2(-44, -238)], hair)
			_poly(ci, o, s, [Vector2(-46, -252), Vector2(-18, -264), Vector2(0, -256), Vector2(18, -264), Vector2(46, -252), Vector2(24, -242), Vector2(0, -248), Vector2(-24, -242)], hair)
			ci.draw_line(_pt(o, s, 30, -336), _pt(o, s, 48, -322), Color(0.74, 0.58, 0.62), 3.6 * s, true)
		"fen":
			# teal dockmaster cap with a dark brim and a brass badge
			_ellipse(ci, _pt(o, s, 0.0, -346.0), 138.0 * s, 26.0 * s, Color(0.14, 0.30, 0.34))
			_ellipse(ci, _pt(o, s, 0.0, -354.0), 130.0 * s, 20.0 * s, Color(0.22, 0.42, 0.46))
			_poly(ci, o, s, [Vector2(-80, -352), Vector2(-68, -410), Vector2(-30, -426), Vector2(30, -426), Vector2(68, -410), Vector2(80, -352)], Color(0.20, 0.40, 0.44))
			_poly(ci, o, s, [Vector2(-82, -362), Vector2(82, -362), Vector2(78, -342), Vector2(-78, -342)], Color(0.13, 0.26, 0.30))
			ci.draw_circle(_pt(o, s, 0.0, -392.0), 14.0 * s, Color(0.72, 0.54, 0.20))
			ci.draw_circle(_pt(o, s, 0.0, -392.0), 9.0 * s, Color(0.16, 0.32, 0.36))
			ci.draw_line(_pt(o, s, 0, -398), _pt(o, s, 0, -386), trim, 3.4 * s, true)
			ci.draw_line(_pt(o, s, -4, -392), _pt(o, s, 4, -392), trim, 3.0 * s, true)
			# grey sideburns under the cap
			_poly(ci, o, s, [Vector2(-78, -330), Vector2(-90, -260), Vector2(-72, -252), Vector2(-64, -312)], hair)
			_poly(ci, o, s, [Vector2(78, -330), Vector2(90, -260), Vector2(72, -252), Vector2(64, -312)], hair)
		"nia":
			# dark fringe, coral ribbon at the ponytail and freckles
			_poly(ci, o, s, [Vector2(-78, -314), Vector2(-72, -366), Vector2(-30, -382), Vector2(26, -380), Vector2(70, -356), Vector2(80, -310), Vector2(58, -338), Vector2(22, -352), Vector2(-14, -344), Vector2(-46, -330)], hair)
			_poly(ci, o, s, [Vector2(-78, -320), Vector2(-98, -248), Vector2(-80, -238), Vector2(-66, -302)], hair)
			_poly(ci, o, s, [Vector2(-58, -352), Vector2(-42, -372), Vector2(2, -380), Vector2(26, -364), Vector2(-4, -366), Vector2(-28, -358)], Color(hair.r + 0.10, hair.g + 0.08, hair.b + 0.05, 1.0))
			_poly(ci, o, s, [Vector2(92, -340), Vector2(138, -366), Vector2(132, -330)], accent_c)
			_poly(ci, o, s, [Vector2(92, -340), Vector2(136, -318), Vector2(112, -326)], _shade(accent_c, 0.86))
			ci.draw_circle(_pt(o, s, 92.0, -340.0), 9.0 * s, _shade(accent_c, 1.10))
			for fx: float in [-52.0, -40.0, 40.0, 52.0]:
				ci.draw_circle(_pt(o, s, fx, -268.0), 2.6 * s, Color(0.72, 0.48, 0.32, 0.75))
		"traveller":
			# hood rim over the forehead
			ci.draw_arc(_pt(o, s, 0.0, -296.0), 104.0 * s, PI * 0.94, PI * 2.06, 24, outfit, 24.0 * s, true)
			_poly(ci, o, s, [Vector2(-86, -330), Vector2(-30, -372), Vector2(30, -372), Vector2(86, -330), Vector2(46, -352), Vector2(0, -340), Vector2(-46, -352)], outfit2)
			ci.draw_circle(_pt(o, s, 0.0, -384.0), 8.0 * s, trim)
		_:
			pass

	# expression extras outside the face
	if bool(e.get("vein", false)):
		_draw_vein(ci, _pt(o, s, 52.0, -352.0), 18.0 * s)
	if bool(e.get("spark", false)):
		for sp in [Vector2(-132, -398), Vector2(128, -372)]:
			var spv: Vector2 = sp
			_draw_star(ci, _pt(o, s, spv.x, spv.y), 15.0 * s, Color(1.0, 0.90, 0.56, 0.95))
	if accent.a > 0.0:
		_draw_star(ci, _pt(o, s, -130.0, -350.0), 12.0 * s, Color(accent.r, accent.g, accent.b, 0.9))

# ------------------------------------------------------------------ face
static func _draw_face(ci: CanvasItem, o: Vector2, s: float, c: Dictionary, e: Dictionary, _ex: String, eye_c: Color, brow_c: Color) -> void:
	var skin: Color = c["skin"]
	var skin2: Color = c["skin2"]
	var mode := str(e.get("mode", "open"))
	var brow_in := float(e.get("brow_in", 0.0))
	var brow_out := float(e.get("brow_out", 0.0))
	var ink := Color(0.20, 0.12, 0.10)
	# blush
	if bool(e.get("blush", false)):
		for bx: float in [-50.0, 50.0]:
			ci.draw_circle(_pt(o, s, bx, -262.0), 18.0 * s, Color(0.96, 0.52, 0.46, 0.28))
	# eyes
	for side: float in [-1.0, 1.0]:
		var ex: float = side * 31.0
		var ey := -290.0
		var ec := _pt(o, s, ex, ey)
		match mode:
			"arc":
				# happy closed eyes: upward curved arcs
				ci.draw_arc(ec + Vector2(0.0, 4.0 * s), 13.0 * s, PI * 1.10, PI * 1.90, 10, ink, 4.2 * s, true)
			"wide":
				_ellipse(ci, ec, 15.0 * s, 17.0 * s, Color(0.99, 0.97, 0.94))
				ci.draw_circle(ec + Vector2(0.0, 1.0 * s), 8.5 * s, eye_c)
				ci.draw_circle(ec + Vector2(0.0, 1.0 * s), 4.4 * s, ink)
				ci.draw_circle(ec + Vector2(-3.0 * s, -2.0 * s), 2.6 * s, Color(1, 1, 1, 0.95))
			"half":
				_ellipse(ci, ec + Vector2(0.0, 2.0 * s), 12.0 * s, 8.0 * s, Color(0.99, 0.97, 0.94))
				ci.draw_circle(ec + Vector2(0.0, 3.0 * s), 6.0 * s, eye_c)
				ci.draw_circle(ec + Vector2(0.0, 3.0 * s), 3.2 * s, ink)
				ci.draw_line(ec + Vector2(-14.0 * s, -3.0 * s), ec + Vector2(14.0 * s, -5.0 * s * side * -1.0), ink, 3.6 * s, true)
			"narrow":
				_ellipse(ci, ec + Vector2(0.0, 1.0 * s), 12.0 * s, 6.0 * s, Color(0.99, 0.97, 0.94))
				ci.draw_circle(ec + Vector2(-2.0 * s * side, 1.5 * s), 4.6 * s, eye_c)
				ci.draw_circle(ec + Vector2(-2.0 * s * side, 1.5 * s), 2.6 * s, ink)
				ci.draw_line(ec + Vector2(-15.0 * s, -4.0 * s), ec + Vector2(15.0 * s, -4.0 * s), ink, 4.0 * s, true)
			_:
				_ellipse(ci, ec, 12.5 * s, 11.0 * s, Color(0.99, 0.97, 0.94))
				ci.draw_circle(ec + Vector2(0.0, 1.0 * s), 6.4 * s, eye_c)
				ci.draw_circle(ec + Vector2(0.0, 1.0 * s), 3.4 * s, ink)
				ci.draw_circle(ec + Vector2(-2.6 * s, -1.6 * s), 2.2 * s, Color(1, 1, 1, 0.95))
				ci.draw_arc(ec + Vector2(0.0, 1.0 * s), 13.0 * s, PI * 1.12, PI * 1.88, 10, ink, 3.0 * s, true)
		# brow: inner end (toward the nose) and outer end
		var bi := _pt(o, s, side * 13.0, -318.0 + brow_in * 11.0)
		var bo := _pt(o, s, side * 52.0, -318.0 + brow_out * 11.0)
		ci.draw_line(bo, bi, brow_c, 5.6 * s, true)
		ci.draw_circle(bo, 2.8 * s, brow_c)
	# nose
	ci.draw_line(_pt(o, s, -2.0, -276.0), _pt(o, s, 2.0, -264.0), Color(skin2.r * 0.78, skin2.g * 0.78, skin2.b * 0.78, 0.85), 3.2 * s, true)
	ci.draw_arc(_pt(o, s, 0.0, -262.0), 9.0 * s, PI * 0.10, PI * 0.90, 8, Color(skin2.r * 0.78, skin2.g * 0.78, skin2.b * 0.78, 0.7), 2.6 * s, true)
	# mouth
	var lip := Color(0.46, 0.20, 0.20)
	var mc := Vector2(0.0, -250.0)
	match str(e.get("mouth", "smile")):
		"grin":
			_ellipse(ci, _pt(o, s, mc.x, mc.y + 2.0), 22.0 * s, 13.0 * s, Color(0.36, 0.13, 0.14))
			ci.draw_rect(Rect2(_pt(o, s, -17.0, mc.y - 8.0), Vector2(34, 7) * s), Color(0.98, 0.95, 0.88))
			_ellipse(ci, _pt(o, s, mc.x, mc.y + 9.0), 11.0 * s, 4.5 * s, Color(0.86, 0.42, 0.44))
			ci.draw_arc(_pt(o, s, mc.x, mc.y - 8.0), 22.0 * s, PI * 0.08, PI * 0.92, 14, lip, 3.4 * s, true)
		"frown":
			ci.draw_arc(_pt(o, s, mc.x, mc.y + 12.0), 18.0 * s, PI * 1.16, PI * 1.84, 12, lip, 4.0 * s, true)
		"line":
			ci.draw_line(_pt(o, s, mc.x - 13.0, mc.y), _pt(o, s, mc.x + 13.0, mc.y), lip, 4.0 * s, true)
			ci.draw_line(_pt(o, s, mc.x - 8.0, mc.y + 3.0), _pt(o, s, mc.x + 8.0, mc.y + 3.0), Color(lip.r, lip.g, lip.b, 0.5), 2.4 * s, true)
		"o":
			_ellipse(ci, _pt(o, s, mc.x, mc.y + 2.0), 11.0 * s, 14.0 * s, Color(0.34, 0.13, 0.14))
			_ellipse(ci, _pt(o, s, mc.x, mc.y + 6.0), 6.5 * s, 7.0 * s, Color(0.78, 0.38, 0.40))
		"wavy":
			var pts := PackedVector2Array([
				_pt(o, s, -16.0, mc.y + 2.0), _pt(o, s, -8.0, mc.y - 3.0), _pt(o, s, 0.0, mc.y + 2.0),
				_pt(o, s, 8.0, mc.y + 5.0), _pt(o, s, 16.0, mc.y),
			])
			ci.draw_polyline(pts, lip, 3.8 * s, true)
		"snarl":
			_ellipse(ci, _pt(o, s, mc.x, mc.y + 3.0), 22.0 * s, 10.0 * s, Color(0.34, 0.12, 0.13))
			ci.draw_rect(Rect2(_pt(o, s, -15.0, mc.y - 4.0), Vector2(30, 6) * s), Color(0.98, 0.95, 0.88))
			ci.draw_line(_pt(o, s, -22.0, mc.y - 4.0), _pt(o, s, 22.0, mc.y - 4.0), lip, 3.0 * s, true)
		_:
			# small gentle smile
			ci.draw_arc(_pt(o, s, mc.x, mc.y - 8.0), 18.0 * s, PI * 0.20, PI * 0.80, 12, lip, 3.8 * s, true)
	# expression marks
	if bool(e.get("tear", false)):
		var tc := _pt(o, s, -38.0, -266.0)
		ci.draw_circle(tc, 6.0 * s, Color(0.60, 0.84, 1.0, 0.90))
		_poly(ci, o, s, [Vector2(-42, -272), Vector2(-36, -278), Vector2(-33, -270), Vector2(-38, -264)], Color(0.70, 0.90, 1.0, 0.90))
	if bool(e.get("sweat", false)):
		var sc := _pt(o, s, 76.0, -342.0)
		ci.draw_circle(sc, 7.0 * s, Color(0.72, 0.90, 1.0, 0.92))
		_poly(ci, o, s, [Vector2(72, -350), Vector2(79, -358), Vector2(82, -350), Vector2(77, -343)], Color(0.80, 0.94, 1.0, 0.92))
	# soft line under the cheek (keeps the face readable over pale backgrounds)
	ci.draw_circle(_pt(o, s, 0.0, -228.0), 1.0 * s, Color(skin.r, skin.g, skin.b, 0.0))

static func _draw_vein(ci: CanvasItem, c: Vector2, r: float) -> void:
	var col := Color(0.90, 0.24, 0.26, 0.95)
	ci.draw_arc(c + Vector2(-r * 0.36, 0.0), r * 0.5, PI * 1.5, PI * 2.5, 8, col, maxf(2.0, r * 0.20), true)
	ci.draw_arc(c + Vector2(r * 0.36, 0.0), r * 0.5, PI * 0.5, PI * 1.5, 8, col, maxf(2.0, r * 0.20), true)
	ci.draw_arc(c + Vector2(0.0, -r * 0.36), r * 0.5, -PI * 0.5, PI * 0.5, 8, col, maxf(2.0, r * 0.20), true)

static func _draw_star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := -PI * 0.5 + float(i) * PI * 0.25
		var rad := r if i % 2 == 0 else r * 0.30
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	ci.draw_colored_polygon(pts, col)
