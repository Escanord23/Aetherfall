#!/usr/bin/env python3
"""Stage 48: The Verdant Kingdom data builder."""
import json, os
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
    if req: d["req"] = req
    if deny: d["deny"] = deny
    d.update(kw)
    return d

def build_areas():
    data = load("areas.json")
    A = data["AREAS"]
    # Aeloria hub
    if "aeloria" not in A:
        A["aeloria"] = {
            "name": "Aeloria", "size": [1200, 800], "grass": "grass_v", "trees": 6,
            "spawn": [100, 400], "shrine": [600, 700],
            "paths": [[600, 400, 1000, 34], [600, 400, 34, 640]],
            "deco": [["flower", 24], ["mush", 6]],
            "houses": [[220, 160], [980, 160], [220, 640], [980, 640]],
            "props": [["pillar", 300, 200], ["pillar", 900, 200], ["pillar", 300, 600], ["pillar", 900, 600], ["s16_brazier", 450, 320], ["s16_brazier", 750, 320], ["s16_brazier", 450, 480], ["s16_brazier", 750, 480], ["s16_mosslamp", 120, 400], ["s16_mosslamp", 1080, 400], ["s18_barrel", 180, 300], ["s18_crate", 1020, 300]],
            "npcs": [["king_aerandor", 600, 220, "King Aerandor"], ["elyndra", 520, 300, "Elyndra"], ["lord_vaelthor", 680, 300, "Lord Vaelthor"], ["greenwood_captain", 900, 500, "Greenwood Captain"]],
            "doors": [
                door(10, 400, 30, 90, "thornhollow", [90, 300], "Thornhollow"),
                door(1190, 400, 30, 90, "mossreach", [90, 300], "Mossreach"),
                door(600, 790, 100, 22, "briarwatch", [600, 90], "Briarwatch"),
                door(600, 10, 100, 22, "forgotten_grove", [600, 700], "Forgotten Grove"),
            ],
            "signs": [{"x": 120, "y": 360, "tex": "board", "label": "Aeloria", "lines": ["AELORIA - capital of the Verdant Kingdom.", "The World Tree stands at the heart of the city."]}],
            "chests": [{"id": "vk_aeloria_cache", "x": 1100, "y": 700, "name": "Palace Cache", "rew": {"gold": 60, "items": {"potion": 2}}}],
            "foes": [],
        }
    if "thornhollow" not in A:
        A["thornhollow"] = {
            "name": "Thornhollow", "size": [900, 600], "grass": "grass_v", "trees": 12,
            "spawn": [90, 300], "paths": [[450, 300, 780, 30]],
            "deco": [["flower", 18], ["mush", 8]],
            "houses": [[200, 150], [700, 150], [200, 450], [700, 450]],
            "props": [["rock", 400, 120], ["rock", 500, 480], ["s18_barrel", 250, 280], ["s18_crate", 650, 280], ["s16_brazier", 450, 200], ["s16_mosslamp", 450, 400], ["pillar", 320, 320], ["pillar", 580, 320]], "npcs": [["thorn_leader", 450, 260, "Thorn Leader"]],
            "doors": [door(10, 300, 30, 90, "aeloria", [1100, 400], "Aeloria")],
            "signs": [{"x": 200, "y": 260, "tex": "board", "label": "Thornhollow", "lines": ["THORNHOLLOW - hunters and herbalists of the green wood."]}],
            "chests": [{"id": "vk_thorn_chest", "x": 820, "y": 520, "name": "Hunter's Cache", "rew": {"gold": 40, "items": {"potion": 1}}}],
            "foes": [["thornling", "earth", 700, 420], ["mossback", "earth", 760, 500]],
        }
    if "mossreach" not in A:
        A["mossreach"] = {
            "name": "Mossreach", "size": [900, 600], "grass": "grass_v", "trees": 8,
            "spawn": [90, 300], "paths": [[450, 300, 780, 30]],
            "deco": [["flower", 20], ["mush", 4]],
            "houses": [[200, 150], [700, 150], [200, 450], [700, 450]],
            "props": [["pillar", 300, 200], ["pillar", 600, 200], ["s16_brazier", 450, 150], ["s16_mosslamp", 450, 450], ["rock", 800, 500], ["s18_crate", 250, 450], ["s18_barrel", 650, 450]], "npcs": [["moss_scholar", 450, 260, "Moss Scholar"]],
            "doors": [door(10, 300, 30, 90, "aeloria", [1100, 400], "Aeloria")],
            "signs": [{"x": 200, "y": 260, "tex": "board", "label": "Mossreach", "lines": ["MOSSREACH - lakeside scholars and herbalists."]}],
            "chests": [{"id": "vk_moss_chest", "x": 820, "y": 520, "name": "Lakeside Cache", "rew": {"gold": 45, "items": {"tonic": 1}}}],
            "foes": [["gloom_moth", "wind", 700, 420]],
        }
    if "briarwatch" not in A:
        A["briarwatch"] = {
            "name": "Briarwatch", "size": [900, 600], "grass": "grass_v", "trees": 4,
            "spawn": [600, 90], "paths": [[600, 300, 30, 520]],
            "deco": [["flower", 10]],
            "houses": [[200, 150], [700, 150], [200, 450], [700, 450]],
            "props": [["s16_gatepost", 540, 80], ["s16_gatepost", 660, 80], ["s16_menhir", 250, 300], ["s16_menhir", 750, 300], ["s16_brazier", 600, 300], ["rock", 300, 500], ["rock", 700, 500]], "npcs": [["briar_commander", 600, 300, "Briar Commander"]],
            "doors": [door(600, 10, 100, 22, "aeloria", [600, 700], "Aeloria")],
            "signs": [{"x": 520, "y": 260, "tex": "board", "label": "Briarwatch", "lines": ["BRIARWATCH - border guard of the Verdant Kingdom."]}],
            "chests": [{"id": "vk_briar_chest", "x": 200, "y": 520, "name": "Supply Cache", "rew": {"gold": 50, "items": {"potion": 1}}}],
            "foes": [["thornling", "earth", 300, 450], ["thornling", "earth", 700, 450]],
        }
    if "forgotten_grove" not in A:
        A["forgotten_grove"] = {
            "name": "Forgotten Grove", "size": [1000, 700], "grass": "grass_v", "trees": 16,
            "spawn": [600, 650], "paths": [[600, 350, 30, 600]],
            "deco": [["flower", 24], ["mush", 10]],
            "props": [["rock", 200, 200], ["rock", 800, 200], ["rock", 200, 600], ["rock", 800, 600], ["pillar", 400, 350], ["pillar", 800, 350], ["s16_brazier", 600, 200], ["s16_brazier", 600, 500], ["s16_mosslamp", 300, 400], ["s16_mosslamp", 900, 400]], "npcs": [["grove_keeper", 600, 300, "Grove Keeper"]],
            "doors": [door(600, 686, 100, 22, "aeloria", [600, 120], "Aeloria"),
                      door(600, 10, 100, 22, "rootbound_catacombs", [500, 650], "Rootbound Catacombs")],
            "signs": [{"x": 520, "y": 320, "tex": "board", "label": "Forgotten Grove", "lines": ["Ancient ruins sleep beneath the roots."]}],
            "chests": [{"id": "vk_grove_chest", "x": 150, "y": 150, "name": "Grove Cache", "rew": {"gold": 70, "items": {"tonic": 1}}}],
            "miniboss": {"type": "hollow_treant", "el": "earth", "x": 600, "y": 260, "flag": "hollow_treant_down"},
            "foes": [["ancient_root_guardian", "earth", 300, 400], ["forest_spirit", "wind", 800, 400]],
        }
    if "rootbound_catacombs" not in A:
        A["rootbound_catacombs"] = {
            "name": "Rootbound Catacombs", "size": [1000, 700], "grass": "grass_v", "trees": 0,
            "spawn": [500, 650], "paths": [[500, 350, 30, 600]],
            "deco": [["mush", 6]],
            "props": [["rock", 200, 200], ["rock", 800, 500], ["rock", 100, 100], ["rock", 900, 600], ["pillar", 200, 200], ["pillar", 800, 200], ["pillar", 200, 500], ["pillar", 800, 500], ["s16_brazier", 500, 200], ["s16_brazier", 500, 500], ["s18_barrel", 300, 350], ["s18_crate", 700, 350]], "npcs": [],
            "doors": [door(500, 686, 100, 22, "forgotten_grove", [600, 120], "Forgotten Grove"),
                      door(500, 10, 100, 22, "emerald_citadel", [450, 650], "Emerald Citadel")],
            "signs": [{"x": 420, "y": 320, "tex": "board", "label": "Rootbound Catacombs", "lines": ["Roots bind the old halls."]}],
            "chests": [{"id": "vk_catacomb_chest", "x": 900, "y": 150, "name": "Catacomb Cache", "rew": {"gold": 80, "items": {"tonic": 1}}}],
            "miniboss": {"type": "emerald_sentinel", "el": "earth", "x": 500, "y": 260, "flag": "emerald_sentinel_down"},
            "foes": [["ruin_protector", "earth", 300, 400], ["forest_spirit", "wind", 700, 400]],
        }
    if "emerald_citadel" not in A:
        A["emerald_citadel"] = {
            "name": "Emerald Citadel", "size": [900, 720], "grass": "grass_v", "trees": 0,
            "spawn": [90, 500], "paths": [[450, 500, 700, 30]],
            "deco": [["flower", 12]],
            "props": [["rock", 200, 200], ["rock", 800, 500], ["rock", 100, 100], ["rock", 900, 600], ["pillar", 200, 200], ["pillar", 800, 200], ["pillar", 200, 500], ["pillar", 800, 500], ["s16_brazier", 500, 200], ["s16_brazier", 500, 500], ["s18_barrel", 300, 350], ["s18_crate", 700, 350]], "npcs": [],
            "doors": [door(10, 500, 30, 90, "rootbound_catacombs", [900, 350], "Rootbound Catacombs")],
            "signs": [{"x": 180, "y": 680, "tex": "board", "label": "Emerald Citadel", "lines": ["The Verdant Warden guards the World Tree."]}],
            "chests": [{"id": "vk_citadel_chest", "x": 780, "y": 600, "name": "Citadel Cache", "rew": {"gold": 90, "items": {"tonic": 1}}}],
            "boss": [450, 330], "bossFlag": "verdant_warden_down", "bossType": "verdant_warden", "bossEl": "earth",
            "foes": [],
        }
    save("areas.json", data)

