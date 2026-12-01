"""The little green hosts of the eighth room: big head, huge dark eyes, silver collar.
Run:  blender -b -P blends/characters/alien.py
Rigged to the standard skeleton (blends/lib/rig.py) at full size; the game shows them at
about half scale. Facing -Y, wearer's left = +X.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "lib"))
import bl  # noqa: E402
import face  # noqa: E402

HZ = face.HZ
SKIN, SHADE = "alien_green", "alien_green_shade"


def alien():
    bl.reset_scene()
    b = bl.Builder()
    P = b.part
    # thin legs and wide flat feet
    P(SKIN, (0.09, -0.05, 0.04), (0.13, 0.28, 0.06), top=(0.8, 0.8), bevel=0.025, mirror=True)
    P(SKIN, (0.09, 0.0, 0.30), (0.085, 0.09, 0.42), top=(1.1, 1.1), bevel=0.025, mirror=True)
    P(SKIN, (0.09, 0.0, 0.71), (0.10, 0.105, 0.44), top=(1.15, 1.15), bevel=0.025, mirror=True)
    # a small round-bellied body in a silver band
    P(SKIN, (0.0, 0.0, 1.17), (0.34, 0.24, 0.56), top=(0.84, 0.85), bottom=(0.8, 0.85), bevel=0.08)
    P("chrome", (0.0, 0.0, 0.99), (0.33, 0.245, 0.07), bevel=0.02)
    P("glow_cyan", (0.0, -0.126, 0.99), (0.05, 0.01, 0.045), bevel=0.008)
    P("chrome", (0.0, 0.0, 1.45), (0.30, 0.22, 0.05), bevel=0.015, bone="torso")
    P(SKIN, (0.0, 0.0, 1.52), (0.10, 0.10, 0.12), bevel=0.02)
    # long arms with three fingers
    P(SKIN, (0.235, 0.0, 1.33), (0.075, 0.08, 0.29), bottom=(0.85, 0.85), bevel=0.02, mirror=True)
    P(SKIN, (0.245, -0.012, 1.01), (0.065, 0.07, 0.34), top=(1.1, 1.1), bevel=0.018, rot=(-5, 0, 0), mirror=True)
    for dx in (-0.032, 0.0, 0.032):
        P(SHADE, (0.248 + dx, -0.03, 0.80), (0.024, 0.032, 0.14), bottom=(0.6, 0.6), bevel=0.008, mirror=True, bone="lower_arm.L")
    # the great head: wide crown narrowing to a small chin
    P(SKIN, (0.0, 0.01, HZ + 0.13), (0.50, 0.42, 0.34), top=(0.72, 0.74), bottom=(0.86, 0.9), bevel=0.13)
    P(SKIN, (0.0, 0.0, HZ - 0.05), (0.40, 0.34, 0.16), bottom=(0.42, 0.55), bevel=0.05)
    for sx in (1, -1):
        P("obsidian", (sx * 0.105, -0.188, HZ + 0.055), (0.15, 0.03, 0.095), rot=(0, sx * -24, 0), bevel=0.04, tag="eye")
        P("shirt_white", (sx * 0.135, -0.206, HZ + 0.085), (0.028, 0.006, 0.026), bevel=0.008, tag="eye")
        # antennae with glowing tips
        P(SHADE, (sx * 0.12, 0.02, HZ + 0.36), (0.022, 0.022, 0.17), rot=(0, sx * 22, 0), bone="head")
        P("led_green", (sx * 0.155, 0.02, HZ + 0.455), (0.055, 0.055, 0.055), bevel=0.02, bone="head")
    P(SHADE, (0.0, -0.178, HZ - 0.01), (0.02, 0.02, 0.03), bevel=0.006)
    P("mouth", (0.0, -0.168, HZ - 0.08), (0.07, 0.012, 0.012), tag="mouth")
    P("mouth_dark", (0.0, -0.169, HZ - 0.08), (0.05, 0.006, 0.0004), tag="mouth_in")
    P(SHADE, (0.0, -0.15, HZ - 0.105), (0.06, 0.012, 0.012), tag="chin")
    face.add_shapes(b)
    return b.finish("alien", rig=True)


if __name__ == "__main__":
    root = os.path.abspath(os.path.join(HERE, "..", ".."))
    ob = alien()
    bl.export(ob, os.path.join(HERE, "alien.blend"), os.path.join(root, "godot", "assets", "characters", "alien.glb"))
