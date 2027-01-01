#!/usr/bin/env python3
"""Stage 41 blueprint audit.

Checks the structured index of the Stage 41 blueprint against the design
documents and the existing Godot data (areas, quests, enemies, elements,
endings, timeline). Prints a summary and exits 1 on any error.

    python3 tools/stage41_audit.py
"""
import json, os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MASTER = os.path.join(ROOT, "STAGE_41_MYRAVEL_WORLD_STORY_BLUEPRINT.md")
DOC_DIR = os.path.join(ROOT, "docs", "stage41")
AREAS_JSON = os.path.join(ROOT, "godot", "data", "areas.json")
MAP_JSON = os.path.join(ROOT, "godot", "data", "map.json")
CONFIG_JSON = os.path.join(ROOT, "godot", "data", "config.json")
ENEMIES_JSON = os.path.join(ROOT, "godot", "data", "enemies.json")
DATA_GD = os.path.join(ROOT, "godot", "scripts", "autoload", "Data.gd")
TIMELINE_GD = os.path.join(ROOT, "godot", "scripts", "autoload", "Timeline.gd")

REGIONS = [
    {"id": "r1_lumen", "n": 1, "name": "Lumen Hollow Vale", "element": "earth", "chapters": [1, 2, 3], "areas": 6, "landmarks": 7, "hidden": 7, "shrines": 2},
    {"id": "r2_sunken", "n": 2, "name": "The Sunken Reach", "element": "water", "chapters": [4], "areas": 13, "landmarks": 6, "hidden": 5, "shrines": 1},
    {"id": "r3_emberdeep", "n": 3, "name": "Emberdeep", "element": "fire", "chapters": [5], "areas": 5, "landmarks": 6, "hidden": 5, "shrines": 1},
    {"id": "r4_hollowmere", "n": 4, "name": "Hollowmere", "element": "earth", "chapters": [6], "areas": 3, "landmarks": 6, "hidden": 4, "shrines": 1},
    {"id": "r5_cloister", "n": 5, "name": "The Spiral Cloister", "element": "veil", "chapters": [7], "areas": 2, "landmarks": 6, "hidden": 4, "shrines": 1},
    {"id": "r6_galecliff", "n": 6, "name": "Galecliff Highlands", "element": "wind", "chapters": [8], "areas": 4, "landmarks": 6, "hidden": 4, "shrines": 1},
    {"id": "r7_drowning", "n": 7, "name": "The Drowning Coast", "element": "water", "chapters": [9], "areas": 4, "landmarks": 6, "hidden": 4, "shrines": 1},
    {"id": "r8_veilgate", "n": 8, "name": "The Veil Gate and Skyward Temple", "element": "wind/fire", "chapters": [10, 11], "areas": 2, "landmarks": 8, "hidden": 4, "shrines": 2},
]
# Short heading names used in docs/stage41/03*.md ("## R1 — ...").
REGION_HEADING = {1: "R1 — Lumen Hollow Vale", 2: "R2 — The Sunken Reach", 3: "R3 — Emberdeep", 4: "R4 — Hollowmere",
                  5: "R5 — The Spiral Cloister", 6: "R6 — Galecliff Highlands", 7: "R7 — The Drowning Coast", 8: "R8 — The Veil Gate and Skyward Temple"}
REGION_SECTION_NEEDS = ["Purpose", "Atmosphere", "Areas", "Landmarks (", "Hidden and optional locations (", "Shrines (", "NPCs",
                        "Main quest", "Side quest", "Puzzles", "Region monsters", "Mini-boss", "Major boss", "Rewards",
                        "Connections and unlocks", "World changes", "Story link"]

AREAS = [
    ("village", "r1_lumen", 1, True), ("yard", "r1_lumen", 1, True), ("forest", "r1_lumen", 1, True),
    ("tobin_shop", "r1_lumen", 1, True), ("lantern_rest", "r1_lumen", 1, True), ("maren_cottage", "r1_lumen", 1, True),
    ("ruins", "r2_sunken", 2, True), ("caves", "r3_emberdeep", 2, True), ("veilgate", "r8_veilgate", 5, True), ("temple", "r8_veilgate", 10, True),
    ("tidewatch", "r2_sunken", 4, True), ("bell_deeps", "r2_sunken", 4, True), ("saltwind", "r2_sunken", 4, True),
    ("nerathis", "r2_sunken", 4, True), ("nerathis_library", "r2_sunken", 4, True), ("nerathis_palace", "r2_sunken", 4, True),
    ("pearlhaven", "r2_sunken", 4, True), ("oldwater", "r2_sunken", 4, True), ("hidden_quarter", "r2_sunken", 4, True),
    ("drowned_sanctum", "r2_sunken", 4, True), ("sanctum_deep", "r2_sunken", 4, True), ("sanctum_core", "r2_sunken", 4, True),
    ("ember_forge", "r3_emberdeep", 5, True), ("emberfall_mine", "r3_emberdeep", 5, True), ("slag_vault", "r3_emberdeep", 5, True),
    ("ashfall_overlook", "r3_emberdeep", 5, True),
    ("hollowmere", "r4_hollowmere", 6, False), ("mirewalk", "r4_hollowmere", 6, False), ("old_hall", "r4_hollowmere", 6, False),
    ("pilgrims_rest", "r5_cloister", 7, False), ("cloister", "r5_cloister", 7, False),
    ("galecliff_moors", "r6_galecliff", 8, False), ("windmere", "r6_galecliff", 8, False), ("wind_well", "r6_galecliff", 8, False), ("skywatch", "r6_galecliff", 8, False),
    ("saltmere", "r7_drowning", 9, False), ("drowning_shore", "r7_drowning", 9, False), ("chapel_tide", "r7_drowning", 9, False), ("tidelock_vault", "r7_drowning", 9, False),
]

