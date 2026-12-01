"""Third Army officer: a Women's Army Corps Captain (variation of officer.py).
Run:  blender -b -P blends/characters/officer_captain.py
Silver bars, auburn-brown bob under a soft garrison cap, skirt and pumps.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import officer  # noqa: E402

CAPTAIN = dict(officer.MAJOR, name="officer_captain", skin="skin", skin_shade="skin_shade",
               hair="hair_brown", trousers="army_green", rank="bars", bulk=0.9, female=True)

if __name__ == "__main__":
    officer.build(CAPTAIN)
