"""Puszek: rudy kot w pręgi, z urwanym czubkiem ucha i miną właściciela wsi."""

import math

import rig

LEGS = {}
BONES = {
    "root": (None, (0, 0, 0)),
    "hips": ("root", (0, 0.36, -0.18)),
    "chest": ("hips", (0, 0.37, 0.06)),
    "head": ("chest", (0, 0.5, 0.22)),
    "lids": ("head", (0, 0.66, 0.36)),
    "ear.l": ("head", (0.12, 0.76, 0.28)),
    "ear.r": ("head", (-0.12, 0.76, 0.28)),
    "tail": ("hips", (0, 0.42, -0.34)),
    "mid": ("tail", (0, 0.56, -0.46)),
    "tip": ("mid", (0, 0.74, -0.48)),
}
for side, x in (("l", 1), ("r", -1)):
    for leg, parent, places in (("front", "chest", ((0.09, 0.3, 0.16), (0.09, 0.17, 0.12), (0.09, 0.04, 0.16))),
                                ("back", "hips", ((0.1, 0.31, -0.2), (0.1, 0.19, -0.13), (0.1, 0.05, -0.23)))):
        names = [f"{leg}_{part}.{side}" for part in ("thigh", "shin", "paw")]
        for name, above, (wide, high, deep) in zip(names, [parent] + names, places):
            BONES[name] = (above, (wide * x, high, deep))
        LEGS[leg, side] = names

WALK = dict(seconds=0.8, planted=0.62, reach=0.13)
RUN = dict(seconds=0.34, planted=0.28, reach=0.17)
LID = 0.08


def build(m):
    m.rig = rig.Rig(BONES)
    _body(m)
    _head(m)
    m.rig.animate("Idle", 3.2, _idle)
    m.rig.animate("Wash", 2.4, _wash)
    m.rig.animate("Walking_A", WALK["seconds"], _walk)
    m.rig.animate("Running_A", RUN["seconds"], _run)
    m.rig.animate("Purr", 1.6, _purr)
    m.rig.animate("Lie_Idle", 4.0, _sleep)


def _body(m):
    m.chain("z", [(-0.12, "hips"), (0.1, "chest")])
    m.loft([(-0.36, 0, 0, 0), (-0.33, 0.08, 0.08, 0), (-0.22, 0.135, 0.135, 0), (0.0, 0.13, 0.125, -0.005), (0.16, 0.135, 0.135, 0.005), (0.27, 0.08, 0.09, 0.02), (0.3, 0, 0, 0.03)],
           (0, 0.38, 0), "orange", sides=11, turn=(90, 0, 0))
    # Pręgi: obręcze trochę większe od tułowia, a brzuch i pierś są białe.
    for z, size in ((-0.24, 0.138), (-0.14, 0.139), (-0.04, 0.136), (0.06, 0.136)):
        m.shell([(-0.018, size, size, 0), (0.018, size, size, 0)], (0, 0.38, z), "hen_dark", arc=(105, 255), sides=6, depth=0.02, turn=(90, 0, 0))
    m.ball((0.19, 0.24, 0.17), (0, 0.25, 0.19), "white", sides=8, rings=5, turn=(-16, 0, 0))
    m.chain("z", [(-0.7, "chest"), (1.1, "head")])
    m.ball((0.21, 0.24, 0.21), (0, 0.4, 0.13), "orange", sides=8, rings=5, turn=(36, 0, 0))
    for (leg, side), (thigh, shin, paw) in LEGS.items():
        x = BONES[thigh][1][0]
        points = [BONES[name][1] for name in (thigh, shin, paw)]
        m.chain("y", [(0.05, paw), (0.08, shin), (points[1][1] - 0.02, shin), (points[1][1] + 0.03, thigh)])
        m.tube([(x, points[0][1] + 0.04, points[0][2]), points[1], points[2], (x, 0.02, points[2][2])], [0.06, 0.05, 0.038, 0.036], "orange", sides=6)
        m.bone(thigh)
        if leg == "back":
            m.ball((0.11, 0.2, 0.2), (x * 1.05, 0.2, -0.18), "orange", sides=7, rings=5, turn=(16, 0, 0))
        m.bone(paw)
        m.ball((0.095, 0.08, 0.13), (x, 0.0, points[2][2] + 0.03), "white", sides=7, rings=4, square=0.3)
    m.chain("y", [(0.5, "tail"), (0.62, "mid"), (0.78, "tip")])
    m.tube([(0, 0.39, -0.29), (0, 0.45, -0.4), (0, 0.57, -0.465), (0, 0.72, -0.48), (0, 0.84, -0.45)], [0.034, 0.038, 0.04, 0.042, 0.036], "orange", sides=6)
    m.bone("tip")
    m.ball((0.08, 0.13, 0.08), (0, 0.79, -0.445), "white", sides=6, rings=4, turn=(12, 0, 0))


