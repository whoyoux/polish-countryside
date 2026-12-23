"""Gotowe części budynków i rzeczy, które stoją przy nich w kilku miejscach: ściana z otworami, okno, krata, markiza.

Każda funkcja dostaje model `m` i buduje w bieżącym układzie, przodem do +Z. Na inną ścianę przestawia ją `m.at`:

    with m.at((4, 0, 0), (0, 90, 0)):
        parts.window(m, (0, 1, 0), 1.2, 1.1)
"""

import math


def wall(m, width, height, depth, pos, bands, openings=()):
    """Ściana wzdłuż X. `bands` to pary (do jakiej wysokości, kolor) od dołu, a `openings` to otwory
    (środek X, dół, szerokość, wysokość), liczone od `pos`. Otwory nie mogą zachodzić na siebie w poziomie."""
    blocks = []
    x = -width / 2
    for center, low, wide, tall in sorted(openings):
        blocks += [(x, center - wide / 2, 0, height), (center - wide / 2, center + wide / 2, 0, low),
                   (center - wide / 2, center + wide / 2, low + tall, height)]
        x = center + wide / 2
    blocks.append((x, width / 2, 0, height))
    with m.shade(pos[1], pos[1] + height):
        for left, right, low, high in blocks:
            start = 0
            for end, color in bands:
                bottom, top = max(low, start), min(high, end)
                if right - left > 1e-4 and top - bottom > 1e-4:
                    m.box((right - left, top - bottom, depth), (pos[0] + (left + right) / 2, pos[1] + bottom, pos[2]), color, bevel=0)
                start = end


def frame(m, width, height, pos, color, thick=0.08, depth=0.1, bevel=0.012, sill=True):
    """Prostokątna rama w pionie. `pos` to środek dolnej krawędzi otworu, a rama wchodzi do jego środka."""
    x, y, z = pos
    for side in (-1, 1):
        m.box((thick, height, depth), (x + side * (width - thick) / 2, y, z), color, bevel)
    for low in (0, height - thick) if sill else (height - thick,):
        m.box((width - 2 * thick, thick, depth), (x, y + low, z), color, bevel)


def window(m, pos, width, height, color="white", bars=(), glass="Glass", sill="concrete"):
    """Okno w otworze: rama, szczebliny w miejscach `bars` (od środka), szyba i parapet z przodu."""
    x, y, z = pos
    frame(m, width, height, pos, color)
    for bar in bars:
        m.box((0.07, height - 0.16, 0.08), (x + bar, y + 0.08, z), color, bevel=0.01)
    if sill:
        m.box((width + 0.16, 0.06, 0.2), (x, y - 0.05, z + 0.09), sill, bevel=0.015)
    before, m.part = m.part, glass
    m.box((width - 0.12, height - 0.12, 0.02), (x, y + 0.06, z), "blue_light", bevel=0)
    m.part = before


def sun_grille(m, pos, width, height, color="white", rays=5, arcs=2, radius=0.02):
    """Krata we wschodzące słońce, jak w każdym oknie na parterze."""
    x, y, z = pos
    sides = 4

    def reach(angle):
        """Ile jest od środka dolnej krawędzi do ramy w tym kierunku."""
        along, up = abs(math.cos(angle)), math.sin(angle)
        return min(width / 2 / along if along > 1e-6 else 1e9, height / up if up > 1e-6 else 1e9)

    corners = [(-width / 2, 0), (width / 2, 0), (width / 2, height), (-width / 2, height)]
    for start, end in zip(corners, corners[1:] + corners[:1]):
        m.rod((x + start[0], y + start[1], z), (x + end[0], y + end[1], z), radius * 1.5, color, sides=sides, caps=False)
    first = height * 0.26
    for i in range(rays):
        angle = math.pi * (i + 1) / (rays + 1)
        far = reach(angle)
        m.rod((x + math.cos(angle) * first, y + math.sin(angle) * first, z),
              (x + math.cos(angle) * far, y + math.sin(angle) * far, z), radius, color, sides=sides, caps=False)
    for arc in range(arcs):
        size = first + arc * height * 0.42
        points = [(x + math.cos(a) * size, y + math.sin(a) * size, z) for a in (math.pi * i / 8 for i in range(9))]
        for start, end in zip(points, points[1:]):
            m.rod(start, end, radius, color, sides=sides, caps=False)


def awning(m, pos, width, drop, reach, colors=("red", "white"), stripes=11, patch=None, drop_size=1.0, arms=True):
    """Markiza w pasy. `pos` to środek górnej krawędzi przy ścianie, `drop` to spadek, a `reach` wysięg.
    `patch` to para (numer pasa, kolor): ten jeden ktoś wymienił. `drop_size` skraca ząbki, np. nad półką."""
    x, y, z = pos
    step = width / stripes
    length = math.hypot(drop, reach)
    slope = math.degrees(math.atan2(drop, reach))
    for i in range(stripes):
        color = patch[1] if patch and patch[0] == i else colors[i % len(colors)]
        at = x - width / 2 + (i + 0.5) * step
        with m.at((at, y, z), (slope, 0, 0)):
            m.box((step, 0.035, length), (0, -0.035, length / 2), color, bevel=0)
        # Ząbki na końcu.
        half = step / 2
        teeth = [(-half, 0), (-half, -0.13), (-half * 0.6, -0.2), (half * 0.6, -0.2), (half, -0.13), (half, 0)]
        m.prism([(px, py * drop_size) for px, py in teeth], 0.03,
                (at, y - drop, z + reach - 0.005), color)
    for side in (-1, 1) if arms else ():
        at = x + side * (width / 2 - 0.05)
        m.rod((at, y - drop - 0.32, z), (at, y - drop - 0.04, z + reach - 0.06), 0.018, "metal_light", sides=4, caps=False)


