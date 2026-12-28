"""Części, z których składa się postacie. Każda funkcja dokłada coś do modelu i sama przywiązuje to do kości.

Wymiary są w skali szkieletu KayKit: postać ma około 2,2 jednostki, a gra zmniejsza ją przez CharacterModel.SCALE.
Stawy: biodra 0,41, kręgosłup 0,60, klatka 0,97, barki (±0,21; 1,11), łokcie ±0,45, nadgarstki ±0,71,
głowa 1,24, uda (±0,17; 0,52), kolana 0,29, kostki 0,15. W pozie wyjściowej ręce są rozłożone na boki.
"""

import math

import kit

# Sylwetki. Przekroje tułowia: (wysokość, promień X, promień Z, przesunięcie Z).
TORSO = {
    "slim": [(0.36, 0.2, 0.16, 0), (0.42, 0.28, 0.23, 0), (0.55, 0.3, 0.25, 0), (0.72, 0.285, 0.235, 0), (0.92, 0.3, 0.24, 0),
             (1.08, 0.29, 0.225, 0), (1.18, 0.21, 0.18, 0), (1.27, 0.13, 0.13, 0)],
    "stout": [(0.34, 0.22, 0.19, 0), (0.4, 0.33, 0.29, 0.01), (0.54, 0.395, 0.355, 0.03), (0.7, 0.385, 0.355, 0.035), (0.88, 0.36, 0.325, 0.03),
              (1.05, 0.325, 0.275, 0.015), (1.17, 0.23, 0.2, 0), (1.27, 0.14, 0.14, 0)],
    "broad": [(0.36, 0.21, 0.18, 0), (0.42, 0.29, 0.25, 0), (0.55, 0.31, 0.265, 0.005), (0.72, 0.315, 0.265, 0.01), (0.9, 0.35, 0.285, 0.015),
              (1.06, 0.34, 0.265, 0.01), (1.18, 0.23, 0.2, 0), (1.27, 0.14, 0.14, 0)],
}
# O ile grubsze są ręce i nogi.
LIMBS = {"slim": 0.0, "stout": 0.02, "broad": 0.02}
SPINE = [(0.5, "hips"), (0.68, "spine"), (0.9, "spine"), (1.04, "chest")]
# Dół koszuli idzie za nogami, żeby udo nie wychodziło przez niego przy chodzeniu i siedzeniu.
HEM = [(0.33, "upperleg.*"), (0.55, "hips")]
# Dół fartucha i spódnicy idzie za nogami, ale tylko częściowo, bo noga idąca do tyłu wciągałaby go w ciało.
SKIRT = [(0.12, "upperleg.*"), (0.52, "hips")]
SQUARE = 0.25

HEAD_SIZE = (0.94, 0.92, 0.84)
HEAD_Y = 1.19
HEAD_SQUARE = 0.32


def between(rings, height, out=0.0):
    """Przekrój bryły na dowolnej wysokości, policzony z jej sąsiednich przekrojów i odsunięty o `out`."""
    for low, high in zip(rings, rings[1:]):
        if height <= high[0]:
            t = max((height - low[0]) / (high[0] - low[0]), 0.0)
            wide, deep, shift = (a + (b - a) * t for a, b in zip(low[1:], high[1:]))
            return height, wide + out, deep + out, shift
    raise ValueError(f"bryła kończy się na {rings[-1][0]}")


def torso(build, height, out=0.0):
    """Przekrój tułowia na dowolnej wysokości, odsunięty o `out` od ciała. Na tym leży ubranie."""
    return between(TORSO[build], height, out)


def skull(height, out=0.0):
    """Przekrój głowy na dowolnej wysokości, odsunięty o `out`. Na tym leżą włosy i czapki."""
    up = min(max((height - HEAD_Y) / HEAD_SIZE[1] * 2.0 - 1.0, -1.0), 1.0)
    power = 1.0 - 0.65 * HEAD_SQUARE
    flat = abs(up) ** (1.0 / power)
    radius = math.sqrt(max(1.0 - flat * flat, 0.0)) ** power
    return height, HEAD_SIZE[0] * 0.5 * radius + out, HEAD_SIZE[2] * 0.5 * radius + out, 0.0


def on_torso(build, out=0.0):
    """Powierzchnia tułowia dla spot() i stud()."""
    return lambda height: torso(build, height, out), SQUARE


def on_skull(out=0.0):
    """Powierzchnia głowy dla spot() i stud()."""
    return lambda height: skull(height, out), HEAD_SQUARE


def spot(surface, height, angle):
    """Punkt na ubraniu albo głowie i obrót, przy którym klocek leży na nich płasko. Kąt 0 to przód, 90 prawa strona."""
    ring, square = surface

    def at(y, degrees):
        _, wide, deep, shift = ring(y)
        x, z = math.sin(math.radians(degrees)), math.cos(math.radians(degrees))
        power = 1.0 - 0.65 * square
        return (math.copysign(abs(x) ** power, x) * wide, y, math.copysign(abs(z) ** power, z) * deep + shift)

    along = [a - b for a, b in zip(at(height, angle + 1), at(height, angle - 1))]
    up = [a - b for a, b in zip(at(height + 0.01, angle), at(height - 0.01, angle))]
    out = (along[1] * up[2] - along[2] * up[1], along[2] * up[0] - along[0] * up[2], along[0] * up[1] - along[1] * up[0])
    lean = math.degrees(math.atan2(out[1], math.hypot(out[0], out[2])))
    return at(height, angle), (-lean, math.degrees(math.atan2(out[0], out[2])), 0)


