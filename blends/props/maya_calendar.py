"""The great calendar wheel on the back wall of 05 Calendar.

    blender -b -P blends/props/maya_calendar.py
Output: blends/props/maya_calendar.blend and godot/assets/props/maya_calendar.glb

Units: metres, GAME SCALE, origin at the centre of the wheel on the wall face.
It faces -Y (+Z in Godot). Blender Z is up.

The counts are the Maya ones: from the centre out, the sun god's face, the 13 numbers
of the Tzolk'in in bar-and-dot numerals, its 20 day signs, and the 19 months of the
Haab' (18 of twenty days and the short Wayeb'), inside a toothed rim. The glyph
carvings themselves are stylised shapes, not real Maya writing.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "lib"))
import bl
from blocks import lbox, prism

TAU = 2 * math.pi
# Carve in a flat plane: local x = right, local y = up, local z = out of the wall.
FACE = Matrix.Rotation(math.radians(90), 4, "X")


def spoke(angle, radius):
    """Frame on the wheel at `angle` (clockwise from the top): +y points outward."""
    return FACE @ Matrix.Rotation(-angle, 4, "Z") @ Matrix.Translation((0, radius, 0))


def box(b, cell, M, x, y, z, w, h, d, rot=0.0, bevel=0.0, top=(1, 1)):
    lbox(b, cell, M, (x, y, z), (w, h, d), top=top, bevel=bevel, rot=rot)


def disc(b, cell, r, z0, z1, sides=64, r1=None, c=(0, 0), M=FACE):
    prism(b, cell, M, sides, r, r if r1 is None else r1, z0, z1, c=c)


def hoop(b, cell, r, z, width, depth, n=80):
    """A raised circular moulding."""
    for k in range(n):
        box(b, cell, spoke(k * TAU / n, r), 0, 0, z, TAU * r / n * 1.08, width, depth)


def slab(b):
    # Stone body, stepping up toward the middle so each ring casts its own edge.
    disc(b, "stone_dark", 2.16, 0.00, 0.08)
    disc(b, "stone_mid", 1.80, 0.08, 0.12)
    disc(b, "stone_light", 1.31, 0.12, 0.16)
    disc(b, "stone_warm", 0.82, 0.16, 0.20)
    for r, cell, z in ((2.13, "gold", 0.09), (1.79, "paint_red", 0.13),
                       (1.30, "maya_blue", 0.17), (0.82, "gold", 0.21)):
        hoop(b, cell, r, z, 0.045, 0.05)


def teeth(b):
    """The rim that meshes the counts together, with a jade stud on every fourth tooth."""
    for k in range(52):  # 52 years: one Calendar Round
        M = spoke(k * TAU / 52, 2.23)
        box(b, "stone_mid", M, 0, 0.0, 0.05, 0.16, 0.17, 0.10, top=(0.82, 0.9), bevel=0.012)
        box(b, "stone_light", M, 0, -0.02, 0.11, 0.085, 0.07, 0.035)
        if k % 4 == 0:
            disc(b, "gold", 0.075, 0.09, 0.13, 8, c=(0, 0), M=M)
            disc(b, "jade", 0.050, 0.13, 0.17, 8, r1=0.028, M=M)


def months(b):
    """19 Haab' months. The last, Wayeb', is the narrow unlucky one."""
    unit = TAU / 18.4                      # eighteen full months and one at two fifths
    spans = [unit] * 18 + [unit * 0.4]
    start = -unit / 2                      # the first month sits under the pointer
    for k, span in enumerate(spans):
        M = spoke(start + span / 2, 1.96)
        wide = span * 1.96 - 0.06
        plate = "paint_red" if k == 18 else ("stone_warm" if k % 2 else "stone_light")
        box(b, plate, M, 0, 0, 0.10, wide, 0.25, 0.05, bevel=0.02)
        if k < 18:
            carve_month(b, M, k)
        else:
            for y in (-0.05, 0.05):
                box(b, "obsidian", M, 0, y, 0.135, wide * 0.55, 0.028, 0.02)
        box(b, "stone_deep", spoke(start, 1.96), 0, 0, 0.11, 0.035, 0.30, 0.06)
        start += span


def carve_month(b, M, k):
    ink = ("paint_blue", "paint_red", "paint_green")[k % 3]
    z = 0.135
    # a cartouche, then one of six motifs inside it, plus a counting tab
    box(b, ink, M, 0, 0, z, 0.34, 0.17, 0.02, bevel=0.015)
    box(b, "stone_pale", M, 0, 0, z + 0.008, 0.28, 0.12, 0.018)
    z += 0.025
    motif = k % 6
    if motif == 0:
        for x in (-0.07, 0.07):
            disc(b, ink, 0.032, z - 0.01, z + 0.01, 8, c=(x, 0.0), M=M)
        box(b, "obsidian", M, 0, -0.035, z, 0.18, 0.016, 0.014)
    elif motif == 1:
        for x in (-0.08, 0.0, 0.08):
            box(b, ink, M, x, 0, z, 0.035, 0.085, 0.016, rot=22)
    elif motif == 2:
        box(b, ink, M, 0, 0, z, 0.065, 0.065, 0.016, rot=45)
        for x in (-0.09, 0.09):
            box(b, "obsidian", M, x, 0, z, 0.045, 0.045, 0.016)
    elif motif == 3:
        for y in (-0.032, 0.0, 0.032):
            box(b, ink if y else "obsidian", M, 0, y, z, 0.20, 0.016, 0.016)
    elif motif == 4:
        disc(b, ink, 0.052, z - 0.01, z + 0.01, 12, M=M)
        disc(b, "gold", 0.024, z, z + 0.022, 8, M=M)
        for x in (-0.095, 0.095):
            box(b, ink, M, x, 0, z, 0.022, 0.08, 0.016)
    else:
        for x, y in ((-0.06, 0.028), (0.0, -0.028), (0.06, 0.028)):
            box(b, ink, M, x, y, z, 0.075, 0.022, 0.016, rot=40 if y < 0 else -40)


def day_signs(b):
    """The 20 named days of the Tzolk'in, each in its own rounded cartouche."""
    for k in range(20):
        M = spoke(k * TAU / 20, 1.55)
        frame = ("jade", "paint_ochre", "maya_blue", "paint_red")[k % 4]
        disc(b, frame, 0.205, 0.11, 0.165, 12, r1=0.19, M=M)
        disc(b, "stone_pale", 0.158, 0.165, 0.18, 12, M=M)
        carve_day(b, M, k, 0.19)
        # a bead between signs
        disc(b, "gold", 0.035, 0.11, 0.17, 8, r1=0.018, M=spoke((k + 0.5) * TAU / 20, 1.60))