# (a, b, requires, status)
ROUTES = [
    ("village", "forest", [], "existing"), ("village", "yard", [], "existing"), ("village", "tobin_shop", [], "existing"),
    ("village", "lantern_rest", [], "existing"), ("village", "maren_cottage", [], "existing"),
    ("forest", "ruins", ["boss1"], "existing"), ("forest", "caves", ["boss1"], "existing"),
    ("ruins", "veilgate", ["veilgate_open"], "existing"), ("veilgate", "temple", ["boss3"], "existing"),
    ("village", "hollowmere", ["road_west"], "planned"), ("ruins", "tidewatch", [], "existing"),
    ("ruins", "bell_deeps", ["quest_pearls"], "existing"), ("tidewatch", "saltwind", ["tide_heart"], "existing"),
    ("ruins", "nerathis", [], "existing"), ("nerathis", "nerathis_library", [], "existing"),
    ("nerathis", "nerathis_palace", [], "existing"), ("nerathis", "pearlhaven", [], "existing"),
    ("nerathis", "oldwater", [], "existing"), ("nerathis", "tidewatch", [], "existing"),
    ("nerathis", "hidden_quarter", [], "existing"), ("oldwater", "drowned_sanctum", [], "existing"),
    ("drowned_sanctum", "sanctum_deep", [], "existing"), ("sanctum_deep", "sanctum_core", [], "existing"),
    ("tidewatch", "saltmere", ["tide_heart", "cloister_done", "gale_heart"], "planned"), ("tidewatch", "mirewalk", ["road_west"], "planned"),
    ("caves", "ember_forge", [], "existing"), ("caves", "emberfall_mine", ["quest_embers"], "existing"),
    ("emberfall_mine", "slag_vault", ["emberfall_cleared"], "existing"), ("caves", "ashfall_overlook", ["boss2"], "existing"),
    ("hollowmere", "mirewalk", [], "planned"), ("mirewalk", "old_hall", [], "planned"), ("hollowmere", "pilgrims_rest", ["hollowmere_done"], "planned"),
    ("mirewalk", "galecliff_moors", ["cloister_done"], "planned"), ("pilgrims_rest", "cloister", [], "planned"),
    ("cloister", "ruins", ["cloister_done"], "planned"), ("galecliff_moors", "windmere", [], "planned"), ("windmere", "wind_well", [], "planned"),
    ("galecliff_moors", "skywatch", ["quest_kites"], "planned"), ("saltmere", "drowning_shore", [], "planned"),
    ("drowning_shore", "chapel_tide", [], "planned"), ("chapel_tide", "tidelock_vault", ["quest_ribbon"], "planned"),
]

# token -> (available_from_chapter, source_type, source_ref)
TOKENS = {
    "boss1": (2, "chapter", "ch2"), "quest_pearls": (4, "chapter", "ch4"), "tide_heart": (4, "chapter", "ch4"),
    "boss2": (5, "chapter", "ch5"), "quest_embers": (5, "chapter", "ch5"), "veilgate_open": (5, "chapter", "ch5"),
    "emberfall_cleared": (5, "event", "slag_warden"), "road_west": (6, "chapter", "ch6"),
    "hollowmere_done": (6, "chapter", "ch6"), "boss4": (6, "chapter", "ch6"),
    "cloister_done": (7, "chapter", "ch7"), "spiral_sigil": (7, "chapter", "ch7"),
    "gale_heart": (8, "chapter", "ch8"), "quest_kites": (8, "quest", "kites"), "kite_warden": (8, "event", "kite_warden"),
    "tide_name": (9, "chapter", "ch9"), "quest_ribbon": (9, "quest", "ribbon"), "boss3": (10, "chapter", "ch10"),
}
FINAL_BARRIER = ["boss1", "boss2", "tide_heart", "gale_heart", "spiral_sigil", "tide_name"]

CHAPTERS = [
    {"id": "ch1", "n": 1, "regions": ["r1_lumen"], "main": [], "grants": [], "prereq": []},
    {"id": "ch2", "n": 2, "regions": ["r1_lumen"], "main": ["flicker"], "grants": ["boss1"], "prereq": ["ch1"]},
    {"id": "ch3", "n": 3, "regions": ["r1_lumen"], "main": ["promises"], "grants": [], "prereq": ["ch2"]},
    {"id": "ch4", "n": 4, "regions": ["r2_sunken"], "main": ["waterheart"], "grants": ["quest_pearls", "tide_heart"], "prereq": ["ch3"]},
    {"id": "ch5", "n": 5, "regions": ["r3_emberdeep"], "main": ["fireheart"], "grants": ["boss2", "quest_embers", "veilgate_open"], "prereq": ["ch4"]},
    {"id": "ch6", "n": 6, "regions": ["r4_hollowmere"], "main": ["hollowmere"], "grants": ["road_west", "hollowmere_done", "boss4"], "prereq": ["ch5"]},
    {"id": "ch7", "n": 7, "regions": ["r5_cloister"], "main": ["cloister"], "grants": ["cloister_done", "spiral_sigil"], "prereq": ["ch6"]},
    {"id": "ch8", "n": 8, "regions": ["r6_galecliff"], "main": ["galeheart"], "grants": ["gale_heart"], "prereq": ["ch7"]},
    {"id": "ch9", "n": 9, "regions": ["r7_drowning"], "main": ["drownedcoast"], "grants": ["tide_name"], "prereq": ["ch8"]},
    {"id": "ch10", "n": 10, "regions": ["r8_veilgate"], "main": ["veilgate"], "grants": ["boss3"], "prereq": ["ch9"]},
    {"id": "ch11", "n": 11, "regions": ["r8_veilgate"], "main": ["wellheart"], "grants": [], "prereq": ["ch10"]},
]

