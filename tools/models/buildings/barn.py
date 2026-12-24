"""Stodoła z desek: wielkie wrota, z których wychodzi siano, i blaszany dach z łatą z cudzego garażu.
Na front przy x = 3.1 i z = 6.02 przyklejony jest plakat z fuchy, więc deski nie wystają tam przed ścianę."""

import math

import parts

WIDE, DEEP, TALL, TOP = 9, 12, 4, 3
BOARDS = ("wood", "wood", "wood_grey", "wood", "bark", "wood_light")


def build(m):
    m.box((WIDE + 0.1, 0.35, DEEP - 0.1), (0, 0, 0), "stone", bevel=0)
    m.box((WIDE - 0.06, TALL, DEEP - 0.06), (0, 0, 0), "wood_dark", bevel=0)
    for turn, long, out in ((0, WIDE, DEEP / 2), (180, WIDE, DEEP / 2), (90, DEEP, WIDE / 2), (-90, DEEP, WIDE / 2)):
        with m.at((0, 0, 0), (0, turn, 0)), m.at((0, 0, out)):
            boards(m, long, gable=turn in (0, 180), front=turn == 0)
    with m.at((0, TALL, 0), (0, 90, 0)):
        parts.gables(m, DEEP - 0.06, WIDE, TOP, (0, 0, 0), color="wood_dark", part="Body")
        parts.gable_roof(m, DEEP, WIDE, TOP, (0, 0, 0), kind="sheet", over=(0.45, 0.5), trim="wood_dark", coarse=1.6)
    patches(m)
    gate(m)
    hatch(m)
    # Drabina wisi na boku, żeby nikt o nią nie zahaczył, a na drugim boku koło od wozu.
    with m.at((WIDE / 2, 0, 0), (0, 90, 0)):
        for y in (1.5, 2.0):
            m.box((4.6, 0.09, 0.07), (1.0, y, 0.12), "wood_light", bevel=0)
        for i in range(9):
            m.box((0.06, 0.5, 0.05), (-1.1 + i * 0.52, 1.55, 0.12), "wood_light", bevel=0)
        for x in (-0.6, 2.6):
            m.box((0.08, 0.7, 0.2), (x, 1.42, 0.1), "metal_dark", bevel=0)
    with m.at((-WIDE / 2, 0, 0), (0, -90, 0)):
        wheel(m, (-2.2, 0.78, 0.14), 0.75)


def boards(m, long, gable, front):
    """Lico z desek: płaskie prostokąty z ciemnymi szparami, więc cała ściana to kilkadziesiąt trójkątów."""
    count = round(long / 0.5)
    step = long / count
    for i in range(count):
        x = -long / 2 + (i + 0.5) * step
        color = BOARDS[(i * 7 + m.random.randrange(3)) % len(BOARDS)]
        low = m.random.uniform(0.12, 0.3)
        half = step / 2 - 0.022
        with m.shade(-1.5, 5.5):
            m.flat([(x - half, low), (x + half, low), (x + half, TALL), (x - half, TALL)], (0, 0, -0.012), color)
            if gable:
                top = [max(TOP * (1 - abs(x + side * half) / (long / 2)) - 0.05, 0.01) for side in (1, -1)]
                m.flat([(x - half, 0), (x + half, 0), (x + half, top[0]), (x - half, top[1])], (0, TALL + 0.02, 0.0), BOARDS[(i * 5 + 2) % len(BOARDS)])
    if not front:
        for y in (0.9, 2.9):
            m.box((long, 0.18, 0.06), (0, y, 0), "wood_dark", bevel=0)
    m.box((long, 0.2, 0.08), (0, TALL - (0.1 if gable else 0.32), 0.0), "wood_dark", bevel=0)


def patches(m):
    """Łaty na dachu: połacie jak w gable_roof, z kalenicą wzdłuż Z."""
    slope = math.degrees(math.atan2(TOP, WIDE / 2))
    for turn, items in ((90, ((2.2, 2.6, 2.0, 1.5, "can_blue", 2), (-3.4, 4.2, 1.2, 1.0, "rust", -3))), (-90, ((-1.0, 3.4, 1.7, 1.9, "rust", 3), (3.8, 1.6, 1.3, 1.1, "can_green", -2)))):
        with m.at((0, TALL + TOP + 0.06, 0), (0, turn, 0)), m.at((0, 0, 0), (slope, 0, 0)):
            for along, down, wide, long, color, bend in items:
                m.box((wide, 0.05, long), (along, 0.065, down), color, bevel=0, turn=(0, bend, 0))
                for x in (-1, 1):
                    for z in (-1, 1):
                        m.box((0.07, 0.03, 0.07), (along + x * (wide / 2 - 0.12), 0.11, down + z * (long / 2 - 0.12)), "metal_dark", bevel=0)
            # Opona trzyma blachę, gdy wieje.
            if turn == 90:
                m.lathe([(0.2, 0.0), (0.34, 0.02), (0.34, 0.16), (0.2, 0.18)], (0.2, 0.06, 1.6), "black", sides=9, caps=False)