def build_map():
    data = load("map.json")
    nodes = data["MAP_NODES"]; links = data["MAP_LINKS"]
    have = {n[0] for n in nodes}
    new_nodes = [
        ["aeloria", "Aeloria", 500, 400, 0, 0],
        ["thornhollow", "Thornhollow", 420, 340, 0, 0],
        ["mossreach", "Mossreach", 580, 340, 0, 0],
        ["briarwatch", "Briarwatch", 500, 480, 0, 0],
        ["forgotten_grove", "Forgotten Grove", 500, 320, 0, 0],
        ["rootbound_catacombs", "Rootbound Catacombs", 500, 260, 0, 0],
        ["emerald_citadel", "Emerald Citadel", 500, 200, 0, 0],
    ]
    for n in new_nodes:
        if n[0] not in have:
            nodes.append(n)
    have = {n[0] for n in nodes}
    idx = {n[0]: i for i, n in enumerate(nodes)}
    new_links = [
        ("aeloria","thornhollow"), ("aeloria","mossreach"), ("aeloria","briarwatch"),
        ("aeloria","forgotten_grove"), ("forgotten_grove","rootbound_catacombs"),
        ("rootbound_catacombs","emerald_citadel"),
    ]
    existing_pairs = {tuple(sorted(l)) for l in links}
    for a, b in new_links:
        pair = tuple(sorted((idx[a], idx[b])))
        if pair not in existing_pairs:
            links.append([idx[a], idx[b]])
            existing_pairs.add(pair)
    save("map.json", data)