def carve_day(b, M, k, z):
    ink = "obsidian"
    tint = ("paint_red", "paint_blue", "paint_green", "paint_ochre")[k % 4]

    def bar(x, y, w, h, rot=0.0, cell=ink):
        box(b, cell, M, x, y, z, w, h, 0.022, rot=rot)

    def dot(x, y, r, cell=ink, up=0.0):
        disc(b, cell, r, z - 0.011 + up, z + 0.011 + up, 10, c=(x, y), M=M)

    kind = k % 10
    if kind == 0:      # crocodile jaw
        bar(0, 0.045, 0.19, 0.03, cell=tint)
        for x in (-0.06, 0.0, 0.06):
            bar(x, 0.01, 0.025, 0.045)
        bar(0, -0.055, 0.17, 0.025)
    elif kind == 1:    # wind: a T
        bar(0, 0.045, 0.15, 0.04)
        bar(0, -0.02, 0.045, 0.11)
        for x in (-0.08, 0.08):
            dot(x, -0.04, 0.02, tint)
    elif kind == 2:    # night house
        bar(0, 0.06, 0.18, 0.025, cell=tint)
        for x in (-0.055, 0.0, 0.055):
            bar(x, -0.005, 0.022, 0.095)
        bar(0, -0.07, 0.18, 0.02)
    elif kind == 3:    # seed
        dot(0, 0, 0.075, tint)
        bar(0, 0.012, 0.15, 0.018)
        dot(-0.03, -0.035, 0.016, up=0.012)
        dot(0.03, -0.035, 0.016, up=0.012)
    elif kind == 4:    # serpent coil
        bar(0, 0.065, 0.14, 0.025)
        bar(0.065, 0.01, 0.025, 0.11)
        bar(0, -0.05, 0.13, 0.025)
        bar(-0.055, -0.005, 0.025, 0.08)
        bar(-0.01, 0.015, 0.08, 0.025, cell=tint)
    elif kind == 5:    # skull
        dot(0, 0.02, 0.07, "wood_dark")
        bar(0, -0.058, 0.075, 0.04, cell="wood_dark")
        for x in (-0.028, 0.028):
            dot(x, 0.025, 0.019, "bone_white", up=0.012)
    elif kind == 6:    # deer hand
        bar(0, -0.045, 0.10, 0.06, cell=tint)
        for x in (-0.045, -0.015, 0.015, 0.045):
            bar(x, 0.025, 0.021, 0.085)
        bar(-0.075, -0.025, 0.055, 0.022, rot=-35)
    elif kind == 7:    # star
        bar(0, 0, 0.075, 0.075, 45, tint)
        for x, y in ((0, 0.085), (0, -0.085), (0.085, 0), (-0.085, 0)):
            dot(x, y, 0.022)
    elif kind == 8:    # water
        for row in (-0.04, 0.03):
            for i, x in enumerate((-0.06, -0.02, 0.02, 0.06)):
                bar(x, row + (0.012 if i % 2 else -0.012), 0.05, 0.018, rot=32 if i % 2 == 0 else -32,
                    cell=ink if row > 0 else tint)
    else:              # watching eye
        bar(0, 0, 0.17, 0.085, cell="bone_white")
        dot(0, 0, 0.036, tint, up=0.012)
        dot(0, 0, 0.016, up=0.026)
        bar(0, 0.07, 0.17, 0.022)
        bar(0.055, -0.07, 0.022, 0.055, rot=20)