def _head(m):
    m.bone("head")
    m.ball((0.42, 0.35, 0.34), (0, 0.48, 0.28), "orange", sides=13, rings=8, square=0.3)
    m.ball((0.21, 0.13, 0.15), (0, 0.515, 0.39), "white", sides=8, rings=5, square=0.2)
    m.ball((0.05, 0.035, 0.04), (0, 0.6, 0.455), "pink", sides=6, rings=3)
    # Pręgi na czole.
    for x, tall in ((0, 0.1), (0.055, 0.075), (-0.055, 0.075)):
        m.ball((0.028, tall, 0.05), (x, 0.725, 0.385 - abs(x) * 0.2), "hen_dark", sides=5, rings=3, turn=(-40, 0, 0))
    for x in (0.1, -0.1):
        turn = 20 if x > 0 else -20
        m.ball((0.085, 0.095, 0.035), (x, 0.61, 0.425), "lime", sides=8, rings=4, turn=(0, turn, 0))
        m.ball((0.034, 0.082, 0.03), (x * 1.02, 0.617, 0.436), "black", sides=6, rings=4, turn=(0, turn, 0))
        for lift in (-0.012, 0.018):
            m.rod((x * 1.05, 0.575, 0.445), (x * 2.7, 0.575 + lift * 2.2, 0.41), 0.004, "white", sides=3, caps=False)
    m.bone("lids")
    for x in (0.1, -0.1):
        m.ball((0.105, 0.115, 0.045), (x, 0.602, 0.425 - LID), "orange", sides=7, rings=4, turn=(0, 20 if x > 0 else -20, 0))
        m.tube([(x - 0.04, 0.65, 0.452 - LID), (x, 0.636, 0.458 - LID), (x + 0.04, 0.65, 0.452 - LID)], 0.007, "hen_dark", sides=3)
    for side, x, tall in (("l", 0.12, 0.16), ("r", -0.12, 0.11)):
        m.bone(f"ear.{side}")
        m.loft([(0, 0.065, 0.035, 0), (tall * 0.7, 0.028, 0.02, 0), (tall, 0 if side == "l" else 0.012, 0 if side == "l" else 0.012, 0)], (x, 0.775, 0.28), "orange", sides=5, turn=(0, 0, -14 if x > 0 else 14))
        m.loft([(0, 0.038, 0.012, 0), (tall * 0.66, 0.01, 0.006, 0)], (x, 0.785, 0.31), "pink", sides=4, turn=(0, 0, -14 if x > 0 else 14))


# --- animacje ---

def _stand(pose, moves={}):
    for key, bones in LEGS.items():
        x, y, z = BONES[bones[2]][1]
        dx, dy, dz = moves.get(key, (0, 0, 0))
        pose.step(bones, (x + dx, y + dy, z + dz))


def _tail(pose, t, turns, size, lift=0.0):
    pose.turn("tail", x=lift, z=size * 0.5 * rig.wave(t, turns))
    pose.turn("mid", z=size * rig.wave(t, turns, -0.12))
    pose.turn("tip", z=size * 1.3 * rig.wave(t, turns, -0.24))


def _sit(pose):
    pose.move("hips", y=-0.17, z=0.02)
    pose.turn("hips", x=-34)
    pose.turn("chest", x=10)
    pose.turn("head", x=22)


SIT = {("back", "l"): (0.035, -0.01, 0.15), ("back", "r"): (-0.035, -0.01, 0.15), ("front", "l"): (-0.02, 0, 0.0), ("front", "r"): (0.02, 0, 0.0)}


def _blink(pose, t, at):
    pose.move("lids", z=LID * (rig.ease(t, at, at + 0.02) - rig.ease(t, at + 0.05, at + 0.07)))


def _idle(pose, t):
    # Siedzi i patrzy z góry na wszystkich.
    _sit(pose)
    look = rig.ease(t, 0.25, 0.34) - rig.ease(t, 0.6, 0.7)
    pose.turn("head", x=1.5 * rig.wave(t, 2), y=30 * look, z=5 * look)
    pose.turn("ear.r", z=-18 * abs(rig.wave(t, 6)) * (rig.ease(t, 0.74, 0.78) - rig.ease(t, 0.84, 0.88)))
    _blink(pose, t, 0.45)
    _tail(pose, t, 2, 14, 62)
    _stand(pose, SIT)


