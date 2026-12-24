"""Grażyna: ruda kura z charakterem."""

import rig

LEGS = {}
BONES = {
    "root": (None, (0, 0, 0)),
    "body": ("root", (0, 0.32, 0)),
    "neck": ("body", (0, 0.46, 0.14)),
    "head": ("neck", (0, 0.72, 0.2)),
    "beak": ("head", (0, 0.76, 0.32)),
    "lids": ("head", (0, 0.8, 0.2)),
    "tail": ("body", (0, 0.44, -0.2)),
    "wing.l": ("body", (0.2, 0.5, 0.04)),
    "wing.r": ("body", (-0.2, 0.5, 0.04)),
}
for side, x in (("l", 1), ("r", -1)):
    LEGS[side] = [f"{part}.{side}" for part in ("thigh", "shin", "foot")]
    # Ptasie kolano, a naprawdę pięta, zgina się do tyłu.
    for name, above, place in zip(LEGS[side], ["body"] + LEGS[side], ((0.1 * x, 0.26, 0.0), (0.1 * x, 0.14, -0.05), (0.1 * x, 0.03, 0.0))):
        BONES[name] = (above, place)

WALK = dict(seconds=0.4, planted=0.6, reach=0.1)
RUN = dict(seconds=0.2, planted=0.24, reach=0.13)
LID = 0.05


def build(m):
    m.rig = rig.Rig(BONES)
    _body(m)
    _head(m)
    m.rig.animate("Idle", 2.4, _idle)
    m.rig.animate("Peck", 1.4, _peck)
    m.rig.animate("Walking_A", WALK["seconds"], _walk)
    m.rig.animate("Running_A", RUN["seconds"], _run)
    m.rig.animate("Carried", 2.0, _carried)


# --- wygląd ---

def _body(m):
    m.bone("body")
    # Gruszka: szeroki kuper, pierś do przodu.
    m.loft([(-0.34, 0, 0, -0.1), (-0.31, 0.09, 0.09, -0.09), (-0.2, 0.19, 0.17, -0.04), (-0.02, 0.235, 0.22, 0.0), (0.14, 0.22, 0.215, -0.01),
            (0.25, 0.14, 0.15, -0.05), (0.29, 0, 0, -0.07)], (0, 0.38, 0), "hen", sides=12, turn=(90, 0, 0))
    m.ball((0.33, 0.34, 0.22), (0, 0.19, 0.13), "hen_light", sides=9, rings=6, turn=(-20, 0, 0), wobble=0.03)
    # Puchate portki.
    for (side, bones), x in zip(LEGS.items(), (1, -1)):
        m.bone(bones[0])
        m.ball((0.15, 0.16, 0.17), (0.1 * x, 0.15, 0.0), "hen_light", sides=7, rings=5)
        knee, ankle = BONES[bones[1]][1], BONES[bones[2]][1]
        m.chain("y", [(0.12, bones[1]), (0.16, bones[0])])
        m.tube([(0.1 * x, 0.2, -0.02), knee, ankle], 0.024, "yellow_bright", sides=5)
        m.bone(bones[2])
        for turn in (-32, 0, 32):
            m.box((0.036, 0.026, 0.13), (0.1 * x + 0.034 * turn / 32, 0, 0.05), "yellow_bright", bevel=0, turn=(0, turn, 0), top=(0.6, 0.8))
        m.box((0.034, 0.026, 0.07), (0.1 * x, 0, -0.04), "yellow_bright", bevel=0, top=(0.6, 0.8))
    m.bone("tail")
    for x, height, back, turn in ((0, 0.4, -0.34, -34), (0.07, 0.35, -0.3, -30), (-0.07, 0.35, -0.3, -30), (0.12, 0.28, -0.24, -26), (-0.12, 0.28, -0.24, -26)):
        m.ball((0.085, height, 0.16), (x, 0.42, back + 0.08), "hen_dark" if abs(x) != 0.07 else "hen", sides=6, rings=5, turn=(turn, 0, -x * 170))
    for side, x in (("l", 1), ("r", -1)):
        m.bone(f"wing.{side}")
        m.ball((0.08, 0.27, 0.36), (0.225 * x, 0.25, -0.02), "hen_dark", sides=8, rings=6, turn=(12, 0, 8 * x))
        # Lotki wystają z tyłu.
        for i in range(3):
            m.ball((0.05, 0.1, 0.24), (0.235 * x, 0.25 + i * 0.065, -0.16 - i * 0.012), "hen", sides=6, rings=4, turn=(16 - i * 4, 4 * x, 6 * x))