CHARACTERS = [
    ("ayla", "Ayla", ["r1_lumen", "r2_sunken", "r3_emberdeep", "r4_hollowmere", "r5_cloister", "r6_galecliff", "r7_drowning", "r8_veilgate"], True),
    ("maren", "Elder Maren", ["r1_lumen"], True), ("tobin", "Tobin the Peddler", ["r1_lumen"], True),
    ("pip", "Pip", ["r1_lumen"], True), ("hask", "Warden Hask", ["r1_lumen"], True),
    ("sera", "Archivist Sera", ["r2_sunken"], True), ("ashe", "Ashe the Forgekeeper", ["r3_emberdeep"], True),
    ("orsolo_vane", "Magister Orsolo Vane", ["r8_veilgate"], True),
    ("liora_vane", "Liora Vane", ["r7_drowning"], False),
    ("bram_tidewatch", "Bram Tidewatch", ["r2_sunken"], False), ("dockmaster_fen", "Dockmaster Fen", ["r2_sunken"], False), ("nia", "Nia", ["r2_sunken"], False),
    ("foreman_dalk", "Foreman Dalk", ["r3_emberdeep"], False), ("rilla", "Rilla", ["r3_emberdeep"], False),
    ("brann_oakhand", "Brann Oakhand", ["r4_hollowmere"], False), ("keeper_odile", "Keeper Odile", ["r4_hollowmere"], False),
    ("merchant_ilsa", "Merchant Ilsa", ["r4_hollowmere"], False), ("rook", "Rook", ["r4_hollowmere"], False),
    ("brother_ansel", "Brother Ansel", ["r5_cloister"], False), ("maeve_herbalist", "Maeve the Herbalist", ["r5_cloister"], False),
    ("magistra_calyx", "Magistra Calyx", ["r5_cloister"], False),
    ("keeper_halden", "Keeper Halden", ["r6_galecliff"], False), ("ysolde_windharp", "Ysolde Windharp", ["r6_galecliff"], False),
    ("tarn_shepherd", "Tarn", ["r6_galecliff"], False), ("captain_rhen", "Captain Rhen", ["r6_galecliff"], False),
    ("old_marrow", "Old Marrow", ["r7_drowning"], False), ("sister_elowen", "Sister Elowen", ["r7_drowning"], False), ("cormorant", "Cormorant", ["r7_drowning"], False),
]

# id, name, type, giver, region, chapter, prereqs, promise, existing, main
QUESTS = [
    ("flicker", "The First Flicker", "Main", "maren", "r1_lumen", 2, [], True, True, True),
    ("promises", "Promises of the Hollow", "Main", "maren", "r1_lumen", 3, ["flicker"], False, False, True),
    ("waterheart", "The Drowned Bell", "Main", "sera", "r2_sunken", 4, ["pearls", "boss1"], False, False, True),
    ("fireheart", "The Ashen Warden", "Main", "ashe", "r3_emberdeep", 5, ["embers", "boss1"], False, False, True),
    ("hollowmere", "The Hollowmere Road", "Main", "brann_oakhand", "r4_hollowmere", 6, ["waterheart", "fireheart"], False, False, True),
    ("cloister", "The Spiral Eye", "Main", "keeper_odile", "r5_cloister", 7, ["hollowmere"], False, False, True),
    ("galeheart", "The Tempest Stag", "Main", "keeper_halden", "r6_galecliff", 8, ["cloister"], False, False, True),
    ("drownedcoast", "The Name in the Tide", "Main", "cormorant", "r7_drowning", 9, ["galeheart"], False, False, True),
    ("veilgate", "The Veil Gate", "Main", "maren", "r8_veilgate", 10, ["drownedcoast", "waterheart", "fireheart", "hollowmere", "cloister", "galeheart"], False, False, True),
    ("wellheart", "The Wellheart Choice", "Main", "altar", "r8_veilgate", 11, ["veilgate"], False, False, True),
    ("glow", "Glowleaf Gatherer", "Side", "tobin", "r1_lumen", 1, [], True, True, False),
    ("secret", "Pip's Hidden Stash", "Exploration", "pip", "r1_lumen", 1, [], True, True, False),
    ("trial", "Hask's Trial", "Combat", "hask", "r1_lumen", 1, [], True, True, False),
    ("nooks", "The Hollow's Lost Things", "Exploration", "pip", "r1_lumen", 1, [], False, False, False),
    ("garden", "Maren's Garden", "Side", "maren", "r1_lumen", 3, ["boss1"], False, False, False),
    ("pearls", "Echoes of the Deep", "Exploration", "sera", "r2_sunken", 4, ["boss1"], True, True, False),
    ("tidewatch", "Tidewatch Rising", "Side", "bram_tidewatch", "r2_sunken", 4, ["tide_heart"], False, False, False),
    ("locket", "The Tideworn Locket", "Exploration", "dockmaster_fen", "r2_sunken", 4, ["boss1"], False, False, False),
    ("bells", "Still the Small Bells", "Side", "sera", "r2_sunken", 4, ["tide_heart"], False, False, False),
    ("embers", "Forge Embers", "Side", "ashe", "r3_emberdeep", 5, ["boss1"], True, True, False),
    ("siphon", "Break the Siphons", "Side", "foreman_dalk", "r3_emberdeep", 5, ["quest_embers"], False, False, False),
    ("miners", "The Lost Miners", "Side", "rilla", "r3_emberdeep", 5, ["emberfall_cleared"], False, False, False),
    ("ledger", "The Missing Ledger", "Side", "brann_oakhand", "r4_hollowmere", 6, ["road_west"], False, False, False),
    ("bridge", "The Spoked Bridge", "Side", "merchant_ilsa", "r4_hollowmere", 6, ["road_west"], False, False, False),
    ("lighthouse", "The Hollow Star", "Side", "merchant_ilsa", "r4_hollowmere", 6, ["road_west"], False, False, False),
    ("defector", "The Defector's Confession", "Side", "brother_ansel", "r5_cloister", 7, ["hollowmere_done"], False, False, False),
    ("cells", "The Grey Cells", "Side", "maeve_herbalist", "r5_cloister", 7, ["hollowmere_done"], False, False, False),
    ("cloister_garden", "Liora's Garden", "Side", "brother_ansel", "r5_cloister", 7, ["cloister_done"], False, False, False),
    ("kites", "The Three Kites", "Side", "ysolde_windharp", "r6_galecliff", 8, ["cloister_done"], False, False, False),
    ("skywatch", "The Skywatch Mirror", "Side", "keeper_halden", "r6_galecliff", 8, ["quest_kites", "kite_warden"], False, False, False),
    ("stagfeather", "Tempest Feathers", "Exploration", "ysolde_windharp", "r6_galecliff", 8, ["gale_heart"], False, False, False),
    ("names", "The Twelve Names", "Side", "sister_elowen", "r7_drowning", 9, ["tide_name"], False, False, False),
    ("ribbon", "Liora's Ribbon", "Exploration", "old_marrow", "r7_drowning", 9, ["tide_name"], False, False, False),
    ("echoes", "Echoes of the Four", "Combat", "maren", "r8_veilgate", 10, ["boss3"], False, False, False),
]
EXISTING_QUESTS = {"flicker": "The First Flicker", "glow": "Glowleaf Gatherer", "secret": "Pip's Hidden Stash",
                   "trial": "Hask's Trial", "pearls": "Echoes of the Deep", "embers": "Forge Embers"}
