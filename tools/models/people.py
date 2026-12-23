"""Części, z których składa się postacie. Każda funkcja dokłada coś do modelu i sama przywiązuje to do kości.

Wymiary są w skali szkieletu KayKit: postać ma około 2,2 jednostki, a gra zmniejsza ją przez CharacterModel.SCALE.
Stawy: biodra 0,41, kręgosłup 0,60, klatka 0,97, barki (±0,21; 1,11), łokcie ±0,45, nadgarstki ±0,71,
głowa 1,24, uda (±0,17; 0,52), kolana 0,29, kostki 0,15. W pozie wyjściowej ręce są rozłożone na boki.
"""

import math

# Sylwetki. Przekroje tułowia: (wysokość, promień X, promień Z, przesunięcie Z).
TORSO = {
    "slim": [(0.36, 0.2, 0.16, 0), (0.42, 0.28, 0.23, 0), (0.55, 0.3, 0.25, 0), (0.72, 0.285, 0.235, 0), (0.92, 0.3, 0.24, 0),
             (1.08, 0.29, 0.225, 0), (1.18, 0.21, 0.18, 0), (1.27, 0.13, 0.13, 0)],
    "stout": [(0.34, 0.22, 0.19, 0), (0.4, 0.33, 0.29, 0.01), (0.54, 0.395, 0.355, 0.03), (0.7, 0.385, 0.355, 0.035), (0.88, 0.36, 0.325, 0.03),
              (1.05, 0.325, 0.275, 0.015), (1.17, 0.23, 0.2, 0), (1.27, 0.14, 0.14, 0)],
}
# O ile grubsze są ręce i nogi.
LIMBS = {"slim": 0.0, "stout": 0.02}
SPINE = [(0.5, "hips"), (0.68, "spine"), (0.9, "spine"), (1.04, "chest")]
# Dół koszuli idzie za nogami, żeby udo nie wychodziło przez niego przy chodzeniu i siedzeniu.
HEM = [(0.33, "upperleg.*"), (0.55, "hips")]
# Dół fartucha i spódnicy idzie za nogami, ale tylko częściowo, bo noga idąca do tyłu wciągałaby go w ciało.
SKIRT = [(0.12, "upperleg.*"), (0.52, "hips")]
SQUARE = 0.25

HEAD_SIZE = (0.94, 0.92, 0.84)
HEAD_Y = 1.19
HEAD_SQUARE = 0.32


def torso(build, height, out=0.0):
    """Przekrój tułowia na dowolnej wysokości, odsunięty o `out` od ciała. Na tym leży ubranie."""
    rings = TORSO[build]
    for low, high in zip(rings, rings[1:]):
        if height <= high[0]:
            t = max((height - low[0]) / (high[0] - low[0]), 0.0)
            wide, deep, shift = (a + (b - a) * t for a, b in zip(low[1:], high[1:]))
            return height, wide + out, deep + out, shift
    raise ValueError(f"tułów kończy się na {rings[-1][0]}")


def skull(height, out=0.0):
    """Przekrój głowy na dowolnej wysokości, odsunięty o `out`. Na tym leżą włosy i czapki."""
    up = min(max((height - HEAD_Y) / HEAD_SIZE[1] * 2.0 - 1.0, -1.0), 1.0)
    power = 1.0 - 0.65 * HEAD_SQUARE
    flat = abs(up) ** (1.0 / power)
    radius = math.sqrt(max(1.0 - flat * flat, 0.0)) ** power
    return height, HEAD_SIZE[0] * 0.5 * radius + out, HEAD_SIZE[2] * 0.5 * radius + out, 0.0


def body(m, top, legs, shoes, skin="skin", build="slim"):
    """Tułów z rękawami, spodnie, buty i dłonie."""
    m.chain("y", HEM + SPINE[1:])
    m.loft(TORSO[build], (0, 0, 0), top, sides=14, square=SQUARE)
    for side, name in ((1, "l"), (-1, "r")):
        _arm(m, side, name, top, skin, LIMBS[build])
        _leg(m, side, name, legs, shoes, LIMBS[build])


