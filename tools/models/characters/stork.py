"""Wojtek: bocian z gniazda na słupie. Zagląda wszystkim na podwórka i komentuje klekotem."""

import rig

LEGS = {}
BONES = {
    "root": (None, (0, 0, 0)),
    "body": ("root", (0, 0.85, 0)),
    "neck": ("body", (0, 0.98, 0.22)),
    "neck2": ("neck", (0, 1.22, 0.32)),
    "head": ("neck2", (0, 1.45, 0.34)),
    "beak": ("head", (0, 1.49, 0.46)),
    "wing.l": ("body", (0.15, 1.0, 0.12)),
    "wing.r": ("body", (-0.15, 1.0, 0.12)),
    "hand.l": ("wing.l", (0.72, 1.0, 0.02)),
    "hand.r": ("wing.r", (-0.72, 1.0, 0.02)),
}
for side, x in (("l", 1), ("r", -1)):
    LEGS[side] = [f"{part}.{side}" for part in ("thigh", "shin", "foot")]
    for name, above, place in zip(LEGS[side], ["body"] + LEGS[side], ((0.08 * x, 0.72, -0.02), (0.08 * x, 0.42, -0.06), (0.08 * x, 0.04, -0.02))):
        BONES[name] = (above, place)

WALK = dict(seconds=1.1, planted=0.62, reach=0.22)


def build(m):
    m.rig = rig.Rig(BONES)
    _body(m)
    _head(m)
    _wings(m)
    m.rig.animate("Idle", 4.0, _idle)
    m.rig.animate("Clatter", 2.0, _clatter)
    m.rig.animate("Walking_A", WALK["seconds"], _walk)
    m.rig.animate("Peck", 1.6, _peck)
    m.rig.animate("Fly", 0.9, _fly)


def _body(m):
    m.bone("body")
    m.loft([(-0.4, 0, 0, 0.02), (-0.34, 0.07, 0.06, 0.02), (-0.18, 0.16, 0.15, 0), (0.05, 0.2, 0.2, -0.02), (0.2, 0.15, 0.17, 0.01), (0.29, 0, 0, 0.06)], (0, 0.88, 0), "white", sides=11, turn=(80, 0, 0))
    # Czarny kuper.
    m.ball((0.22, 0.1, 0.36), (0, 0.86, -0.32), "black", sides=8, rings=5, turn=(-10, 0, 0))
    for (side, bones), x in zip(LEGS.items(), (1, -1)):
        m.bone(bones[0])
        m.ball((0.13, 0.2, 0.14), (0.08 * x, 0.58, -0.02), "white", sides=7, rings=5)
        knee, ankle = BONES[bones[1]][1], BONES[bones[2]][1]
        m.chain("y", [(0.4, bones[1]), (0.44, bones[0])])
        m.tube([(0.08 * x, 0.66, -0.02), knee, ankle], [0.024, 0.026, 0.02], "red_bright", sides=5)
        m.bone(bones[2])
        for turn in (-30, 0, 30):
            m.box((0.034, 0.022, 0.17), (0.08 * x + 0.04 * turn / 30, 0, 0.05), "red_bright", bevel=0, turn=(0, turn, 0), top=(0.6, 0.8))
        m.box((0.03, 0.022, 0.07), (0.08 * x, 0, -0.06), "red_bright", bevel=0)


def _head(m):
    m.chain("y", [(0.94, "body"), (1.06, "neck"), (1.18, "neck"), (1.28, "neck2"), (1.4, "neck2"), (1.46, "head")])
    m.tube([(0, 0.9, 0.12), (0, 1.02, 0.25), (0, 1.2, 0.315), (0, 1.36, 0.33), (0, 1.48, 0.34)], [0.13, 0.095, 0.07, 0.062, 0.07], "white", sides=8)
    m.bone("head")
    m.ball((0.19, 0.18, 0.24), (0, 1.41, 0.37), "white", sides=9, rings=6)
    for x in (0.078, -0.078):
        m.ball((0.03, 0.05, 0.055), (x, 1.495, 0.42), "black", sides=6, rings=4)
    # Długi czerwony dziób, górna połowa.
    m.loft([(0, 0.045, 0.03, 0), (0.2, 0.026, 0.018, 0), (0.46, 0, 0, -0.004)], (0, 1.508, 0.46), "red_bright", sides=6, turn=(96, 0, 0))
    m.bone("beak")
    m.loft([(0, 0.038, 0.02, 0), (0.2, 0.02, 0.012, 0), (0.43, 0, 0, 0.004)], (0, 1.476, 0.46), "red", sides=6, turn=(97, 0, 0))


