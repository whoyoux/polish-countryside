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


# --- dachy ---


def roof_side(m, width, length, kind, color="tint", coarse=1.0):
    """Jedna połać. Zaczyna się w kalenicy i idzie w +Z. `kind`: "sheet" to blacha, "eternit" falisty azbest,
    "tile" dachówka, "shingle" gonty. `coarse` powyżej 1 daje większe fale i mniej trójkątów, na duże dachy."""
    if kind in ("eternit", "tile"):
        rows = 3 if kind == "tile" else 1
        waves = round(width / ((0.7 if kind == "tile" else 0.44) * coarse))
        step = width / waves / 2
        deep = 0.1 if kind == "tile" else 0.07
        top = [(-width / 2 + i * step, deep if i % 2 else 0.0) for i in range(waves * 2 + 1)]
        for row in range(rows):
            long = length / rows
            # Każdy rząd leży na następnym, więc jego dół odstaje.
            m.prism([(-width / 2, -0.07), (width / 2, -0.07), *reversed(top)], long + 0.04, (0, 0.02, (row + 0.5) * long), color,
                    turn=(-2.5 if rows > 1 else 0, 0, 0))
    elif kind == "shingle":
        rows = round(length / 0.52)
        long = length / rows
        for row in range(rows):
            m.box((width - 0.05 * (row % 2), 0.07, long + 0.12), (0.02 * (row % 3 - 1), -0.02, (row + 0.5) * long), color, bevel=0, turn=(-5, 0, 0))
    else:
        m.box((width, 0.07, length), (0, -0.05, length / 2), color, bevel=0)
        ribs = round(width / (0.62 * coarse))
        for i in range(ribs + 1):
            m.box((0.05, 0.05, length), (-width / 2 + 0.03 + i * (width - 0.06) / ribs, 0.02, length / 2), color, bevel=0)


def gable_roof(m, width, depth, height, pos, kind="tile", over=(0.4, 0.5), trim="white", part="Roof", coarse=1.0):
    """Dach dwuspadowy z kalenicą wzdłuż X. `pos` to środek podstawy, `width` i `depth` to wymiary ścian,
    a `over` okap z boku i z przodu. Połacie trafiają do części `part`, którą gra maluje na swój kolor."""
    x, y, z = pos
    slope = math.atan2(height, depth / 2)
    length = (depth / 2 + over[1]) / math.cos(slope)
    wide = width + 2 * over[0]
    before = m.part
    for turn in (0, 180):
        with m.at((x, y + height + 0.06, z), (0, turn, 0)), m.at((0, 0, 0), (math.degrees(slope), 0, 0)):
            m.part = part
            roof_side(m, wide, length, kind, coarse=coarse)
            m.part = before
            # Deski na krawędziach dachu.
            for side in (-1, 1):
                m.box((0.07, 0.17, length + 0.02), (side * (wide / 2 + 0.02), -0.13, length / 2), trim, bevel=0)
            m.box((wide, 0.13, 0.05), (0, -0.15, length - 0.03), trim, bevel=0)
    m.part = part
    m.box((wide + 0.06, 0.13, 0.3), (x, y + height + 0.03, z), "tint", bevel=0, top=(1, 0.5))
    m.part = before


def gables(m, width, depth, height, pos, color="tint", part="Walls", planks=None):
    """Trójkąty ścian pod dachem z kalenicą wzdłuż X, na obu końcach. `planks` obija je pionowymi deskami w tym kolorze."""
    x, y, z = pos
    before = m.part
    for side in (-1, 1):
        with m.at((x + side * (width / 2 - 0.1), y, z), (0, 90 * side, 0)):
            m.part = part
            m.prism([(-depth / 2, 0), (depth / 2, 0), (0, height)], 0.2, (0, 0, 0), color)
            m.part = before
            if planks:
                count = 11
                step = depth / count
                for i in range(count):
                    at = -depth / 2 + (i + 0.5) * step
                    half = step / 2 - 0.015
                    tall = [max(height * (1 - abs(at + shift) / (depth / 2)), 0) for shift in (half, -half)]
                    m.prism([(-half, 0), (half, 0), (half, tall[0]), (-half, tall[1])], 0.05, (at, 0, 0.115),
                            planks if i % 4 else "wood_grey")


