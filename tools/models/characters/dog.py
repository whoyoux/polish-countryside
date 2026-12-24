"""Burek: podwórkowy kundel z jednym uchem do góry, łatą na oku i czerwoną obrożą."""

import math

import rig

LEGS = {}
BONES = {
    "root": (None, (0, 0, 0)),
    "hips": ("root", (0, 0.62, -0.28)),
    "chest": ("hips", (0, 0.62, 0.08)),
    "head": ("chest", (0, 0.86, 0.36)),
    "jaw": ("head", (0, 0.9, 0.58)),
    # Powieki siedzą w głowie, a do snu i mrugania wysuwają się przed oczy.
    "lids": ("head", (0, 1.1, 0.5)),
    "ear.l": ("head", (0.2, 1.3, 0.42)),
    "ear.r": ("head", (-0.2, 1.3, 0.42)),
    "tail": ("hips", (0, 0.74, -0.5)),
    "tip": ("tail", (0, 0.98, -0.66)),
}
for side, x in (("l", 1), ("r", -1)):
    for leg, parent, places in (("front", "chest", ((0.17, 0.52, 0.28), (0.17, 0.31, 0.2), (0.17, 0.08, 0.28))),
                                ("back", "hips", ((0.17, 0.54, -0.32), (0.17, 0.33, -0.2), (0.17, 0.09, -0.38)))):
        names = [f"{leg}_{part}.{side}" for part in ("thigh", "shin", "paw")]
        for name, above, (wide, high, deep) in zip(names, [parent] + names, places):
            BONES[name] = (above, (wide * x, high, deep))
        LEGS[leg, side] = names

# Kłus: łapy po przekątnej. Galop: tylne, potem przednie.
TROT = dict(seconds=0.36, planted=0.42, reach=0.19)
GALLOP = dict(seconds=0.34, planted=0.26, reach=0.24)

# O tyle wysuwają się powieki.
LID = 0.11


def build(m):
    m.rig = rig.Rig(BONES)
    _body(m)
    _head(m)
    _tail(m)
    m.rig.animate("Idle", 2.4, _idle)
    m.rig.animate("Walking_A", TROT["seconds"], _trot)
    m.rig.animate("Running_A", GALLOP["seconds"], _gallop)
    m.rig.animate("Bark", 0.8, _bark)
    m.rig.animate("Bite", 0.7, _bite)
    m.rig.animate("Eat", 0.8, _eat)
    m.rig.animate("Scratch", 2.0, _scratch)
    m.rig.animate("Dig", 0.5, _dig)
    m.rig.animate("Lie_Idle", 3.6, _sleep)


# --- wygląd ---