def stud(m, surface, height, angle, size, color, sides=8, square=0.0):
    """Płaska wypukłość leżąca na ubraniu albo głowie: guzik, kropka, łata. `size` to szerokość, wysokość i grubość."""
    point, turn = spot(surface, height, angle)
    wide, deep, thick = size[0] / 2, size[1] / 2, size[2] / 2
    m.loft([(-thick, wide, deep, 0), (thick * 0.4, wide, deep, 0), (thick, wide * 0.75, deep * 0.75, 0)], point, color, sides=sides,
           turn=(90 + turn[0], turn[1], 0), square=square)


def body(m, top, legs, shoes, skin="skin", build="slim", sleeves=None, footwear="shoes", gloves=None):
    """Tułów z rękawami, spodnie, buty i dłonie. `sleeves` to osobny kolor rękawów, na przykład kurtki włożonej na koszulę.
    `shoes` to jeden kolor albo para (lewy, prawy).

    `footwear`: "shoes" to półbuty, "boots" gumowce z cholewą, "slippers" kapcie z pomponem, a "sandals" sandały
    na białych skarpetach.
    """
    m.chain("y", HEM + SPINE[1:])
    m.loft(TORSO[build], (0, 0, 0), top, sides=14, square=SQUARE)
    pair = (shoes, shoes) if isinstance(shoes, str) else shoes
    for side, name, shoe in ((1, "l", pair[0]), (-1, "r", pair[1])):
        _arm(m, side, name, sleeves or top, gloves or skin, LIMBS[build])
        _leg(m, side, name, legs, shoe, LIMBS[build], footwear)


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


def _leg(m, side, name, legs, shoes, thick, footwear):
    m.chain("y", [(0.23, f"lowerleg.{name}"), (0.36, f"upperleg.{name}")])
    # Nogawka jest szersza od pięty, żeby but nie wychodził z niej tyłem.
    m.lathe([(0.132 + thick, 0.1), (0.13 + thick, 0.2), (0.126 + thick, 0.3), (0.13 + thick, 0.4), (0.13 + thick, 0.52), (0.06, 0.6)],
            (side * 0.171, 0, 0), legs, sides=10)
    m.chain("z", [(0.07, f"foot.{name}"), (0.13, f"toes.{name}")])
    foot = "white" if footwear == "sandals" else shoes
    m.ball((0.24 + thick, 0.19, 0.4), (side * 0.171, 0.0, 0.08), foot, sides=8, rings=5, square=0.45)
    if footwear == "boots":
        m.bone(f"lowerleg.{name}")
        m.lathe([(0.12, 0.06), (0.158 + thick, 0.12), (0.16 + thick, 0.25), (0.18 + thick, 0.255), (0.18 + thick, 0.295), (0.14 + thick, 0.3)],
                (side * 0.171, 0, 0), shoes, sides=10)
    elif footwear == "sandals":
        m.loft([(0, 0.13 + thick / 2, 0.215, 0), (0.05, 0.135 + thick / 2, 0.22, 0)], (side * 0.171, 0, 0.08), shoes, sides=10, square=0.45)
        for z, high in ((0.17, 0.165), (0.03, 0.2)):
            m.tube([(side * 0.171 + x, y, z) for x, y in ((-0.125 - thick / 2, 0.04), (-0.095, high - 0.03), (0, high), (0.095, high - 0.03), (0.125 + thick / 2, 0.04))],
                   0.026, shoes, sides=4)
    elif footwear == "slippers":
        m.bone(f"foot.{name}")
        m.ball((0.13, 0.11, 0.12), (side * 0.171, 0.15, 0.17), "white", sides=6, rings=4)


def head(m, skin="skin", blush="skin_red", eyes="black", brows="hair_brown", mood=5, look="open", nose=(0.15, 0.13, 0.14), lift=(0, 0), ears=True, nose_color=None):
    """Głowa z twarzą. Włosy, czapki i zarost nakłada się na nią osobno.

    `mood` to nachylenie brwi: dodatnie jest stanowcze, ujemne smutne, a `lift` podnosi osobno lewą i prawą brew.
    `look` to oczy: "open", "sleepy" (ciężkie powieki) albo "happy" (przymknięte z radości).
    """
    m.bone("head")
    m.ball(HEAD_SIZE, (0, HEAD_Y, 0.0), skin, sides=16, rings=10, square=HEAD_SQUARE)
    for side, up in zip((1, -1), lift):
        if ears:
            m.ball((0.1, 0.22, 0.17), (side * 0.475, 1.5, -0.02), skin, sides=6, rings=4)
        if look == "happy":
            m.tube([(side * (0.18 + x), 1.6 + y, 0.425 - abs(0.18 + x) * 0.06) for x, y in ((-0.075, 0), (-0.045, 0.045), (0, 0.062), (0.045, 0.045), (0.075, 0))],
                   [0.016, 0.024, 0.026, 0.024, 0.016], eyes, sides=6)
        else:
            m.ball((0.1, 0.17, 0.06), (side * 0.18, 1.545, 0.385), eyes, sides=8, rings=5)
        if look == "sleepy":
            m.ball((0.145, 0.105, 0.1), (side * 0.18, 1.625, 0.39), "skin_shade", sides=8, rings=5, turn=(0, 0, -7 * side), square=0.5)
        m.ball((0.14, 0.09, 0.05), (side * 0.27, 1.41, 0.34), blush, sides=8, rings=4, turn=(0, 32 * side, 0))
        m.box((0.17, 0.05, 0.06), (side * 0.18, 1.755 + up, 0.375), brows, bevel=0.015, turn=(0, 14 * side, mood * side))
    m.ball(nose, (0, 1.44, 0.4 + (nose[2] - 0.14) * 0.35), nose_color or skin, sides=8, rings=5)