def build_world_map():
    w = load("world_map.json")
    locs = w["LOCATIONS"]; have = {l["id"] for l in locs}
    new_locs = [
        {"id": "aeloria", "name": "Aeloria", "region": "r9_verdant", "kind": "city", "x": 500, "y": 400, "chapter": 4, "implemented": True, "desc": "Capital of the Verdant Kingdom."},
        {"id": "thornhollow", "name": "Thornhollow", "region": "r9_verdant", "kind": "town", "x": 420, "y": 340, "chapter": 4, "implemented": True, "desc": "Hunter's village."},
        {"id": "mossreach", "name": "Mossreach", "region": "r9_verdant", "kind": "town", "x": 580, "y": 340, "chapter": 4, "implemented": True, "desc": "Lakeside village."},
        {"id": "briarwatch", "name": "Briarwatch", "region": "r9_verdant", "kind": "town", "x": 500, "y": 480, "chapter": 4, "implemented": True, "desc": "Border settlement."},
        {"id": "forgotten_grove", "name": "Forgotten Grove", "region": "r9_verdant", "kind": "dungeon", "x": 500, "y": 320, "chapter": 4, "implemented": True, "desc": "Ancient grove."},
        {"id": "rootbound_catacombs", "name": "Rootbound Catacombs", "region": "r9_verdant", "kind": "dungeon", "x": 500, "y": 260, "chapter": 4, "implemented": True, "desc": "Rootbound catacombs."},
        {"id": "emerald_citadel", "name": "Emerald Citadel", "region": "r9_verdant", "kind": "dungeon", "x": 500, "y": 200, "chapter": 4, "implemented": True, "desc": "Emerald citadel."},
    ]
    for l in new_locs:
        if l["id"] not in have:
            locs.append(l)
    # region
    regs = w["REGIONS"]
    if not any(r["id"] == "r9_verdant" for r in regs):
        regs.append({"id": "r9_verdant", "name": "The Verdant Kingdom", "element": "earth", "chapters": "4", "color": "#4a8f4e", "cx": 500, "cy": 360, "terrain": "forest", "status": "implemented", "blurb": "Elven kingdom and World Tree."})
    # routes
    routes = w["ROUTES"]; have_r = {(r["from"], r["to"]) for r in routes}
    new_routes = [
        {"from": "aeloria", "to": "thornhollow", "req": "", "deny": "", "kind": "road"},
        {"from": "aeloria", "to": "mossreach", "req": "", "deny": "", "kind": "road"},
        {"from": "aeloria", "to": "briarwatch", "req": "", "deny": "", "kind": "road"},
        {"from": "aeloria", "to": "forgotten_grove", "req": "", "deny": "", "kind": "road"},
        {"from": "forgotten_grove", "to": "rootbound_catacombs", "req": "", "deny": "", "kind": "gate"},
        {"from": "rootbound_catacombs", "to": "emerald_citadel", "req": "", "deny": "", "kind": "gate"},
    ]
    for r in new_routes:
        if (r["from"], r["to"]) not in have_r:
            routes.append(r)
    save("world_map.json", w)