def _body(m):
    m.chain("z", [(-0.2, "hips"), (0.16, "chest")])
    m.loft([(-0.6, 0.0, 0, 0), (-0.57, 0.13, 0.13, -0.02), (-0.44, 0.225, 0.22, 0), (-0.15, 0.225, 0.2, -0.01), (0.12, 0.26, 0.25, 0.01),
            (0.34, 0.25, 0.26, 0), (0.48, 0.16, 0.18, -0.04), (0.52, 0, 0, -0.05)], (0, 0.65, 0), "dog", sides=12, turn=(90, 0, 0), square=0.15)
    # Ciemne siodło na grzbiecie i jasny brzuch z krawatem na piersi.
    m.ball((0.42, 0.2, 0.62), (0, 0.72, -0.14), "dog_dark", sides=10, rings=6, wobble=0.03)
    m.ball((0.36, 0.44, 0.3), (0, 0.4, 0.38), "dog_light", sides=9, rings=6, turn=(-14, 0, 0), wobble=0.04)
    # Szyja i obroża idą w połowie za głową, a w połowie za piersią.
    m.chain("z", [(-1.28, "chest"), (2.0, "head")])
    m.ball((0.44, 0.5, 0.44), (0, 0.65, 0.2), "dog", sides=9, rings=6, turn=(38, 0, 0))
    m.loft([(-0.045, 0.2, 0.2, 0), (-0.04, 0.235, 0.23, 0), (0.04, 0.235, 0.23, 0), (0.045, 0.2, 0.2, 0)], (0, 0.86, 0.36), "red_bright", sides=12, turn=(38, 0, 0))
    m.cylinder(0.06, 0.025, (0, 0.72, 0.56), "gold", sides=8, bevel=0, turn=(80, 0, 0))
    for (leg, side), (thigh, shin, paw) in LEGS.items():
        color = "dog_light" if (leg, side) in (("front", "l"), ("back", "r")) else "dog"
        x = BONES[thigh][1][0]
        points = [BONES[name][1] for name in (thigh, shin, paw)]
        m.chain("y", [(0.1, paw), (0.15, shin), (points[1][1] - 0.04, shin), (points[1][1] + 0.05, thigh)])
        m.tube([(x, points[0][1] + 0.08, points[0][2]), points[1], points[2], (x, 0.03, points[2][2] + 0.01)],
               [0.11, 0.1, 0.075, 0.07], "dog", sides=7)
        m.bone(thigh)
        if leg == "back":
            m.ball((0.2, 0.36, 0.34), (x * 1.06, 0.33, -0.29), "dog", sides=8, rings=6, turn=(18, 0, 0))
        else:
            m.ball((0.18, 0.32, 0.26), (x * 1.06, 0.38, 0.25), "dog", sides=8, rings=6)
        m.bone(paw)
        m.ball((0.2, 0.16, 0.28), (x, 0.0, points[2][2] + 0.06), color, sides=8, rings=5, square=0.35)


def _head(m):
    m.bone("head")
    m.ball((0.64, 0.56, 0.54), (0, 0.84, 0.46), "dog", sides=14, rings=9, square=0.35)
    # Jasny pysk, ciemna łata na oku i nos.
    m.ball((0.36, 0.24, 0.38), (0, 0.9, 0.76), "dog_light", sides=10, rings=6, square=0.3)
    m.ball((0.13, 0.1, 0.1), (0, 1.06, 0.93), "black", sides=8, rings=5)
    m.ball((0.26, 0.28, 0.12), (-0.16, 1.02, 0.65), "dog_dark", sides=9, rings=5, turn=(0, -14, 10))
    for x, brow in ((0.15, 12), (-0.15, -8)):
        m.ball((0.085, 0.14, 0.06), (x, 1.09, 0.7), "black", sides=8, rings=5)
        m.box((0.14, 0.045, 0.05), (x, 1.265, 0.66), "dog_dark" if x > 0 else "dog", bevel=0, turn=(0, 14 if x > 0 else -14, brow))
    m.bone("lids")
    for x, color in ((0.15, "dog"), (-0.15, "dog_dark")):
        m.ball((0.15, 0.19, 0.09), (x, 1.065, 0.695 - LID), color, sides=8, rings=5)
        m.tube([(x - 0.055, 1.165, 0.73 - LID), (x, 1.14, 0.744 - LID), (x + 0.055, 1.165, 0.73 - LID)], 0.012, "black", sides=4)
    m.bone("jaw")
    m.ball((0.27, 0.12, 0.32), (0, 0.83, 0.71), "dog_light", sides=8, rings=5, square=0.3)
    m.ball((0.14, 0.05, 0.28), (0, 0.915, 0.74), "pink_bright", sides=7, rings=4)
    # Lewe ucho stoi i ma ułamany czubek, prawe wisi.
    m.bone("ear.l")
    m.loft([(0, 0.11, 0.06, 0), (0.14, 0.095, 0.05, 0), (0.25, 0.05, 0.035, 0.0), (0.28, 0, 0, 0)], (0.2, 1.28, 0.42), "dog", sides=7, turn=(0, 0, -16))
    m.ball((0.12, 0.17, 0.05), (0.21, 1.3, 0.455), "pink", sides=6, rings=4, turn=(0, 0, -16))
    m.bone("ear.r")
    m.ball((0.12, 0.38, 0.24), (-0.31, 1.0, 0.42), "dog_dark", sides=8, rings=6, turn=(0, 0, -16))