def smile(m, color="skin_red", width=0.2):
    """Uśmiech z trzech kawałków. Kąciki idą do góry."""
    m.bone("head")
    m.ball((width * 0.62, 0.05, 0.05), (0, 1.325, 0.383), color, sides=6, rings=4)
    for side in (1, -1):
        m.ball((width * 0.45, 0.045, 0.05), (side * width * 0.4, 1.34, 0.372), color, sides=6, rings=4, turn=(0, 14 * side, 32 * side))


def hair(m, color, bottom=1.3, hat=False):
    """Włosy zaczesane do tyłu, z uszami na wierzchu. `bottom` to wysokość, na której kończą się na karku.
    Z `hat` nie ma czubka, który wystawałby z czapki.
    """
    m.bone("head")
    # Wysokość i kąt od środka twarzy, od którego zaczynają się włosy. Zero to zamknięty czubek głowy.
    line = [(bottom, 108), ((bottom + 1.6) / 2, 106), (1.6, 102), (1.7, 82), (1.78, 58), (1.86, 34), (1.92, 0), (1.98, 0), (2.04, 0), (2.09, 0), (2.108, 0)]
    if hat:
        line = [(height, max(front, 82)) for height, front in line[:6]]
    middle = HEAD_Y + HEAD_SIZE[1] / 2
    rings = []
    for height, _ in line:
        _, wide, deep, shift = skull(height, 0.045)
        rings.append((height + 0.05 * max(height - middle, 0.0) / (HEAD_SIZE[1] / 2), wide, deep, shift))
    if not hat:
        rings.append((rings[-1][0] + 0.01, 0.001, 0.001, 0))
        line.append(line[-1])
    m.shell(rings, (0, 0, 0), color, arc=[(front, 360 - front) for _, front in line], sides=20, depth=0.09, square=HEAD_SQUARE)


def bun(m, color):
    """Kok na czubku głowy i podwinięta grzywka. Do włosów z hair()."""
    m.bone("head")
    for x, turn, size in ((-0.29, 24, 0.36), (-0.03, 6, 0.36), (0.26, -20, 0.38)):
        m.ball((size, 0.21, 0.22), (x, 1.85, 0.37 - abs(x) * 0.3), color, sides=8, rings=5, turn=(0, x * 80, turn))
    m.ball((0.46, 0.4, 0.44), (0, 2.09, -0.1), color, sides=10, rings=6, square=0.15)


def mullet(m, color):
    """Krótko z przodu, długo z tyłu. Do włosów z hair()."""
    m.bone("head")
    m.shell([(1.0, 0.36, 0.42, -0.05), (1.12, 0.39, 0.42, -0.03), (1.26, 0.42, 0.42, -0.01), skull(1.42, 0.06), skull(1.6, 0.03)], (0, 0, 0), color,
            arc=[(128, 232), (120, 240), (112, 248), (110, 250), (110, 250)], sides=10, depth=0.09, square=HEAD_SQUARE)
    for angle in (142, 161, 180, 199, 218):
        x, z = math.sin(math.radians(angle)), math.cos(math.radians(angle))
        m.ball((0.17, 0.26, 0.12), (x * 0.45, 0.87 + abs(x) * 0.05, z * 0.4 - 0.05), color, sides=6, rings=4, turn=(10, angle - 180, 0))
    for x, y, turn in ((-0.25, 1.75, 46), (-0.09, 1.76, 26), (0.1, 1.76, 34)):
        m.ball((0.2, 0.28, 0.14), (x + 0.06, y, 0.415 - abs(x) * 0.2), color, sides=7, rings=5, turn=(-14, x * 60, turn))


def low_bun(m, color):
    """Kok z tyłu głowy. Do włosów z hair()."""
    m.bone("head")
    m.ball((0.5, 0.46, 0.4), (0, 1.86, -0.46), color, sides=10, rings=7, square=0.15)


def curlers(m, color, hair_color):
    """Trzy wałki do włosów nad czołem, z nawiniętymi pasmami."""
    m.bone("head")
    for x, y, z, tilt in ((-0.29, 2.01, 0.29, 24), (0, 2.09, 0.32, 0), (0.29, 2.01, 0.29, -24)):
        rad = math.radians(tilt)
        along = (math.cos(rad), math.sin(rad))
        for size, half, tint in ((0.1, 0.13, color), (0.118, 0.07, hair_color)):
            m.rod((x - along[0] * half, y - along[1] * half, z), (x + along[0] * half, y + along[1] * half, z), size, tint, sides=8)


def comb_over(m, color):
    """Łysina z wieńcem włosów i zaczeską, która ma ją zasłonić."""
    m.bone("head")
    line = [(1.32, 112), (1.45, 108), (1.6, 102), (1.7, 90), (1.8, 84), (1.87, 88)]
    m.shell([skull(height, 0.05 if height < 1.85 else 0.02) for height, _ in line], (0, 0, 0), color, arc=[(front, 360 - front) for _, front in line],
            sides=16, depth=0.09, square=HEAD_SQUARE)
    middle = HEAD_Y + HEAD_SIZE[1] / 2
    for z, end in ((0.2, 42), (0.07, 58), (-0.07, 50), (-0.21, 60)):
        points = []
        for angle in (-80, -60, -40, -15, 12, 34, end):
            # Pasmo idzie po łuku nad głową, od ucha do ucha.
            height = middle + math.cos(math.radians(angle)) ** 0.79 * HEAD_SIZE[1] / 2 * (1.0 - z * z * 0.9)
            wide = abs(math.sin(math.radians(angle))) ** 0.79 * HEAD_SIZE[0] / 2 * (1.0 - z * z * 0.6)
            points.append((math.copysign(wide, angle), height, z - 0.03 * math.sin(math.radians(angle))))
        m.tube(points, [0.03, 0.05, 0.052, 0.048, 0.042, 0.034, 0.012], color, sides=6)