def numbers(b):
    """1 to 13: a dot is one, a bar is five."""
    for k in range(13):
        M = spoke(k * TAU / 13, 1.065)
        value = k + 1
        bars, dots = value // 5, value % 5
        box(b, "stone_pale" if k % 2 == 0 else "stone_light", M, 0, 0, 0.18, 0.40, 0.37, 0.04, bevel=0.02)
        rows = bars + (1 if dots else 0)
        y = -(rows - 1) * 0.085 / 2
        for _ in range(bars):
            box(b, "obsidian", M, 0, y, 0.215, 0.27, 0.055, 0.035, bevel=0.008)
            y += 0.085
        for i in range(dots):
            disc(b, "obsidian", 0.032, 0.20, 0.235, 10, r1=0.022, c=((i - (dots - 1) / 2) * 0.08, y), M=M)
        disc(b, "paint_red", 0.026, 0.16, 0.21, 8, M=spoke((k + 0.5) * TAU / 13, 1.10))


def face(b):
    """K'inich Ajaw, the sun: square eyes, hooked nose, filed tooth and ear spools."""
    def part(cell, x, y, z, w, h, d, rot=0.0, bevel=0.015):
        box(b, cell, FACE, x, y, z, w, h, d, rot=rot, bevel=bevel)

    # sun rays behind the head
    for k in range(16):
        M = spoke(k * TAU / 16, 0.67)
        long = 0.24 if k % 2 == 0 else 0.17
        prism(b, "gold" if k % 2 == 0 else "paint_ochre", M @ Matrix.Translation((0, 0, 0.215)) @ Matrix.Rotation(math.radians(-90), 4, "X")
              @ Matrix.Translation((0, 0, -0.10)), 4, 0.075, 0.004, 0.0, long)
    disc(b, "jade", 0.60, 0.20, 0.24, 24)
    disc(b, "paint_ochre", 0.50, 0.24, 0.31, 20, r1=0.46)
    # headband with three jewels
    part("maya_blue", 0, 0.31, 0.33, 0.66, 0.11, 0.07)
    for x in (-0.20, 0.0, 0.20):
        disc(b, "gold", 0.052, 0.34, 0.39, 8, r1=0.035, c=(x, 0.31))
    # brows, eyes and crossed pupils
    for side in (-1, 1):
        part("wood_dark", side * 0.19, 0.19, 0.34, 0.25, 0.055, 0.06, rot=side * 10)
        part("bone_white", side * 0.18, 0.07, 0.325, 0.21, 0.15, 0.045)
        part("obsidian", side * 0.15, 0.065, 0.352, 0.075, 0.085, 0.025)
        part("gold", side * 0.18, -0.03, 0.34, 0.23, 0.025, 0.035)
        # ear spools
        disc(b, "jade", 0.13, 0.20, 0.34, 16, r1=0.11, c=(side * 0.55, 0.0))
        disc(b, "gold", 0.065, 0.34, 0.37, 12, c=(side * 0.55, 0.0))
        disc(b, "obsidian", 0.028, 0.37, 0.385, 8, c=(side * 0.55, 0.0))
    # nose
    part("paint_red", 0, 0.03, 0.36, 0.085, 0.22, 0.11, bevel=0.025)
    part("paint_red", 0, -0.08, 0.38, 0.17, 0.075, 0.12, bevel=0.025)
    # mouth, teeth, tongue
    part("obsidian", 0, -0.23, 0.32, 0.40, 0.16, 0.04)
    for x in (-0.13, 0.13):
        part("bone_white", x, -0.185, 0.35, 0.075, 0.065, 0.03, bevel=0.008)
    part("bone_white", 0, -0.19, 0.355, 0.12, 0.085, 0.035, bevel=0.008)
    part("obsidian", 0, -0.20, 0.375, 0.016, 0.06, 0.012, bevel=0.0)
    part("paint_red", 0, -0.29, 0.355, 0.13, 0.09, 0.04)
    part("wood_dark", 0, -0.35, 0.33, 0.36, 0.045, 0.05)


def pointer(b):
    """Today's marker at the top: a gold wedge over the rim."""
    box(b, "bronze_dark", FACE, 0, 2.31, 0.16, 0.36, 0.14, 0.08, bevel=0.025)
    prism(b, "gold", FACE @ Matrix.Translation((0, 2.27, 0.19)) @ Matrix.Rotation(math.radians(90), 4, "X"),
          4, 0.13, 0.004, 0.0, 0.30)
    disc(b, "jade", 0.06, 0.20, 0.245, 8, r1=0.03, c=(0, 2.31))


def main():
    bl.reset_scene()
    b = bl.Builder()
    for piece in (slab, teeth, months, day_signs, numbers, face, pointer):
        piece(b)
    ob = b.finish("Calendar")
    out_glb = os.path.join(os.path.dirname(ROOT), "godot", "assets", "props", "maya_calendar.glb")
    bl.export(ob, os.path.join(HERE, "maya_calendar.blend"), out_glb)


main()