def _tail(m):
    m.chain("y", [(0.86, "tail"), (1.06, "tip")])
    m.tube([(0, 0.68, -0.42), (0, 0.76, -0.55), (0, 0.87, -0.635), (0, 0.99, -0.665), (0, 1.1, -0.64)], [0.06, 0.08, 0.095, 0.1, 0.09], "dog", sides=8)
    m.bone("tip")
    m.loft([(0, 0.088, 0.088, 0), (0.09, 0.095, 0.095, 0.01), (0.18, 0.065, 0.065, 0.03), (0.24, 0, 0, 0.06)], (0, 1.08, -0.645), "dog_light", sides=8, turn=(16, 0, 0))


# --- animacje ---

def _paw(leg, side):
    return BONES[LEGS[leg, side][2]][1]


def _stand(pose, moves={}):
    """Stawia łapy na ziemi. `moves` to przesunięcia wybranych: {(noga, strona): (x, y, z)}."""
    for (leg, side), bones in LEGS.items():
        x, y, z = _paw(leg, side)
        dx, dy, dz = moves.get((leg, side), (0, 0, 0))
        pose.step(bones, (x + dx, y + dy, z + dz))


def _wag(pose, t, turns, size, lift=0.0):
    pose.turn("tail", x=lift, y=size * rig.wave(t, turns))
    pose.turn("tip", y=size * 0.8 * rig.wave(t, turns, -0.12))


def _pant(pose, t, turns, wide=9.0):
    pose.turn("jaw", x=wide + 5.0 * rig.wave(t, turns))


def _idle(pose, t):
    pose.move("hips", y=-0.02 + 0.008 * rig.wave(t, 2))
    pose.turn("chest", x=1.2 * rig.wave(t, 2, 0.1))
    # Raz spojrzy w bok i przekrzywi głowę.
    look = rig.ease(t, 0.3, 0.42) - rig.ease(t, 0.72, 0.85)
    pose.turn("head", x=-3 + 2 * rig.wave(t, 2, 0.2), y=16 * look, z=12 * look)
    pose.turn("ear.l", x=18 * abs(rig.wave(t, 5)) * (rig.ease(t, 0.35, 0.4) - rig.ease(t, 0.5, 0.55)))
    pose.turn("ear.r", z=3 * rig.wave(t, 2))
    _pant(pose, t, 8)
    pose.move("lids", z=LID * (rig.ease(t, 0.55, 0.57) - rig.ease(t, 0.6, 0.62)))
    _wag(pose, t, 4, 16)
    _stand(pose)


def _trot(pose, t):
    pose.move("hips", y=-0.05 + 0.03 * rig.wave(t, 2, 0.1))
    pose.turn("hips", y=3 * rig.wave(t), z=2 * rig.wave(t))
    pose.turn("chest", y=-5 * rig.wave(t))
    pose.turn("head", x=4 * rig.wave(t, 2, 0.3), y=2 * rig.wave(t))
    pose.turn("ear.l", x=-10 + 12 * rig.wave(t, 2, 0.45))
    pose.turn("ear.r", x=-8, z=-10 + 10 * rig.wave(t, 2, 0.45))
    _pant(pose, t, 1, 12)
    _wag(pose, t, 1, 14, 8)
    for (leg, side), bones in LEGS.items():
        phase = t + (0.0 if (leg == "front") == (side == "l") else 0.5)
        z, y = rig.stride(phase, TROT["planted"], TROT["reach"], 0.14)
        x0, y0, z0 = _paw(leg, side)
        pose.step(bones, (x0 * 0.9, y0 + y, z0 + z), pitch=y / 0.14 * 35)