def build_enemies():
    en = load("enemies.json")
    T = en["TYPES"]
    T["corrupted_forest_creature"] = {"art": "dasher", "hp": 24, "spd": 96, "r": 8, "tex": 32, "dmg": 10, "touch": 4, "detect": 260, "weakMult": 2.0, "armor": 1, "kbMul": 1.3, "trig": 90, "wind": 240, "lspd": 360, "ms": 200, "rec": 320, "sig": 1}
    T["ancient_root_guardian"] = {"art": "brute", "hp": 40, "spd": 30, "r": 12, "tex": 32, "dmg": 14, "touch": 5, "detect": 240, "weakMult": 1.8, "armor": 1, "kbMul": 1.0, "slam": 60, "wind": 600, "rec": 800, "sig": 1}
    T["forest_spirit"] = {"art": "spitter", "hp": 22, "spd": 40, "r": 8, "tex": 32, "dmg": 9, "touch": 3, "detect": 280, "weakMult": 1.75, "armor": 1, "kbMul": 1.2, "ranged": 1, "keepMin": 100, "keepMax": 180, "fireCd": 1800, "wind": 480, "rec": 420, "sig": 1}
    T["ruin_protector"] = {"art": "brute", "hp": 45, "spd": 28, "r": 12, "tex": 32, "dmg": 15, "touch": 5, "detect": 240, "weakMult": 1.8, "armor": 1, "kbMul": 1.0, "slam": 60, "wind": 600, "rec": 800, "sig": 1}
    T["hollow_treant"] = {"art": "brute", "hp": 300, "spd": 36, "r": 20, "tex": 64, "dmg": 20, "touch": 6, "detect": 360, "weakMult": 1.8, "armor": 0.85, "kbMul": 0.3, "slam": 80, "wind": 720, "rec": 900, "mb": 1}
    T["emerald_sentinel"] = {"art": "brute", "hp": 360, "spd": 32, "r": 22, "tex": 64, "dmg": 22, "touch": 7, "detect": 360, "weakMult": 1.8, "armor": 0.85, "kbMul": 0.25, "slam": 80, "wind": 740, "rec": 900, "mb": 1}
    T["verdant_warden"] = {"art": "brute", "hp": 700, "spd": 44, "r": 34, "tex": 64, "dmg": 24, "touch": 10, "detect": 380, "weakMult": 1.6, "armor": 0.85, "kbMul": 0.2, "wind": 760, "rec": 900, "boss": 1, "resistEl": "fire"}
    save("enemies.json", en)

def build_items():
    it = load("items.json")
    I = it["ITEMS"]
    I["verdant_crown"] = {"n": "Verdant Crown", "t": "accessory", "r": "legendary", "ic": "\U0001f451", "col": 0x4a8f4e, "hp": 20, "def": 3, "regen": 0.12, "d": "Crown of the Verdant Kingdom."}
    save("items.json", it)
    g = load("gear.json")
    common = g["common"]
    sample = common.get("tideglass_charm") or next(iter(common.values()))
    e = dict(sample); e["atlas"] = "common/verdant_crown"; e["source"] = "custom"; common["verdant_crown"] = e
    save("gear.json", g)

if __name__ == "__main__":
    build_areas()
    build_map()
    build_world_map()
    build_enemies()
    build_items()
    print("done")