def _wash(pose, t):
    # Liże łapę i przeciąga nią po uchu.
    _sit(pose)
    up = 0.75 + 0.25 * rig.wave(t, 3)
    pose.turn("head", x=14 + 8 * rig.wave(t, 3), y=-12, z=-10 + 6 * rig.wave(t, 3))
    pose.move("lids", z=LID * 0.75)
    _tail(pose, t, 1, 10, 62)
    _stand(pose, {**SIT, ("front", "l"): (-0.05, 0.36 * up + 0.05, 0.16)})


def _walk(pose, t):
    pose.move("hips", y=-0.015 + 0.006 * rig.wave(t, 2))
    pose.turn("hips", y=5 * rig.wave(t), z=4 * rig.wave(t, 1, 0.1))
    pose.turn("chest", y=-9 * rig.wave(t))
    pose.turn("head", x=4 + 2 * rig.wave(t, 2, 0.2), y=4 * rig.wave(t))
    _tail(pose, t, 1, 12, -6)
    for (leg, side), bones in LEGS.items():
        phase = t + (0.0 if side == "l" else 0.5) + (0.0 if leg == "front" else 0.28)
        z, y = rig.stride(phase, WALK["planted"], WALK["reach"], 0.07)
        x0, y0, z0 = BONES[bones[2]][1]
        # Stawia łapy prawie w jednej linii, jak na płocie.
        pose.step(bones, (x0 * 0.45, y0 + y, z0 + z), pitch=y / 0.07 * 30)


def _run(pose, t):
    bend = rig.wave(t, 1, 0.1)
    pose.move("hips", y=0.0 + 0.05 * rig.wave(t, 1, -0.35))
    pose.turn("hips", x=10 * rig.wave(t, 1, 0.62))
    pose.turn("chest", x=9 * bend)
    pose.turn("head", x=4 - 9 * bend)
    for side in ("l", "r"):
        pose.turn(f"ear.{side}", x=-38)
    pose.turn("tail", x=-46 + 14 * bend)
    pose.turn("mid", x=-18)
    for (leg, side), bones in LEGS.items():
        phase = t - (0.0 if leg == "back" else 0.46) - (0.0 if side == "l" else 0.09)
        z, y = rig.stride(phase, RUN["planted"], RUN["reach"], 0.13)
        x0, y0, z0 = BONES[bones[2]][1]
        pose.step(bones, (x0 * 0.8, y0 + y, z0 + z), pitch=y / 0.13 * 50)


def _purr(pose, t):
    # Głaskany mruży oczy, wypina grzbiet i wciska głowę w rękę.
    pose.move("hips", y=0.03)
    pose.turn("hips", x=8)
    pose.turn("chest", x=-4 + 1.2 * rig.wave(t, 12))
    pose.turn("head", x=-16, y=10 * rig.wave(t), z=16 * rig.wave(t, 1, 0.2))
    pose.move("lids", z=LID)
    pose.turn("tail", x=8, z=4 * rig.wave(t, 12))
    pose.turn("tip", z=20 * rig.wave(t, 2))
    knead = 0.03
    _stand(pose, {("front", "l"): (0, knead * max(rig.wave(t, 2), 0), 0), ("front", "r"): (0, knead * max(-rig.wave(t, 2), 0), 0)})


def _sleep(pose, t):
    # Zwinięty w bochenek.
    breath = rig.wave(t, 2)
    pose.move("hips", y=-0.21 + 0.006 * breath)
    pose.turn("hips", x=-2)
    pose.turn("chest", x=3 + breath)
    pose.turn("head", x=10 - breath, z=6)
    pose.move("head", y=-0.06)
    pose.move("lids", z=LID)
    pose.turn("ear.l", x=-16 * abs(rig.wave(t, 8)) * (rig.ease(t, 0.5, 0.54) - rig.ease(t, 0.6, 0.64)))
    pose.turn("tail", x=-58, y=-50)
    pose.turn("mid", x=-30, y=-50)
    pose.turn("tip", y=-40, z=8 * breath)
    _stand(pose, {("front", "l"): (-0.02, 0, 0.04), ("front", "r"): (0.02, 0, 0.04), ("back", "l"): (0.02, 0, 0.14), ("back", "r"): (-0.02, 0, 0.14)})
