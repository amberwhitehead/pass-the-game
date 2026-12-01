"""More of the hall's travellers, all women: a Metric, a Roman guard, an Egyptian
scribe and a Mayan astronomer.
Run:  blender -b -P blends/characters/townsfolk.py [-- metric_c roman_guard egyptian_scribe mayan_astronomer]
Rigged to the standard skeleton (see blends/lib/rig.py). Facing -Y, wearer's left = +X.
Long skirts are split into per-leg panels on the thigh bones so legs never clip them.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "lib"))
import bl  # noqa: E402
import face  # noqa: E402
import ancient  # noqa: E402
import metric  # noqa: E402

HZ = face.HZ


def woman_face(P, skin, shade, brow, lips="paint_red"):
    face.add_face(P, skin, shade, brow, width=0.19, jaw=(0.76, 0.8), nose=(0.026, 0.026, 0.042))
    P(lips, (0.0, -0.1102, HZ - 0.073), (0.044, 0.004, 0.007), tag="mouth")


def torso(P, cloth, shoulders=None, waist=0.9):
    """A narrower-waisted body, z 0.89..1.49."""
    P(cloth, (0.0, 0.0, 1.17), (0.32, 0.195, 0.56), top=(1.2, 1.08), bottom=(waist, 1.0), bevel=0.008)
    P(shoulders or cloth, (0.0, 0.0, 1.455), (0.38, 0.20, 0.08), top=(0.76, 0.85), bevel=0.008)


def arms(P, skin, sleeve=None, x=0.222):
    if sleeve:
        P(sleeve, (x, 0.0, 1.38), (0.105, 0.115, 0.19), bottom=(0.88, 0.88), bevel=0.006, mirror=True)
    P(skin, (x, 0.0, 1.31), (0.078, 0.086, 0.27), bottom=(0.9, 0.9), bevel=0.006, mirror=True)
    P(skin, (x, -0.014, 1.03), (0.072, 0.08, 0.29), top=(1.05, 1.05), bottom=(0.85, 0.85), rot=(-5, 0, 0), bevel=0.005, mirror=True)
    P(skin, (x, -0.028, 0.81), (0.052, 0.085, 0.12), bevel=0.008, mirror=True)
    P(skin, (x - 0.032, -0.055, 0.83), (0.018, 0.035, 0.045), mirror=True)


def long_skirt(P, cloth, hem=None, z0=0.14, z1=1.0, flare=1.1):
    mid, height = (z0 + z1) / 2, z1 - z0
    P(cloth, (0.088, 0.0, mid), (0.176, 0.215, height), top=(0.96, 0.95), bottom=(flare, flare), bevel=0.006, mirror=True)
    if hem:
        P(hem, (0.092, 0.0, z0 + 0.025), (0.19 * flare, 0.222 * flare, 0.04), mirror=True)


def metric_c():
    bl.reset_scene()
    b = bl.Builder()
    P = b.part
    skin, shade = "skin_deep", "skin_deep_shade"
    metric.boots(P, "pants_black")
    torso(P, "leather_black")
    P("shirt_black", (0.0, -0.106, 1.33), (0.09, 0.006, 0.22), bottom=(0.5, 1.0))
    P("metal_silver", (0.0, -0.11, 1.12), (0.008, 0.004, 0.40))
    P("leather_trim", (0.0, 0.0, 1.0), (0.33, 0.21, 0.04))
    P("led_green", (0.0, -0.108, 1.0), (0.03, 0.008, 0.022))
    long_skirt(P, "leather_black", "leather_trim", z0=0.52, z1=0.99, flare=1.18)          # a split coat tail
    P("leather_trim", (0.0, 0.0, 1.512), (0.19, 0.18, 0.06), top=(1.08, 1.0), bevel=0.006)
    P(skin, (0.0, 0.0, 1.565), (0.085, 0.09, 0.07))
    arms(P, skin)
    P("leather_black", (0.222, 0.0, 1.30), (0.1, 0.11, 0.34), bevel=0.006, mirror=True)
    P("leather_black", (0.222, -0.014, 1.02), (0.088, 0.096, 0.28), rot=(-5, 0, 0), bevel=0.005, mirror=True)
    woman_face(P, skin, shade, "hair_black", lips="porphyry")
    # a full round crop, a silver band through it
    P("hair_black", (0.0, 0.035, HZ + 0.075), (0.265, 0.25, 0.13), top=(0.86, 0.86), bevel=0.055)
    P("hair_black", (0.0, 0.075, HZ - 0.005), (0.245, 0.13, 0.18), bevel=0.05)
    P("hair_black", (0.115, 0.04, HZ + 0.005), (0.055, 0.14, 0.14), bevel=0.025, mirror=True)
    P("metal_silver", (0.0, -0.086, HZ + 0.092), (0.2, 0.02, 0.018), bevel=0.004)
    metric.sunglasses(P, w=0.058, h=0.028)
    metric.earpiece(P)
    face.add_shapes(b)
    return b.finish("metric_c", rig=True)


def roman_guard():
    bl.reset_scene()
    b = bl.Builder()
    P = b.part
    skin, shade = "skin_brown", "skin_brown_shade"
    ancient.bare_legs(P, skin)
    for z in (0.17, 0.22, 0.30):
        P("strap_leather", (0.09, 0.0, z), (0.126, 0.14, 0.012), mirror=True)
    P("roman_red", (0.095, 0.0, 0.84), (0.19, 0.235, 0.28), top=(0.98, 0.95), bottom=(1.08, 1.1), bevel=0.005, mirror=True)
    for x in (0.035, 0.095, 0.155):
        for yy in (-0.126, 0.126):
            P("strap_leather", (x, yy, 0.77), (0.052, 0.012, 0.16), mirror=True)
            P("bronze", (x, yy, 0.70), (0.036, 0.014, 0.022), mirror=True)
    torso(P, "roman_red")
    for i in range(5):
        P("steel", (0.0, 0.0, 1.07 + i * 0.075), (0.34 + i * 0.008, 0.212 + i * 0.002, 0.052), bevel=0.006, bone="torso")
    P("bronze", (0.0, -0.115, 1.40), (0.07, 0.01, 0.07), bevel=0.012, bone="torso")
    for z, w in ((1.495, 0.165), (1.468, 0.175), (1.44, 0.185)):
        P("steel", (0.175, 0.0, z), (w, 0.19, 0.03), bevel=0.005, mirror=True)
    P("strap_leather", (0.0, 0.0, 1.0), (0.34, 0.215, 0.04))
    P("roman_red", (0.0, 0.115, 1.12), (0.38, 0.03, 0.70), top=(0.92, 1), bone="torso")                 # long cloak
    P(skin, (0.0, 0.0, 1.565), (0.085, 0.09, 0.07))
    arms(P, skin, sleeve="roman_red")
    P("bronze", (0.222, -0.012, 0.94), (0.084, 0.092, 0.09), rot=(-5, 0, 0), mirror=True)
    # round shield on the left arm, spear in the right
    for w, d, cell in ((0.42, 0.034, "roman_red"), (0.30, 0.05, "bronze"), (0.12, 0.08, "gold")):
        P(cell, (0.28, -0.13, 1.06), (w, d, w), bevel=w * 0.28, bone="lower_arm.L")
    ancient.spear(P, "lower_arm.R", -0.222, shaft="wood", tip="steel", head_z=2.08)
    woman_face(P, skin, shade, "hair_black", lips="porphyry")
    P("steel", (0.0, 0.0, HZ + 0.12), (0.215, 0.245, 0.11), top=(0.9, 0.9), bevel=0.02)
    P("bronze", (0.0, 0.0, HZ + 0.072), (0.222, 0.252, 0.022))
    P("steel", (0.104, -0.02, HZ), (0.012, 0.08, 0.13), bevel=0.003, mirror=True)
    P("hair_black", (0.0, 0.125, HZ - 0.02), (0.13, 0.07, 0.10), bevel=0.028)                           # coiled braid
    P("hair_black", (0.0, 0.14, HZ - 0.14), (0.05, 0.045, 0.17), bottom=(0.6, 0.6), bevel=0.012)
    P("roman_red", (0.0, 0.01, HZ + 0.215), (0.035, 0.24, 0.08), bottom=(1.0, 0.8), bevel=0.01)          # fore-and-aft crest
    face.add_shapes(b)
    return b.finish("roman_guard", rig=True)


def egyptian_scribe():
    bl.reset_scene()
    b = bl.Builder()
    P = b.part
    skin, shade = "skin_deep", "skin_deep_shade"
    ancient.bare_legs(P, skin, sole="strap_leather", strap="gold")
    long_skirt(P, "linen", "turquoise", z0=0.2, z1=1.0, flare=1.0)                                      # sheath dress
    for x in (0.045, 0.12):
        P("linen_shade", (x, -0.112, 0.6), (0.012, 0.006, 0.76), mirror=True)
    torso(P, "linen")
    P("gold", (0.0, 0.0, 1.0), (0.31, 0.21, 0.045))
    P("turquoise", (0.0, -0.108, 0.86), (0.045, 0.008, 0.25))                                            # sash end
    for z, w, c in ((1.50, 0.35, "gold"), (1.52, 0.29, "turquoise"), (1.54, 0.23, "lapis")):
        P(c, (0.0, 0.0, z), (w, 0.19 + (w - 0.23) * 0.3, 0.02), bone="torso")
    for z, w, c in ((1.43, 0.25, "turquoise"), (1.397, 0.19, "gold")):
        P(c, (0.0, -0.11, z), (w, 0.012, 0.032), bone="torso")
    P(skin, (0.0, 0.0, 1.565), (0.085, 0.09, 0.07))
    arms(P, skin)
    P("gold", (0.222, 0.0, 1.28), (0.09, 0.098, 0.03), mirror=True)
    P("lapis", (0.222, -0.026, 0.90), (0.08, 0.088, 0.035), rot=(-5, 0, 0), mirror=True)
    # a papyrus roll in the left hand, a reed in the right
    P("sand", (0.222, -0.09, 0.80), (0.15, 0.05, 0.05), bevel=0.016, bone="lower_arm.L")
    P("paint_red", (0.222, -0.09, 0.80), (0.022, 0.054, 0.054), bevel=0.016, bone="lower_arm.L")
    P("wood", (-0.222, -0.085, 0.83), (0.012, 0.012, 0.20), rot=(25, 0, 0), bone="lower_arm.R")
    woman_face(P, skin, shade, "kohl", lips="porphyry")
    for sx in (0.068, -0.068):
        P("kohl", (sx, -0.1112, HZ + 0.012), (0.03, 0.004, 0.01))
        P("turquoise", (sx * 0.66, -0.111, HZ + 0.028), (0.032, 0.003, 0.008))
    # braided black wig to the shoulders, with a gold fillet and lotus
    P("hair_black", (0.0, 0.025, HZ + 0.095), (0.215, 0.245, 0.075), bevel=0.02)
    P("hair_black", (0.0, 0.09, HZ - 0.02), (0.22, 0.09, 0.24), bevel=0.02)
    P("hair_black", (0.108, 0.01, HZ - 0.05), (0.05, 0.14, 0.24), bevel=0.012, mirror=True)
    for z in (HZ - 0.15, HZ - 0.11):
        P("gold", (0.108, 0.01, z), (0.054, 0.144, 0.012), mirror=True)
    P("gold", (0.0, -0.01, HZ + 0.088), (0.228, 0.236, 0.016))
    P("turquoise", (0.0, -0.13, HZ + 0.11), (0.04, 0.02, 0.05), top=(1.5, 1), bevel=0.006)
    P("gold", (0.112, -0.005, HZ - 0.055), (0.012, 0.03, 0.05), mirror=True)                             # earrings
    face.add_shapes(b)
    return b.finish("egyptian_scribe", rig=True)


def mayan_astronomer():
    bl.reset_scene()
    b = bl.Builder()
    P = b.part
    skin, shade = "skin_tan", "skin_tan_shade"
    ancient.bare_legs(P, skin, sole="strap_leather", strap="paint_red")
    long_skirt(P, "maya_blue", "bone_white", z0=0.34, z1=1.0, flare=1.06)                               # wrap skirt
    for z in (0.50, 0.58):
        P("bone_white", (0.09, 0.0, z), (0.19, 0.232, 0.022), mirror=True)
    # huipil: a straight woven tunic with bands of colour
    P("bone_white", (0.0, 0.0, 1.19), (0.37, 0.215, 0.50), top=(1.08, 1.02), bevel=0.008)
    P("bone_white", (0.0, 0.0, 1.465), (0.40, 0.215, 0.07), top=(0.76, 0.85), bevel=0.008)
    for z, cell in ((0.98, "paint_red"), (1.02, "jaguar"), (1.06, "paint_red"), (1.33, "maya_blue"), (1.37, "paint_red"), (1.41, "jade")):
        P(cell, (0.0, 0.0, z), (0.384, 0.228, 0.03), bone="torso")
    P("jade", (0.0, 0.0, 1.505), (0.26, 0.21, 0.032), bevel=0.006, bone="torso")
    P("jade", (0.0, -0.118, 1.22), (0.085, 0.012, 0.085), bevel=0.016, bone="torso")                    # mirror stone
    P("obsidian", (0.0, -0.126, 1.22), (0.05, 0.006, 0.05), bevel=0.012, bone="torso")
    P(skin, (0.0, 0.0, 1.565), (0.085, 0.09, 0.07))
    arms(P, skin, sleeve="bone_white")
    P("jade", (0.222, -0.025, 0.91), (0.082, 0.09, 0.045), rot=(-5, 0, 0), mirror=True)
    # a forked sighting stick for watching the horizon
    P("wood", (-0.222, -0.075, 1.0), (0.022, 0.022, 0.55), bone="lower_arm.R")
    for dx in (-0.045, 0.045):
        P("wood", (-0.222 + dx, -0.075, 1.33), (0.018, 0.018, 0.13), rot=(0, 22 if dx > 0 else -22, 0), bone="lower_arm.R")
    woman_face(P, skin, shade, "hair_black", lips="porphyry")
    P("paint_red", (0.0, -0.1112, HZ + 0.075), (0.12, 0.003, 0.012))
    P("jade", (0.108, 0.0, HZ - 0.012), (0.026, 0.045, 0.05), mirror=True)
    # hair parted and wound up high with a woven ribbon, a few feathers
    P("hair_black", (0.0, 0.02, HZ + 0.09), (0.21, 0.24, 0.08), bevel=0.022)
    P("hair_black", (0.0, 0.085, HZ), (0.2, 0.08, 0.18), bevel=0.02)
    P("hair_black", (0.0, 0.055, HZ + 0.17), (0.13, 0.13, 0.11), bevel=0.04)
    P("paint_red", (0.0, 0.055, HZ + 0.14), (0.148, 0.148, 0.03), bevel=0.04)
    P("jaguar", (0.0, 0.055, HZ + 0.115), (0.152, 0.152, 0.02), bevel=0.04)
    ancient.fan(P, ["feather_blue", "feather_green", "feather_blue"], (0.0, 0.1, HZ + 0.17), 0.2, 0.04, (-22, 0, 22))
    face.add_shapes(b)
    return b.finish("mayan_astronomer", rig=True)


if __name__ == "__main__":
    root = os.path.abspath(os.path.join(HERE, "..", ".."))
    everyone = {"metric_c": metric_c, "roman_guard": roman_guard, "egyptian_scribe": egyptian_scribe,
                "mayan_astronomer": mayan_astronomer}
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(everyone)
    for w in which:
        ob = everyone[w]()
        bl.export(ob, os.path.join(HERE, w + ".blend"), os.path.join(root, "godot", "assets", "characters", w + ".glb"))