def chimney(m, pos, height=1.5, color="brick", size=0.62, cap="concrete"):
    x, y, z = pos
    m.box((size, height, size), pos, color, bevel=0.025)
    m.box((size + 0.16, 0.12, size + 0.16), (x, y + height - 0.06, z), cap, bevel=0.02)
    m.cylinder(0.1, 0.22, (x, y + height + 0.05, z), "roof_red", top=0.085, sides=7, bevel=0)


def gutter(m, width, pos, color="metal"):
    """Rynna wzdłuż okapu, od przodu domu."""
    x, y, z = pos
    m.rod((x - width / 2, y, z), (x + width / 2, y, z), 0.07, color, sides=5)


def antenna(m, pos, height=1.6):
    """Antena telewizyjna, jak na każdym dachu."""
    x, y, z = pos
    m.rod(pos, (x + 0.05, y + height, z), 0.028, "metal_dark", sides=4)
    for i, wide in enumerate((0.3, 0.44, 0.58)):
        at = y + height - 0.1 - i * 0.2
        m.rod((x + 0.04, at, z - wide), (x + 0.04, at, z + wide), 0.016, "metal_light", sides=3, caps=False)


# --- okna i drzwi domów ---

HOLE = 0.2


def home_window(m, pos, width, height, frame_color="white", curtain="white", bars=(0,), sill="concrete", flowers=None, shutters=None):
    """Okno domu: rama, szyba, firanki i ciemny pokój. `pos` to środek dołu otworu na licu ściany, która patrzy na +Z.
    Światło w środku jest w części LightWindows, żeby gra mogła je zapalić."""
    x, y, z = pos
    back = z - HOLE
    before = m.part
    m.tile((width, height), (x, y + height / 2, back), "navy", tone=0.45, turn=(90, 0, 0))
    m.part = "LightWindows"
    m.tile((width, height), (x, y + height / 2, back + 0.01), "window_light", tone=0.9, turn=(90, 0, 0))
    m.part = before
    # Firanka: zazdrostka u góry i dwie poły po bokach, każda trochę inaczej zebrana.
    if curtain:
        half = width / 2
        for side in (-1, 1):
            gather = half * m.random.uniform(0.42, 0.62)
            m.flat([(side * half, 0.02), (side * (half - gather * 0.6), 0.02), (side * (half - gather * 0.45), height * 0.4),
                    (side * (half - gather * 1.35), height * 0.8), (side * (half - gather * 1.5), height), (side * half, height)],
                   (x, y, back + 0.04 + side * 0.005), curtain)
    m.ring((width, height), 0.09, 0.1, (x, y, z - 0.05), frame_color)
    for bar in bars:
        m.box((0.07, height - 0.16, 0.08), (x + bar, y + 0.08, z - 0.05), frame_color, bevel=0)
    if sill:
        m.box((width + 0.2, 0.07, 0.24), (x, y - 0.06, z + 0.04), sill, bevel=0)
    if flowers:
        m.box((width * 0.8, 0.14, 0.17), (x, y + 0.01, z + 0.1), "roof_red", bevel=0)
        for i in range(4):
            at = x + (i - 1.5) * width * 0.2
            m.ball((0.27, 0.2, 0.2), (at, y + 0.11, z + 0.1), "leaves", sides=5, rings=3, wobble=0.12)
            m.ball((0.14, 0.12, 0.14), (at + 0.03, y + 0.24, z + 0.13), flowers, sides=4, rings=3)
    if shutters:
        for side in (-1, 1):
            at = x + side * (width / 2 + 0.27)
            m.box((0.46, height + 0.04, 0.05), (at, y - 0.02, z + 0.03), shutters, bevel=0)
            for low in (0.12, 0.56):
                m.tile((0.3, height * 0.3), (at, y + height * (low + 0.15), z + 0.058), "white", tone=0.8, turn=(90, 0, 0))
    m.part = "Glass"
    m.tile((width - 0.1, height - 0.1), (x, y + height / 2, z - 0.04), "blue_light", turn=(90, 0, 0))
    m.part = before