def _wings(m):
    # Skrzydła zbudowane na boki, bo tak lecą. Na ziemi składa je animacja.
    for side, x in (("l", 1), ("r", -1)):
        m.chain("x", [(0.6 * x, f"wing.{side}"), (0.84 * x, f"hand.{side}")] if x > 0 else [(0.84 * x, f"hand.{side}"), (0.6 * x, f"wing.{side}")])
        # Przód biały, a lotki czarne.
        m.box((0.62, 0.05, 0.3), (0.43 * x, 0.975, 0.02), "white", bevel=0.02)
        m.box((0.5, 0.045, 0.24), (0.96 * x, 0.975, 0.03), "white", bevel=0.02, turn=(0, 8 * x, 0))
        for i in range(4):
            m.box((0.17, 0.02, 0.32), ((0.2 + i * 0.16) * x, 0.985, -0.22), "black", bevel=0, top=(0.8, 1))
        for i in range(5):
            m.box((0.12, 0.02, 0.4 + i * 0.035), ((0.82 + i * 0.105) * x, 0.985, -0.17 + i * 0.03), "black", bevel=0, turn=(0, (-6 - i * 9) * x, 0))


# --- animacje ---

def _fold(pose):
    """Składa skrzydła wzdłuż ciała."""
    for side, x in (("l", 1), ("r", -1)):
        pose.turn(f"wing.{side}", x=-12, y=78 * x, z=-24 * x)
        pose.turn(f"hand.{side}", y=6 * x)
        pose.move(f"wing.{side}", x=0.03 * x, y=0.02)


def _stand(pose, moves={}):
    for side, bones in LEGS.items():
        x, y, z = BONES[bones[2]][1]
        dx, dy, dz = moves.get(side, (0, 0, 0))
        pose.step(bones, (x + dx, y + dy, z + dz))


def _neck(pose, bend):
    """Szyja w esy-floresy: 0 to prosta, 1 to mocno zgięta."""
    pose.turn("neck", x=-22 * bend)
    pose.turn("neck2", x=34 * bend)
    pose.turn("head", x=-10 * bend)


def _idle(pose, t):
    # Stoi na jednej nodze i rozgląda się powoli.
    _fold(pose)
    pose.move("body", x=0.05, y=0.004 * rig.wave(t, 2))
    look = rig.ease(t, 0.2, 0.32) - 2 * rig.ease(t, 0.5, 0.66) + rig.ease(t, 0.84, 0.96)
    _neck(pose, 0.7 + 0.06 * rig.wave(t, 2))
    pose.turn("neck2", y=22 * look)
    pose.turn("head", y=26 * look, z=6 * look)
    _stand(pose, {"r": (0.03, 0.3, 0.08)})


def _clatter(pose, t):
    # Kładzie głowę na grzbiecie, klekocze i wraca.
    back = rig.ease(t, 0.04, 0.26) - rig.ease(t, 0.78, 0.98)
    _fold(pose)
    pose.turn("body", x=-6 * back)
    _neck(pose, 0.7 * (1 - back))
    pose.turn("neck", x=-46 * back)
    pose.turn("neck2", x=-62 * back)
    pose.turn("head", x=-52 * back + 2 * back * rig.wave(t, 16))
    pose.turn("beak", x=back * (9 + 9 * rig.wave(t, 16)))
    _stand(pose)


def _walk(pose, t):
    _fold(pose)
    pose.move("body", y=-0.03 + 0.012 * rig.wave(t, 2))
    beat = t * 2 % 1.0
    ahead = 1.0 - 2.0 * (beat / 0.6 if beat < 0.6 else 1.0 - rig.ease(beat, 0.6, 1.0))
    _neck(pose, 0.5 - 0.25 * ahead)
    for shift, (side, bones) in zip((0.0, 0.5), LEGS.items()):
        z, y = rig.stride(t + shift, WALK["planted"], WALK["reach"], 0.2)
        x0, y0, z0 = BONES[bones[2]][1]
        pose.step(bones, (x0 * 0.7, y0 + y, z0 + z), pitch=y / 0.2 * 45)


def _peck(pose, t):
    # Dziób po żabę.
    _fold(pose)
    down = rig.ease(t, 0.1, 0.3) - rig.ease(t, 0.55, 0.75)
    hit = rig.ease(t, 0.34, 0.38) - rig.ease(t, 0.42, 0.5)
    gulp = rig.ease(t, 0.76, 0.82) - rig.ease(t, 0.92, 0.98)
    pose.turn("body", x=34 * down)
    _neck(pose, 0.7 * (1 - down))
    pose.turn("neck", x=52 * down + 8 * hit)
    pose.turn("neck2", x=22 * down)
    pose.turn("head", x=20 * down - 48 * gulp)
    pose.turn("beak", x=16 * hit + 10 * gulp)
    _stand(pose)


def _fly(pose, t):
    # Szyja i nogi wyciągnięte, skrzydła biją powoli.
    flap = rig.wave(t)
    pose.move("body", y=-0.05 * flap)
    pose.turn("body", x=8)
    pose.turn("neck", x=48)
    pose.turn("neck2", x=22)
    pose.turn("head", x=-62)
    for side, x in (("l", 1), ("r", -1)):
        pose.turn(f"wing.{side}", z=x * (6 + 34 * flap))
        pose.turn(f"hand.{side}", z=x * (-6 + 26 * rig.wave(t, 1, -0.14)))
        thigh, shin, foot = LEGS[side]
        pose.turn(thigh, x=68)
        pose.turn(shin, x=14)
        pose.turn(foot, x=48)
