#!/usr/bin/env python3
"""Stage 48: Verdant Kingdom NPC textures."""
import os, sys
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "godot", "assets", "tex")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_stage46_tex as m46

def save(im, name):
    path = os.path.join(OUT, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)
    print("wrote", path)

def npc(coat, coat2, trim, skin, skin2, hair, hair2, acc=None, name="npc.png", eyes=(40,50,60), eye_y=11.5, eye_sep=2.6):
    im, d, R, E, SS = m46.npc_base(coat, coat2, trim, skin, skin2, hair, hair2)
    if acc:
        acc(im, d, R, E, SS)
    m46.finish_npc(im, SS, name, eyes=eyes, eye_y=eye_y, eye_sep=eye_sep)

# king_aerandor: royal green/gold
def acc_king(im,d,R,E,SS):
    E(16, 6, 8, 4, (200,170,60))
    R(12, 2, 8, 4, (200,170,60))
npc((40,90,50),(28,62,36),(200,170,60),(220,190,150),(190,160,120),(200,170,60),(160,130,40), acc_king, "npc_king_aerandor.png", eyes=(40,60,40))

# elyndra: scholar blue
def acc_el(im,d,R,E,SS):
    R(6, 18, 3, 12, (60,80,140))
    E(16, 8, 6, 5, (60,80,140))
npc((60,80,140),(40,56,100),(220,200,120),(220,185,150),(190,155,120),(90,70,50),(60,44,30), acc_el, "npc_elyndra.png", eyes=(30,40,80))

# lord_vaelthor: grey cloak
def acc_vael(im,d,R,E,SS):
    R(8, 19, 16, 13, (90,90,100))
npc((90,90,100),(60,60,70),(180,180,190),(210,180,150),(180,150,120),(120,120,130),(90,90,100), acc_vael, "npc_lord_vaelthor.png", eyes=(40,40,50))

# greenwood_captain: guard green
def acc_cap(im,d,R,E,SS):
    R(8, 19, 16, 4, (60,110,60))
npc((60,110,60),(40,76,40),(180,150,60),(210,175,140),(180,145,110),(70,50,30),(44,30,18), acc_cap, "npc_greenwood_captain.png", eyes=(30,50,30))

# thorn_leader: hunter brown
def acc_thorn(im,d,R,E,SS):
    R(23, 20, 4, 10, (90,70,40))
npc((120,90,60),(84,62,42),(180,140,80),(210,175,140),(180,145,110),(90,60,30),(60,38,18), acc_thorn, "npc_thorn_leader.png", eyes=(50,36,20))

# moss_scholar: sage green
def acc_moss(im,d,R,E,SS):
    R(6, 18, 3, 12, (80,120,80))
npc((80,120,80),(56,86,56),(200,190,120),(220,185,150),(190,155,120),(100,90,60),(70,60,40), acc_moss, "npc_moss_scholar.png", eyes=(40,60,40))

# briar_commander: dark red
def acc_briar(im,d,R,E,SS):
    R(8, 19, 16, 4, (120,50,50))
npc((120,50,50),(84,34,34),(180,150,60),(210,175,140),(180,145,110),(50,30,20),(30,18,12), acc_briar, "npc_briar_commander.png", eyes=(60,20,20))

# grove_keeper: earth brown
def acc_grove(im,d,R,E,SS):
    E(16, 8, 7, 5, (100,70,40))
npc((100,70,40),(70,48,28),(180,150,90),(210,175,140),(180,145,110),(80,50,20),(50,30,12), acc_grove, "npc_grove_keeper.png", eyes=(50,36,20))

if __name__ == "__main__":
    pass
print("done")