def home_door(m, pos, width=1.1, height=2.1, color="wood", trim="white", glass=True):
    """Drzwi wejściowe w licu ściany z futryną, klamką i okienkiem. Wchodzą na 0.1 w ścianę, więc otwór nie jest potrzebny."""
    x, y, z = pos
    frame(m, width + 0.2, height + 0.1, (x, y, z + 0.02), trim, thick=0.1, depth=0.14, bevel=0, sill=False)
    # Skrzydło wystaje przed cokół domu, inaczej dół drzwi migocze.
    z += 0.03
    m.box((width, height, 0.08), (x, y, z), color, bevel=0)
    m.box((width * 0.72, height * 0.3, 0.05), (x, y + height * 0.08, z + 0.03), color, bevel=0.02)
    if glass:
        m.box((width * 0.72, height * 0.42, 0.04), (x, y + height * 0.48, z + 0.03), trim, bevel=0)
        m.tile((width * 0.6, height * 0.36), (x, y + height * 0.69, z + 0.055), "sky", tone=0.4, turn=(90, 0, 0))
    else:
        m.box((width * 0.72, height * 0.42, 0.05), (x, y + height * 0.48, z + 0.03), color, bevel=0.02)
    m.rod((x + width * 0.4, y + height * 0.47, z + 0.09), (x + width * 0.28, y + height * 0.47, z + 0.09), 0.02, "gold", sides=5)


def steps(m, pos, width, count=2, rise=0.09, tread=0.32, color="concrete"):
    """Niskie schodki przed drzwiami, najwyższy przy ścianie w `pos`. Nie mają kolizji, więc nie mogą być wysokie."""
    x, y, z = pos
    for i in range(count):
        deep = tread * (count - i)
        m.box((width + 0.3 * (count - 1 - i), rise, deep), (x, y + i * rise, z + deep / 2), color, bevel=0.015)


def satellite_dish(m, pos, size=0.42, turn=(0, 0, 0)):
    """Talerz na ścianie. Patrzy na południe, bo tam jest satelita, a nie tam, gdzie ładniej."""
    with m.at(pos, turn):
        m.rod((0, -0.15, 0), (0, 0, 0.25), 0.025, "metal_dark", sides=4)
        with m.at((0, 0, 0.27), (62, 0, 0)):
            m.lathe([(size * 0.25, 0), (size * 0.75, 0.05), (size, 0.14), (size * 0.93, 0.15), (size * 0.3, 0.05), (0, 0.04)],
                    (0, 0, 0), "metal_light", sides=12)
            m.rod((0, 0.04, size * 0.7), (0, size * 0.95, 0), 0.014, "metal_dark", sides=3)
            m.box((0.1, 0.12, 0.1), (0, size * 0.9, 0), "grey_dark", bevel=0)


def blocks(m, width, height, pos, color="block", mortar="block_dark", rows=None):
    """Lico z gołych pustaków: ciemna fuga i cegły w wiązaniu. Leży na ścianie, przodem do +Z."""
    x, y, z = pos
    rows = rows or round(height / 0.36)
    tall = height / rows
    count = round(width / 0.72)
    wide = width / count
    m.tile((width, height), (x, y + height / 2, z), mortar, tone=0.5, turn=(90, 0, 0))
    for row in range(rows):
        shift = 0.5 if row % 2 else 0.0
        for i in range(count + (1 if row % 2 else 0)):
            left = max(-width / 2, -width / 2 + (i - shift) * wide)
            right = min(width / 2, -width / 2 + (i + 1 - shift) * wide)
            if right - left > 0.05:
                m.tile((right - left - 0.05, tall - 0.05), (x + (left + right) / 2, y + (row + 0.5) * tall, z + 0.008), color,
                       tone=0.62 + m.random.uniform(-0.22, 0.22), turn=(90, 0, 0))


def path(m, color="concrete", start=4.75, end=7.9, width=1.3):
    """Ścieżka z nierównych płyt od drzwi do furtki."""
    rows = 4
    deep = (end - start) / rows
    for row in range(rows):
        split = m.random.uniform(-0.16, 0.16)
        for left, right in ((-width / 2, split), (split, width / 2)):
            m.tile((right - left - 0.06, deep - 0.08), ((left + right) / 2, 0.02, start + (row + 0.5) * deep), color,
                   tone=0.6 + m.random.uniform(-0.2, 0.25), turn=(0, m.random.uniform(-3, 3), 0))


def ground(m, outline, y, color, tone=0.6):
    """Płaska plama na ziemi albo łata na asfalcie, widoczna z góry. `outline` to punkty (x, z) po kolei."""
    with m.shade(y - tone, y + 1 - tone), m.at((0, y, 0), (-90, 0, 0)):
        m.flat([(x, -z) for x, z in outline], (0, 0, 0), color)