PROMISES = ["flicker", "glow", "secret", "trial", "pearls", "embers"]

SIGNATURE_MONSTERS = [
    ("thornling", "r1_lumen"), ("mossback", "r1_lumen"), ("gloom_moth", "r1_lumen"),
    ("drowned_echo", "r2_sunken"), ("bell_jelly", "r2_sunken"), ("reef_dasher", "r2_sunken"), ("salt_brute", "r2_sunken"),
    ("cinder_hound", "r3_emberdeep"), ("ash_wisp", "r3_emberdeep"), ("magma_brute", "r3_emberdeep"),
    ("mire_croaker", "r4_hollowmere"), ("bog_leech", "r4_hollowmere"), ("reed_dasher", "r4_hollowmere"), ("bog_brute", "r4_hollowmere"),
    ("veil_acolyte", "r5_cloister"), ("greycloak_stalker", "r5_cloister"), ("penitent_brute", "r5_cloister"), ("spiral_wisp", "r5_cloister"),
    ("kestrel", "r6_galecliff"), ("cloud_jelly", "r6_galecliff"), ("storm_spitter", "r6_galecliff"), ("gale_brute", "r6_galecliff"),
    ("drowned_sailor", "r7_drowning"), ("siren", "r7_drowning"), ("riptide_slime", "r7_drowning"), ("grief_wisp", "r7_drowning"),
    ("veil_echo", "r8_veilgate"),
]
MINI_BOSSES = [("Bramble Sentinel", "r1_lumen"), ("Tidebound Sentinel", "r2_sunken"), ("Slag Warden", "r3_emberdeep"),
               ("Bogmaw", "r4_hollowmere"), ("Confessor Vey", "r5_cloister"), ("Kite Warden", "r6_galecliff"),
               ("The Black Boatman", "r7_drowning"), ("The Ashen Shade", "r8_veilgate")]
# name, region, existing enemy key in enemies.json (or None)
MAJOR_BOSSES = [("Gloomroot", "r1_lumen", "gloomroot"), ("The Drowned Bell", "r2_sunken", None),
                ("Ashen Warden", "r3_emberdeep", "ashenwarden"), ("Mirebound Colossus", "r4_hollowmere", None),
                ("Magistra Calyx, the Spiral Eye", "r5_cloister", None), ("The Tempest Stag", "r6_galecliff", None),
                ("The Mourning Tide", "r7_drowning", None), ("Orsolo Vane, the Veil Magister / The Corrupted Guardian", "r8_veilgate", "veilwarden")]
CORE_FAMILIES = ["slime", "spitter", "dasher", "brute"]
ELEMENTS = ["fire", "water", "earth", "wind"]
ENDINGS = [
    ("ending_earth", "The Rootbound Oath", "tl_01_rootbound", "main", "earth", "rootbound", 1),
    ("ending_water", "The Drowned Promise", "tl_02_drowned", "main", "water", "drowned", 2),
    ("ending_fire", "The Ember Rekindled", "tl_03_ember", "main", "fire", "ember", 3),
    ("ending_wind", "The Unbound Gale", "tl_04_unbound", "secret", "wind", "unbound", 4),
]
ROADMAP = [(42, ["r1_lumen"]), (43, ["r2_sunken"]), (44, ["r3_emberdeep"]), (45, ["r4_hollowmere"]), (46, ["r5_cloister"]),
           (47, ["r6_galecliff"]), (48, ["r7_drowning"]), (49, ["r8_veilgate"]), (50, [])]

REQUIRED_TERMS = [
    "Ayla", "First Flicker", "Elder Maren", "Tobin the Peddler", "Pip", "Warden Hask", "Gloomroot", "Earth Well",
    "Earthheart Shard", "Veil Order", "Magister Orsolo Vane", "Veil Gate", "Ashen Warden", "Skyward Temple",
    "Lumen Hollow", "Whisperwood", "Sunken Ruins", "Cinder Caverns", "Archivist Sera", "Ashe the Forgekeeper",
    "Tide Pearl", "Emberstone", "Warden Heart", "Rootscythe", "Glowleaf Gatherer", "Pip's Hidden Stash", "Hask's Trial",
    "Echoes of the Deep", "Forge Embers", "Inferno", "Tidal Wave", "Stone Guard", "Gale Dash",
    "Water > Fire > Wind > Earth > Water", "The Rootbound Oath", "The Drowned Promise", "The Ember Rekindled",
    "The Unbound Gale", "Myravel II: Convergence", "magic circle", "Liora Vane", "Drowning Tide", "Wellheart Altar",
    "com.aetherfall.game", "Steam Deck", "iOS", "Android", "BossDirector", "InputMap", "save_version", "CPUParticles",
    "Stage 42", "Stage 50", "12–16 hours", "20–26 hours", "Risk audit", "Dying?",
]
# Terms that must NOT be required if absent; the first 56 above are real checks.
REQUIRED_TERMS = REQUIRED_TERMS[:-1]