def headscarf(m, color, dots=None, hair_color=None):
    """Chustka zawiązana pod brodą, z rogiem na plecach. Głowę pod nią rób bez uszu: head(ears=False)."""
    m.bone("head")
    line = [(1.21, 34), (1.28, 47), (1.4, 58), (1.55, 62), (1.7, 58), (1.81, 47), (1.89, 30), (1.94, 0), (2.02, 0), (2.09, 0), (2.108, 0)]
    out = 0.065
    middle = HEAD_Y + HEAD_SIZE[1] / 2
    rings = [(height + 0.06 * max(height - middle, 0.0) / (HEAD_SIZE[1] / 2), *skull(height, out)[1:]) for height, _ in line]
    m.shell(rings + [(rings[-1][0] + 0.012, 0.001, 0.001, 0)], (0, 0, 0), color, arc=[(front, 360 - front) for _, front in line + line[-1:]], sides=18, depth=0.1, square=HEAD_SQUARE)
    if hair_color:
        for side in (1, -1):
            m.ball((0.36, 0.15, 0.15), (side * 0.14, 1.79, 0.33), hair_color, sides=8, rings=5, turn=(0, 14 * side, -20 * side))
    # Róg chustki leży na karku.
    m.shell([(0.98, 0.3, 0.33, -0.02), (1.1, 0.33, 0.34, -0.02), (1.24, 0.38, 0.37, 0), (1.36, 0.45, 0.42, 0)], (0, 0, 0), color,
            arc=[(178, 182), (155, 205), (130, 230), (112, 248)], sides=8, depth=0.06, square=HEAD_SQUARE)
    for side in (1, -1):
        m.ball((0.24, 0.12, 0.1), (side * 0.1, 1.17, 0.33), color, sides=8, rings=4, turn=(0, 10 * side, 16 * side))
        m.box((0.1, 0.2, 0.035), (side * 0.085, 1.0, 0.345), color, bevel=0, turn=(-6, 0, 20 * side), top=(0.55, 1))
    m.ball((0.12, 0.12, 0.13), (0, 1.17, 0.34), color, sides=6, rings=4)
    if dots:
        surface = (lambda height: between(rings, height)), HEAD_SQUARE
        for height, angles in ((1.42, range(80, 281, 40)), (1.62, range(100, 261, 40)), (1.84, range(80, 281, 40)), (2.03, (-30, 30, 100, 180, 260))):
            for angle in angles:
                stud(m, surface, height, angle, (0.095, 0.095, 0.03), dots, sides=7)


def cap(m, color, front=None):
    """Czapka z daszkiem. `front` to kolor wypukłego przodu, jak w czapkach z reklamą."""
    m.bone("head")
    m.loft([skull(1.78, 0.07), skull(1.86, 0.085), skull(1.97, 0.1), (2.1, 0.41, 0.36, -0.01), (2.19, 0.26, 0.23, -0.02), (2.22, 0, 0, -0.02)],
           (0, 0, 0), color, sides=16, square=HEAD_SQUARE)
    m.ball((0.68, 0.08, 0.62), (0, 1.8, 0.45), color, sides=12, rings=4, turn=(12, 0, 0), square=0.45)
    m.cylinder(0.045, 0.03, (0, 2.205, -0.02), color, top=0.03, sides=6, bevel=0)
    if front:
        m.shell([skull(1.79, 0.09), skull(1.86, 0.105), skull(1.97, 0.12), (2.1, 0.43, 0.385, -0.01), (2.15, 0.34, 0.31, -0.015)], (0, 0, 0), front, arc=[(-48, 48), (-46, 46), (-42, 42), (-36, 36), (-30, 30)],
                sides=6, square=HEAD_SQUARE)


def flat_cap(m, color):
    """Kaszkiet z daszkiem, wyższy z tyłu. Włosy pod nim rób z hair(hat=True)."""
    m.bone("head")
    m.loft([skull(1.81, 0.06), skull(1.86, 0.075), (1.95, 0.535, 0.5, -0.01), (2.03, 0.525, 0.48, -0.03), (2.12, 0.43, 0.38, -0.09), (2.18, 0.26, 0.22, -0.14), (2.195, 0, 0, -0.14)],
           (0, 0, 0), color, sides=16, square=HEAD_SQUARE)
    m.ball((0.74, 0.1, 0.56), (0, 1.81, 0.42), color, sides=12, rings=4, turn=(12, 0, 0), square=0.35)
    m.cylinder(0.05, 0.03, (0, 2.185, -0.14), color, top=0.035, sides=6, bevel=0)


def ushanka(m, cloth, fur):
    """Uszanka z nausznikami, których nikt nie zawiązał, więc sterczą na boki. Włosy pod nią rób z hair(hat=True)."""
    m.bone("head")
    m.loft([skull(1.84, 0.08), (1.95, 0.52, 0.48, -0.01), (2.12, 0.5, 0.46, -0.02), (2.21, 0.38, 0.35, -0.03), (2.25, 0, 0, -0.03)], (0, 0, 0), cloth,
           sides=14, square=HEAD_SQUARE)
    m.shell([skull(1.73, 0.05), skull(1.76, 0.12), skull(1.9, 0.14), (2.0, 0.55, 0.52, 0)], (0, 0, 0), fur, arc=(96, 264), sides=10, depth=0.09, square=HEAD_SQUARE)
    m.ball((0.82, 0.34, 0.2), (0, 1.83, 0.42), fur, sides=9, rings=5, turn=(-10, 0, 0), wobble=0.04, square=0.35)
    for side in (1, -1):
        m.ball((0.2, 0.52, 0.42), (side * 0.52, 1.93, -0.02), fur, sides=8, rings=5, turn=(0, 0, side * -112), wobble=0.05, square=0.3)
        m.tube([(side * 0.92, 1.72, 0), (side * 0.97, 1.6, 0.03), (side * 0.94, 1.47, 0.02)], [0.018, 0.018, 0.026], cloth, sides=4)