def _head(m):
    m.chain("y", [(0.42, "body"), (0.52, "neck"), (0.68, "neck"), (0.74, "head")])
    m.loft([(0.3, 0.17, 0.17, 0.07), (0.42, 0.165, 0.165, 0.1), (0.54, 0.13, 0.13, 0.145), (0.66, 0.115, 0.115, 0.18), (0.72, 0.12, 0.12, 0.19)], (0, 0, 0), "hen", sides=10)
    # Jaśniejszy kołnierz z piór.
    m.loft([(0.45, 0.17, 0.17, 0.115), (0.47, 0.178, 0.178, 0.12), (0.62, 0.125, 0.125, 0.17), (0.63, 0.1, 0.1, 0.17)], (0, 0, 0), "hen_light", sides=9)
    m.bone("head")
    m.ball((0.29, 0.27, 0.28), (0, 0.67, 0.2), "hen", sides=11, rings=8, square=0.2)
    for x, brow in ((0.105, 20), (-0.105, -20)):
        m.ball((0.05, 0.078, 0.045), (x, 0.785, 0.305), "black", sides=7, rings=5, turn=(0, 26 if x > 0 else -26, 0))
        # Krzywe spojrzenie.
        m.box((0.085, 0.028, 0.04), (x * 0.98, 0.862, 0.31), "hen_dark", bevel=0, turn=(0, 26 if x > 0 else -26, brow))
        m.ball((0.07, 0.1, 0.05), (x * 0.45, 0.63, 0.335), "red_bright", sides=6, rings=5)
    # Grzebień: trzy ząbki, środkowy najwyższy, przechylony na bok.
    for z, size in ((0.29, 0.1), (0.21, 0.14), (0.12, 0.11)):
        m.ball((0.055, size * 1.25, 0.11), (0.0, 0.915, z), "red_bright", sides=6, rings=5, turn=(-8, 0, -10))
    m.loft([(0, 0.05, 0.035, 0), (0.07, 0.034, 0.024, -0.003), (0.13, 0, 0, -0.012)], (0, 0.785, 0.32), "yellow_bright", sides=6, turn=(96, 0, 0))
    m.bone("beak")
    m.loft([(0, 0.04, 0.02, 0), (0.09, 0, 0, 0.0)], (0, 0.752, 0.32), "orange", sides=6, turn=(92, 0, 0))
    m.bone("lids")
    for x in (0.105, -0.105):
        m.ball((0.07, 0.095, 0.05), (x * (1 - LID * 2), 0.777, 0.312 - LID), "hen_light", sides=7, rings=4, turn=(0, 26 if x > 0 else -26, 0))


# --- animacje ---

def _stand(pose, spread=0.0):
    for side, bones in LEGS.items():
        x, y, z = BONES[bones[2]][1]
        pose.step(bones, (x + (spread if side == "l" else -spread), y, z))


def _jerk(t, *steps):
    """Głowa kury rusza się skokami: `steps` to (chwila, wartość), a między nimi stoi."""
    value = steps[-1][1]
    for (at, new), (_, old) in zip(steps, [steps[-1]] + list(steps)):
        value = old + (new - old) * rig.ease(t, at, at + 0.035) if t >= at else value
        if t < at:
            break
    return value


def _idle(pose, t):
    pose.move("body", y=0.006 * rig.wave(t, 2))
    pose.turn("neck", x=-3, y=0.3 * _jerk(t, (0.1, 34), (0.34, -20), (0.6, 8), (0.8, 0)))
    pose.turn("head", y=0.7 * _jerk(t, (0.1, 34), (0.34, -20), (0.6, 8), (0.8, 0)), z=_jerk(t, (0.2, 14), (0.34, -8), (0.62, 0)))
    pose.move("lids", z=LID * (rig.ease(t, 0.48, 0.5) - rig.ease(t, 0.53, 0.55)))
    pose.turn("tail", x=4 * rig.wave(t, 2, 0.2))
    fluff = rig.ease(t, 0.66, 0.7) - rig.ease(t, 0.76, 0.82)
    for side, x in (("l", 1), ("r", -1)):
        pose.turn(f"wing.{side}", z=x * fluff * (10 + 5 * rig.wave(t, 24)))
    _stand(pose)


