"""The traveller's time machine, waiting outside the hall's exit.

    blender -b -P blends/props/time_machine.py
Output: blends/props/time_machine.blend and godot/assets/props/time_machine.glb

Units: metres, GAME SCALE, origin on the ground under the seat. Blender Z is up and the
side you walk up to faces -Y (+Z in Godot).

A brass-and-enamel sled on a stepped dais: red leather chair, sloped console with a
lever and crystal, a great spinning disc behind the seat and two gimbal rings.

Exported objects (scenes/escape/time_machine.gd animates all but the first):
  Chassis    dais, deck, rails, chair, console, pylons, coils, cables
  Disc       the great wheel behind the chair; spins about its own axle
  RingOuter  gimbal ring, origin at the machine's centre of rotation
  RingInner  second ring inside it
  Crystal    the glowing crystal above the console; bobs and turns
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
from blocks import prism, rod

TAU = 2 * math.pi
I = Matrix.Identity(4)

RING_Z = 1.95                  # centre both rings turn about
OUTER_R, INNER_R = 1.62, 1.44  # everything on deck stays inside INNER_R of that centre
DISC_AT = (0.0, 0.8, 1.65)
DISC_R = 0.72


def circle(b, cell, centre, r, w, n=48, h=None):
    """A ring of bars in the XZ plane (facing -Y)."""
    cx, cy, cz = centre
    pts = [Vector((cx + r * math.cos(k * TAU / n), cy, cz + r * math.sin(k * TAU / n))) for k in range(n)]
    for k in range(n):
        a, c = pts[k], pts[(k + 1) % n]
        over = (c - a).normalized() * w * 0.2  # overlap the joints
        rod(b, cell, I, a - over, c + over, w, h or w)


def flat_ring(b, cell, r, z, w, n=48):
    """A ring of bars lying flat at height z."""
    pts = [Vector((r * math.cos(k * TAU / n), r * math.sin(k * TAU / n), z)) for k in range(n)]
    for k in range(n):
        rod(b, cell, I, pts[k], pts[(k + 1) % n], w)


def tube(b, cell, points, w):
    for a, c in zip(points, points[1:]):
        rod(b, cell, I, a, c, w)


def chassis():
    b = bl.Builder()
    # --- stepped dais with a glowing seam and brass rim ---
    prism(b, "enamel_charcoal", I, 24, 1.88, 1.80, 0.00, 0.14)
    prism(b, "glow_cyan", I, 24, 1.70, 1.70, 0.14, 0.17)
    prism(b, "gunmetal", I, 24, 1.74, 1.62, 0.17, 0.30)
    flat_ring(b, "brass", 1.63, 0.31, 0.05)
    flat_ring(b, "bronze_dark", 1.82, 0.145, 0.06)
    for k in range(24):  # rivets and alternating warning lamps
        a = (k + 0.5) * TAU / 24
        at = (1.76 * math.cos(a), 1.76 * math.sin(a), 0.17)
        b.part("lamp_white" if k % 6 == 0 else "chrome", at, (0.07, 0.07, 0.06), top=(0.6, 0.6))
    # --- mahogany deck with brass planking strips ---
    prism(b, "wood_dark", I, 24, 1.20, 1.20, 0.30, 0.36)
    for x in (-0.72, -0.36, 0.0, 0.36, 0.72):
        b.part("brass", (x, 0.0, 0.362), (0.018, 1.8 - abs(x) * 0.7, 0.008))
    # --- sled runners, curling up at the front ---
    for x in (-0.66, 0.66):
        tube(b, "brass", [(x, -0.98, 0.78), (x, -1.07, 0.62), (x, -0.95, 0.46), (x, -0.70, 0.42),
                          (x, 0.62, 0.42), (x, 0.82, 0.56)], 0.07)
        b.part("chrome", (x, -0.98, 0.80), (0.11, 0.11, 0.11), bevel=0.035)
        # side rails and posts
        tube(b, "brass", [(x, -0.45, 0.42), (x, -0.45, 0.95), (x, 0.45, 0.95), (x, 0.45, 0.42)], 0.045)
        tube(b, "chrome", [(x, 0.0, 0.42), (x, 0.0, 0.95)], 0.035)
    # --- red leather chair with a high buttoned back ---
    b.part("bronze_dark", (0, 0.18, 0.50), (0.22, 0.22, 0.28))
    b.part("enamel_red", (0, 0.14, 0.70), (0.60, 0.54, 0.14), bevel=0.045)
    b.part("enamel_red", (0, 0.43, 1.16), (0.60, 0.13, 0.84), top=(0.82, 1), rot=(-8, 0, 0), bevel=0.045)
    b.part("wood", (0, 0.52, 1.16), (0.66, 0.05, 0.90), top=(0.82, 1), rot=(-8, 0, 0), bevel=0.02)
    for x in (-0.15, 0.0, 0.15):
        for z in (1.02, 1.24, 1.44):
            b.part("brass", (x, 0.365 + (z - 1.16) * 0.14, z), (0.03, 0.03, 0.03), bevel=0.01)
    for x in (-0.36, 0.36):
        b.part("wood", (x, 0.16, 0.90), (0.10, 0.52, 0.07), bevel=0.025)
        b.part("brass", (x, -0.08, 0.80), (0.05, 0.05, 0.22))
        b.part("brass", (x, -0.12, 0.93), (0.12, 0.09, 0.09), bevel=0.03)
    # --- console: pedestal, sloped panel, three dials, date window, lever ---
    b.part("enamel_teal", (0, -0.66, 0.66), (0.44, 0.24, 0.62), top=(1.25, 1.0), bevel=0.03)
    b.part("wood", (0, -0.68, 1.02), (0.96, 0.40, 0.10), rot=(24, 0, 0), bevel=0.025)
    tilt = Matrix.Translation((0, -0.68, 1.02)) @ Matrix.Rotation(math.radians(24), 4, "X")
    for x in (-0.30, 0.0, 0.30):
        prism(b, "brass", tilt, 16, 0.115, 0.105, 0.05, 0.08, c=(x, 0.04))
        prism(b, "dial_white", tilt, 16, 0.085, 0.085, 0.08, 0.087, c=(x, 0.04))
        rod(b, "enamel_red", tilt, (x, 0.04, 0.092), (x + 0.045, 0.095, 0.092), 0.012, 0.006)
    for i, cell in enumerate(("lamp_red", "glow_amber", "led_green", "glow_amber", "lamp_red")):
        prism(b, cell, tilt, 8, 0.028, 0.018, 0.05, 0.085, c=(-0.24 + i * 0.12, -0.13))
    b.part("panel_black", (0, -0.80, 0.68), (0.46, 0.03, 0.16))  # the date window (text added in Godot)
    b.part("brass", (0, -0.80, 0.775), (0.50, 0.045, 0.03))
    b.part("brass", (0, -0.80, 0.585), (0.50, 0.045, 0.03))
    tube(b, "chrome", [(0.56, -0.52, 0.40), (0.56, -0.70, 1.20)], 0.045)
    b.part("enamel_red", (0.56, -0.715, 1.25), (0.12, 0.12, 0.12), bevel=0.04)
    prism(b, "bronze_dark", I, 12, 0.11, 0.09, 0.36, 0.46, c=(0.56, -0.52))
    # crystal cradle: three claws rising from the console
    for k in range(3):
        a = k * TAU / 3 + math.pi / 2
        foot = Vector((0.13 * math.cos(a), -0.52 + 0.13 * math.sin(a), 1.05))
        tip = Vector((0.08 * math.cos(a), -0.52 + 0.08 * math.sin(a), 1.27))
        rod(b, "brass", I, foot, tip, 0.028, w1=0.012, h1=0.012)
    # --- disc axle housing and its two struts ---
    dx, dy, dz = DISC_AT
    b.part("bronze_dark", (dx, 0.69, dz), (0.20, 0.14, 0.20), bevel=0.05)
    for x in (-0.42, 0.42):
        tube(b, "brass", [(x, 0.62, 0.40), (0.0, 0.68, dz)], 0.07)
    # --- pylons with glass coils at the back corners ---
    for x in (-0.92, 0.92):
        prism(b, "gunmetal", I, 12, 0.15, 0.11, 0.30, 0.62, c=(x, 0.40))
        prism(b, "chrome", I, 10, 0.035, 0.035, 0.62, 1.82, c=(x, 0.40))
        for i in range(6):
            z = 0.74 + i * 0.17
            prism(b, "bronze", I, 12, 0.11 - i * 0.007, 0.11 - i * 0.007, z, z + 0.07, c=(x, 0.40))
        b.part("glow_cyan", (x, 0.40, 1.94), (0.20, 0.20, 0.20), bevel=0.07)
        flat = Matrix.Translation((x, 0.40, 0.0))
        prism(b, "brass", flat, 12, 0.06, 0.06, 1.80, 1.85)
    # --- power cables snaking from the deck to the dais ---
    for x in (-1, 1):
        tube(b, "bakelite", [(0.30 * x, 0.70, 0.40), (0.70 * x, 1.05, 0.34), (1.05 * x, 1.02, 0.34),
                             (1.20 * x, 0.72, 0.34), (0.95 * x, 0.46, 0.38)], 0.06)
        tube(b, "enamel_red", [(0.20 * x, 0.72, 0.40), (0.45 * x, 1.30, 0.34), (0.30 * x, 1.55, 0.31)], 0.045)
    # --- gimbal posts the rings hang between (top and bottom bearings) ---
    prism(b, "brass", I, 16, 0.17, 0.10, 0.30, RING_Z - OUTER_R + 0.01)
    return b.finish("Chassis")


def disc():
    """Modelled round the origin, facing -Y, then moved onto the axle."""
    b = bl.Builder()
    circle(b, "brass", (0, 0, 0), DISC_R, 0.075, 48, 0.06)
    circle(b, "glow_cyan", (0, -0.035, 0), DISC_R - 0.085, 0.022, 48, 0.012)
    circle(b, "bronze_dark", (0, 0, 0), DISC_R * 0.52, 0.045, 32)
    for k in range(12):
        a = k * TAU / 12
        u = Vector((math.cos(a), 0, math.sin(a)))
        rod(b, "chrome" if k % 2 else "brass", I, u * 0.10, u * (DISC_R - 0.03), 0.032, 0.022)
        b.part("glow_amber" if k % 3 == 0 else "gold", tuple(u * (DISC_R + 0.01)),
               (0.085, 0.10, 0.085), bevel=0.025)
    turn = Matrix.Rotation(math.radians(90), 4, "X")  # local Z -> -Y
    prism(b, "brass", turn, 16, 0.15, 0.11, -0.02, 0.07)
    prism(b, "glow_cyan", turn, 12, 0.062, 0.03, 0.07, 0.115)
    ob = b.finish("Disc")
    ob.location = DISC_AT
    return ob


def ring(name, r, cell, bead, beads):
    b = bl.Builder()
    circle(b, cell, (0, 0, 0), r, 0.065, 64, 0.05)
    for k in range(beads):
        a = (k + 0.5) * TAU / beads
        b.part(bead, (r * math.cos(a), 0, r * math.sin(a)), (0.10, 0.09, 0.10), bevel=0.03)
    for z in (-r, r):  # bearings
        b.part("chrome", (0, 0, z), (0.13, 0.13, 0.11), bevel=0.04)
    ob = b.finish(name)
    ob.location = (0, 0, RING_Z)
    return ob


def crystal():
    b = bl.Builder()
    prism(b, "glow_cyan", I, 6, 0.005, 0.075, -0.13, 0.0)
    prism(b, "glow_cyan", I, 6, 0.075, 0.005, 0.0, 0.13)
    ob = b.finish("Crystal")
    ob.location = (0, -0.52, 1.36)
    return ob


def main():
    bl.reset_scene()
    parts = [chassis(), disc(),
             ring("RingOuter", OUTER_R, "brass", "glow_cyan", 8),
             ring("RingInner", INNER_R, "chrome", "glow_amber", 6),
             crystal()]
    out_glb = os.path.join(os.path.dirname(ROOT), "godot", "assets", "props", "time_machine.glb")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", use_selection=True, export_yup=True,
                              export_image_format="AUTO", export_cameras=False, export_lights=False,
                              export_apply=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "time_machine.blend"), relative_remap=True)
    print("exported", out_glb, "tris", sum(bl.tri_count(p) for p in parts))


main()