def fedora(m, color, band):
    """Pogięty kapelusz z rondem. Włosy pod nim rób z hair(hat=True)."""
    m.bone("head")
    m.loft([(-0.02, 0.5, 0.46, 0), (-0.035, 0.76, 0.72, 0), (0.0, 0.78, 0.74, 0), (0.035, 0.52, 0.48, 0)], (0, 1.86, 0), color, sides=18, turn=(-6, 0, -5), square=0.1)
    m.loft([(0, 0.51, 0.47, 0), (0.1, 0.5, 0.46, 0)], (0, 1.87, 0), band, sides=16, turn=(-6, 0, -5), square=0.2)
    m.loft([(0.09, 0.485, 0.445, 0), (0.3, 0.43, 0.38, -0.02), (0.39, 0.33, 0.3, -0.04), (0.35, 0.18, 0.2, -0.04), (0.33, 0, 0, -0.04)], (0, 1.87, 0), color,
           sides=14, turn=(-6, 0, -5), square=0.2)


def peaked_cap(m, color, band, visor="black", badge="gold"):
    """Czapka od munduru: otok, szerokie denko zadarte z przodu i lakierowany daszek. Włosy pod nią rób z hair(hat=True)."""
    m.bone("head")
    m.loft([skull(1.79, 0.06), skull(1.83, 0.08), (1.95, 0.52, 0.48, 0), (2.02, 0.5, 0.47, 0), (2.03, 0.4, 0.4, 0)], (0, 0, 0), band, sides=16, square=HEAD_SQUARE)
    m.loft([(0, 0.52, 0.48, 0), (0.12, 0.65, 0.62, 0), (0.17, 0.655, 0.625, 0), (0.22, 0.56, 0.53, 0), (0.24, 0, 0, 0)], (0, 1.93, 0), color,
           sides=16, turn=(-9, 0, 0), square=0.15)
    m.ball((0.72, 0.09, 0.5), (0, 1.8, 0.42), visor, sides=12, rings=4, turn=(20, 0, 0), square=0.3)
    m.loft([(-0.025, 0.075, 0.09, 0), (0.01, 0.075, 0.09, 0), (0.025, 0.05, 0.06, 0)], (0, 2.055, 0.555), badge, sides=8, turn=(118, 0, 0))


def beanie(m, color, cuff=None):
    """Wełniana czapka z wywiniętym brzegiem, zsunięta na tył głowy. Włosy pod nią rób z hair(hat=True)."""
    m.bone("head")
    m.loft([skull(1.9, 0.05), (2.02, 0.5, 0.46, -0.01), (2.14, 0.42, 0.39, -0.05), (2.25, 0.27, 0.26, -0.11), (2.3, 0.12, 0.12, -0.15), (2.31, 0, 0, -0.15)],
           (0, 0, 0), color, sides=16, square=HEAD_SQUARE)
    m.loft([skull(1.81, 0.05), skull(1.82, 0.1), skull(1.89, 0.13), skull(1.96, 0.13), skull(1.98, 0.06)], (0, 0, 0), cuff or color, sides=16, square=HEAD_SQUARE)


def biretta(m, color, pompom):
    """Biret: sztywna czapka z trzema grzbietami i pomponem."""
    m.bone("head")
    m.loft([skull(1.84, 0.055), (1.95, 0.5, 0.45, 0), (2.17, 0.53, 0.48, 0), (2.18, 0.5, 0.45, 0)], (0, 0, 0), color, sides=16, square=0.6)
    for turn in (0, 60, -60):
        m.loft([(0, 0.06, 0.44, 0), (0.09, 0.045, 0.38, 0), (0.13, 0.02, 0.12, 0)], (0, 2.15, 0), color, sides=8, turn=(0, turn + 90, 0), square=0.4)
    m.ball((0.2, 0.17, 0.2), (0, 2.25, 0), pompom, sides=8, rings=5)


def beard(m, color):
    """Gęsta, rozczochrana broda od ucha do ucha, z wąsami. Usta giną w środku."""
    m.bone("head")
    for side in (1, -1):
        line = [(1.17, 0, 112), (1.24, 0, 112), (1.33, 24, 112), (1.42, 44, 104), (1.52, 60, 86), (1.62, 70, 86), (1.76, 76, 90)]
        m.shell([skull(max(height, 1.21), 0.055 if height < 1.6 else 0.03) for height, _, _ in line], (0, 0, 0), color,
                arc=[(near, far) if side > 0 else (-far, -near) for _, near, far in line], sides=8, depth=0.09, square=HEAD_SQUARE)
    for x, y, z, size, lean in ((0, 0.98, 0.3, 0.36, 0), (0.2, 1.03, 0.27, 0.32, 20), (-0.2, 1.03, 0.27, 0.32, -20), (0.35, 1.11, 0.17, 0.28, 34), (-0.35, 1.11, 0.17, 0.28, -34)):
        m.ball((size * 0.9, size, 0.26), (x, y, z), color, sides=7, rings=5, turn=(-10, 0, lean), wobble=0.06)
    for side in (1, -1):
        m.ball((0.3, 0.14, 0.15), (side * 0.12, 1.335, 0.38), color, sides=8, rings=4, turn=(0, 14 * side, -20 * side))


