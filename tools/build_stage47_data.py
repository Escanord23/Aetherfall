#!/usr/bin/env python3
"""Stage 47: Sunken Ruins (MYRAVEL Region 2 expansion) data builder.

Adds nine areas (Nerathis city, its library and palace, Pearlhaven, Oldwater,
the Hidden Quarter, Drowned Sanctum, Deep Hall and Throne of Tides), extends
Sunken Ruins and Tidewatch with new doors and dressing, registers the new
locations/routes/landmarks on the world map, the new monsters, items, gear and
dialogue. Run once from the repo root:  python3 tools/build_stage47_data.py
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
D = os.path.join(ROOT, "godot", "data")


def load(n):
    with open(os.path.join(D, n), encoding="utf-8") as f:
        return json.load(f)


def save(n, obj):
    with open(os.path.join(D, n), "w", encoding="utf-8") as f:
        json.dump(obj, f, indent=1, ensure_ascii=True)
        f.write("\n")


def door(x, y, w, h, to, sp, label, req=None, deny=None, **kw):
    d = {"x": x, "y": y, "w": w, "h": h, "to": to, "sp": sp, "label": label}
    if req:
        d["req"] = req
    if deny:
        d["deny"] = deny
    d.update(kw)
    return d


# ================================================================== areas
def build_areas():
    data = load("areas.json")
    A = data["AREAS"]

    # ---- Sunken Ruins: new east road to Nerathis
    if not any(d.get("to") == "nerathis" for d in A["ruins"]["doors"]):
        A["ruins"]["doors"].append(door(990, 540, 30, 90, "nerathis", [95, 500], "Nerathis", label_x=900, label_y=470))

    # ---- Tidewatch: east road to Nerathis and the Stage 47 people/props/signs
    if not any(d.get("to") == "nerathis" for d in A["tidewatch"]["doors"]):
        A["tidewatch"]["doors"].append(door(990, 300, 30, 90, "nerathis", [1180, 800], "Nerathis", label_x=920, label_y=240))
    A["tidewatch"]["sr_npcs"] = [
        ["farmer_odo", 250, 500, "Farmer Odo"],
        ["netmender_sila", 760, 300, "Netmender Sila"],
    ]
    A["tidewatch"]["sr_props"] = [
        {"id": "plot_1", "x": 200, "y": 580, "label": "Touch the flooded field"},
        {"id": "plot_2", "x": 290, "y": 590, "label": "Touch the flooded field"},
        {"id": "plot_3", "x": 380, "y": 600, "label": "Touch the flooded field"},
        {"id": "tide_3", "x": 840, "y": 560, "label": "Touch the restless tide pool"},
    ]
    A["tidewatch"]["sr_signs"] = [
        {"x": 430, "y": 540, "tex": "board", "label": "Tidewatch Fields", "lines": [
            "A slate in Bram's hand: \"Salt air is good for cabbages. Salt water is not.\"",
            "Below it, in Odo's scratchy letters: \"When the fields flood, break the crust with Earth and the sea drains back through the old furrows.\"",
        ]},
    ]

    # ---- Nerathis: the drowned city, hub of the Sunken Ruins
    A["nerathis"] = {
        "name": "Nerathis",
        "size": [1400, 880],
        "grass": "sr_stone",
        "path_tex": "sr_path",
        "trees": 0,
        "spawn": [95, 500],
        "tint": [0x2a6a7a, 0.10],
        "shrine": [760, 780],
        "paths": [[600, 500, 1040, 34], [700, 400, 36, 560], [330, 430, 40, 340], [330, 560, 36, 260],
                  [540, 420, 36, 200], [1120, 480, 36, 640], [1040, 700, 36, 260], [1080, 620, 420, 30]],
        "deco": [["sr_coral_a", 16], ["sr_coral_b", 10], ["sr_coral_c", 14], ["sr_kelp", 12], ["sr_anemone", 10]],
        "props": [
            ["sr_arch", 118, 455],
            ["sr_library", 330, 190], ["sr_palace", 700, 150], ["sr_forge", 330, 690],
            ["sr_house_a", 1080, 220], ["sr_house_b", 1230, 300], ["sr_house_c", 1040, 430],
            ["sr_house_a", 1208, 560], ["sr_house_b", 1120, 660],
            ["sr_stall", 470, 290], ["sr_stall", 610, 350],
            ["sr_column", 420, 230], ["sr_column", 250, 430], ["sr_column", 250, 580], ["sr_column", 640, 230],
            ["sr_column", 760, 230], ["sr_column", 560, 540], ["sr_column", 880, 500], ["sr_column", 960, 560],
            ["sr_column", 560, 660], ["sr_column", 860, 700], ["sr_column", 1180, 180], ["sr_column", 1290, 500],
            ["sr_bridge", 950, 500], ["sr_bridge", 700, 620],
            ["sr_dock", 1010, 830], ["sr_dock", 1120, 820], ["sr_boat", 1065, 800],
            ["sr_coral_b", 1290, 660], ["sr_coral_a", 1100, 790], ["sr_coral_c", 190, 760], ["sr_coral_b", 1340, 400],
            ["s18_crate", 1150, 780], ["s18_barrel", 990, 780], ["s18_crate", 430, 320], ["s18_basket", 520, 310],
            ["s16_bench", 660, 360], ["s16_bench", 860, 420],
        ],
        "npcs": [
            ["captain_orla", 230, 480, "Captain Orla"],
            ["mira_vell", 520, 400, "Mira Vell"],
            ["brannoch", 440, 735, "Brannoch"],
            ["little_pell", 1160, 350, "Little Pell"],
        ],
        "doors": [
            door(10, 500, 30, 90, "ruins", [950, 520], "Sunken Ruins"),
            door(330, 266, 70, 24, "nerathis_library", [340, 300], "Library of Tides"),
            door(700, 244, 72, 24, "nerathis_palace", [360, 320], "Palace of Tides"),
            door(1390, 300, 24, 90, "pearlhaven", [90, 400], "Pearlhaven"),
            door(260, 868, 100, 22, "oldwater", [500, 90], "Oldwater"),
            door(1180, 868, 100, 22, "tidewatch", [930, 300], "Tidewatch Landing"),
            door(1390, 720, 26, 74, "hidden_quarter", [90, 420], "Hidden Quarter", req="sr_hidden_open",
                 deny="A cracked sea-wall hides a narrow stair. The stone looks weak to Earth."),
        ],
        "sr_props": [
            {"id": "market_shop", "x": 470, "y": 345, "label": "Browse Mira's market stall"},
            {"id": "smith_forge", "x": 420, "y": 710, "label": "Warm at Brannoch's forge"},
            {"id": "inn_nera", "x": 1208, "y": 630, "label": "Rest at the Drowned Lamp (5 gold)"},
            {"id": "harbor_clue", "x": 1010, "y": 790, "label": "Read the harbor ledger"},
            {"id": "crack", "x": 1300, "y": 720, "label": "Touch the cracked sea-wall"},
        ],
        "sr_signs": [
            {"x": 170, "y": 440, "tex": "board", "label": "Nerathis", "lines": [
                "A city marker of pale stone, ringed with coral: \"NERATHIS - the last city of the deep. Market west, Palace north, Library north-west, harbor south-east.\"",
                "Fresh chalk beneath: \"Tidewarden missing. See Captain Orla at the gate.\"",
            ]},
            {"x": 520, "y": 300, "tex": "board", "label": "Market Notice", "lines": [
                "\"Market Day every tide. Waterglass wanted: see Mira Vell.\"",
                "\"Nerathis is a city of the living still. Walk softly, pay fairly, and do not wake the old stair.\"",
            ]},
            {"x": 780, "y": 280, "tex": "board", "label": "Palace Steps", "lines": [
                "The steps are worn smooth. A brass plate reads: \"Council of Nerathis - open to every citizen, wet or dry.\"",
            ]},
        ],
        "sr_chests": [
            {"id": "sr_nera_cache", "x": 1340, "y": 840, "hidden": 1, "name": "Harbor Cache", "rew": {"gold": 60, "items": {"potion": 2}},
             "note": "A dockhand's dry box, tucked behind the tide stairs."},
        ],
        "foes": [],
    }

    # ---- Library of Tides (interior)
    wall4 = [[320, 18, 640, 36], [8, 180, 16, 360], [632, 180, 16, 360], [320, 350, 640, 20]]
    A["nerathis_library"] = {
        "name": "Library of Tides",
        "size": [680, 400],
        "grass": "floor_temple",
        "trees": 0,
        "spawn": [340, 320],
        "wall_tex": "wall_stone",
        "walls": [[340, 18, 680, 36], [8, 200, 16, 400], [672, 200, 16, 400], [340, 390, 680, 20]],
        "path_tex": "floor_rug",
        "tint": [0x1e4a5a, 0.08],
        "paths": [],
        "rugs": [["in_rug_shop", 340, 190, 240, 48], ["in_runner_shop", 340, 300, 56, 100]],
        "deco": [],
        "doors": [door(340, 374, 44, 22, "nerathis", [330, 300], "Nerathis", door_tex="door_wood")],
        "props": [
            ["in_bookshelf", 62, 100], ["in_bookshelf", 120, 100], ["in_bookshelf", 560, 100], ["in_bookshelf", 618, 100],
            ["in_ledger_desk", 430, 118], ["in_table", 180, 222], ["in_chair_teal", 220, 240],
            ["in_plant_fern", 610, 300], ["in_plant_fern", 74, 306], ["s18_basket", 262, 100],
            ["in_rack", 500, 90], ["in_clock", 600, 46],
        ],
        "wall_deco": [
            ["in_hanging_lantern", 250, 46], ["in_hanging_lantern", 430, 46], ["in_window_shop", 340, 38],
            ["in_painting_shop", 540, 42],
        ],
        "npcs": [["archivist_thal", 460, 210, "Archivist Thal"]],
        "signs": [
            {"x": 130, "y": 80, "tex": "board", "label": "The Library of Tides", "lines": [
                "\"Here lie the records of Nerathis, written on shell-paper and kept dry by lantern light.\"",
                "\"Ask Archivist Thal for the chronicle. Mind the tide tables; they are older than the city.\"",
            ]},
        ],
        "sr_props": [
            {"id": "library_table", "x": 180, "y": 250, "label": "Read the tide chronicle"},
        ],
        "sr_chests": [
            {"id": "sr_lib_cache", "x": 600, "y": 320, "hidden": 1, "name": "Archivist's Drawer", "rew": {"gold": 45, "items": {"potion": 1}},
             "note": "A drawer of copied maps and pressed sea-flowers."},
        ],
        "foes": [],
    }

    # ---- Palace of Tides (interior)
    A["nerathis_palace"] = {
        "name": "Palace of Tides",
        "size": [720, 420],
        "grass": "floor_temple",
        "trees": 0,
        "spawn": [360, 340],
        "wall_tex": "wall_stone",
        "walls": [[360, 18, 720, 36], [8, 210, 16, 420], [712, 210, 16, 420], [360, 410, 720, 20]],
        "path_tex": "floor_rug",
        "tint": [0x1e4a5a, 0.08],
        "paths": [],
        "rugs": [["in_rug_inn", 360, 200, 280, 56], ["in_rug_inn_tall", 360, 310, 72, 110]],
        "deco": [],
        "doors": [door(360, 394, 44, 22, "nerathis", [700, 290], "Nerathis", door_tex="door_wood")],
        "props": [
            ["in_armchair", 290, 116], ["in_armchair_red", 430, 116], ["in_table", 360, 132],
            ["in_bookshelf", 70, 100], ["in_bookshelf", 650, 100], ["in_plant_fern", 110, 330], ["in_plant_fern", 610, 330],
            ["s16_bench", 180, 260], ["s16_bench", 540, 260],
        ],
        "wall_deco": [
            ["in_window_shop", 200, 40], ["in_window_shop", 520, 40], ["in_hanging_lantern", 360, 44],
            ["in_painting_shop", 90, 42], ["in_painting_shop", 630, 42],
        ],
        "npcs": [["chancellor_vessa", 360, 200, "Chancellor Vessa"]],
        "signs": [
            {"x": 560, "y": 80, "tex": "board", "label": "The Council's Oath", "lines": [
                "\"We, the Council of Nerathis, keep the wells, the markets and the old stair. What the sea takes, we remember.\"",
                "A newer line, scratched below: \"The Tidewarden's seat stands empty. The tide will not wait forever.\"",
            ]},
        ],
        "sr_props": [
            {"id": "council_oath", "x": 560, "y": 110, "label": "Read the Council's oath"},
        ],
        "foes": [],
    }

    # ---- Pearlhaven
    A["pearlhaven"] = {
        "name": "Pearlhaven",
        "size": [1000, 640],
        "grass": "sr_stone",
        "path_tex": "sr_path",
        "trees": 0,
        "spawn": [90, 400],
        "tint": [0x2a6a7a, 0.10],
        "paths": [[480, 400, 860, 30], [480, 480, 28, 240], [300, 350, 30, 160], [680, 440, 28, 260], [760, 560, 200, 26]],
        "deco": [["sr_coral_a", 12], ["sr_coral_b", 8], ["sr_coral_c", 10], ["sr_kelp", 8], ["sr_anemone", 8]],
        "props": [
            ["sr_arch", 140, 330],
            ["sr_house_a", 230, 190], ["sr_house_b", 350, 180], ["sr_house_c", 180, 300],
            ["sr_stall", 440, 330], ["sr_stall", 600, 300],
            ["sr_column", 300, 300], ["sr_column", 660, 360], ["sr_column", 560, 520], ["sr_column", 860, 380],
            ["sr_dock", 700, 580], ["sr_dock", 830, 580], ["sr_boat", 765, 560],
            ["sr_coral_b", 940, 520], ["sr_coral_a", 170, 560], ["sr_coral_c", 120, 470],
            ["s18_crate", 520, 320], ["s18_crate", 650, 280], ["s18_barrel", 480, 360], ["s18_barrel", 680, 350],
            ["s16_bench", 360, 400], ["s16_brazier", 300, 470], ["s16_brazier", 820, 470],
        ],
        "npcs": [
            ["broker_jessa", 520, 385, "Broker Jessa"],
            ["hunter_rook", 700, 460, "Rook"],
        ],
        "doors": [door(10, 400, 30, 90, "nerathis", [1310, 300], "Nerathis")],
        "sr_props": [
            {"id": "pearl_shop", "x": 440, "y": 385, "label": "Browse Pearlhaven wares"},
            {"id": "pearl_auction", "x": 600, "y": 420, "label": "Inspect the sealed pearl lot"},
            {"id": "tide_1", "x": 560, "y": 560, "label": "Touch the restless tide pool"},
        ],
        "sr_signs": [
            {"x": 170, "y": 440, "tex": "board", "label": "Pearlhaven Market", "lines": [
                "\"PEARLHAVEN - fair trade for fair tides. Pearl buyers meet at the auction block. No diving past the third reef.\"",
                "\"Travellers: the road west leads to Nerathis. The old stair to the Drowned Sanctum lies through Oldwater.\"",
            ]},
            {"x": 790, "y": 330, "tex": "board", "label": "The Vanished Tidewarden", "lines": [
                "A weather-stained notice: \"Lady Mirelle, Tidewarden of Nerathis, has not been seen for three nights. Any who know her fate, speak to Captain Orla.\"",
                "Someone has drawn a small wave beneath it, and a second line: \"The sea keeps what it is owed.\"",
            ]},
        ],
        "sr_chests": [
            {"id": "sr_ph_chest", "x": 900, "y": 120, "name": "Traveller's Chest", "rew": {"gold": 70, "items": {"tonic": 1}},
             "note": "Left by a merchant who did not come back for it."},
            {"id": "sr_ph_cache", "x": 60, "y": 600, "hidden": 1, "name": "Low-Tide Cache", "rew": {"gold": 50, "items": {"potion": 2}},
             "note": "Wedged under the low-tide boards."},
        ],
        "foes": [["bell_jelly", "water", 930, 470], ["reef_dasher", "water", 900, 600]],
    }

    # ---- Oldwater
    A["oldwater"] = {
        "name": "Oldwater",
        "size": [1000, 700],
        "grass": "sr_stone",
        "path_tex": "sr_path",
        "trees": 0,
        "spawn": [500, 90],
        "tint": [0x1e5a6a, 0.12],
        "paths": [[500, 300, 32, 560], [500, 420, 420, 30], [500, 560, 32, 260]],
        "deco": [["sr_coral_a", 12], ["sr_coral_b", 8], ["sr_coral_c", 10], ["sr_kelp", 10], ["sr_anemone", 8]],
        "props": [
            ["sr_arch", 430, 625], ["sr_arch", 570, 625],
            ["sr_house_c", 230, 180], ["sr_house_a", 350, 200], ["sr_house_b", 650, 180], ["sr_house_c", 780, 400],
            ["sr_column", 300, 480], ["sr_column", 700, 480], ["sr_column", 250, 610], ["sr_column", 760, 600],
            ["sr_coral_b", 900, 240], ["sr_coral_a", 120, 400], ["sr_coral_c", 860, 540],
            ["s16_brazier", 380, 560], ["s16_brazier", 620, 560], ["s16_bench", 560, 380], ["s18_barrel", 250, 380],
        ],
        "npcs": [
            ["keeper_maelin", 420, 320, "Keeper Maelin"],
            ["weaver_ysra", 640, 420, "Weaver Ysra"],
            ["drummer_halden", 300, 420, "Drummer Halden"],
        ],
        "doors": [
            door(500, 10, 100, 22, "nerathis", [260, 800], "Nerathis"),
            door(500, 686, 100, 22, "drowned_sanctum", [500, 90], "The Drowned Sanctum", req="quest_sr_water",
                 deny="The old stair is drowned in a restless tide. Calm the three tide pools for Keeper Maelin first."),
        ],
        "sr_props": [
            {"id": "tide_2", "x": 720, "y": 540, "label": "Touch the restless tide pool"},
            {"id": "mem_1", "x": 300, "y": 300, "label": "Touch the wave stone"},
            {"id": "mem_2", "x": 330, "y": 560, "label": "Touch the root stone"},
            {"id": "mem_3", "x": 720, "y": 300, "label": "Touch the gale stone"},
        ],
        "sr_signs": [
            {"x": 560, "y": 120, "tex": "board", "label": "Oldwater", "lines": [
                "\"OLDWATER - the first shore. Here the tide was first read and the deep first named.\"",
                "\"Keeper Maelin tends the memory stones. The stair below the arch leads to the Drowned Sanctum.\"",
            ]},
            {"x": 520, "y": 470, "tex": "board", "label": "The Old Ways", "lines": [
                "\"Three memory stones keep the old faith of Nerathis. The wave stone remembers water. The root stone remembers earth. The gale stone remembers wind.\"",
                "\"Touch each with what it remembers, and the stones will wake.\"",
            ]},
            {"x": 590, "y": 640, "tex": "board", "label": "The Drowned Stair", "lines": [
                "\"Beyond the arch lies the Drowned Sanctum. In its hall, three basins hold the flood: the wave basin drinks water, the root basin drinks earth, the mist basin drinks wind.\"",
                "\"Fill each with its own element and the hall drains. Only then will the Coral Warden's hall open.\"",
            ]},
        ],
        "sr_chests": [
            {"id": "sr_ow_chest", "x": 900, "y": 620, "name": "Oldwater Offering Box", "rew": {"gold": 55, "items": {"potion": 1}},
             "note": "Left for the keepers of the old shore."},
        ],
        "foes": [["drowned_echo", "water", 900, 300], ["tide_serpent", "water", 130, 300]],
    }

    # ---- Hidden Quarter
    A["hidden_quarter"] = {
        "name": "Hidden Quarter",
        "size": [900, 620],
        "grass": "sr_stone",
        "path_tex": "sr_path",
        "trees": 0,
        "spawn": [90, 420],
        "tint": [0x123a4a, 0.18],
        "paths": [[480, 420, 780, 28], [480, 500, 26, 200], [700, 420, 26, 200]],
        "deco": [["sr_coral_a", 10], ["sr_coral_b", 8], ["sr_coral_c", 10], ["sr_kelp", 10], ["sr_anemone", 8]],
        "props": [
            ["sr_arch", 150, 370],
            ["sr_house_b", 210, 190], ["sr_house_c", 330, 190], ["sr_house_a", 540, 470],
            ["sr_stall", 628, 232],
            ["sr_column", 260, 480], ["sr_column", 420, 320], ["sr_column", 760, 320], ["sr_column", 300, 520],
            ["sr_bridge", 450, 522], ["sr_dock", 780, 560], ["sr_boat", 830, 540],
            ["sr_coral_b", 860, 220], ["sr_coral_a", 380, 560], ["sr_coral_c", 170, 300],
            ["s16_brazier", 480, 340], ["s16_brazier", 740, 470], ["s18_crate", 680, 270], ["s18_barrel", 590, 290],
        ],
        "npcs": [
            ["elder_nyx", 420, 330, "Elder Nyx"],
            ["wren", 690, 500, "Wren"],
        ],
        "doors": [door(10, 420, 30, 90, "nerathis", [1305, 720], "Nerathis")],
        "sr_props": [
            {"id": "hq_shop", "x": 628, "y": 290, "label": "Trade at the quarter's stall"},
            {"id": "hq_lantern", "x": 430, "y": 262, "label": "Inspect the tide-lantern"},
        ],
        "sr_signs": [
            {"x": 250, "y": 380, "tex": "board", "label": "The Hidden Quarter", "lines": [
                "\"We were here before the palace, and we will be here after. The sea keeps our doors.\"",
                "\"Travel quietly. What is found here is shared, not sold.\"",
            ]},
        ],
        "sr_chests": [
            {"id": "sr_hq_chest", "x": 840, "y": 590, "name": "Quiet Quarter Chest", "rew": {"gold": 80, "items": {"tonic": 1}},
             "note": "A plain chest with no lock. The quarter shares what it keeps."},
        ],
        "foes": [],
    }

    # ---- Drowned Sanctum (upper halls)
    A["drowned_sanctum"] = {
        "name": "The Drowned Sanctum",
        "size": [1500, 1000],
        "grass": "sr_stone",
        "path_tex": "sr_path",
        "trees": 0,
        "spawn": [500, 90],
        "tint": [0x12445a, 0.20],
        "paths": [[500, 250, 32, 340], [500, 520, 520, 28], [880, 660, 28, 300], [1210, 560, 660, 28], [1210, 700, 28, 300]],
        "deco": [["sr_coral_a", 14], ["sr_coral_b", 10], ["sr_coral_c", 12], ["sr_kelp", 12], ["sr_anemone", 10]],
        "props": [
            ["sr_arch", 430, 120], ["sr_arch", 570, 120],
            ["sr_column", 380, 180], ["sr_column", 620, 180], ["sr_column", 380, 320], ["sr_column", 620, 320],
            ["sr_column", 380, 460], ["sr_column", 620, 460],
            ["sr_column", 1080, 220], ["sr_column", 1080, 640], ["sr_column", 1400, 220], ["sr_column", 1400, 640],
            ["sr_bridge", 880, 560], ["sr_bridge", 1210, 560],
            ["sr_coral_b", 130, 140], ["sr_coral_a", 900, 140], ["sr_coral_c", 1380, 900], ["sr_coral_b", 120, 760],
            ["s16_brazier", 430, 420], ["s16_brazier", 570, 420],
        ],
        "signs": [
            {"x": 560, "y": 150, "tex": "board", "label": "The Rite of Tides", "lines": [
                "Carved in a hand older than Nerathis: \"Three basins hold the flood. The wave basin drinks only water. The root basin drinks only earth. The mist basin drinks only wind.\"",
                "\"Fill each with its own element and the hall drains a step. When all three are full, the way east opens.\"",
            ]},
            {"x": 1070, "y": 380, "tex": "board", "label": "The Warden's Charge", "lines": [
                "\"The Coral Warden kept the deep gate. Its coral shell turns steel aside; Fire scorches the shell and opens it wide.\"",
                "\"When it weakens it calls its jelly wards. Strike it while the shell is cracked.\"",
            ]},
            {"x": 1350, "y": 860, "tex": "board", "label": "The Deep Hall", "lines": [
                "\"Beyond this gate, the Gatekeeper of the deep hall waits. Find the three rightful currents before you pass.\"",
            ]},
        ],
        "sr_props": [
            {"id": "basin_water", "x": 360, "y": 540, "label": "Touch the wave basin"},
            {"id": "basin_earth", "x": 500, "y": 640, "label": "Touch the root basin"},
            {"id": "basin_wind", "x": 640, "y": 540, "label": "Touch the mist basin"},
        ],
        "sr_chests": [
            {"id": "sr_ds_chest", "x": 1340, "y": 180, "name": "Sanctum Reliquary", "rew": {"gold": 100, "items": {"tonic": 2}},
             "note": "Offerings left for the Warden of the deep gate."},
            {"id": "sr_ds_hidden", "x": 120, "y": 940, "hidden": 1, "name": "Hidden Chamber Cache", "rew": {"gold": 90, "items": {"tonic": 1, "potion": 1}},
             "note": "A dry chamber behind a fallen slab, untouched for an age."},
        ],
        "doors": [
            door(500, 10, 100, 22, "oldwater", [500, 620], "Oldwater"),
            door(1490, 800, 26, 90, "sanctum_deep", [100, 500], "The Deep Hall", req="sr_upper_open",
                 deny="The sanctum tide gate is shut. Drain the hall with the three basins and quiet the Coral Warden."),
        ],
        "miniboss": {"type": "coral_warden", "el": "water", "x": 1230, "y": 420, "flag": "coral_warden_down"},
        "foes": [["bell_jelly", "water", 420, 760], ["drowned_echo", "water", 760, 260],
                 ["silt_stalker", "water", 820, 760], ["tide_serpent", "water", 340, 380]],
    }

    # ---- Deep Hall (lower sanctum)
    A["sanctum_deep"] = {
        "name": "Deep Hall",
        "size": [1400, 900],
        "grass": "sr_stone",
        "path_tex": "sr_path",
        "trees": 0,
        "spawn": [100, 500],
        "tint": [0x0e3a52, 0.22],
        "paths": [[420, 500, 620, 28], [460, 520, 28, 280], [960, 600, 760, 28], [1340, 520, 28, 240], [960, 700, 28, 220]],
        "deco": [["sr_coral_a", 12], ["sr_coral_b", 10], ["sr_coral_c", 12], ["sr_kelp", 10], ["sr_anemone", 10]],
        "props": [
            ["sr_arch", 110, 400],
            ["sr_column", 200, 220], ["sr_column", 650, 220], ["sr_column", 200, 720], ["sr_column", 650, 720],
            ["sr_column", 880, 280], ["sr_column", 880, 680], ["sr_column", 1240, 200], ["sr_column", 1240, 780],
            ["sr_bridge", 900, 480], ["sr_bridge", 960, 480],
            ["sr_coral_b", 760, 160], ["sr_coral_a", 180, 820], ["sr_coral_c", 1180, 860],
            ["s16_brazier", 270, 500], ["s16_brazier", 700, 620],
        ],
        "signs": [
            {"x": 170, "y": 580, "tex": "board", "label": "The Four Currents", "lines": [
                "\"Three currents hold Nerathis: the wave, the root and the gale. Fire belongs to the land, not the deep.\"",
                "\"Wake the three with their own elements. Wake the ember rune here and the hall turns over.\"",
            ]},
            {"x": 820, "y": 240, "tex": "board", "label": "The Gatekeeper", "lines": [
                "\"The Gatekeeper wears the sea-mist as a shield. Wind scatters the mist; then Earth bites its stone and every blow lands true.\"",
                "\"It calls drowned echoes when it weakens.\"",
            ]},
        ],
        "sr_props": [
            {"id": "rune_water", "x": 320, "y": 360, "label": "Touch the wave rune"},
            {"id": "rune_earth", "x": 460, "y": 360, "label": "Touch the root rune"},
            {"id": "rune_wind", "x": 600, "y": 360, "label": "Touch the gale rune"},
            {"id": "rune_fire", "x": 460, "y": 540, "label": "Touch the ember rune"},
        ],
        "sr_chests": [
            {"id": "sr_sd_chest", "x": 1320, "y": 820, "name": "Gatekeeper's Vault", "rew": {"gold": 120, "items": {"tonic": 2}},
             "note": "The old toll of the deep hall, kept in stone."},
        ],
        "miniboss": {"type": "abyssal_gatekeeper", "el": "water", "x": 1080, "y": 480, "flag": "abyssal_gatekeeper_down"},
        "foes": [["drowned_echo", "water", 900, 300], ["reef_dasher", "water", 900, 660],
                 ["salt_brute", "water", 1240, 300], ["tide_serpent", "water", 1080, 760], ["silt_stalker", "water", 1000, 580]],
        "doors": [
            door(10, 500, 30, 90, "drowned_sanctum", [1440, 800], "The Upper Sanctum"),
            door(1390, 400, 24, 90, "sanctum_core", [90, 500], "The Throne of Tides", req="sr_deep_open",
                 deny="The Gatekeeper bars the core stair. Wake the three rightful currents and lay it to rest."),
        ],
    }

    # ---- Throne of Tides (boss arena)
    A["sanctum_core"] = {
        "name": "Throne of Tides",
        "size": [900, 720],
        "grass": "sr_stone",
        "path_tex": "sr_path",
        "trees": 0,
        "spawn": [90, 500],
        "tint": [0x0c3250, 0.24],
        "paths": [[450, 500, 660, 30], [450, 420, 30, 180]],
        "deco": [["sr_coral_a", 8], ["sr_coral_b", 6], ["sr_coral_c", 8], ["sr_kelp", 8], ["sr_anemone", 6]],
        "props": [
            ["sr_arch", 110, 400],
            ["sr_column", 170, 200], ["sr_column", 730, 200], ["sr_column", 170, 600], ["sr_column", 730, 600],
            ["sr_bridge", 450, 140], ["sr_coral_b", 840, 640], ["sr_coral_a", 60, 680], ["sr_coral_c", 820, 80],
        ],
        "signs": [
            {"x": 180, "y": 680, "tex": "board", "label": "The Crown of Tides", "lines": [
                "\"The crown drinks from the three wells. Seal the wave well with water, the root well with earth, the mist well with wind.\"",
                "\"Every sealed well dims the crown. When three are sealed, the Sovereign is mortal, and Earth bites deepest.\"",
            ]},
        ],
        "boss": [450, 330],
        "bossFlag": "sr_king_down",
        "bossType": "tideking",
        "bossEl": "water",
        "foes": [],
        "doors": [
            door(10, 500, 30, 90, "sanctum_deep", [1340, 400], "The Deep Hall"),
        ],
    }

    save("areas.json", data)


# ================================================================== map.json
def build_map():
    data = load("map.json")
    nodes = data["MAP_NODES"]
    links = data["MAP_LINKS"]
    idx = {n[0]: i for i, n in enumerate(nodes)}
    # [id, label, x, y, starts_locked, hidden_interior]
    new_nodes = [
        ["nerathis", "Nerathis", 218, 28, 0, 0],
        ["nerathis_library", "Library of Tides", 204, 16, 0, 1],
        ["nerathis_palace", "Palace of Tides", 232, 16, 0, 1],
        ["pearlhaven", "Pearlhaven", 252, 52, 0, 0],
        ["oldwater", "Oldwater", 188, 40, 0, 0],
        ["hidden_quarter", "Hidden Quarter", 228, 56, 0, 0],
        ["drowned_sanctum", "Drowned Sanctum", 172, 52, 0, 0],
        ["sanctum_deep", "Deep Hall", 156, 60, 0, 0],
        ["sanctum_core", "Throne of Tides", 142, 68, 0, 0],
    ]
    have = {n[0] for n in nodes}
    for n in new_nodes:
        if n[0] not in have:
            nodes.append(n)
    idx = {n[0]: i for i, n in enumerate(nodes)}
    new_links = [
        ("ruins", "nerathis"), ("nerathis", "nerathis_library"), ("nerathis", "nerathis_palace"),
        ("nerathis", "pearlhaven"), ("nerathis", "oldwater"), ("nerathis", "tidewatch"),
        ("nerathis", "hidden_quarter"), ("oldwater", "drowned_sanctum"),
        ("drowned_sanctum", "sanctum_deep"), ("sanctum_deep", "sanctum_core"),
    ]
    for a, b in new_links:
        pair = sorted([idx[a], idx[b]])
        if pair not in [sorted(l) for l in links]:
            links.append(pair)
    save("map.json", data)


# ================================================================== world_map.json
def build_world_map():
    w = load("world_map.json")
    locs = w["LOCATIONS"]
    have = {l["id"] for l in locs}
    new_locs = [
        {"id": "nerathis", "name": "Nerathis", "region": "r2_sunken", "kind": "city", "x": 700, "y": 190, "chapter": 4, "implemented": True,
         "desc": "The last city of the deep. Market, harbor, palace, Library of Tides, forge and the four residential streets.", "req": "boss1", "deny": "Cleanse the Gloomroot in Whisperwood first."},
        {"id": "nerathis_library", "name": "Library of Tides", "region": "r2_sunken", "kind": "interior", "x": 676, "y": 162, "chapter": 4, "implemented": True,
         "desc": "Shell-paper records of Nerathis, kept by Archivist Thal."},
        {"id": "nerathis_palace", "name": "Palace of Tides", "region": "r2_sunken", "kind": "interior", "x": 724, "y": 158, "chapter": 4, "implemented": True,
         "desc": "Seat of the Council of Nerathis and Chancellor Vessa."},
        {"id": "pearlhaven", "name": "Pearlhaven", "region": "r2_sunken", "kind": "town", "x": 802, "y": 218, "chapter": 4, "implemented": True,
         "desc": "Trading settlement east of Nerathis. Pearl auction, merchants and treasure hunters."},
        {"id": "oldwater", "name": "Oldwater", "region": "r2_sunken", "kind": "village", "x": 622, "y": 232, "chapter": 4, "implemented": True,
         "desc": "Traditional village of the first shore. Memory stones, Keeper Maelin and the stair to the Drowned Sanctum."},
        {"id": "hidden_quarter", "name": "Hidden Quarter", "region": "r2_sunken", "kind": "village", "x": 762, "y": 252, "chapter": 4, "implemented": True,
         "desc": "A secret settlement behind the cracked sea-wall of the Nerathis harbor.", "req": "sr_hidden_open", "deny": "A cracked sea-wall hides the way."},
        {"id": "drowned_sanctum", "name": "The Drowned Sanctum", "region": "r2_sunken", "kind": "dungeon", "x": 592, "y": 330, "chapter": 4, "implemented": True,
         "desc": "Upper halls of the drowned temple: three tide basins and the Coral Warden.", "req": "quest_sr_water", "deny": "Calm the three tide pools first."},
        {"id": "sanctum_deep", "name": "Deep Hall", "region": "r2_sunken", "kind": "dungeon", "x": 566, "y": 392, "chapter": 4, "implemented": True,
         "desc": "Lower hall: the four currents, the Abyssal Gatekeeper and the stair to the throne.", "req": "sr_upper_open", "deny": "Quiet the Coral Warden and open the tide gate."},
        {"id": "sanctum_core", "name": "Throne of Tides", "region": "r2_sunken", "kind": "dungeon", "x": 540, "y": 442, "chapter": 4, "implemented": True,
         "desc": "The Drowned Sovereign's arena and the three tide wells.", "req": "sr_deep_open", "deny": "The Gatekeeper bars the core stair."},
    ]
    for l in new_locs:
        if l["id"] not in have:
            locs.append(l)
    routes = w["ROUTES"]
    have_r = {(r["from"], r["to"]) for r in routes}
    new_routes = [
        {"from": "ruins", "to": "nerathis", "req": "", "deny": "", "kind": "road"},
        {"from": "nerathis", "to": "nerathis_library", "req": "", "deny": "", "kind": "door"},
        {"from": "nerathis", "to": "nerathis_palace", "req": "", "deny": "", "kind": "door"},
        {"from": "nerathis", "to": "pearlhaven", "req": "", "deny": "", "kind": "road"},
        {"from": "nerathis", "to": "oldwater", "req": "", "deny": "", "kind": "road"},
        {"from": "nerathis", "to": "tidewatch", "req": "", "deny": "", "kind": "road"},
        {"from": "nerathis", "to": "hidden_quarter", "req": "sr_hidden_open", "deny": "A cracked sea-wall hides the way.", "kind": "secret"},
        {"from": "oldwater", "to": "drowned_sanctum", "req": "quest_sr_water", "deny": "Calm the three tide pools first.", "kind": "stair"},
        {"from": "drowned_sanctum", "to": "sanctum_deep", "req": "sr_upper_open", "deny": "Quiet the Coral Warden and open the tide gate.", "kind": "gate"},
        {"from": "sanctum_deep", "to": "sanctum_core", "req": "sr_deep_open", "deny": "The Gatekeeper bars the core stair.", "kind": "gate"},
    ]
    for r in new_routes:
        if (r["from"], r["to"]) not in have_r:
            routes.append(r)
    lms = w["LANDMARKS"]
    have_lm = {l["name"] for l in lms}
    new_lms = [
        {"name": "Nerathis Palace", "region": "r2_sunken", "x": 724, "y": 158, "icon": "tower", "desc": "The teal-domed seat of the Council of Nerathis."},
        {"name": "Library of Tides", "region": "r2_sunken", "x": 676, "y": 162, "icon": "book", "desc": "The city's record of the drowned kingdom."},
        {"name": "Harbor of Tides", "region": "r2_sunken", "x": 712, "y": 210, "icon": "dock", "desc": "Nerathis docks, market and the cracked sea-wall."},
        {"name": "Pearlhaven Market", "region": "r2_sunken", "x": 802, "y": 218, "icon": "stall", "desc": "Trading stalls, the pearl auction and the travellers' road."},
        {"name": "Oldwater Stones", "region": "r2_sunken", "x": 622, "y": 232, "icon": "stone", "desc": "The wave, root and gale memory stones of the old faith."},
        {"name": "The Hidden Quarter", "region": "r2_sunken", "x": 762, "y": 252, "icon": "gate", "desc": "A secret settlement behind the harbor wall."},
        {"name": "Drowned Sanctum Gate", "region": "r2_sunken", "x": 592, "y": 330, "icon": "arch", "desc": "The stair into the temple of the deep."},
        {"name": "Coral Hall", "region": "r2_sunken", "x": 626, "y": 354, "icon": "coral", "desc": "The upper sanctum where the Coral Warden stands guard."},
        {"name": "The Three Tide Wells", "region": "r2_sunken", "x": 540, "y": 442, "icon": "well", "desc": "The wave, root and mist wells that shield the Drowned Sovereign."},
    ]
    for l in new_lms:
        if l["name"] not in have_lm:
            lms.append(l)
    save("world_map.json", w)


# ================================================================== items / gear / enemies
def build_items_gear_enemies():
    it = load("items.json")
    I = it["ITEMS"]
    I["waterglass"] = {"n": "Tidewater Glass", "t": "material", "r": "rare", "ic": "\U0001f4a7", "col": 4904670,
                       "d": "A smooth shard of glass the sea made from old Nerathis windows. Mira Vell pays well for it."}
    I["nerath_crown"] = {"n": "Crown of Nerath", "t": "quest", "r": "legendary", "ic": "\U0001f451", "col": 4904670,
                         "d": "The Drowned Sovereign's crown. It hums with the tide of a kingdom that never left."}
    I["sovereign_crown"] = {"n": "Sovereign Crown", "t": "accessory", "r": "legendary", "ic": "\U0001f451", "col": 4904670, "hp": 25, "def": 4, "regen": 0.15,
                            "d": "The tide-forged crown of Nerath. +25 max HP, +4 defense and a slow sea-blessed healing."}
    I["pearl_brooch"] = {"n": "Pearl Brooch", "t": "accessory", "r": "epic", "ic": "\u26aa", "col": 4904670, "hp": 8, "def": 2, "regen": 0.10,
                         "d": "A black pearl set in a sea-leaf clasp. +8 max HP, +2 defense and a gentle healing."}
    save("items.json", it)

    g = load("gear.json")
    common = g["common"]
    sample = common.get("tideglass_charm") or next(iter(common.values()))
    for nm in ("pearl_brooch", "sovereign_crown"):
        e = dict(sample)
        e["atlas"] = "common/" + nm
        e["source"] = "custom"
        common[nm] = e
    save("gear.json", g)

    en = load("enemies.json")
    T = en["TYPES"]
    T["silt_stalker"] = {"art": "dasher", "hp": 26, "spd": 104, "r": 8, "tex": 32, "dmg": 11, "touch": 4, "detect": 260, "weakMult": 2.0,
                         "armor": 1, "kbMul": 1.3, "trig": 95, "wind": 250, "lspd": 370, "ms": 220, "rec": 330, "sig": 1}
    T["tide_serpent"] = {"art": "spitter", "hp": 32, "spd": 44, "r": 9, "tex": 32, "dmg": 10, "touch": 3, "detect": 300, "weakMult": 1.75,
                         "armor": 1, "kbMul": 1.2, "ranged": 1, "keepMin": 110, "keepMax": 190, "fireCd": 1900, "wind": 500, "rec": 450, "sig": 1}
    T["coral_warden"] = {"art": "brute", "hp": 320, "spd": 40, "r": 22, "tex": 64, "dmg": 22, "touch": 7, "detect": 360, "weakMult": 1.8,
                         "armor": 0.85, "kbMul": 0.3, "slam": 80, "wind": 720, "rec": 900, "mb": 1}
    T["abyssal_gatekeeper"] = {"art": "brute", "hp": 380, "spd": 34, "r": 24, "tex": 64, "dmg": 24, "touch": 8, "detect": 360, "weakMult": 1.8,
                               "armor": 0.85, "kbMul": 0.25, "slam": 80, "wind": 740, "rec": 900, "mb": 1}
    T["tide_well"] = {"art": "well", "hp": 40, "spd": 0, "r": 14, "tex": 48, "dmg": 0, "touch": 0, "detect": 0, "weakMult": 1.6,
                      "armor": 1, "kbMul": 0, "static": 1}
    T["tideking"] = {"art": "brute", "hp": 720, "spd": 46, "r": 36, "tex": 64, "dmg": 24, "touch": 12, "detect": 380, "weakMult": 1.6,
                     "armor": 0.85, "kbMul": 0.2, "wind": 760, "rec": 900, "boss": 1, "resistEl": "fire"}
    save("enemies.json", en)


# ================================================================== script.json (dialogue)
def build_script():
    S = load("script.json")
    D = {
        "captain_orla": {"q": "sr_hunt", "who": "Captain Orla", "ask": "Will you look into the Tidewarden's vanishing?",
            "offer": [
                "You are the one who quieted the Bell? Then listen. Lady Mirelle, Tidewarden of Nerathis, walked out of the palace three nights ago and did not come back.",
                "That same night the fountains answered her, and the tide has been wrong ever since. The Council calls it an accident. I call it a door left open.",
                "Ask Mira at the market, Archivist Thal in the Library of Tides, and read the harbor ledger by the docks. Bring me what you learn."],
            "active": ["Three clues: Mira at the market stall, Archivist Thal in the Library of Tides, and the harbor ledger by the docks."],
            "done": ["Three clues, and every one of them points down. The tide pools are restless because something below them is awake.",
                "Take this. Then go to Oldwater and speak with Keeper Maelin. He knows the old water better than any of us."],
            "after": ["The quay is quiet without the Tidewarden's lantern. Keep your eyes on the water, Wellkeeper."]},
        "mira_vell": {"q": "sr_market", "who": "Mira Vell", "ask": "Will you gather three shards of waterglass?",
            "offer": [
                "Orla sent you? Good. I sell what the sea leaves behind. Waterglass is the fairest of it, and I have a commission for three shards.",
                "And yes, I saw the Tidewarden that night. She walked to the market fountain, pale as a pearl, and the water rose to meet her hand. Then she was gone.",
                "The shards glint blue near old stone. One by the east canal, one inside the Library of Tides, one down in Pearlhaven."],
            "active": ["Three shards of waterglass: by Nerathis's east canal, inside the library, and in Pearlhaven."],
            "done": ["Beautiful. Three shards, all sound. Take these potions, and tell Orla what I told you about the fountain."],
            "after": ["Ask me about the night the Tidewarden vanished. I remember every customer, and I remember her."]},
        "brannoch": {"q": "sr_smith", "who": "Brannoch", "ask": "Fetch three pieces of sea-iron for the forge?",
            "offer": [
                "Hear that? That is my forge breathing again, thanks to the new tide-vent. But the old sea-iron stock is gone.",
                "Three pieces. One in Oldwater, two from the Drowned Sanctum. With them I can shoe the Council guard's armor before the wet season.",
                "Do not touch the sea-iron barehanded. It bites like a crab."],
            "active": ["Sea-iron: one piece in Oldwater, two in the Drowned Sanctum."],
            "done": ["Good iron. Clean seams, no rot. The forge is warm and the guard will stand dry. Take this tonic for the road."],
            "after": ["The forge is warm. Bring me work, or bring me news, and I will feed you either way."]},
        "archivist_thal": {"q": "", "who": "Archivist Thal", "ask": "",
            "offer": ["Nerathis was not always under the water. Once the whole reach was green shore and a fisher city. When the Water Well dimmed and the sea came in, the Council sank the temple to keep its heart from the Veil Order.",
                "Every king since wore the Tide Crown and kept the three wells in the Throne of Tides. The last was Sovereign Nerath, and the sea never let him go.",
                "If the tide is turning again, the answers are in the Drowned Sanctum. Take a lantern, and read the tablets before you wake anything."],
            "active": [], "done": [],
            "after": ["The chronicle is open on the table. Read what the scribes wrote, and ask me what they meant."]},
        "chancellor_vessa": {"q": "", "who": "Chancellor Vessa", "ask": "",
            "offer": ["The Council of Nerathis governs a city of the living, even if we live underwater. We keep the market fair, the harbor open, and the old stair quiet.",
                "The Tidewarden is our office, not our ruler. Mirelle was the most careful of us. If she went down the stair, she had a reason.",
                "Bring me proof before you bring me fear, Wellkeeper."],
            "active": [], "done": [],
            "after": ["The Council keeps its patience, Wellkeeper. Bring us answers, and Nerathis will remember it."]},
        "little_pell": {"q": "sr_lost", "who": "Little Pell", "ask": "Will you find the three things I lost?",
            "offer": ["You are the new Wellkeeper! I am Pell. I am not supposed to run on the docks, but I did, and I lost three things.",
                "My shell token, my ribbon, and my lucky spoon. One by the canal steps, one by the east houses, and one I dropped inside the library.",
                "I will share my lunch with you. It is fish."],
            "active": ["Pell lost a shell token, a ribbon and a lucky spoon: canal steps, east houses and the library."],
            "done": ["All three! You are the best! Here, I saved you a potion from my hiding place. It is a good one."],
            "after": ["I will draw you a picture of the city someday. With a wave on it."]},
        "farmer_odo": {"q": "sr_salt", "who": "Farmer Odo", "ask": "Will you drain my three flooded fields?",
            "offer": ["Tidewatch soil grows the best salt-cabbage on the reach. When the sea stays in it, nothing grows at all.",
                "Three fields flooded overnight when the water went strange. My signs say Earth breaks the salt crust and the sea drains back through the old furrows.",
                "Drain them for me and I will make it worth your boots."],
            "active": ["Touch the three flooded fields with Earth. The fields lie south of my fence."],
            "done": ["Dry as an old slate! The furrows are drinking again. Here, for your time, and the thanks of a stubborn old farmer."],
            "after": ["Cabbages are up. You cannot eat a Wellkeeper, but you can always eatmy soup."]},
        "netmender_sila": {"q": "", "who": "Netmender Sila", "ask": "",
            "offer": ["Bram says you are the one who quieted the Bell. Then you should know: the fish changed too.",
                "They swim deeper and deeper every night, toward the old stair under Oldwater. My nets come up light and cold.",
                "If the sea is pulling them somewhere, it is pulling them home. Some creatures remember more than we do."],
            "active": [], "done": [],
            "after": ["Nets are dry and the fish are still shy. Talk to Bram if you want work; talk to me if you want sense."]},
        "broker_jessa": {"q": "sr_pearls", "who": "Broker Jessa", "ask": "Will you find the three black pearls?",
            "offer": ["A new face with steady hands. I buy and sell pearls, and right now I need three black ones for a Pearlhaven buyer.",
                "Two were lost in Pearlhaven when the tide turned. The third rolled into the Saltwind Shallows by the old low-tide rocks.",
                "You will know a black pearl when you see it. It throws no light at all."],
            "active": ["Black pearls: two lost in Pearlhaven, one in the Saltwind Shallows."],
            "done": ["No light at all, just as I said. These will fetch a fine price. Take the brooch and the thanks of a fair broker."],
            "after": ["Pearlhaven runs on trust and good scales. I keep both. Ask about the market if you want to trade."]},
        "hunter_rook": {"q": "sr_smuggle", "who": "Rook", "ask": "Will you find three stashed caches?",
            "offer": ["I am a treasure hunter. I find things, and some of those things turn out to belong to people who do not wish to be found.",
                "There is a Hidden Quarter behind the cracked sea-wall of the Nerathis harbor. I know the cracks; I used to walk them.",
                "Find three stashed caches in that quarter and I will pay you for the location. Do not take anything that is not in a cache."],
            "active": ["Three stashed caches hide in the Hidden Quarter. Find the cracked sea-wall in the Nerathis harbor first."],
            "done": ["Three caches, all found. So the quarter is real and it is still standing. Here is the rest of your pay, and my respect."],
            "after": ["Treasure is patient. So am I. Bring me a rumour worth following and I will make it worth your while."]},
        "keeper_maelin": {"q": "sr_water", "who": "Keeper Maelin", "ask": "Will you calm the three restless tide pools?",
            "offer": ["Oldwater remembers what Nerathis forgot. The pools have been turning all week, each one around a stone we laid to settle them.",
                "One pool lies in Pearlhaven, one here below the arch, and one in Tidewatch. Water calms a restless pool. Any other element will only make it spit.",
                "Calm all three, and the stair beneath this arch will let you pass to the Drowned Sanctum."],
            "active": ["Three restless tide pools: one in Pearlhaven, one in Oldwater below the arch, one in Tidewatch."],
            "done": ["The pools are still. You have the touch of an old keeper, Wellkeeper. The stair is open to you now.",
                "Go down to the Drowned Sanctum. Quiet the Coral Warden, and come back and tell me what the tablets say."],
            "after": ["Oldwater keeps the first shore. The stones remember; the sea forgets nothing."]},
        "keeper_maelin_sanctum": {"q": "sr_sanctum", "who": "Keeper Maelin", "ask": "Will you go down to the Drowned Sanctum and face what waits?",
            "offer": ["The Drowned Sanctum holds the first temple of Nerathis. In its hall, three basins hold the flood. Fill each with the element it names and the hall drains.",
                "Past the hall waits the Coral Warden. Fire scorches its shell. Beyond it, the Deep Hall and the Gatekeeper, and past the Gatekeeper... the Throne of Tides.",
                "The Sovereign is a guardian, not a monster. Go down, hear it, and come back with the crown. The Council will want it, and so will Oldwater."],
            "active": ["Descend through the Drowned Sanctum. Quiet the Coral Warden, pass the Gatekeeper and face the Drowned Sovereign."],
            "done": ["The Crown of Nerath, in a Wellkeeper's hands. Mirelle would have liked you. The city will have to decide what to do with it now.",
                "Take this. You carried a kingdom's grief and put it to rest. Oldwater will not forget."],
            "after": ["The Sanctum is quiet beneath us. Listen: even the water breathes easier."]},
        "weaver_ysra": {"q": "sr_oldways", "who": "Weaver Ysra", "ask": "Will you wake the three memory stones?",
            "offer": ["The old faith of Nerathis was not kept in a palace. It was kept in the weaving: water, earth and wind, the three threads that hold a life.",
                "Three memory stones stand in Oldwater. The wave stone remembers water. The root stone remembers earth. The gale stone remembers wind.",
                "Touch each stone with what it remembers and they will wake. Then the old pattern is whole again."],
            "active": ["Wake the three memory stones of Oldwater with Water, Earth and Wind."],
            "done": ["The threads are whole again. I felt the stones wake from here, like a loom starting up. Take this for the old ways."],
            "after": ["A pattern is only lost when no one remembers it. You remembered."]},
        "drummer_halden": {"q": "", "who": "Drummer Halden", "ask": "",
            "offer": ["Every full tide Oldwater beats the drum at the shore, so the sea knows we are still here. I am the drummer now, same as my mother was.",
                "The Tidewarden used to come down for it. She stood right there and sang the old names. Not this week.",
                "When the stones wake, we will beat a new rhythm. You should hear it."],
            "active": [], "done": [],
            "after": ["You can hear the tide in the drum if you listen. Try it. It is the oldest song in Oldwater."]},
        "elder_nyx": {"q": "", "who": "Elder Nyx", "ask": "",
            "offer": ["So you found our door. The stone let you through; that is enough for me. We are the Quarter, and we have been here since before the palace was built.",
                "We do not take from Nerathis. We mend what the tide brings, and we keep what the city has forgotten how to keep.",
                "If you come back with the Crown of Nerath, the city above will argue over it. Remember: it was never theirs alone."],
            "active": [], "done": [],
            "after": ["The Quarter is yours to walk, Wellkeeper. Do not sell what you find here, and we will not sell you."]},
        "wren": {"q": "", "who": "Wren", "ask": "",
            "offer": ["Look at my goggles! Rook fixed them. They show the really old stairs under the harbor wall.",
                "Nyx says the city used to have a queen who could hear the tides. Now the queen is gone and the tide shouts.",
                "I am not scared of the dark. I just do not go in it after lunch."],
            "active": [], "done": [],
            "after": ["Did you find the caches? Rook pays for caches. I told him about the quarter for free."]},
    }
    for k, v in D.items():
        S[k] = v
    save("script.json", S)


def main():
    build_areas()
    build_map()
    build_world_map()
    build_items_gear_enemies()
    build_script()
    a = load("areas.json")["AREAS"]
    m = load("map.json")
    w = load("world_map.json")
    print("areas:", len(a), "| map nodes/links:", len(m["MAP_NODES"]), len(m["MAP_LINKS"]),
          "| locations/routes/landmarks:", len(w["LOCATIONS"]), len(w["ROUTES"]), len(w["LANDMARKS"]))


if __name__ == "__main__":
    main()