def _peck(pose, t):
    # Schyla się i dziobie trzy razy, potem podnosi głowę i łyka.
    down = rig.ease(t, 0.02, 0.16) - rig.ease(t, 0.66, 0.78)
    hits = sum(rig.ease(t, at, at + 0.04) - rig.ease(t, at + 0.04, at + 0.1) for at in (0.18, 0.34, 0.5))
    gulp = rig.ease(t, 0.76, 0.84) - rig.ease(t, 0.9, 0.98)
    pose.move("body", y=-0.04 * down)
    pose.turn("body", x=26 * down + 5 * hits)
    pose.turn("neck", x=52 * down + 16 * hits - 8 * gulp)
    pose.turn("head", x=-14 * down + 12 * hits - 26 * gulp)
    pose.turn("beak", x=16 * hits + 14 * gulp * abs(rig.wave(t, 8)))
    pose.turn("tail", x=-6 * down)
    _stand(pose)


def _walk(pose, t):
    pose.move("body", y=-0.012 + 0.01 * rig.wave(t, 2))
    pose.turn("body", z=4 * rig.wave(t), y=4 * rig.wave(t, 1, 0.25))
    # Głowa stoi w miejscu, gdy ciało idzie, i co krok przeskakuje do przodu.
    beat = t * 2 % 1.0
    ahead = 0.045 - 0.09 * (beat / 0.7 if beat < 0.7 else 1.0 - rig.ease(beat, 0.7, 1.0))
    pose.turn("neck", x=ahead * 160)
    pose.turn("head", x=-ahead * 160, z=-3 * rig.wave(t))
    pose.move("head", z=ahead * 0.6)
    pose.turn("tail", y=8 * rig.wave(t))
    for shift, (side, bones) in zip((0.0, 0.5), LEGS.items()):
        z, y = rig.stride(t + shift, WALK["planted"], WALK["reach"], 0.08)
        x0, y0, z0 = BONES[bones[2]][1]
        pose.step(bones, (x0 * 0.7, y0 + y, z0 + z), pitch=y / 0.08 * 50)


def _run(pose, t):
    # Szyja wyciągnięta, dziób otwarty, skrzydła biją.
    pose.move("body", y=-0.015 + 0.03 * rig.wave(t, 2, 0.05))
    pose.turn("body", x=8, z=7 * rig.wave(t), y=6 * rig.wave(t, 1, 0.25))
    pose.turn("neck", x=20, y=-5 * rig.wave(t, 1, 0.25))
    pose.turn("head", x=-26 + 4 * rig.wave(t, 2), z=-6 * rig.wave(t))
    pose.turn("beak", x=26 + 8 * rig.wave(t))
    pose.turn("tail", x=10 + 8 * rig.wave(t, 2, 0.3))
    _flap(pose, t, 1, 1.0)
    for shift, (side, bones) in zip((0.0, 0.5), LEGS.items()):
        z, y = rig.stride(t + shift, RUN["planted"], RUN["reach"], 0.12)
        x0, y0, z0 = BONES[bones[2]][1]
        pose.step(bones, (x0 * 0.8, y0 + y, z0 + z), pitch=y / 0.12 * 70)


def _flap(pose, t, turns, size):
    for side, x in (("l", 1), ("r", -1)):
        pose.turn(f"wing.{side}", x=-10 * size, y=-12 * x * size, z=x * size * (66 + 52 * rig.wave(t, turns)))


def _carried(pose, t):
    # Na rękach siedzi z podkulonymi nogami, rozgląda się obrażona i co jakiś czas się szarpie.
    fuss = rig.ease(t, 0.55, 0.6) - rig.ease(t, 0.8, 0.9)
    pose.turn("body", x=-4, z=4 * fuss * rig.wave(t, 10))
    pose.turn("neck", y=0.4 * _jerk(t, (0.08, 40), (0.3, -34), (0.5, 0)))
    pose.turn("head", y=0.6 * _jerk(t, (0.08, 40), (0.3, -34), (0.5, 0)), x=-10 * fuss, z=_jerk(t, (0.18, 12), (0.3, 0)))
    pose.turn("beak", x=28 * fuss * abs(rig.wave(t, 5)))
    _flap(pose, t, 10, 0.75 * fuss)
    for shift, (side, bones) in zip((0.0, 0.5), LEGS.items()):
        x0, y0, z0 = BONES[bones[2]][1]
        kick = 0.05 * fuss * rig.wave(t, 6, shift)
        pose.step(bones, (x0, y0 + 0.07, z0 + 0.06 + kick), pitch=30)