def _gallop(pose, t):
    # Grzbiet zgina się i prostuje: tylne łapy lądują pod brzuchem, a przednie sięgają daleko do przodu.
    bend = rig.wave(t, 1, 0.1)
    pose.move("hips", y=-0.03 + 0.06 * rig.wave(t, 1, -0.35), z=-0.03 * bend)
    pose.turn("hips", x=-3 + 9 * rig.wave(t, 1, 0.62))
    pose.turn("chest", x=8 * bend)
    pose.turn("head", x=6 - 9 * rig.wave(t, 1, 0.62) - 6 * bend)
    pose.turn("jaw", x=20 + 7 * rig.wave(t))
    pose.turn("ear.l", x=-55 + 15 * rig.wave(t, 1, 0.4))
    pose.turn("ear.r", x=-35, z=-45 + 22 * rig.wave(t, 1, 0.4))
    pose.turn("tail", x=-38 + 12 * bend, y=8 * rig.wave(t))
    pose.turn("tip", x=-22 + 14 * rig.wave(t, 1, 0.3))
    for (leg, side), bones in LEGS.items():
        phase = t - (0.0 if leg == "back" else 0.46) - (0.0 if side == "l" else 0.1)
        z, y = rig.stride(phase, GALLOP["planted"], GALLOP["reach"], 0.2)
        x0, y0, z0 = _paw(leg, side)
        pose.step(bones, (x0 * 0.9, y0 + y, z0 + z), pitch=y / 0.2 * 55)


def _bark(pose, t):
    # Dwa szczeknięcia. Za każdym przednie łapy podskakują, a głowa idzie do przodu.
    beat = t * 2 % 1.0
    hit = rig.ease(beat, 0.05, 0.25) - rig.ease(beat, 0.35, 0.85)
    pose.move("hips", y=-0.06, z=-0.05 + 0.05 * hit)
    pose.turn("hips", x=4 - 11 * hit)
    pose.turn("chest", x=2 - 3 * hit)
    pose.turn("head", x=8 - 22 * hit)
    pose.move("head", z=0.05 * hit)
    pose.turn("jaw", x=4 + 34 * hit)
    pose.turn("ear.l", x=-14 * hit)
    pose.turn("ear.r", x=-10 * hit, z=-26 * hit)
    pose.turn("tail", x=14 + 8 * hit, y=8 * rig.wave(t, 4))
    hop = (0, 0.1 * hit, 0.03)
    _stand(pose, {("front", "l"): hop, ("front", "r"): hop, ("back", "l"): (0, 0, -0.04), ("back", "r"): (0, 0, -0.04)})


def _bite(pose, t):
    # Skok do nogawki i szarpnięcie na boki.
    grab = rig.ease(t, 0.0, 0.2) - rig.ease(t, 0.75, 1.0)
    shake = rig.wave(t, 4) * (rig.ease(t, 0.2, 0.3) - rig.ease(t, 0.7, 0.8))
    pose.move("hips", y=-0.06 * grab, z=0.12 * grab)
    pose.turn("hips", x=8 * grab)
    pose.turn("chest", x=6 * grab, y=8 * shake)
    pose.turn("head", x=6 * grab, y=26 * shake, z=14 * shake)
    pose.move("head", z=0.08 * grab)
    pose.turn("jaw", x=34 * (rig.ease(t, 0.0, 0.12) - rig.ease(t, 0.18, 0.24)))
    pose.turn("ear.l", x=-40 * grab)
    pose.turn("ear.r", z=-30 * shake - 20 * grab)
    pose.turn("tail", x=16 * grab, y=16 * shake)
    front = (0, 0, 0.14 * grab)
    _stand(pose, {("front", "l"): front, ("front", "r"): front})


