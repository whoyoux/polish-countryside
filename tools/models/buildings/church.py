"""Kościół z wieżą w miedzianym hełmie, widoczny z całej wsi. Wskazówki trzech zegarów (HourHand, MinuteHand) rusza gra, a z dzwonnicy zwisa sznur.
Witraże mają drugą, świecącą kopię w części LightWindows, a połacie dachu (Roof) maluje gra."""

import math

import parts

# Kolory szybek po kolei. Jedna szybka wypadła i jest z dykty.
PANES = ("can_red", "can_blue", "yellow_bright", "can_green", "purple", "sky", "can_orange")


def build(m):
    nave(m)
    tower(m)
    helmet(m)


def arch(wide, tall, points=5):
    """Obrys okna z łukiem u góry, od środka dołu."""
    half = wide / 2
    top = [(math.cos(i / points * math.pi) * half, tall - half + math.sin(i / points * math.pi) * half) for i in range(points + 1)]
    return [(-half, 0), (half, 0), *top]


def nave(m):
    m.box((8.2, 0.6, 13.2), (0, 0, -0.5), "stone", bevel=0.04)
    with m.shade(0, 6):
        m.box((8, 6, 13), (0, 0, -0.5), "white", bevel=0)
    for side in (-1, 1):
        with m.at((side * 4, 0, -0.5), (0, side * 90, 0)):
            for i in (-1, 0, 1):
                stained_glass(m, (i * 3.6, 1.75), i, side)
            # Przypory między oknami, płytkie, żeby nikt się o nie nie obijał.
            for x in (-6.2, -1.8, 1.8, 6.2):
                m.box((0.55, 4.7, 0.2), (x, 0, 0.08), "white", bevel=0)
                m.box((0.65, 0.35, 0.28), (x, 4.6, 0.1), "stone", bevel=0, top=(1, 0.2))
            m.box((13.1, 0.28, 0.22), (0, 5.7, 0.1), "stone", bevel=0)
            parts.gutter(m, 13.6, (0, 5.62, 0.62))
    with m.at((0, 6, -0.5), (0, 90, 0)):
        parts.gables(m, 13, 8, 3.4, (0, 0, 0), color="white", part="Body")
        parts.gable_roof(m, 13, 8, 3.4, (0, 0, 0), kind="tile", over=(0.3, 0.5), coarse=2.3)
    # Okrągłe okno w tylnej ścianie.
    with m.at((0, 0, -7), (0, 180, 0)):
        rosette(m, (0, 6.6), 0.8)
        parts.downpipe(m, 3.7, 0, 5.6)
        m.box((8, 0.28, 0.2), (0, 5.7, 0.08), "stone", bevel=0)
    # Sygnaturka: mała wieżyczka na kalenicy.
    m.box((0.9, 1.3, 0.9), (0, 9.0, -4.4), "white", bevel=0)
    m.box((1.1, 0.12, 1.1), (0, 10.25, -4.4), "stone", bevel=0)
    for turn in (0, 90, 180, 270):
        with m.at((0, 9.55, -4.4), (0, turn, 0)):
            m.flat(arch(0.4, 0.6, 4), (0, 0, 0.455), "black")
    m.lathe([(0.8, 0), (0.62, 0.2), (0.5, 0.7), (0.18, 1.2), (0.05, 2.0)], (0, 10.37, -4.4), "teal", sides=8)
    cross(m, (0, 12.2, -4.4), 0.7)


def cross(m, pos, tall, color="gold"):
    x, y, z = pos
    m.box((tall * 0.09, tall, tall * 0.09), pos, color, bevel=0)
    m.box((tall * 0.62, tall * 0.09, tall * 0.09), (x, y + tall * 0.6, z), color, bevel=0)


def stained_glass(m, pos, index, side):
    """Witraż na licu ściany. Środkowy ma postać w aureoli, pozostałe kolorowe szybki."""
    x, y = pos
    wide, tall = 1.2, 3.1
    with m.at((x, y, 0)):
        m.prism(arch(wide + 0.36, tall + 0.18), 0.12, (0, 0, 0.03), "stone")
        m.box((wide + 0.6, 0.14, 0.3), (0, -0.12, 0.08), "stone", bevel=0)
        m.flat(arch(wide, tall), (0, 0, 0.095), "black")
        panes = []
        for row in range(4):
            for column in (-1, 1):
                color = PANES[(row * 3 + (column > 0) * 2 + index * 2 + side + 7) % len(PANES)]
                panes.append(([(-0.24, 0.03), (0.24, 0.03), (0.24, 0.55), (-0.24, 0.55)], (column * 0.28, row * 0.6), color))
        for column in (-1, 1):
            half = [(0.04 * column, 2.44), (0.54 * column, 2.5), (0.42 * column, 2.8), (0.04 * column, 3.02)]
            panes.append((half, (0, 0), "can_blue" if column > 0 else "can_red"))
        for number, (outline, (px, py), color) in enumerate(panes):
            broken = index == 1 and side == 1 and number == 2
            m.flat(outline, (px, py, 0.105), "wood_light" if broken else color)
            if not broken:
                m.part = "LightWindows"
                m.flat(outline, (px, py, 0.11), color)
                m.part = "Body"
        if index == 0:
            saint(m)