def _arm(m, side, name, top, skin, thick):
    elbow = [(0.39, f"upperarm.{name}"), (0.52, f"lowerarm.{name}")]
    m.chain("x", elbow if side > 0 else [(-at, bone) for at, bone in reversed(elbow)])
    out = (0, 0, -90 * side)
    m.lathe([(0.0, 0.05), (0.1, 0.08), (0.14 + thick, 0.17), (0.138 + thick, 0.27), (0.125 + thick, 0.39), (0.122 + thick, 0.455),
             (0.125 + thick, 0.52), (0.132 + thick, 0.63)], (0, 1.107, 0), top, sides=10, turn=out)
    # Mankiet kończy rękaw i zasłania miejsce, z którego wychodzi dłoń.
    m.bone(f"lowerarm.{name}")
    m.cylinder(0.142 + thick, 0.09, (side * 0.6, 1.107, 0), top, sides=10, bevel=0.025, turn=out)
    m.bone(f"hand.{name}")
    m.ball((0.29, 0.2, 0.24), (side * 0.81, 1.01, 0), skin, sides=8, rings=5, square=0.3)
    m.ball((0.12, 0.1, 0.18), (side * 0.75, 1.05, 0.12), skin, sides=6, rings=4, turn=(0, 25 * side, 0))


def _leg(m, side, name, legs, shoes, thick):
    m.chain("y", [(0.23, f"lowerleg.{name}"), (0.36, f"upperleg.{name}")])
    # Nogawka jest szersza od pięty, żeby but nie wychodził z niej tyłem.
    m.lathe([(0.132 + thick, 0.1), (0.13 + thick, 0.2), (0.126 + thick, 0.3), (0.13 + thick, 0.4), (0.13 + thick, 0.52), (0.06, 0.6)],
            (side * 0.171, 0, 0), legs, sides=10)
    m.chain("z", [(0.07, f"foot.{name}"), (0.13, f"toes.{name}")])
    m.ball((0.24 + thick, 0.19, 0.4), (side * 0.171, 0.0, 0.08), shoes, sides=8, rings=5, square=0.45)


def head(m, skin="skin", blush="skin_red", eyes="black", brows="hair_brown", mood=5):
    """Głowa z twarzą. Włosy, czapki i zarost nakłada się na nią osobno. `mood` to nachylenie brwi: dodatnie jest stanowcze, ujemne smutne."""
    m.bone("head")
    m.ball(HEAD_SIZE, (0, HEAD_Y, 0.0), skin, sides=16, rings=10, square=HEAD_SQUARE)
    for side in (1, -1):
        m.ball((0.1, 0.22, 0.17), (side * 0.475, 1.5, -0.02), skin, sides=6, rings=4)
        m.ball((0.1, 0.17, 0.06), (side * 0.18, 1.545, 0.385), eyes, sides=8, rings=5)
        m.ball((0.14, 0.09, 0.05), (side * 0.27, 1.41, 0.34), blush, sides=8, rings=4, turn=(0, 32 * side, 0))
        m.box((0.17, 0.05, 0.06), (side * 0.18, 1.755, 0.375), brows, bevel=0.015, turn=(0, 14 * side, mood * side))
    m.ball((0.15, 0.13, 0.14), (0, 1.44, 0.4), skin, sides=8, rings=5)


def smile(m, color="skin_red", width=0.2):
    """Uśmiech z trzech kawałków. Kąciki idą do góry."""
    m.bone("head")
    m.ball((width * 0.62, 0.05, 0.05), (0, 1.325, 0.383), color, sides=6, rings=4)
    for side in (1, -1):
        m.ball((width * 0.45, 0.045, 0.05), (side * width * 0.4, 1.34, 0.372), color, sides=6, rings=4, turn=(0, 14 * side, 32 * side))