def _eat(pose, t):
    pose.move("hips", y=-0.05)
    pose.turn("hips", x=10)
    pose.turn("chest", x=16)
    pose.turn("head", x=30 + 5 * rig.wave(t, 3), y=6 * rig.wave(t))
    pose.turn("jaw", x=12 + 11 * rig.wave(t, 3, 0.3))
    pose.turn("ear.r", x=-20, z=6 * rig.wave(t, 3))
    _wag(pose, t, 3, 34, 12)
    spread = 0.06
    _stand(pose, {("front", "l"): (spread, 0, 0.05), ("front", "r"): (-spread, 0, 0.05)})


def _scratch(pose, t):
    # Siada i tylną łapą drapie się za wiszącym uchem.
    sit = rig.ease(t, 0.0, 0.18) - rig.ease(t, 0.84, 1.0)
    fast = rig.ease(t, 0.2, 0.28) - rig.ease(t, 0.72, 0.8)
    pose.move("hips", y=-0.3 * sit, z=0.08 * sit)
    pose.turn("hips", x=-30 * sit, z=9 * fast)
    pose.turn("chest", x=16 * sit, y=-6 * fast)
    pose.turn("head", x=14 * sit + 4 * fast, y=-14 * fast, z=26 * fast + 3 * fast * rig.wave(t, 14))
    pose.turn("ear.r", z=-16 * fast * abs(rig.wave(t, 7)))
    pose.turn("jaw", x=8)
    pose.turn("tail", x=-46 * sit, y=10 * rig.wave(t, 2))
    up = rig.ease(t, 0.16, 0.28) - rig.ease(t, 0.72, 0.84)
    shake = 0.05 * fast * rig.wave(t, 14)
    _stand(pose, {("back", "l"): (0.05 * sit, 0, 0.22 * sit),
                  ("back", "r"): (-0.12 * up, 0.62 * up + shake, 0.22 * sit + 0.3 * up + shake)})


def _dig(pose, t):
    # Zad do góry, przednie łapy na zmianę wyrzucają ziemię pod siebie.
    pose.move("hips", y=0.0)
    pose.turn("hips", x=16)
    pose.turn("chest", x=8, y=5 * rig.wave(t))
    pose.turn("head", x=14 + 3 * rig.wave(t, 2), y=-4 * rig.wave(t))
    pose.turn("jaw", x=5)
    pose.turn("ear.r", x=-18, z=5 * rig.wave(t, 2))
    _wag(pose, t, 2, 26, 6)
    moves = {}
    for side, shift in (("l", 0.0), ("r", 0.5)):
        z, y = rig.stride(t + shift, 0.5, 0.16, 0.16)
        moves["front", side] = (0, y, z + 0.08)
    _stand(pose, moves)


def _sleep(pose, t):
    # Leży na brzuchu z głową na łapach. Oddech, a czasem drgnie mu ucho i łapa.
    breath = rig.wave(t, 2)
    dream = rig.wave(t, 12) * (rig.ease(t, 0.55, 0.6) - rig.ease(t, 0.7, 0.75))
    pose.move("hips", y=-0.4 + 0.008 * breath)
    pose.turn("hips", x=0.6 * breath, z=-5)
    pose.turn("chest", x=2 + breath, z=3)
    pose.turn("head", x=12 - 1.5 * breath, y=10, z=-7)
    pose.move("head", y=-0.26, z=0.06)
    pose.move("lids", z=LID)
    pose.turn("ear.l", x=-20 + 14 * dream)
    pose.turn("ear.r", z=-14)
    pose.turn("tail", x=-62, y=34)
    pose.turn("tip", x=-14, y=26 + 6 * dream)
    _stand(pose, {("front", "l"): (0.03, 0, 0.3), ("front", "r"): (-0.03, 0, 0.26),
                  ("back", "l"): (0.12, 0, 0.22 + 0.03 * dream), ("back", "r"): (-0.12, 0, 0.18)})
