"""Towar ze sklepu i puste opakowania. Kolory i znaczki są takie same jak na rysunkach w product_art.gd.

Etykiety naklejają się przez `m.wrap`, więc promień i liczba boków muszą zgadzać się z bryłą pod spodem.
"""

import math

CAN_RADIUS = 0.075
CAN_SIDES = 10
# Rysunek puszki ma etykietę o środku w (32, 58), a 50 jednostek szerokości to cała puszka.
UNIT = 2 * CAN_RADIUS / 50


def round_shape(radius, points=10, stretch=1.0, center=(0, 0)):
    return [(center[0] + math.cos(i / points * math.tau) * radius, center[1] + math.sin(i / points * math.tau) * radius * stretch)
            for i in range(points)]


def _drawn(*points):
    """Punkty z rysunku SVG na etykietę: środek w zerze i Y w górę."""
    return [((x - 32) * UNIT, (58 - y) * UNIT) for x, y in points][::-1]


BEERS = {
    "harnol": ("can_orange", [("can_orange", _drawn((17, 69), (29, 45), (35, 57), (39, 51), (47, 69))),
                              ("brick", _drawn((29, 45), (33.5, 54), (29, 58), (24.5, 54)))]),
    "zuber": ("can_green", [("can_green_dark", _drawn((17, 48), (21, 57), (27, 60), (37, 60), (43, 57), (47, 48), (50, 60), (45, 67),
                                                     (38, 67), (32, 73), (26, 67), (19, 67), (14, 60)))]),
    "marka": ("can_red", [("can_red", _drawn((19, 66), (16, 48), (25, 56), (32, 44), (39, 56), (48, 48), (45, 66))),
                          ("can_red", _drawn((19, 68.5), (45, 68.5), (45, 72), (19, 72)))]),
    "tysiek": ("can_yellow", [("mustard_dark", _drawn((19, 46), (45, 46), (45, 54), (36.5, 54), (36.5, 72), (27.5, 72), (27.5, 54), (19, 54)))]),
    "perelka": ("can_blue", [("can_blue", round_shape(11 * UNIT, 10)),
                             ("white", round_shape(4 * UNIT, 6, center=(-3 * UNIT, 3 * UNIT)))]),
}


def can(m, beer):
    """Puszka stojąca przodem do +Z, wysoka na 0.27."""
    color, badge = BEERS[beer]
    r, sides = CAN_RADIUS, CAN_SIDES
    m.lathe([(r * 0.78, 0), (r, 0.025)], (0, 0, 0), "metal_light", sides, caps=False)
    with m.shade(-0.1, 0.27):
        m.lathe([(r, 0.025), (r, 0.235)], (0, 0, 0), color, sides, caps=False)
    m.lathe([(r, 0.235), (r * 0.8, 0.265), (r * 0.8, 0.27), (r * 0.7, 0.262)], (0, 0, 0), "metal_light", sides)
    # Otwarta: ciemny otwór i zawleczka.
    m.tile((0.032, 0.026), (0, 0.2635, 0.026), "grey_dark", tone=0.3)
    m.tile((0.022, 0.04), (0, 0.268, -0.012), "metal", tone=0.9)
    m.wrap(round_shape(19 * UNIT, 10, 21 / 19), (0, 0.135, 0), r, sides, "white")
    for layer, (tint, outline) in enumerate(badge):
        m.wrap(outline, (0, 0.135, 0), r, sides, tint, lift=0.003 + layer * 0.0015)


def crushed_can(m, beer):
    """Zdeptana puszka: harmonijka z denkiem do góry na bakier."""
    color, _ = BEERS[beer]
    with m.shade(-0.06, 0.075):
        m.loft([(0, 0.082, 0.075, 0), (0.018, 0.1, 0.088, 0.004), (0.034, 0.08, 0.074, -0.004), (0.052, 0.104, 0.09, 0.004), (0.066, 0.08, 0.076, 0)],
               (0, 0, 0), color, sides=9)
    m.cylinder(0.078, 0.012, (0, 0.06, 0), "metal_light", top=0.07, sides=9, bevel=0, turn=(7, 0, 5))
    m.tile((0.034, 0.028), (0.002, 0.0765, 0.03), "grey_dark", tone=0.3, turn=(7, 0, 5))
    m.tile((0.022, 0.045), (0, 0.078, -0.015), "metal", tone=0.9, turn=(7, 25, 5))


def bottle(m, radius, shoulder, height, neck, color, cap, cap_height, sides=9, cap_radius=None):
    """Butelka: walec do wysokości `shoulder`, potem szyjka. Zakrętka jest na samej górze."""
    top = height - cap_height
    m.lathe([(radius * 0.86, 0), (radius, 0.012), (radius, shoulder), (neck, shoulder + (top - shoulder) * 0.55), (neck, top)],
            (0, 0, 0), color, sides)
    wide = cap_radius or neck * 1.3
    m.cylinder(wide, cap_height, (0, top, 0), cap, sides=sides, bevel=0)


def label(m, radius, sides, y, width, height, color, lift=0.0015):
    m.wrap([(-width / 2, 0), (width / 2, 0), (width / 2, height), (-width / 2, height)], (0, y, 0), radius, sides, color, lift)