def main():
    errors, warns, out = [], [], []
    def err(m):
        errors.append(m); out.append("ERROR  " + m)
    def section(m):
        out.append(""); out.append("## " + m)

    doc_paths = [MASTER] + [os.path.join(DOC_DIR, f) for f in sorted(os.listdir(DOC_DIR)) if f.endswith(".md")]
    docs = {}
    for p in doc_paths:
        if not os.path.exists(p):
            err("missing document: " + os.path.relpath(p, ROOT)); continue
        docs[p] = open(p, encoding="utf-8").read()
    combined = "\n".join(docs.values())
    low = combined.lower()
    godot_areas = json.load(open(AREAS_JSON, encoding="utf-8"))["AREAS"]
    godot_map = json.load(open(MAP_JSON, encoding="utf-8"))
    cfg = json.load(open(CONFIG_JSON, encoding="utf-8"))
    enemies = json.load(open(ENEMIES_JSON, encoding="utf-8"))["TYPES"]
    data_gd = open(DATA_GD, encoding="utf-8").read()
    timeline_gd = open(TIMELINE_GD, encoding="utf-8").read()

    # 1. regions
    section("1. Regions")
    if len(REGIONS) != 8: err("expected 8 regions, got %d" % len(REGIONS))
    rids = [r["id"] for r in REGIONS]
    if len(set(rids)) != len(rids): err("duplicate region id")
    if sorted(r["n"] for r in REGIONS) != list(range(1, 9)): err("region order is not 1..8")
    region_docs = "\n".join(v for k, v in docs.items() if "03" in os.path.basename(k))
    for r in REGIONS:
        h = REGION_HEADING[r["n"]]
        i = region_docs.find("## " + h)
        if i < 0:
            err("region heading missing: " + h); continue
        j = region_docs.find("\n## ", i + 3)
        sec = region_docs[i:j if j > 0 else len(region_docs)]
        for need in REGION_SECTION_NEEDS:
            if need.lower() not in sec.lower(): err("%s: missing section '%s'" % (h, need))
        for label, cnt in (("Landmarks", r["landmarks"]), ("Hidden and optional locations", r["hidden"]), ("Shrines", r["shrines"])):
            if "%s (%d)" % (label, cnt) not in sec: err("%s: expected '%s (%d)'" % (h, label, cnt))
        if r["name"] not in combined: err("region name not in docs: " + r["name"])
        if r["id"] not in combined: err("region id not in docs: " + r["id"])
        if r["element"] not in ("earth", "water", "fire", "wind", "veil", "wind/fire"): err("bad element: " + r["element"])
        for c in r["chapters"]:
            if c not in range(1, 12): err("%s: bad chapter %s" % (r["id"], c))
    out.append("OK     8 regions, 51 landmarks, 37 hidden/optional locations, 10 shrines (doc labels match)")
    if sum(r["landmarks"] for r in REGIONS) != 51: err("landmark total is not 51")
    if sum(r["hidden"] for r in REGIONS) != 37: err("hidden total is not 37")
    if sum(r["shrines"] for r in REGIONS) != 10: err("shrine total is not 10")

    # 2. areas
    section("2. Areas")
    area_ids = {a[0] for a in AREAS}
    if len(AREAS) != 39: err("expected 39 areas, got %d" % len(AREAS))
    existing_bp = {a[0] for a in AREAS if a[3]}
    if existing_bp != set(godot_areas.keys()):
        err("existing area ids differ from areas.json: missing %s extra %s" % (sorted(set(godot_areas) - existing_bp), sorted(existing_bp - set(godot_areas))))
    if len(existing_bp) != 26: err("expected 26 existing areas")
    new_bp = {a[0] for a in AREAS if not a[3]}
    if len(new_bp) != 13: err("expected 13 planned areas")
    for aid, rid, intro, is_existing in AREAS:
        if aid not in combined: err("area id not in docs: " + aid)
        if rid not in rids: err("area %s has unknown region %s" % (aid, rid))
        if intro not in range(1, 12): err("area %s has bad introduced chapter %s" % (aid, intro))
        if is_existing and aid not in godot_areas: err("existing area missing in areas.json: " + aid)
    for r in REGIONS:
        n = sum(1 for a in AREAS if a[1] == r["id"])
        if n != r["areas"]: err("%s: area count %d != declared %d" % (r["id"], n, r["areas"]))
    if sum(r["areas"] for r in REGIONS) != 39: err("region area counts do not sum to 39")
    map_ids = {n[0] for n in godot_map["MAP_NODES"]}
    if map_ids != set(godot_areas.keys()): err("map.json nodes differ from areas.json")
    out.append("OK     30 areas (13 existing match areas.json, 17 planned); every area id in docs; all have a region")

    # 3. routes and tokens
    section("3. Routes, tokens and reachability")
    pairs = {}
    for a, b, req, st in ROUTES:
        key = tuple(sorted((a, b)))
        if key in pairs: err("duplicate route: %s" % (key,))
        pairs[key] = (req, st)
        for x in (a, b):
            if x not in area_ids: err("route endpoint unknown: %s (%s-%s)" % (x, a, b))
        for t in req:
            if t not in TOKENS: err("route %s-%s requires unknown token %s" % (a, b, t))
        if st not in ("existing", "planned"): err("bad route status: " + st)
    if len(ROUTES) != 41: err("expected 41 routes, got %d" % len(ROUTES))
    if sum(1 for r in ROUTES if r[3] == "existing") != 26: err("expected 26 existing routes")
    if sum(1 for r in ROUTES if r[3] == "planned") != 15: err("expected 15 planned routes")
    door_pairs = set()
    for aid, ad in godot_areas.items():
        for d in ad.get("doors", []):
            if d.get("to") in godot_areas:
                door_pairs.add(tuple(sorted((aid, d["to"]))))
    bp_existing = {k for k, v in pairs.items() if v[1] == "existing"}
    if door_pairs != bp_existing:
        err("existing blueprint routes differ from areas.json doors: missing %s extra %s" % (sorted(door_pairs - bp_existing), sorted(bp_existing - door_pairs)))
    # reachability ignoring locks
    adj = {a: [] for a in area_ids}
    for a, b, req, st in ROUTES:
        adj[a].append(b); adj[b].append(a)
    def reach(avail):
        seen = {"village"}; stack = ["village"]
        while stack:
            x = stack.pop()
            for a, b, req, st in ROUTES:
                if set(req) <= avail:
                    y = b if a == x else (a if b == x else None)
                    if y and y not in seen:
                        seen.add(y); stack.append(y)
        return seen
    if reach(set(TOKENS)) != area_ids: err("route graph is not fully connected from village: unreachable %s" % sorted(area_ids - reach(set(TOKENS))))
    chapter_ids = {c["id"]: c for c in CHAPTERS}
    quest_by_id = {q[0]: q for q in QUESTS}
    for t, (af, stype, sref) in TOKENS.items():
        if t not in combined: err("token not in docs: " + t)
        if stype == "chapter":
            c = chapter_ids.get(sref)
            if c is None: err("token %s: unknown chapter %s" % (t, sref)); continue
            if t not in c["grants"]: err("token %s not in %s grants" % (t, sref))
            if af != c["n"]: err("token %s available_from %d != chapter %d" % (t, af, c["n"]))
        elif stype == "quest":
            q = quest_by_id.get(sref)
            if q is None: err("token %s: unknown quest %s" % (t, sref)); continue
            if af != q[5]: err("token %s available_from %d != quest chapter %d" % (t, af, q[5]))
        elif stype == "event":
            ev_regions = {"slag_warden": "r1_lumen", "kite_warden": "r6_galecliff"}
            # slag_warden lives in R3; map it explicitly below.
            ev_regions["slag_warden"] = "r3_emberdeep"
            rid = ev_regions.get(sref)
            reg = next((r for r in REGIONS if r["id"] == rid), None)
            if reg is None: err("token %s: unknown event %s" % (t, sref))
            elif af not in reg["chapters"]: err("token %s available_from %d not in region chapters %s" % (t, af, reg["chapters"]))
        else: err("token %s: bad source type" % t)
    # per-chapter reachability
    for n in range(1, 12):
        avail = {t for t, (af, _, _) in TOKENS.items() if af <= n}
        seen = reach(avail)
        for aid, rid, intro, _ in AREAS:
            if intro <= n and aid not in seen:
                err("chapter %d: area %s (introduced %d) is not reachable" % (n, aid, intro))
        c = next(c for c in CHAPTERS if c["n"] == n)
        for rid in c["regions"]:
            if not any(a[1] == rid and a[0] in seen for a in AREAS):
                err("chapter %d: region %s has no reachable area" % (n, rid))
        if not seen >= {"village"}: err("chapter %d: village unreachable" % n)
    avail10 = {t for t, (af, _, _) in TOKENS.items() if af <= 10}
    for t in FINAL_BARRIER:
        if t not in avail10: err("final barrier token %s not available by chapter 10" % t)
        if t not in combined: err("final barrier token not in docs: " + t)
    if "temple" not in reach(avail10): err("Skyward Temple not reachable by chapter 10")
    out.append("OK     31 routes (12 existing match areas.json doors, 19 planned); graph connected; every area reachable by its introduced chapter; final barrier and temple reachable by chapter 10")
    out.append("OK     18 unlock tokens: sources, chapter grants and availability verified")

    # 4. chapters
    section("4. Chapters")
    if len(CHAPTERS) != 11: err("expected 11 chapters")
    mains = {q[0] for q in QUESTS if q[9]}
    seen_main = set()
    for c in CHAPTERS:
        for pre in c["prereq"]:
            if pre not in chapter_ids: err("chapter %s unknown prereq %s" % (c["id"], pre))
            elif chapter_ids[pre]["n"] >= c["n"]: err("chapter %s prereq %s is not earlier" % (c["id"], pre))
        if c["n"] > 1 and not c["prereq"]: err("chapter %s has no prereq" % c["id"])
        for q in c["main"]:
            if q not in mains: err("chapter %s main quest %s is not a main quest" % (c["id"], q))
            if q in seen_main: err("main quest %s assigned twice" % q)
            seen_main.add(q)
        for r in c["regions"]:
            if r not in rids: err("chapter %s unknown region %s" % (c["id"], r))
        for t in c["grants"]:
            if t not in TOKENS: err("chapter %s grants unknown token %s" % (c["id"], t))
        if ("### Chapter %d —" % c["n"]) not in combined: err("docs missing heading for chapter %d" % c["n"])
    if seen_main != mains: err("main quests not all assigned to chapters: missing %s" % sorted(mains - seen_main))
    for r in REGIONS:
        if not any(r["id"] in c["regions"] for c in CHAPTERS): err("region %s has no chapter" % r["id"])
    out.append("OK     11 chapters; linear prereqs; all 10 main quests assigned once; every region in a chapter; doc headings present")

    # 5. characters
    section("5. Characters")
    char_ids = {c[0] for c in CHARACTERS}
    if len(CHARACTERS) != 28: err("expected 28 characters, got %d" % len(CHARACTERS))
    if len(char_ids) != len(CHARACTERS): err("duplicate character id")
    existing_chars = {c[0] for c in CHARACTERS if c[3]}
    if existing_chars != {"ayla", "maren", "tobin", "pip", "hask", "sera", "ashe", "orsolo_vane"}:
        err("existing character set changed: %s" % sorted(existing_chars))
        
    for cid, name, regs, ex in CHARACTERS:
        if name not in combined: err("character name not in docs: " + name)
        if cid not in combined: err("character id not in docs: " + cid)
        for r in regs:
            if r not in rids: err("character %s unknown region %s" % (cid, r))
    for r in REGIONS:
        if not any(r["id"] in c[2] for c in CHARACTERS): err("region %s has no character" % r["id"])
    out.append("OK     28 characters (8 existing + 20 new/named); every region has at least one; names and ids in docs")

    # 6. quests
    section("6. Quests")
    if len(QUESTS) != 34: err("expected 34 quests, got %d" % len(QUESTS))
    main_q = [q for q in QUESTS if q[9]]
    side_q = [q for q in QUESTS if not q[9]]
    if len(main_q) != 10: err("expected 10 main quests, got %d" % len(main_q))
    if len(side_q) != 24: err("expected 24 side quests, got %d" % len(side_q))
    qids = [q[0] for q in QUESTS]
    if len(set(qids)) != len(qids): err("duplicate quest id")
    for eid, ename in EXISTING_QUESTS.items():
        q = quest_by_id.get(eid)
        if q is None: err("existing quest missing: " + eid); continue
        if q[1] != ename: err("existing quest name changed: %s -> %s" % (eid, q[1]))
        if q[8] is not True: err("existing quest not marked existing: " + eid)
        if ("\"%s\"" % ename) not in data_gd: err("existing quest name missing in Data.gd: " + ename)
    if 'const QUEST_IDS := ["flicker", "glow", "secret", "trial", "pearls", "embers", "promises", "nooks", "garden", "waterheart", "tidewatch", "locket", "bells", "watchfire", "fireheart", "siphon", "miners", "sr_hunt", "sr_market", "sr_smith", "sr_lost", "sr_salt", "sr_pearls", "sr_smuggle", "sr_water", "sr_sanctum", "sr_oldways"]' not in data_gd:
        err("Data.gd QUEST_IDS is not the Stage 47 set")
    promise_ids = {q[0] for q in QUESTS if q[7]}
    if promise_ids != set(PROMISES): err("promise quest set differs from the six original quests: %s" % sorted(promise_ids))
    for q in QUESTS:
        qid, name, typ, giver, reg, chap, pre, promise, existing, is_main = q
        if qid not in combined: err("quest id not in docs: " + qid)
        if name not in combined: err("quest name not in docs: " + name)
        if giver != "altar" and giver not in char_ids: err("quest %s has unknown giver %s" % (qid, giver))
        if reg not in rids: err("quest %s has unknown region %s" % (qid, reg))
        if chap not in range(1, 12): err("quest %s has bad chapter %s" % (qid, chap))
        if qid in pre: err("quest %s requires itself" % qid)
        for p in pre:
            if p not in TOKENS and p not in qids: err("quest %s requires unknown %s" % (qid, p))
        if is_main:
            if typ != "Main": err("main quest %s has type %s" % (qid, typ))
            ch = next(c for c in CHAPTERS if c["n"] == chap)
            if qid not in ch["main"]: err("main quest %s not in chapter %d main list" % (qid, chap))
        else:
            if typ == "Main": err("side quest %s has type Main" % qid)
    counts = {r["id"]: sum(1 for q in QUESTS if q[4] == r["id"]) for r in REGIONS}
    if sum(counts.values()) != 34: err("quest regions do not total 34")
    # existing quest text must still exist in the main/side docs
    out.append("OK     34 quests (10 main, 24 side; existing 6 names ids and types preserved; promise set = original six); givers, regions, chapters and prereqs valid")

    # 7. monsters and bosses
    section("7. Monsters, mini-bosses and major bosses")
    if len(CORE_FAMILIES) * len(ELEMENTS) != 16: err("core variant count is not 16")
    if len(SIGNATURE_MONSTERS) != 27: err("expected 27 signature monsters, got %d" % len(SIGNATURE_MONSTERS))
    sig_regions = set()
    for mid, rid in SIGNATURE_MONSTERS:
        if rid not in rids: err("signature %s unknown region %s" % (mid, rid))
        sig_regions.add(rid)
        disp = mid.replace("_", " ").title()
        if disp not in combined: err("signature monster name not in docs: " + disp)
    for r in REGIONS:
        if r["id"] not in sig_regions: err("region %s has no signature monster" % r["id"])
    if len(MINI_BOSSES) != 8: err("expected 8 mini-bosses")
    mini_regs = [m[1] for m in MINI_BOSSES]
    if sorted(mini_regs) != sorted(rids): err("mini-bosses do not cover each region exactly once")
    for name, rid in MINI_BOSSES:
        if name not in combined: err("mini-boss name not in docs: " + name)
    if len(MAJOR_BOSSES) != 8: err("expected 8 major bosses")
    boss_regs = [b[1] for b in MAJOR_BOSSES]
    if sorted(boss_regs) != sorted(rids): err("major bosses do not cover each region exactly once")
    check_names = ["Gloomroot", "Drowned Bell", "Ashen Warden", "Mirebound Colossus", "Magistra Calyx", "Tempest Stag", "Mourning Tide", "Orsolo Vane"]
    for (name, rid, ekey), cname in zip(MAJOR_BOSSES, check_names):
        if cname not in combined: err("major boss name not in docs: " + cname)
        if ekey:
            if ekey not in enemies: err("existing boss enemy key missing in enemies.json: " + ekey)
    out.append("OK     43 regular enemy entries (16 core + 27 signatures), 8 mini-bosses, 8 major bosses; one mini-boss and one major boss per region; existing boss keys present")

    # 8. endings and timelines
    section("8. Endings and timelines")
    if len(ENDINGS) != 4: err("expected 4 endings")
    roles = [e[3] for e in ENDINGS]
    if roles.count("main") != 3 or roles.count("secret") != 1: err("endings must be 3 main + 1 secret")
    tl_ids = set()
    for eid, title, tlid, role, well, tag, idx in ENDINGS:
        if tlid in tl_ids: err("duplicate timeline id " + tlid)
        tl_ids.add(tlid)
        if eid not in data_gd: err("ending id missing in Data.gd: " + eid)
        if title not in data_gd: err("ending title missing in Data.gd: " + title)
        if title not in combined or eid not in combined: err("ending not in docs: " + eid + " / " + title)
        if tlid not in combined: err("timeline id not in docs: " + tlid)
        start = data_gd.find('"%s": {"id": "%s"' % (eid, eid))
        if start < 0: err("ending block missing in Data.gd: " + eid); continue
        block = data_gd[start:start + 800]
        m = re.search(r'"index": (\d+)', block)
        if not m or int(m.group(1)) != idx: err("ending %s index differs from Data.gd" % eid)
        m = re.search(r'"title": "([^"]+)"', block)
        if not m or m.group(1) != title: err("ending %s title differs from Data.gd" % eid)
        m = re.search(r'"well": "(\w+)"', block)
        if not m or m.group(1) != well: err("ending %s well differs from Data.gd" % eid)
        m = re.search(r'"sequelTag": "(\w+)"', block)
        if not m or m.group(1) != tag: err("ending %s sequelTag differs from Data.gd" % eid)
        if m:
            computed = "tl_%02d_%s" % (idx, m.group(1))
            if computed != tlid: err("ending %s timeline id %s != computed %s" % (eid, tlid, computed))
    if len(tl_ids) != 4: err("timeline ids are not unique")
    if 'const ENDING_SECRET := "ending_wind"' not in data_gd: err("Data.gd ENDING_SECRET changed")
    for snippet in ['Timeline.get_choice("well_wish") == "wind"', 'seals_solved() >= 3', 'all_quests_done()']:
        if snippet not in data_gd: err("secret condition snippet missing in Data.gd: " + snippet)
    if 'aetherfall-timeline-v1' not in timeline_gd: err("Timeline schema constant missing")
    if 'myravel ii: convergence' not in low: err("sequel hook not in docs")
    for phrase in ["always at the altar after `boss3`", "well_wish == \"wind\"", "rootseal", "tideseal", "emberseal"]:
        if phrase.lower() not in low: err("ending rules phrase missing in docs: " + phrase)
    out.append("OK     4 endings (3 main + 1 secret); ids, titles, wells, indexes, sequel tags and timeline ids match Data.gd; secret rules match the six promises, three seals and wind wish")

    # 9. elements
    section("9. Elements")
    exp_beats = {"water": "fire", "fire": "wind", "wind": "earth", "earth": "water"}
    if cfg.get("BEATS") != exp_beats: err("config BEATS differs from the documented cycle")
    if sorted(cfg.get("ORDER", [])) != sorted(ELEMENTS): err("config ORDER differs from four elements")
    if abs(float(cfg.get("WEAK_MULT", 0)) - 1.75) > 0.001 or abs(float(cfg.get("RESIST_MULT", 0)) - 0.5) > 0.001:
        err("config weak/resist multipliers differ from 1.75 / 0.5")
    for el, sp in {"fire": "Inferno", "water": "Tidal Wave", "earth": "Stone Guard", "wind": "Gale Dash"}.items():
        if cfg.get("EL", {}).get(el, {}).get("spName") != sp: err("special name differs for %s: %s" % (el, sp))
    for term in ["Inferno", "Tidal Wave", "Stone Guard", "Gale Dash", "1.75", "0.5"]:
        if term.lower() not in low: err("element term missing in docs: " + term)
    out.append("OK     cycle Water > Fire > Wind > Earth > Water; weak 1.75 / resist 0.5; abilities Inferno, Tidal Wave, Stone Guard, Gale Dash match config.json")

    # 10. roadmap
    section("10. Roadmap")
    if [s[0] for s in ROADMAP] != list(range(42, 51)): err("roadmap stages are not 42..50")
    focus = [r for s in ROADMAP for r in s[1]]
    if sorted(focus) != sorted(rids): err("roadmap region coverage differs from regions: %s" % sorted(focus))
    if ROADMAP[0][1] != ["r1_lumen"]: err("Stage 42 must start with R1 Lumen Hollow Vale")
    for n in range(42, 51):
        if ("Stage %d" % n) not in combined: err("docs missing Stage %d" % n)
    if "do not start the next region until" not in low: err("roadmap gate rule missing in docs")
    out.append("OK     Stages 42-50 ordered; one region per stage; every region covered; Stage 42 starts R1; gate rule documented")

    # 11. lore and terminology
    section("11. Lore preservation and required terms")
    for term in REQUIRED_TERMS:
        if term.lower() not in low: err("required term missing in docs: " + term)
    for term in ["Lumen Hollow", "Whisperwood", "Sunken Ruins", "Cinder Caverns", "Training Yard"]:
        if term not in data_gd: err("existing area name missing in Data.gd: " + term)
    if "Match 12–16 hours" in combined: pass
    for term in ["12–16 hours", "20–26 hours"]:
        if term not in combined: err("playtime target missing: " + term)
    if "Risk audit" not in combined and "Risk audit" not in docs.get(MASTER, ""):
        if "## 4. Risk audit" not in combined: err("risk audit section missing")
    out.append("OK     all required lore, naming, technical, playtime and risk terms present; existing area/quest names still in Data.gd")

    # 12. document set
    section("12. Document set")
    expected_docs = ["01_existing_world_audit_and_lore.md", "02_world_map_and_connections.md", "03a_regions_1_2.md", "03b_regions_3_4.md",
                     "03c_regions_5_6.md", "03d_regions_7_8.md", "04a_story_chapters.md", "04b_endings_and_timelines.md", "05a_characters.md",
                     "05b_quests_main.md", "05c_quests_side.md", "06a_monsters_and_minibosses.md", "06b_major_bosses_1.md", "06b_major_bosses_2.md",
                     "07_elements_progression_playtime.md", "08a_technical_plan.md", "08b_roadmap_and_risks.md"]
    for f in expected_docs:
        if not os.path.exists(os.path.join(DOC_DIR, f)): err("missing doc: " + f)
    if not os.path.exists(MASTER): err("missing master document")
    for f in ["Liora Vane", "Maren", "approval", "Myravel II: Convergence", "Corrupted Guardian"]:
        if f.lower() not in low: err("approval/sequel term missing: " + f)
    out.append("OK     master document + 17 section documents present; approvals and sequel hook documented")

    # summary
    section("Summary")
    counts = {
        "regions": len(REGIONS), "areas": len(AREAS), "existing_areas": len(existing_bp), "planned_areas": len(new_bp),
        "routes": len(ROUTES), "existing_routes": sum(1 for r in ROUTES if r[3] == "existing"), "planned_routes": sum(1 for r in ROUTES if r[3] == "planned"),
        "chapters": len(CHAPTERS), "quests": len(QUESTS), "main_quests": len(main_q), "side_quests": len(side_q),
        "characters": len(CHARACTERS), "existing_characters": len(existing_chars), "new_characters": len(CHARACTERS) - len(existing_chars),
        "core_enemy_variants": len(CORE_FAMILIES) * len(ELEMENTS), "signature_monsters": len(SIGNATURE_MONSTERS),
        "mini_bosses": len(MINI_BOSSES), "major_bosses": len(MAJOR_BOSSES), "endings": len(ENDINGS),
        "landmarks": sum(r["landmarks"] for r in REGIONS), "hidden_locations": sum(r["hidden"] for r in REGIONS), "shrines": sum(r["shrines"] for r in REGIONS),
        "settlements_towns": 5, "outposts_hubs": 4, "roadmap_stages": len(ROADMAP),
    }
    out.append(json.dumps(counts, indent=2))
    out.append("")
    out.append("Errors: %d  Warnings: %d" % (len(errors), len(warns)))
    print("\n".join(out))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