def hair(m, color, bottom=1.3):
    """Włosy zaczesane do tyłu, z uszami na wierzchu. `bottom` to wysokość, na której kończą się na karku."""
    m.bone("head")
    # Wysokość i kąt od środka twarzy, od którego zaczynają się włosy. Zero to zamknięty czubek głowy.
    line = [(bottom, 108), ((bottom + 1.6) / 2, 106), (1.6, 102), (1.7, 82), (1.78, 58), (1.86, 34), (1.92, 0), (1.98, 0), (2.04, 0), (2.09, 0), (2.108, 0)]
    middle = HEAD_Y + HEAD_SIZE[1] / 2
    rings = []
    for height, _ in line:
        _, wide, deep, shift = skull(height, 0.045)
        rings.append((height + 0.05 * max(height - middle, 0.0) / (HEAD_SIZE[1] / 2), wide, deep, shift))
    m.shell(rings, (0, 0, 0), color, arc=[(front, 360 - front) for _, front in line], sides=20, depth=0.09, square=HEAD_SQUARE)


def bun(m, color):
    """Kok na czubku głowy i podwinięta grzywka. Do włosów z hair()."""
    m.bone("head")
    for x, turn, size in ((-0.29, 24, 0.36), (-0.03, 6, 0.36), (0.26, -20, 0.38)):
        m.ball((size, 0.21, 0.22), (x, 1.85, 0.37 - abs(x) * 0.3), color, sides=8, rings=5, turn=(0, x * 80, turn))
    m.ball((0.46, 0.4, 0.44), (0, 2.09, -0.1), color, sides=10, rings=6, square=0.15)


def cap(m, color):
    """Czapka z daszkiem."""
    m.bone("head")
    m.loft([skull(1.78, 0.07), skull(1.86, 0.085), skull(1.97, 0.1), (2.1, 0.41, 0.36, -0.01), (2.19, 0.26, 0.23, -0.02), (2.22, 0, 0, -0.02)],
           (0, 0, 0), color, sides=16, square=HEAD_SQUARE)
    m.box((0.6, 0.06, 0.32), (0, 1.79, 0.52), color, bevel=0.025, turn=(12, 0, 0), top=(0.92, 0.95))


def mustache(m, color):
    m.bone("head")
    for side in (1, -1):
        m.ball((0.25, 0.11, 0.12), (side * 0.095, 1.34, 0.385), color, sides=8, rings=4, turn=(0, 12 * side, -16 * side))


def apron(m, color, build="slim"):
    """Fartuch z szelkami, zawiązany z tyłu na kokardę."""
    m.chain("y", SKIRT)
    _, wide, deep, shift = torso(build, 0.42, 0.06)
    # Dół kończy się nad kolanem i odstaje do przodu, żeby kolano go nie przebijało.
    m.shell([(0.35, wide + 0.01, deep + 0.05, shift), (0.42, wide, deep + 0.03, shift), torso(build, 0.55, 0.04), torso(build, 0.71, 0.02)], (0, 0, 0), color,
            arc=(-72, 72), sides=10, square=SQUARE)
    m.chain("y", SPINE)
    m.shell([torso(build, y, 0.022) for y in (0.71, 0.88, 1.03)], (0, 0, 0), color, arc=(-36, 36), sides=6, square=SQUARE)
    m.loft([torso(build, 0.67, 0.03), torso(build, 0.685, 0.042), torso(build, 0.735, 0.042), torso(build, 0.75, 0.03)], (0, 0, 0), color,
           sides=14, square=SQUARE)
    for side in (1, -1):
        arc = (20, 33) if side > 0 else (-33, -20)
        m.shell([torso(build, y, 0.02) for y in (1.0, 1.05, 1.17, 1.24)], (0, 0, 0), color, arc=arc, sides=2, square=SQUARE)
    _, _, deep, shift = torso(build, 0.7, 0.05)
    for side in (1, -1):
        m.ball((0.2, 0.14, 0.07), (side * 0.1, 0.64, shift - deep), color, sides=6, rings=4, turn=(0, 0, 18 * side))
        m.box((0.07, 0.2, 0.03), (side * 0.06, 0.5, shift - deep), color, bevel=0, turn=(0, 0, 12 * side))