def glasses(m, color, radius=0.135, lenses=None):
    """Okrągłe okulary w grubej oprawce. Z kolorem `lenses` są przeciwsłoneczne."""
    m.bone("head")
    for side in (1, -1):
        points = []
        for i in range(12):
            angle = i / 12 * math.tau
            x = 0.185 + math.cos(angle) * radius
            points.append((side * x, 1.63 + math.sin(angle) * radius, 0.475 - x * x * 0.45))
        m.tube(points, 0.02, color, sides=5, closed=True)
        if lenses:
            m.loft([(-0.01, radius, radius, 0), (0.012, radius * 0.95, radius * 0.95, 0)], (side * 0.185, 1.63, 0.46), lenses, sides=12, turn=(90, 9.5 * side, 0))
        end = 0.185 + radius
        m.tube([(side * end, 1.65, 0.475 - end * end * 0.45), (side * 0.47, 1.66, 0.24), (side * 0.5, 1.64, 0.0)], 0.018, color, sides=5)
    m.tube([(-0.055, 1.65, 0.472), (0, 1.665, 0.48), (0.055, 1.65, 0.472)], 0.018, color, sides=5)


def mustache(m, color):
    m.bone("head")
    for side in (1, -1):
        m.ball((0.25, 0.11, 0.12), (side * 0.095, 1.34, 0.385), color, sides=8, rings=4, turn=(0, 12 * side, -16 * side))


def big_mustache(m, color):
    """Sumiasty wąs z podkręconymi końcami."""
    m.bone("head")
    for side in (1, -1):
        m.tube([(side * x, y, z) for x, y, z in ((0.0, 1.405, 0.42), (0.07, 1.4, 0.435), (0.16, 1.36, 0.42), (0.25, 1.33, 0.385), (0.33, 1.355, 0.345), (0.36, 1.41, 0.33))],
               [0.045, 0.07, 0.075, 0.055, 0.03, 0.0], color, sides=8)


def stubble(m, color):
    """Kilkudniowy zarost: rzadkie kropki na brodzie i policzkach."""
    m.bone("head")
    for height, angles in ((1.38, (-50, -34, 34, 50)), (1.32, (-56, -42, 42, 56)), (1.265, (-48, -30, -12, 6, 24, 42))):
        for angle in angles:
            stud(m, on_skull(0.002), height, angle, (0.026, 0.026, 0.014), color, sides=4)


def stripes(m, color, build="slim", sleeves=True, legs=True):
    """Lampasy dresu: wzdłuż rękawów i nogawek, na zewnątrz."""
    thick = LIMBS[build]
    for side, name in ((1, "l"), (-1, "r")):
        if sleeves:
            m.bone(f"upperarm.{name}")
            m.box((0.25, 0.03, 0.07), (side * 0.33, 1.235 + thick, 0), color, bevel=0)
            m.bone(f"lowerarm.{name}")
            m.box((0.17, 0.03, 0.07), (side * 0.55, 1.22 + thick, 0), color, bevel=0)
        if legs:
            m.chain("y", [(0.23, f"lowerleg.{name}"), (0.36, f"upperleg.{name}")])
            m.box((0.03, 0.34, 0.075), (side * (0.29 + thick), 0.12, 0), color, bevel=0)


def padded(m, color, build="stout", buttons=None, open_to=1.0):
    """Waciak: pikowana kurtka z grubych wałków. Kolor rękawów podaj w body(sleeves=...), a wałki na nich są tutaj."""
    m.chain("y", HEM + SPINE[1:])
    edges = (0.34, 0.52, 0.7, 0.87, 1.03, 1.19)
    for low, high in zip(edges, edges[1:]):
        middle, gap = (low + high) / 2, 18 if low >= open_to else 1
        m.shell([torso(build, y, out) for y, out in ((max(low, TORSO[build][0][0]), 0.03), (low + 0.05, 0.066), (high - 0.05, 0.066), (high, 0.03))],
                (0, 0, 0), color, arc=(gap, 360 - gap), sides=12, depth=0.05, square=SQUARE)
        if buttons and low < open_to:
            stud(m, on_torso(build, 0.07), middle, 7, (0.07, 0.07, 0.035), buttons, sides=5)
    for side, name in ((1, "l"), (-1, "r")):
        for at, bone in ((0.27, "upperarm"), (0.48, "lowerarm")):
            m.bone(f"{bone}.{name}")
            thick = LIMBS[build]
            m.lathe([(0.12 + thick, 0), (0.158 + thick, 0.035), (0.158 + thick, 0.09), (0.12 + thick, 0.125)], (side * at, 1.107, 0), color, sides=8, turn=(0, 0, -90 * side))


def scarf(m, color, build="slim"):
    """Szalik okręcony wokół szyi, z jednym końcem na piersi."""
    m.bone("chest")
    m.loft([torso(build, 1.08, 0.05), torso(build, 1.1, 0.1), torso(build, 1.17, 0.13), torso(build, 1.24, 0.1), torso(build, 1.26, 0.03)], (0, 0, 0), color,
           sides=10, square=SQUARE)
    m.shell([torso(build, y, out) for y, out in ((0.78, 0.1), (0.95, 0.105), (1.12, 0.125))], (0, 0, 0), color, arc=(16, 40), sides=2, square=SQUARE)