def saint(m):
    """Święty z patykowatych plam: szata, twarz, aureola. W ręku ma coś, co z daleka wygląda na kufel."""
    circle = [(math.cos(i / 8 * math.tau), math.sin(i / 8 * math.tau)) for i in range(8)]
    shapes = [([(px * 0.32, 1.98 + py * 0.32) for px, py in circle], "yellow_bright"),
              ([(-0.42, 0.25), (0.42, 0.25), (0.26, 1.6), (0, 1.75), (-0.26, 1.6)], "navy"),
              ([(-0.12, 0.25), (0.12, 0.25), (0.1, 1.6), (-0.1, 1.6)], "white"),
              ([(px * 0.17, 1.95 + py * 0.2) for px, py in circle], "skin"),
              ([(0.14, 1.0), (0.38, 1.0), (0.38, 1.32), (0.14, 1.32)], "yellow_bright"),
              ([(0.12, 1.32), (0.4, 1.32), (0.36, 1.42), (0.16, 1.42)], "white")]
    for part, lift in (("Body", 0.115), ("LightWindows", 0.12)):
        m.part = part
        for i, (outline, color) in enumerate(shapes):
            m.flat(outline, (0, 0, lift + i * 0.012), color)
    m.part = "Body"


def rosette(m, pos, radius):
    x, y = pos
    points = [(math.cos(i / 10 * math.tau), math.sin(i / 10 * math.tau)) for i in range(10)]
    with m.at((x, y, 0)):
        m.prism([(px * (radius + 0.16), py * (radius + 0.16)) for px, py in points], 0.12, (0, 0, 0.03), "stone")
        m.flat([(px * radius, py * radius) for px, py in points], (0, 0, 0.095), "black")
        for part, lift in (("Body", 0.105), ("LightWindows", 0.11)):
            m.part = part
            for i in range(5):
                (ax, ay), (bx, by) = points[i * 2], points[(i * 2 + 2) % 10]
                (cx, cy) = points[i * 2 + 1]
                petal = [(px * radius * k * 0.93, py * radius * k * 0.93) for px, py, k in ((cx, cy, 0.3), (ax * 0.94 + cx * 0.06, ay * 0.94 + cy * 0.06, 0.97), (cx, cy, 1), (bx * 0.94 + cx * 0.06, by * 0.94 + cy * 0.06, 0.97))]
                m.flat(petal, (0, 0, lift), PANES[i])
        m.part = "Body"


def tower(m):
    # Do wysokości 3,4 m front jest gładki: przy drzwiach wisi plakat (QuestData.POSTERS).
    m.box((4.2, 0.6, 3.6), (0, 0, 7), "stone", bevel=0.03)
    m.box((0.95, 0.6, 0.1), (-1.6, 0, 9.02), "stone", bevel=0)
    m.box((0.95, 0.6, 0.1), (1.6, 0, 9.02), "stone", bevel=0)
    with m.shade(0, 10):
        m.box((4, 10, 4), (0, 0, 7), "white", bevel=0)
        for x in (-1.8, 1.8):
            for z in (-1.8, 1.8):
                m.box((0.56, 6.1, 0.56), (x, 3.6, 7 + z), "white", bevel=0)
    for y, out, tall in ((3.4, 0.4, 0.24), (9.7, 0.7, 0.34)):
        m.box((4 + out, tall, 4 + out), (0, y, 7), "stone", bevel=0)
    # Z tyłu wieży jest już dach nawy, więc tam nic nie ma.
    for face, turn in enumerate((0, 90, -90)):
        with m.at((0, 0, 7), (0, turn, 0)), m.at((0, 0, 2)):
            # Dzwonnica z żaluzją.
            m.prism(arch(1.5, 1.9), 0.12, (0, 5.0, 0.03), "stone")
            m.flat(arch(1.2, 1.7), (0, 5.05, 0.095), "black")
            for i in range(4):
                m.box((1.14, 0.06, 0.16), (0, 5.2 + i * 0.32, 0.1), "wood_dark", bevel=0, turn=(28, 0, 0))
            with m.at((0, 0, -0.07)):
                clock(m, 8.3, face, turn)
    door(m)
    rope(m)


