"""Koza ekipy: biała, z łatą, rogami, brodą i dzwonkiem na czerwonej obroży. Szkielet i ruchy ma po Burku (dog.py)."""

import importlib.util
import os

import rig

_spec = importlib.util.spec_from_file_location("goat_dog", os.path.join(os.path.dirname(os.path.abspath(__file__)), "dog.py"))
dog = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(dog)

LID = dog.LID


def build(m):
    m.rig = rig.Rig(dog.BONES)
    _body(m)
    _head(m)
    m.rig.animate("Idle", 2.4, dog._idle)
    m.rig.animate("Walking_A", dog.TROT["seconds"], dog._trot)
    m.rig.animate("Running_A", dog.GALLOP["seconds"], dog._gallop)
    m.rig.animate("Bleat", 0.8, dog._bark)
    m.rig.animate("Eat", 0.8, dog._eat)
    m.rig.animate("Lie_Idle", 3.6, dog._sleep)


def _body(m):
    m.chain("z", [(-0.2, "hips"), (0.16, "chest")])
    # Brzuch jak beczka, bo zmieści się w nim wszystko.
    m.loft([(-0.58, 0.0, 0, 0), (-0.54, 0.13, 0.14, 0.0), (-0.4, 0.22, 0.23, 0), (-0.12, 0.27, 0.27, -0.05), (0.14, 0.26, 0.27, -0.02),
            (0.34, 0.21, 0.24, 0), (0.46, 0.13, 0.16, -0.04), (0.5, 0, 0, -0.05)], (0, 0.67, 0), "hair_white", sides=12, turn=(90, 0, 0), square=0.15)
    m.ball((0.45, 0.26, 0.44), (0, 0.72, -0.22), "dog_dark", sides=10, rings=6, wobble=0.04)
    m.chain("z", [(-1.28, "chest"), (2.0, "head")])
    m.ball((0.32, 0.56, 0.34), (0, 0.64, 0.24), "hair_white", sides=9, rings=6, turn=(34, 0, 0))
    m.loft([(-0.03, 0.16, 0.16, 0), (-0.025, 0.185, 0.185, 0), (0.025, 0.185, 0.185, 0), (0.03, 0.16, 0.16, 0)], (0, 0.84, 0.35), "red_bright", sides=10, turn=(38, 0, 0))
    m.cylinder(0.065, 0.1, (0, 0.62, 0.52), "gold", top=0.035, sides=8, bevel=0)
    for (leg, side), (thigh, shin, paw) in dog.LEGS.items():
        x = dog.BONES[thigh][1][0]
        points = [dog.BONES[name][1] for name in (thigh, shin, paw)]
        m.chain("y", [(0.1, paw), (0.15, shin), (points[1][1] - 0.04, shin), (points[1][1] + 0.05, thigh)])
        m.tube([(x, points[0][1] + 0.08, points[0][2]), points[1], points[2], (x, 0.08, points[2][2] + 0.01)],
               [0.1, 0.07, 0.05, 0.05], "hair_white", sides=7)
        m.bone(thigh)
        m.ball((0.17, 0.32, 0.27), (x * 1.04, 0.37, points[0][2] + (0.03 if leg == "back" else -0.02)), "hair_white", sides=8, rings=6)
        # Racica z dwóch palców.
        m.bone(paw)
        for toe in (-0.034, 0.034):
            m.box((0.06, 0.1, 0.14), (x + toe, 0.0, points[2][2] + 0.03), "black", bevel=0.012, top=(0.85, 0.7))
    # Krótki ogonek sterczy do góry.
    m.chain("y", [(0.86, "tail"), (1.06, "tip")])
    m.tube([(0, 0.74, -0.44), (0, 0.86, -0.56), (0, 0.98, -0.6), (0, 1.05, -0.55)], [0.06, 0.07, 0.055, 0], "hair_white", sides=7)


def _head(m):
    m.bone("head")
    m.ball((0.42, 0.42, 0.46), (0, 0.9, 0.46), "hair_white", sides=12, rings=8, square=0.3)
    # Długi pysk ze skośnymi nozdrzami.
    m.ball((0.27, 0.25, 0.46), (0, 0.9, 0.72), "hair_white", sides=10, rings=6, square=0.35)
    m.ball((0.23, 0.13, 0.12), (0, 0.97, 0.9), "pink", sides=8, rings=5)
    for x in (0.05, -0.05):
        m.box((0.03, 0.05, 0.02), (x, 1.01, 0.945), "black", bevel=0, turn=(0, 0, 30 if x > 0 else -30))
    m.ball((0.24, 0.24, 0.1), (0.13, 1.0, 0.63), "dog_dark", sides=8, rings=5, turn=(0, 24, -10))
    for x in (0.16, -0.16):
        turn = (0, 32 if x > 0 else -32, 0)
        # Oczy żółte, a źrenica w poprzek, jak to u kozy.
        m.ball((0.12, 0.12, 0.08), (x, 1.09, 0.66), "yellow_bright", sides=8, rings=5, turn=turn)
        m.box((0.075, 0.03, 0.02), (x * 1.09, 1.135, 0.683), "black", bevel=0, turn=turn)
    m.bone("lids")
    for x in (0.16, -0.16):
        m.ball((0.15, 0.15, 0.09), (x, 1.075, 0.665 - LID), "hair_white", sides=8, rings=5, turn=(0, 32 if x > 0 else -32, 0))
    # Rogi zakręcają do tyłu.
    m.bone("head")
    for x in (0.09, -0.09):
        m.tube([(x, 1.24, 0.5), (x * 1.3, 1.42, 0.46), (x * 1.7, 1.54, 0.33), (x * 2.1, 1.56, 0.17), (x * 2.4, 1.48, 0.06)],
               [0.06, 0.052, 0.042, 0.03, 0], "hair_grey", sides=7)
    m.bone("jaw")
    m.ball((0.2, 0.1, 0.32), (0, 0.85, 0.72), "hair_white", sides=8, rings=5, square=0.3)
    m.tube([(0, 0.88, 0.8), (0, 0.76, 0.8), (0, 0.62, 0.76)], [0.06, 0.045, 0], "hair_grey", sides=6)
    # Uszy w poziomie, oba wiecznie zdziwione.
    for side, x in (("l", 1), ("r", -1)):
        m.bone(f"ear.{side}")
        m.ball((0.3, 0.1, 0.14), (0.31 * x, 1.12, 0.43), "hair_white", sides=8, rings=5, turn=(0, 0, -14 * x))
        m.ball((0.22, 0.05, 0.08), (0.32 * x, 1.125, 0.475), "pink", sides=6, rings=4, turn=(0, 0, -14 * x))
