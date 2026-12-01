"""Visitors to the conference table, each from somewhere and somewhen else.
Run:  blender -b -P blends/characters/travellers.py [-- viking_trader mali_scholar ...]
Rigged to the standard skeleton (blends/lib/rig.py). Facing -Y, wearer's left = +X.
Long garments are split into per-leg panels on the thigh bones so the legs never clip.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "lib"))
import bl  # noqa: E402
import face  # noqa: E402
from townsfolk import arms, long_skirt, torso, woman_face  # noqa: E402

HZ = face.HZ


def start():
    bl.reset_scene()
    b = bl.Builder()
    return b, b.part


def done(b, name):
    face.add_shapes(b)
    return b.finish(name, rig=True)


def legs(P, cloth, shoe="shoe", flare=1.0, k=1.0):
    P(shoe, (0.09, -0.035, 0.045), (0.11 * k, 0.27, 0.07), top=(0.9, 0.8), bevel=0.012, mirror=True)
    P(cloth, (0.09, 0.0, 0.29), (0.125 * k, 0.14, 0.42), top=(1.05, 1.05), bottom=(flare, flare), bevel=0.006, mirror=True)
    P(cloth, (0.09, 0.0, 0.71), (0.15 * k, 0.17, 0.44), top=(1.1, 1.08), bottom=(0.9, 0.9), bevel=0.006, mirror=True)


def viking_trader():  # Scandinavia, about 900
    b, P = start()
    skin, shade = "skin", "skin_shade"
    legs(P, "wool_grey", shoe="strap_leather")
    for z in (0.16, 0.24, 0.32):
        P("strap_leather", (0.09, 0.0, z), (0.136, 0.15, 0.02), mirror=True)       # leg windings
    long_skirt(P, "indigo", "saffron", z0=0.42, z1=1.0, flare=1.08)                  # tunic
    torso(P, "indigo")
    for x in (0.075,):                                                               # apron-dress straps and oval brooches
        P("paint_red", (x, -0.108, 1.30), (0.045, 0.008, 0.32), mirror=True)
        P("bronze", (x, -0.115, 1.40), (0.055, 0.016, 0.07), bevel=0.016, mirror=True)
    for i, c in enumerate(("turquoise", "gold", "paint_red", "gold", "turquoise")):  # beads
        P(c, (-0.05 + i * 0.025, -0.118, 1.375 - (2 - abs(i - 2)) * 0.012), (0.017, 0.012, 0.017), bevel=0.004)
    P("strap_leather", (0.0, 0.0, 1.0), (0.335, 0.215, 0.04))
    P("fur_brown", (0.0, 0.03, 1.46), (0.46, 0.22, 0.10), bevel=0.04, bone="torso")  # fur collar
    P(skin, (0.0, 0.0, 1.565), (0.085, 0.09, 0.07))
    arms(P, skin, sleeve="indigo")
    P("indigo", (0.222, 0.0, 1.26), (0.09, 0.1, 0.24), bevel=0.006, mirror=True)
    woman_face(P, skin, shade, "hair_red", lips="mouth")
    P("hair_red", (0.0, 0.02, HZ + 0.095), (0.215, 0.245, 0.075), bevel=0.02)
    P("hair_red", (0.0, 0.085, HZ - 0.02), (0.215, 0.085, 0.2), bevel=0.02)
    for sx in (0.115, -0.115):                                                       # two long plaits
        for i in range(5):
            P("hair_red", (sx, -0.02 - i * 0.006, HZ - 0.07 - i * 0.065), (0.052, 0.055, 0.068), bevel=0.02, bone="head")
        P("bronze", (sx, -0.05, HZ - 0.40), (0.05, 0.05, 0.02), bone="head")
    return done(b, "viking_trader")


def mali_scholar():  # Timbuktu, about 1350
    b, P = start()
    skin, shade = "skin_deep", "skin_deep_shade"
    legs(P, "saffron", shoe="saffron")
    long_skirt(P, "indigo", "gold", z0=0.2, z1=1.0, flare=1.18)                      # flowing boubou
    P("indigo", (0.0, 0.0, 1.20), (0.46, 0.24, 0.52), top=(1.08, 1.0), bevel=0.04)
    P("indigo", (0.0, 0.0, 1.455), (0.50, 0.23, 0.08), top=(0.72, 0.85), bevel=0.02)
    P("gold", (0.0, -0.123, 1.30), (0.13, 0.008, 0.30), bottom=(0.45, 1.0))         # embroidered breast panel
    for z in (1.39, 1.33, 1.27):
        P("saffron", (0.0, -0.129, z), (0.09, 0.006, 0.016))
    P(skin, (0.0, 0.0, 1.565), (0.095, 0.10, 0.07))
    P("indigo", (0.27, 0.0, 1.30), (0.17, 0.15, 0.32), bottom=(1.15, 1.1), bevel=0.03, mirror=True)   # wide sleeves
    P(skin, (0.255, -0.014, 1.02), (0.075, 0.085, 0.24), rot=(-5, 0, 0), bevel=0.005, mirror=True)
    P(skin, (0.255, -0.028, 0.84), (0.06, 0.095, 0.12), bevel=0.008, mirror=True)
    P("sand", (0.255, -0.095, 0.83), (0.14, 0.03, 0.19), bone="lower_arm.L")         # manuscript
    P("strap_leather", (0.255, -0.112, 0.83), (0.15, 0.008, 0.2), bone="lower_arm.L")
    face.add_face(P, skin, shade, "hair_black")
    P("hair_gray", (0.0, -0.105, HZ - 0.11), (0.11, 0.05, 0.06), bevel=0.02)         # short grey beard
    for z, w, c in ((0.105, 0.245, "shirt_white"), (0.15, 0.225, "shirt_shade"), (0.19, 0.185, "shirt_white")):  # turban
        P(c, (0.0, 0.01, HZ + z), (w, w * 1.08, 0.055), bevel=0.022)
    P("shirt_white", (0.075, 0.12, HZ - 0.07), (0.07, 0.03, 0.24), bevel=0.01, bone="head")
    return done(b, "mali_scholar")


def edo_poet():  # Japan, about 1690
    b, P = start()
    skin, shade = "skin", "skin_shade"
    P("wood", (0.088, -0.04, 0.022), (0.11, 0.24, 0.044), mirror=True)               # wooden sandals
    P("shirt_white", (0.088, -0.01, 0.07), (0.085, 0.17, 0.055), bevel=0.012, mirror=True)
    long_skirt(P, "wool_grey", "indigo", z0=0.1, z1=1.0, flare=1.06)                 # kimono
    P("wool_grey", (0.0, 0.0, 1.20), (0.37, 0.22, 0.54), top=(1.06, 1.0), bevel=0.012)
    P("wool_grey", (0.0, 0.0, 1.462), (0.42, 0.215, 0.07), top=(0.76, 0.85), bevel=0.008)
    for sx, a in ((0.045, 20), (-0.045, -20)):                                       # crossed collar
        P("shirt_white", (sx, -0.114, 1.37), (0.032, 0.008, 0.25), rot=(0, a, 0))
    P("indigo", (0.0, 0.0, 1.03), (0.385, 0.235, 0.15), bevel=0.008)                 # obi
    P("saffron", (0.0, -0.12, 1.03), (0.06, 0.008, 0.036))
    P(skin, (0.0, 0.0, 1.565), (0.085, 0.09, 0.07))
    P("wool_grey", (0.25, 0.01, 1.24), (0.13, 0.16, 0.40), bottom=(1.0, 1.35), bevel=0.012, mirror=True)  # hanging sleeves
    P(skin, (0.245, -0.014, 0.98), (0.07, 0.08, 0.17), rot=(-5, 0, 0), bevel=0.005, mirror=True)
    P(skin, (0.245, -0.028, 0.84), (0.055, 0.085, 0.11), bevel=0.008, mirror=True)
    P("bone_white", (-0.245, -0.08, 0.83), (0.14, 0.008, 0.07), top=(1.5, 1), bone="lower_arm.R")   # folded fan
    face.add_face(P, skin, shade, "hair_black", width=0.195, jaw=(0.84, 0.85))
    P("hair_black", (0.0, 0.025, HZ + 0.092), (0.212, 0.23, 0.07), bevel=0.02)
    P("hair_black", (0.0, 0.07, HZ + 0.01), (0.212, 0.09, 0.14), bevel=0.02)
    P("hair_black", (0.0, 0.04, HZ + 0.145), (0.06, 0.12, 0.05), bevel=0.02)         # topknot
    P("bone_white", (0.0, -0.02, HZ + 0.145), (0.05, 0.02, 0.035))
    return done(b, "edo_poet")


def rococo_lady():  # Versailles, about 1765
    b, P = start()
    skin, shade = "skin", "skin_shade"
    P("rose_silk", (0.085, -0.04, 0.035), (0.08, 0.2, 0.05), bevel=0.012, mirror=True)
    P("shirt_white", (0.085, 0.0, 0.2), (0.07, 0.08, 0.3), mirror=True)
    for z0, z1, flare, cell in ((0.12, 0.45, 1.5, "rose_silk"), (0.40, 0.75, 1.3, "rose_silk"), (0.72, 1.0, 1.06, "rose_silk")):
        P(cell, (0.13, 0.0, (z0 + z1) / 2), (0.255, 0.30, z1 - z0), bottom=(flare, flare * 1.05), top=(0.86, 0.9), bevel=0.02, mirror=True)
    P("shirt_white", (0.0, -0.17, 0.55), (0.16, 0.05, 0.75), top=(0.35, 0.4), bevel=0.01)          # petticoat front
    for z in (0.25, 0.55):
        P("bone_white", (0.16, -0.205 + z * 0.06, z), (0.2, 0.02, 0.045), mirror=True)
    torso(P, "rose_silk", waist=0.72)
    P("shirt_white", (0.0, -0.1, 1.44), (0.17, 0.03, 0.07), top=(1.3, 1), bevel=0.012)
    for z, w in ((1.36, 0.07), (1.28, 0.055), (1.20, 0.042)):                                       # bows
        P("powder_blue", (0.0, -0.108, z), (w, 0.012, 0.035), bevel=0.008)
    P(skin, (0.0, 0.0, 1.565), (0.08, 0.085, 0.07))
    arms(P, skin, sleeve="rose_silk")
    P("shirt_white", (0.225, 0.0, 1.17), (0.12, 0.13, 0.08), bottom=(1.3, 1.3), bevel=0.02, mirror=True)  # lace cuffs
    woman_face(P, skin, shade, "hair_gray")
    P("paint_red", (0.062, -0.1105, HZ - 0.035), (0.026, 0.002, 0.018))
    P("obsidian", (-0.062, -0.1108, HZ - 0.055), (0.012, 0.002, 0.012))                              # beauty spot
    for z, w, d in ((0.12, 0.25, 0.25), (0.20, 0.23, 0.23), (0.285, 0.18, 0.19), (0.355, 0.12, 0.13)):   # towering powdered hair
        P("shirt_shade", (0.0, 0.02, HZ + z), (w, d, 0.09), bevel=0.035, bone="head")
    P("shirt_shade", (0.0, 0.085, HZ), (0.23, 0.09, 0.2), bevel=0.03)
    P("shirt_shade", (0.12, 0.03, HZ - 0.07), (0.055, 0.07, 0.14), bevel=0.025, mirror=True)
    P("powder_blue", (0.075, -0.08, HZ + 0.27), (0.075, 0.03, 0.05), bevel=0.012, bone="head")
    ancient_plume = ("rose_silk", "powder_blue", "bone_white")
    for i, c in enumerate(ancient_plume):
        P(c, (-0.04 + i * 0.045, 0.0, HZ + 0.455), (0.04, 0.02, 0.14), top=(0.4, 1), rot=(0, -20 + i * 20, 0), bone="head")
    return done(b, "rococo_lady")


def victorian_engineer():  # London, about 1850
    b, P = start()
    skin, shade = "skin_brown", "skin_brown_shade"
    legs(P, "pants_black")
    P("tweed", (0.0, 0.0, 1.17), (0.37, 0.22, 0.56), top=(1.14, 1.05), bevel=0.008)
    P("tweed", (0.0, 0.0, 1.455), (0.45, 0.23, 0.08), top=(0.78, 0.85), bevel=0.008)
    P("tweed", (0.1, 0.02, 0.74), (0.19, 0.2, 0.34), bottom=(1.05, 1.1), bevel=0.008, mirror=True)  # frock coat tails
    P("paint_red", (0.0, -0.113, 1.22), (0.14, 0.008, 0.34), bottom=(0.8, 1))                       # waistcoat
    for z in (1.30, 1.22, 1.14):
        P("brass", (0.0, -0.12, z), (0.018, 0.008, 0.018))
    P("gold", (0.045, -0.122, 1.12), (0.09, 0.006, 0.008))                                           # watch chain
    P("shirt_white", (0.0, -0.1, 1.43), (0.1, 0.03, 0.09))
    P("obsidian", (0.0, -0.12, 1.45), (0.09, 0.012, 0.04), bevel=0.006)                              # cravat
    P(skin, (0.0, 0.0, 1.565), (0.095, 0.10, 0.07))
    P("tweed", (0.25, 0.0, 1.31), (0.12, 0.13, 0.33), bevel=0.006, mirror=True)
    P("tweed", (0.25, -0.014, 1.02), (0.1, 0.11, 0.29), rot=(-5, 0, 0), bevel=0.005, mirror=True)
    P(skin, (0.25, -0.028, 0.81), (0.06, 0.095, 0.12), bevel=0.008, mirror=True)
    face.add_face(P, skin, shade, "hair_black")
    P("hair_black", (0.0, -0.1135, HZ - 0.055), (0.09, 0.016, 0.022), bevel=0.004)                   # moustache
    P("hair_black", (0.095, -0.06, HZ - 0.05), (0.03, 0.08, 0.11), bevel=0.012, mirror=True)         # side whiskers
    P("hair_black", (0.0, 0.045, HZ + 0.03), (0.21, 0.16, 0.13), bevel=0.012)
    P("obsidian", (0.0, 0.0, HZ + 0.13), (0.30, 0.31, 0.022), bevel=0.008)                           # top hat
    P("obsidian", (0.0, 0.0, HZ + 0.27), (0.19, 0.2, 0.26), top=(1.08, 1.08), bevel=0.012)
    P("paint_red", (0.0, 0.0, HZ + 0.165), (0.196, 0.206, 0.04))
    for sx in (0.046, -0.046):                                                                        # brass goggles on the hat
        P("brass", (sx, -0.115, HZ + 0.2), (0.07, 0.03, 0.055), bevel=0.012, bone="head")
        P("lens", (sx, -0.132, HZ + 0.2), (0.046, 0.006, 0.036), bone="head")
    return done(b, "victorian_engineer")


def flapper():  # New York, about 1926
    b, P = start()
    skin, shade = "skin_brown", "skin_brown_shade"
    P("obsidian", (0.085, -0.04, 0.045), (0.08, 0.2, 0.055), bevel=0.012, mirror=True)
    P("obsidian", (0.085, -0.045, 0.085), (0.088, 0.025, 0.02), mirror=True)                          # T-straps
    P(skin, (0.085, 0.0, 0.29), (0.082, 0.09, 0.42), top=(1.12, 1.12), bottom=(0.74, 0.8), bevel=0.012, mirror=True)
    P(skin, (0.084, 0.0, 0.62), (0.12, 0.14, 0.26), bevel=0.012, mirror=True)
    P("saffron", (0.0, 0.0, 1.08), (0.33, 0.2, 0.74), top=(1.0, 1.0), bevel=0.012)                    # straight drop-waist dress
    P("saffron", (0.09, 0.0, 0.68), (0.19, 0.21, 0.22), bottom=(1.1, 1.1), bevel=0.01, mirror=True)
    for z in (0.60, 0.66, 0.72):                                                                      # fringe
        for x in (0.03, 0.08, 0.13):
            P("gold", (x, -0.115, z), (0.022, 0.008, 0.055), mirror=True)
    P("obsidian", (0.0, 0.0, 0.84), (0.345, 0.215, 0.045))
    P("saffron", (0.0, 0.0, 1.462), (0.36, 0.19, 0.06), top=(0.6, 0.85), bevel=0.012)
    for i in range(11):                                                                               # a long rope of pearls
        P("bone_white", (-0.06 + abs(i - 5) * 0.0 + (i - 5) * 0.011, -0.113, 1.42 - (5 - abs(i - 5)) * 0.055), (0.022, 0.016, 0.022), bevel=0.006)
    P(skin, (0.0, 0.0, 1.565), (0.08, 0.085, 0.07))
    arms(P, skin)
    P("gold", (0.222, 0.0, 1.27), (0.09, 0.098, 0.025), mirror=True)
    woman_face(P, skin, shade, "hair_black")
    P("hair_black", (0.0, 0.015, HZ + 0.09), (0.215, 0.245, 0.08), bevel=0.03)                        # sleek bob
    P("hair_black", (0.0, 0.085, HZ - 0.02), (0.22, 0.09, 0.16), bevel=0.02)
    P("hair_black", (0.108, -0.015, HZ - 0.035), (0.045, 0.16, 0.15), bevel=0.016, mirror=True)
    P("hair_black", (0.05, -0.108, HZ - 0.07), (0.028, 0.012, 0.045), bevel=0.008, mirror=True)       # kiss curls
    P("gold", (0.0, 0.0, HZ + 0.075), (0.226, 0.254, 0.032))                                          # headband
    P("shirt_white", (0.11, -0.03, HZ + 0.16), (0.02, 0.05, 0.17), top=(0.3, 1.4), rot=(0, 18, 0), bone="head")
    return done(b, "flapper")


def disco_dancer():  # Chicago, 1977
    b, P = start()
    skin, shade = "skin_deep", "skin_deep_shade"
    legs(P, "spandex_violet", shoe="chrome", flare=1.55)                                             # flares and platforms
    P("chrome", (0.09, -0.02, 0.025), (0.13, 0.28, 0.06), mirror=True)
    torso(P, "spandex_violet")
    P(skin, (0.0, -0.106, 1.36), (0.12, 0.008, 0.24), bottom=(0.15, 1))                              # deep neckline
    P("gold", (0.0, -0.115, 1.34), (0.04, 0.012, 0.04), bevel=0.008)
    for sx, a in ((0.095, 28), (-0.095, -28)):                                                        # huge collar points
        P("shirt_white", (sx, -0.105, 1.42), (0.09, 0.016, 0.12), bottom=(0.2, 1), rot=(0, a, 0), bevel=0.004)
    P("gold", (0.0, 0.0, 0.99), (0.34, 0.22, 0.06))
    P(skin, (0.0, 0.0, 1.565), (0.085, 0.09, 0.07))
    arms(P, skin)
    P("spandex_violet", (0.222, 0.0, 1.30), (0.1, 0.11, 0.33), bevel=0.006, mirror=True)
    P("spandex_violet", (0.222, -0.016, 1.03), (0.11, 0.12, 0.27), bottom=(1.4, 1.4), rot=(-5, 0, 0), bevel=0.005, mirror=True)
    woman_face(P, skin, shade, "hair_black")
    P("hair_black", (0.0, 0.05, HZ + 0.12), (0.38, 0.32, 0.24), top=(0.78, 0.8), bottom=(0.8, 0.85), bevel=0.1)   # glorious afro
    P("hair_black", (0.0, 0.1, HZ - 0.02), (0.30, 0.16, 0.2), bevel=0.07)
    P("hair_black", (0.145, 0.045, HZ + 0.01), (0.08, 0.17, 0.2), bevel=0.035, mirror=True)
    P("gold", (0.108, -0.02, HZ - 0.07), (0.012, 0.05, 0.065), bevel=0.016, mirror=True)             # hoops
    P("turquoise", (0.045, -0.1112, HZ + 0.028), (0.036, 0.002, 0.012), mirror=True)
    return done(b, "disco_dancer")


def grunge_kid():  # Seattle, 1993
    b, P = start()
    skin, shade = "skin", "skin_shade"
    legs(P, "denim", shoe="obsidian", k=1.06)
    P("obsidian", (0.09, -0.005, 0.14), (0.14, 0.17, 0.16), bevel=0.01, mirror=True)                  # big boots
    P(skin, (0.09, -0.087, 0.52), (0.07, 0.004, 0.06), mirror=True)                                   # ripped knees
    P("wool_grey", (0.0, 0.0, 1.17), (0.33, 0.205, 0.56), top=(1.14, 1.05), bevel=0.008)             # t-shirt
    P("obsidian", (0.0, -0.11, 1.28), (0.11, 0.004, 0.1))                                             # band logo
    P("gold", (0.0, -0.114, 1.28), (0.07, 0.003, 0.028), rot=(0, 8, 0))
    for sx in (0.135, -0.135):                                                                        # open flannel shirt
        P("flannel_red", (sx, -0.002, 1.17), (0.13, 0.235, 0.57), bevel=0.008)
        for z in (0.97, 1.11, 1.25, 1.39):
            P("denim_dark", (sx, -0.121, z), (0.13, 0.003, 0.022))
        P("tessera_black", (sx, -0.1225, 1.18), (0.016, 0.003, 0.55))
    P("flannel_red", (0.0, 0.0, 1.455), (0.44, 0.225, 0.08), top=(0.7, 0.85), bevel=0.008)
    P("flannel_red", (0.0, 0.0, 0.93), (0.37, 0.24, 0.07), bevel=0.01)                                # sleeves tied at the waist
    P(skin, (0.0, 0.0, 1.565), (0.085, 0.09, 0.07))
    arms(P, skin)
    P("flannel_red", (0.24, 0.0, 1.30), (0.12, 0.13, 0.34), bevel=0.01, mirror=True)
    face.add_face(P, skin, shade, "hair_blond", width=0.195, jaw=(0.84, 0.85))
    P("hair_blond", (0.0, 0.015, HZ + 0.095), (0.22, 0.25, 0.08), bevel=0.03)                          # lank hair to the chin
    P("hair_blond", (0.0, 0.085, HZ - 0.03), (0.22, 0.09, 0.22), bevel=0.016)
    P("hair_blond", (0.105, -0.025, HZ - 0.035), (0.04, 0.15, 0.2), bevel=0.012, mirror=True)
    P("hair_blond", (0.05, -0.108, HZ + 0.065), (0.085, 0.016, 0.05), rot=(0, 20, 0), bevel=0.006)
    P("denim_dark", (0.0, 0.01, HZ + 0.14), (0.225, 0.25, 0.07), top=(0.75, 0.8), bevel=0.03)          # beanie
    P("obsidian", (0.125, 0.0, HZ - 0.02), (0.03, 0.07, 0.075), bevel=0.014, mirror=True)             # headphones round the head
    P("obsidian", (0.0, 0.03, HZ + 0.185), (0.245, 0.035, 0.018), bevel=0.006)
    return done(b, "grunge_kid")


EVERYONE = {f.__name__: f for f in (viking_trader, mali_scholar, edo_poet, rococo_lady, victorian_engineer,
                                    flapper, disco_dancer, grunge_kid)}

if __name__ == "__main__":
    root = os.path.abspath(os.path.join(HERE, "..", ".."))
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(EVERYONE)
    for w in which:
        ob = EVERYONE[w]()
        bl.export(ob, os.path.join(HERE, w + ".blend"), os.path.join(root, "godot", "assets", "characters", w + ".glb"))