def gate(m):
    wide, tall = 4.4, 3.35
    z = DEEP / 2
    m.tile((wide, tall), (0, tall / 2, z + 0.005), "black", tone=0.2, turn=(90, 0, 0))
    for side in (-1, 1):
        m.box((0.2, tall + 0.1, 0.12), (side * (wide / 2 + 0.05), 0, z), "wood_dark", bevel=0)
        # Skrzydło nie domyka się, bo siano ma swoje zdanie.
        with m.at((side * (wide / 2 - 0.02), 0.08, z + 0.05), (0, side * 1.5, 0)):
            leaf = wide / 2 - 0.2
            for i in range(4):
                step = leaf / 4
                m.box((step - 0.03, tall - 0.12, 0.05), (-side * (i + 0.5) * step, 0, 0), ("wood_light", "wood", "wood_light", "wood_grey")[(i + side) % 4], bevel=0)
            for y in (0.35, tall - 0.6):
                m.box((leaf, 0.2, 0.05), (-side * leaf / 2, y, 0.045), "wood_dark", bevel=0)
                m.box((0.5, 0.07, 0.03), (-side * 0.25, y + 0.065, 0.085), "metal_dark", bevel=0)
            length = math.hypot(leaf - 0.1, tall - 1.15)
            angle = math.degrees(math.atan2(tall - 1.15, leaf - 0.1))
            m.box((length, 0.17, 0.04), (-side * leaf / 2, tall / 2 - 0.16, 0.045), "wood_dark", bevel=0, turn=(0, 0, side * -angle))
    m.box((wide + 0.5, 0.26, 0.16), (0, tall, z + 0.02), "wood_dark", bevel=0)
    # Siano w szparze i pod wrotami.
    m.box((0.36, 2.3, 0.05), (0, 0, z + 0.02), "straw", bevel=0, top=(0.4, 1))
    for i in range(5):
        x = -0.4 + i * 0.22
        m.ball((0.5, 0.2, 0.36), (x, 0.01, z + 0.14), "straw", sides=6, rings=3, wobble=0.16)
    # Podkowa. Odwrotnie, więc szczęście wycieka.
    m.tube([(math.cos(math.radians(a)) * 0.15, tall + 0.14 + math.sin(math.radians(a)) * 0.15, z + 0.13) for a in range(-30, 211, 40)], 0.025, "metal_light", sides=4)
    m.box((0.3, 0.1, 0.3), (-1.5, tall + 0.42, z + 0.12), "metal_dark", bevel=0, top=(0.4, 0.4))
    m.ball((0.18, 0.18, 0.18), (-1.5, tall + 0.3, z + 0.12), "white", sides=6, rings=4)
    m.part = "LightLamp"
    m.ball((0.2, 0.2, 0.2), (-1.5, tall + 0.29, z + 0.12), "light_warm", sides=6, rings=4)
    m.part = "Body"


def hatch(m):
    """Otwór na strychu, belka z bloczkiem i siano, które się nie zmieściło."""
    z = DEEP / 2
    m.tile((1.5, 1.35), (0, 5.05, z + 0.012), "black", tone=0.2, turn=(90, 0, 0))
    m.ring((1.7, 1.55), 0.12, 0.12, (0, 4.28, z + 0.03), "wood_light")
    m.box((0.66, 1.25, 0.05), (-1.22, 4.42, z + 0.06), "wood_light", bevel=0)
    for y in (4.55, 5.35):
        m.box((0.6, 0.12, 0.04), (-1.22, y, z + 0.1), "wood_dark", bevel=0)
    m.ball((1.35, 0.8, 0.6), (0.02, 4.32, z + 0.05), "straw", sides=8, rings=5, wobble=0.12)
    m.box((0.16, 0.18, 1.5), (0, 6.15, z + 0.45), "wood_dark", bevel=0)
    m.cylinder(0.12, 0.07, (-0.035, 6.02, z + 1.05), "metal", sides=7, bevel=0, turn=(0, 0, -90))
    m.rod((0, 6.0, z + 1.16), (0.04, 4.0, z + 1.16), 0.02, "straw", sides=3)
    m.tube([(0.04, 4.0, z + 1.16), (0.12, 3.86, z + 1.16), (0.04, 3.76, z + 1.16), (-0.05, 3.86, z + 1.16)], 0.02, "metal_dark", sides=3)


def wheel(m, pos, radius):
    x, y, z = pos
    m.tube([(x + math.cos(a) * radius, y + math.sin(a) * radius, z) for a in (i / 14 * math.tau for i in range(14))], 0.06, "wood_light", sides=4, closed=True)
    for i in range(4):
        angle = i / 4 * math.pi + 0.2
        dx, dy = math.cos(angle) * radius, math.sin(angle) * radius
        m.rod((x - dx, y - dy, z), (x + dx, y + dy, z), 0.04, "wood_light", sides=4, caps=False)
    m.cylinder(0.14, 0.16, (x, y, z - 0.06), "wood_dark", sides=7, bevel=0, turn=(90, 0, 0))