def rope(m):
    """Sznur od dzwonu, wypuszczony przez żaluzję z prawej strony wieży. Kończy się węzłem na wysokości rąk."""
    m.pivots["Rope"] = (2.3, 5.5, 7)
    m.part = "Rope"
    m.rod((2.3, 5.5, 7), (2.3, 1.25, 7), 0.025, "wood_light", sides=3, caps=False)
    m.box((0.1, 0.3, 0.1), (2.3, 1.0, 7), "can_red", bevel=0)
    m.part = "Body"


def clock(m, y, face, turn):
    points = [(math.sin(i / 14 * math.tau), math.cos(i / 14 * math.tau)) for i in range(14)]
    m.flat([(px * 0.92, py * 0.92) for px, py in points], (0, y, 0.1), "gold")
    m.part = "LightClock"
    m.flat([(px * 0.8, py * 0.8) for px, py in points], (0, y, 0.115), "light_warm")
    m.part = "Body"
    m.flat([(px * 0.8, py * 0.8) for px, py in points], (0, y, 0.112), "white")
    for i in range(12):
        angle = i / 12 * math.tau
        with m.at((math.sin(angle) * 0.67, y + math.cos(angle) * 0.67, 0.125), (0, 0, -math.degrees(angle))):
            m.tile((0.06, 0.16 if i % 3 else 0.22), (0, 0, 0), "black", tone=0.4, turn=(90, 0, 0))
    # Obie wskazówki stoją na dwunastej i obracają się wokół środka tarczy.
    angle = math.radians(turn)
    for name, long, wide, lift in (("HourHand", 0.4, 0.1, 0.0), ("MinuteHand", 0.62, 0.07, 0.006)):
        out = 1.93 + 0.13 + lift
        m.part = f"{name}{face}"
        m.pivots[m.part] = (math.sin(angle) * out, y, 7 + math.cos(angle) * out)
        with m.at((0, y, 0.13 + lift)):
            m.flat([(-wide / 2, -0.12), (wide / 2, -0.12), (wide * 0.25, long), (-wide * 0.25, long)], (0, 0, 0), "black")
        m.part = "Body"


def door(m):
    with m.at((0, 0, 9)):
        parts.steps(m, (0, 0, 0), 2.4, count=2, rise=0.09, color="stone")
        m.prism(arch(2.04, 3.02), 0.16, (0, 0.1, 0.04), "stone")
        m.prism(arch(1.66, 2.8), 0.05, (0, 0.18, 0.125), "wood")
        # Deski, okucia i kołatki.
        for i in range(-3, 4):
            m.tile((0.025, 2.0 if i else 2.75), (i * 0.24, 1.18 if i else 1.55, 0.152), "wood_dark", tone=0.1, turn=(90, 0, 0))
        for side in (-1, 1):
            for y in (0.55, 1.75):
                m.box((0.62, 0.09, 0.03), (side * 0.5, y, 0.155), "metal_dark", bevel=0)
            m.tube([(side * 0.17 + math.cos(a) * 0.07, 1.2 + math.sin(a) * 0.09, 0.175) for a in (i / 5 * math.tau for i in range(5))], 0.016, "gold", sides=3, closed=True)
        m.ball((0.22, 0.28, 0.22), (0, 3.15, 0.32), "white", sides=5, rings=3)
        m.part = "LightLamp"
        m.ball((0.24, 0.3, 0.24), (0, 3.14, 0.32), "light_warm", sides=5, rings=3)
        m.part = "Body"
        m.rod((0, 3.4, 0.02), (0, 3.4, 0.34), 0.03, "metal_dark", sides=4)
        m.cylinder(0.17, 0.08, (0, 3.38, 0.32), "metal_dark", top=0.06, sides=6, bevel=0)


def helmet(m):
    with m.at((0, 10.02, 7)):
        root = math.sqrt(2)
        m.loft([(0, 2.45 * root, 2.45 * root, 0), (0.35, 2.05 * root, 2.05 * root, 0), (1.1, 1.35 * root, 1.35 * root, 0), (1.5, 1.2 * root, 1.2 * root, 0)],
               (0, 0, 0), "teal", sides=4)
        m.lathe([(1.25, 0), (1.75, 0.5), (1.85, 1.0), (1.55, 1.6), (0.95, 2.1), (0.62, 2.5)], (0, 1.45, 0), "teal", sides=8)
        # Latarnia: widać przez nią niebo.
        for i in range(4):
            angle = (i + 0.5) / 4 * math.tau
            m.box((0.16, 0.8, 0.16), (math.sin(angle) * 0.42, 3.9, math.cos(angle) * 0.42), "white", bevel=0)
        m.lathe([(0.82, 0), (0.86, 0.12), (0.6, 0.35), (0.36, 0.8), (0.12, 1.5), (0.05, 2.1)], (0, 4.65, 0), "teal", sides=8)
        m.ball((0.34, 0.34, 0.34), (0, 6.6, 0), "gold", sides=7, rings=5)
        cross(m, (0, 6.85, 0), 1.5)