def skirt(m, color, build="slim", bottom=0.2, flare=0.1, follow=SKIRT, split=kit.SPLIT):
    """Spódnica do połowy łydki albo dół sutanny. Dół idzie za nogami, a `follow` i `split` mówią, jak bardzo
    i jak szeroko (patrz kit.Model.chain).

    Zwraca powierzchnię dla spot() i stud(), żeby dało się przypiąć guziki.
    """
    m.chain("y", follow, split=split)
    _, wide, deep, shift = torso(build, 0.44, 0.04)
    rings = [(bottom, wide + flare, deep + flare, shift * 0.5), (bottom + 0.04, wide + flare + 0.01, deep + flare + 0.01, shift * 0.5),
            (0.44, wide, deep, shift), torso(build, 0.56, 0.028), torso(build, 0.7, 0.022), torso(build, 0.74, 0.005)]
    m.loft(rings, (0, 0, 0), color, sides=16, square=SQUARE)
    return (lambda height: between(rings, height)), SQUARE


def jacket(m, color, build="slim", bottom=0.36, lapels=None, buttons=None, open_to=0.86, out=0.035, gap=0):
    """Marynarka, sweter albo kurtka rozpięta pod szyją. Rękawy robi body(sleeves=...), a koszulę pod spodem body(top=...).

    `lapels` to kolor klap, `buttons` kolor guzików, a `open_to` wysokość, do której sięga dekolt.
    `gap` rozchyla kurtkę z przodu o tyle stopni na każdą stronę. Na spódnicę daj większe `out` i `bottom`, żeby jej nie przecinała.
    """
    m.chain("y", HEM + SPINE[1:])
    # Te same wysokości, co w tułowiu, bo inaczej koszula wychodziłaby spod kurtki przy siadaniu.
    line = [(bottom, 2)] + [(height, 0.5) for height, *_ in TORSO[build] if bottom + 0.03 < height < 0.68] + [(0.7, 0.5), (open_to, 1), ((open_to + 1.14) / 2, 14), (1.14, 27), (1.23, 38)]
    m.shell([torso(build, height, out) for height, _ in line], (0, 0, 0), color,
            arc=[(max(front, gap), 360 - max(front, gap)) for _, front in line], sides=22, depth=0.05, square=SQUARE)
    if lapels:
        for side in (1, -1):
            edge = [(open_to - 0.03, 1, 6), ((open_to + 1.14) / 2, 13, 38), (1.1, 23, 50), (1.13, 25, 40), (1.22, 36, 62)]
            m.shell([torso(build, height, out + 0.018) for height, _, _ in edge], (0, 0, 0), lapels,
                    arc=[(near, far) if side > 0 else (-far, -near) for _, near, far in edge], sides=5, depth=0.03, square=SQUARE)
    if buttons:
        for height in (bottom + 0.13, (bottom + open_to) / 2 + 0.03, open_to - 0.07):
            stud(m, on_torso(build, out + 0.008), height, 5, (0.065, 0.065, 0.035), buttons)


def tie(m, color, build="slim", bottom=0.72):
    """Krawat na koszuli."""
    m.chain("y", SPINE)
    line = [(bottom, 0.5), (bottom + 0.07, 10), (1.06, 6), (1.09, 7), (1.16, 12)]
    m.shell([torso(build, height, 0.03 + (0.02 if height > 1.08 else 0)) for height, _ in line], (0, 0, 0), color,
            arc=[(-half, half) for _, half in line], sides=4, depth=0.04, square=SQUARE)


def _strap(m, color, build, side, back=False, out=0.02):
    """Szelka od piersi do karku, z przodu albo z tyłu."""
    near, far = (147, 160) if back else (20, 33)
    m.shell([torso(build, y, out) for y in (1.0, 1.05, 1.17, 1.24)], (0, 0, 0), color, arc=(near, far) if side > 0 else (-far, -near), sides=2, square=SQUARE)


def dungarees(m, color, build="slim", straps=(True, True), pocket=None):
    """Ogrodniczki: wysokie spodnie z karczkiem na szelkach. `straps` mówi, które szelki są całe (lewa, prawa)."""
    m.chain("y", HEM + SPINE[1:])
    m.loft([torso(build, y, out) for y, out in ((0.36, 0.02), (0.42, 0.022), (0.55, 0.022), (0.71, 0.022), (0.76, 0.022), (0.77, 0.005))], (0, 0, 0), color,
           sides=14, square=SQUARE)
    for start, end in ((-46, 46), (138, 222)):
        m.shell([torso(build, y, 0.026) for y in (0.74, 0.88, 1.02)], (0, 0, 0), color, arc=(start, end), sides=6, square=SQUARE)
    for side, whole in zip((1, -1), straps):
        _strap(m, color, build, side, back=True, out=0.024)
        if whole:
            _strap(m, color, build, side, out=0.024)
            stud(m, on_torso(build, 0.035), 0.97, 27 * side, (0.065, 0.065, 0.03), "gold")
    if pocket:
        m.shell([torso(build, y, 0.042) for y in (0.8, 0.93)], (0, 0, 0), pocket, arc=(-24, 24), sides=4, square=SQUARE)


def belt(m, color, build="slim", height=0.71, width=0.09, out=0.045, buckle=None):
    """Pas z klamrą."""
    m.chain("y", SPINE)
    low, high = height - width / 2, height + width / 2
    m.loft([torso(build, low - 0.005, out - 0.03), torso(build, low, out), torso(build, high, out), torso(build, high + 0.005, out - 0.03)], (0, 0, 0), color,
           sides=16, square=SQUARE)
    if buckle:
        stud(m, on_torso(build, out + 0.008), height, 0, (0.13, width * 1.25, 0.035), buckle, square=0.7)