def tiles(m, size, count, pos, colors, spread=0.18, skip=()):
    """Podłoga z kafli w szachownicę (przy jednym kolorze zwykłe płyty), każdy o odrobinę innym odcieniu."""
    wide, deep = size[0] / count[0], size[1] / count[1]
    for i in range(count[0]):
        for j in range(count[1]):
            if (i, j) in skip:
                continue
            m.tile((wide, deep), (pos[0] - size[0] / 2 + (i + 0.5) * wide, pos[1], pos[2] - size[1] / 2 + (j + 0.5) * deep),
                   colors[(i + j) % len(colors)], tone=0.72 + m.random.uniform(-spread, spread))


def planks(m, width, height, depth, pos, colors, count, gap=0.012):
    """Pionowe deski albo boazeria: ciemne tło i deski z odstępem."""
    x, y, z = pos
    step = width / count
    m.box((width, height, depth * 0.5), (x, y, z - depth * 0.25), "wood_dark", bevel=0)
    for i in range(count):
        m.box((step - gap, height, depth * 0.6), (x - width / 2 + (i + 0.5) * step, y, z + depth * 0.2), colors[i % len(colors)], bevel=0)


def bare_brick(m, pos, size, plaster="stone", bricks=3):
    """Miejsce, z którego odpadł tynk: poszarpana plama i kilka cegieł. Leży na ścianie, przodem do +Z."""
    wide, tall = size[0] / 2, size[1]
    outline = [(-0.9, 0.1), (-0.3, 0), (0.6, 0.05), (1, 0.4), (0.7, 0.75), (0.2, 1), (-0.5, 0.85), (-1, 0.5)]
    m.prism([(px * wide, py * tall) for px, py in outline], 0.012, pos, plaster)
    for i in range(bricks):
        for j in range(2):
            shift = (0.25 if i % 2 else -0.15) * wide
            m.tile((wide * 0.62, tall / bricks * 0.62),
                   (pos[0] + shift + (j - 0.5) * wide * 0.75, pos[1] + tall * (0.24 + i / bricks * 0.8), pos[2] + 0.012), "brick",
                   tone=0.6 + m.random.uniform(-0.25, 0.25), turn=(90, 0, 0))


def downpipe(m, x, z, top, pos_out=0.09, color="metal"):
    """Rura spustowa: kolanko pod dachem, rura przy ścianie i wylewka na dole. Ściana jest w `z`."""
    near, far = z + pos_out, z + pos_out + 0.16
    m.rod((x, top, far + 0.1), (x, top - 0.35, near), 0.05, color, sides=6, caps=False)
    m.rod((x, top - 0.33, near), (x, 0.28, near), 0.05, color, sides=6, caps=False)
    m.rod((x, 0.3, near), (x, 0.1, far), 0.05, color, sides=6, caps=False)
    for y in (0.9, top - 0.9):
        m.box((0.16, 0.05, 0.14), (x, y, near - 0.03), "metal_dark", bevel=0)


def bottle(m, pos, color, sides=6, size=1.0, cap="metal_light"):
    """Sama góra butelki z kapslem, do skrzynek: dołu i tak nie widać."""
    m.lathe([(0.032 * size, 0), (0.032 * size, 0.05 * size), (0.014 * size, 0.1 * size), (0.014 * size, 0.15 * size)], pos, color, sides=sides)
    m.cylinder(0.018 * size, 0.018 * size, (pos[0], pos[1] + 0.15 * size, pos[2]), cap, sides=sides, bevel=0)


CRATE = (0.46, 0.3, 0.34)


def crate(m, pos, color, bottles=0, turn=0.0, missing=()):
    """Plastikowa skrzynka na piwo z uchwytami. `bottles` to liczba kolumn butelek, 0 zostawia ją pustą."""
    wide, tall, deep = CRATE
    with m.at(pos, (0, turn, 0)):
        m.box((wide - 0.03, tall * 0.55, deep - 0.03), (0, 0, 0), color, bevel=0.012)
        for y in (0, tall - 0.07):
            for side in (-1, 1):
                m.box((wide, 0.07, 0.035), (0, y, side * (deep / 2 - 0.0175)), color, bevel=0)
                m.box((0.035, 0.07, deep - 0.06), (side * (wide / 2 - 0.0175), y, 0), color, bevel=0)
        for x in (-1, 1):
            for z in (-1, 1):
                m.box((0.05, tall - 0.1, 0.05), (x * (wide / 2 - 0.027), 0.05, z * (deep / 2 - 0.027)), color, bevel=0)
        m.tile((wide - 0.07, deep - 0.07), (0, tall * 0.55 + 0.001, 0), "grey_dark", tone=0.3)
        for i in range(bottles):
            for j in range(3):
                if (i, j) not in missing:
                    bottle(m, (-wide / 2 + (i + 0.5) * wide / bottles, tall * 0.55, (j - 1) * 0.1), "bottle_brown", sides=5, size=1.15)