def cross_belt(m, color, build="slim", out=0.045):
    """Pas przez ramię, od prawego barku do lewego biodra. Do belt()."""
    m.chain("y", SPINE)
    for way in (1, -1):
        middle = 0 if way > 0 else 180
        m.tube([spot(on_torso(build, out), height, middle + way * angle)[0] for height, angle in ((1.23, -40), (1.12, -28), (0.98, -10), (0.85, 10), (0.73, 30))],
               0.034, color, sides=6)


def rope_belt(m, color="straw", build="slim", height=0.7, out=0.045):
    """Sznurek zamiast paska, zawiązany z przodu na supeł."""
    m.chain("y", SPINE)
    surface = on_torso(build, out)
    m.tube([spot(surface, height, i * 22.5)[0] for i in range(16)], 0.028, color, sides=6, closed=True)
    x, y, z = spot(surface, height, 12)[0]
    m.ball((0.1, 0.09, 0.09), (x, y - 0.045, z + 0.01), color, sides=6, rings=4)
    for side in (1, -1):
        m.tube([(x, y, z + 0.02), (x + side * 0.05, y - 0.1, z + 0.045), (x + side * 0.06, y - 0.2, z + 0.03)], [0.022, 0.022, 0.026], color, sides=5)


def apron(m, color, build="slim", out=0.0, trim=None):
    """Fartuch z szelkami, zawiązany z tyłu na kokardę. `out` odsuwa go od ciała, gdy leży na spódnicy albo swetrze.
    `trim` to kolor lamówki u dołu.
    """
    m.chain("y", SKIRT)
    _, wide, deep, shift = torso(build, 0.42, 0.06 + out)
    # Dół kończy się nad kolanem i odstaje do przodu, żeby kolano go nie przebijało.
    m.shell([(0.35, wide + 0.01, deep + 0.05, shift), (0.42, wide, deep + 0.03, shift), torso(build, 0.55, 0.04 + out), torso(build, 0.71, 0.02 + out)], (0, 0, 0), color,
            arc=(-72, 72), sides=10, square=SQUARE)
    if trim:
        m.shell([(0.345, wide + 0.018, deep + 0.058, shift), (0.4, wide + 0.011, deep + 0.044, shift)], (0, 0, 0), trim, arc=(-72, 72), sides=10, square=SQUARE)
    m.chain("y", SPINE)
    m.shell([torso(build, y, 0.022 + out) for y in (0.71, 0.88, 1.03)], (0, 0, 0), color, arc=(-36, 36), sides=6, square=SQUARE)
    m.loft([torso(build, 0.67, 0.03 + out), torso(build, 0.685, 0.042 + out), torso(build, 0.735, 0.042 + out), torso(build, 0.75, 0.03 + out)], (0, 0, 0), color,
           sides=14, square=SQUARE)
    for side in (1, -1):
        _strap(m, color, build, side, out=0.02 + out)
    _, _, deep, shift = torso(build, 0.7, 0.05 + out)
    for side in (1, -1):
        m.ball((0.2, 0.14, 0.07), (side * 0.1, 0.64, shift - deep), color, sides=6, rings=4, turn=(0, 0, 18 * side))
        m.box((0.07, 0.2, 0.03), (side * 0.06, 0.5, shift - deep), color, bevel=0, turn=(0, 0, 12 * side))


def football_kit(m, shorts, socks, trim, number, build="slim"):
    """Strój piłkarza na body(legs="skin", sleeves=...): spodenki, getry, ściągacze i numer na plecach.

    `number` to lista kresek (x, y, szerokość, wysokość, obrót) wokół środka pleców.
    """
    thick = LIMBS[build]
    for side, name in ((1, "l"), (-1, "r")):
        m.chain("y", [(0.23, f"lowerleg.{name}"), (0.36, f"upperleg.{name}")])
        m.lathe([(0.15 + thick, 0.29), (0.172 + thick, 0.295), (0.165 + thick, 0.42), (0.15 + thick, 0.55)], (side * 0.171, 0, 0), shorts, sides=10)
        m.lathe([(0.135 + thick, 0.08), (0.15 + thick, 0.1), (0.148 + thick, 0.2), (0.13 + thick, 0.205)], (side * 0.171, 0, 0), socks, sides=10)
        m.lathe([(0.13 + thick, 0.185), (0.158 + thick, 0.187), (0.158 + thick, 0.215), (0.13 + thick, 0.217)], (side * 0.171, 0, 0), trim, sides=10)
        m.bone(f"lowerarm.{name}")
        m.cylinder(0.148 + thick, 0.05, (side * 0.62, 1.107, 0), trim, sides=10, bevel=0, turn=(0, 0, -90 * side))
    m.chain("y", HEM + SPINE[1:])
    m.loft([torso(build, y, out) for y, out in ((0.34, 0.0), (0.345, 0.018), (0.46, 0.022), (0.48, 0.0))], (0, 0, 0), shorts, sides=14, square=SQUARE)
    m.bone("chest")
    m.loft([torso(build, y, out) for y, out in ((1.17, 0.0), (1.18, 0.03), (1.23, 0.035), (1.26, 0.01))], (0, 0, 0), trim, sides=12, square=SQUARE)
    m.chain("y", SPINE)
    (x, y, z), turn = spot(on_torso(build, 0.012), 0.88, 180)
    for at_x, at_y, wide, tall, lean in number:
        with m.at((x, y, z), turn):
            m.box((wide, tall, 0.025), (at_x, at_y - tall / 2, 0), trim, bevel=0, turn=(0, 0, lean))
