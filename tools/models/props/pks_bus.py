"""Autobus PKS, przodem do +Z. Koła to osobne części WheelFL, WheelFR, WheelBL i WheelBR z osią w swoim środku,
więc gra obraca je wokół X. Reflektory to LightFront, tylne lampy LightBack, a środek LightInside.
Napisy kładzie gra: kierunek ma środek w (0, 2.72, 4.61), a znak przewoźnika na bokach w (±1.23, 1.0, 0.6)."""

import parts

WHEEL = 0.48
AXLES = (("F", 2.75), ("B", -2.35))


def build(m):
    body(m)
    glass(m)
    front(m)
    rear(m)
    side_details(m)
    lights(m)
    for name, z in AXLES:
        for side, x in (("L", 1.03), ("R", -1.03)):
            wheel(m, f"Wheel{name}{side}", x, z)


def body(m):
    # Boki z wnękami na koła, a między nimi jeden kawałek podłogi.
    with m.shade(0.4, 3.0):
        m.box((2.0, 0.3, 9.0), (0, 0.42, 0), "metal_dark", bevel=0)
        for low, high in ((-4.6, -2.98), (-1.72, 2.12), (3.38, 4.6)):
            m.box((2.44, 0.75, high - low), (0, 0.4, (low + high) / 2), "red", bevel=0)
        # O włos niżej niż biały pas, bo pasażer widzi oba od środka.
        m.box((2.44, 0.48, 9.2), (0, 1.1, 0), "red", bevel=0)
        m.box((2.46, 0.3, 9.22), (0, 1.3, 0), "white", bevel=0)
        m.box((2.44, 0.42, 9.2), (0, 2.5, 0), "white", bevel=0)
        m.box((2.44, 0.18, 9.2), (0, 2.92, 0), "white", bevel=0, top=(0.86, 0.97))
    m.box((1.3, 0.12, 1.1), (0, 3.08, -1.8), "metal_light", bevel=0)
    # Słupki między oknami.
    for side in (-1, 1):
        for z in (-4.5, -3.1, -1.65, -0.2, 1.25, 2.7, 3.55, 4.5):
            for face in (-1, 1):
                plate(m, (0.14, 0.95), (side * 1.19 + face * 0.02, 1.58, z), "white", face * 90)


def plate(m, size, pos, color, turn, tone=0.6):
    """Sama widoczna strona blachy, z przodem obróconym o `turn`. Autobus ma ich tyle, że pudełka byłyby za drogie."""
    m.tile(size, (pos[0], pos[1] + size[1] / 2, pos[2]), color, tone, turn=(90, turn, 0))


def glass(m):
    m.part = "Glass"
    for side in (-1, 1):
        m.tile((9.0, 0.94), (side * 1.19, 2.05, 0), "blue_light", turn=(90, side * 90, 0))
    m.tile((2.24, 0.94), (0, 2.05, 4.56), "blue_light", turn=(90, 0, 0))
    m.tile((2.24, 0.94), (0, 2.05, -4.56), "blue_light", turn=(90, 180, 0))
    m.part = "Body"
    # Oparcia siedzeń i kierowca, który nie wydaje reszty: sama kierownica i kabina.
    for i in range(7):
        for turn in (0, 180):
            # Dwie strony w tym samym miejscu rzucałyby cień na siebie.
            plate(m, (2.0, 0.45), (0, 1.5, -3.9 + i * 0.95 + (-0.03 if turn else 0.03)), "blue" if i % 3 else "wine", turn, 0.4 if turn else 0.7)
    m.tube([(0.6 + x * 0.2, 1.72 + y * 0.12, 3.95 - y * 0.12) for x, y in ((1, 0), (0.5, 0.86), (-0.5, 0.86), (-1, 0), (-0.5, -0.86), (0.5, -0.86))], 0.02, "black", sides=3, closed=True)


def front(m):
    m.box((0.05, 0.94, 0.05), (0, 1.58, 4.57), "white", bevel=0)
    m.box((1.5, 0.32, 0.05), (0, 2.56, 4.6), "black", bevel=0)
    plate(m, (1.5, 0.34), (0, 0.72, 4.615), "metal_dark", 0)
    for y in (0.8, 0.92):
        plate(m, (1.4, 0.035), (0, y, 4.63), "metal_light", 0)
    for z, color in ((4.66, "metal_light"), (-4.66, "metal_dark")):
        m.box((2.5, 0.2, 0.18), (0, 0.4, z), color, bevel=0)
    plate(m, (0.56, 0.13), (0, 0.44, 4.755), "white", 0, 1)
    # Wycieraczki i lusterka na wysięgnikach.
    for x in (-0.85, 0.2):
        m.rod((x, 1.6, 4.6), (x + 0.5, 2.0, 4.6), 0.014, "black", sides=3)
    for side in (-1, 1):
        m.rod((side * 1.15, 2.7, 4.5), (side * 1.42, 2.55, 4.72), 0.02, "black", sides=3, caps=False)
        m.box((0.18, 0.42, 0.07), (side * 1.42, 2.12, 4.72), "black", bevel=0)


def rear(m):
    # Klapa silnika z żaluzją i palec na brudnej szybie.
    m.box((1.7, 0.75, 0.04), (0, 0.65, -4.61), "red", bevel=0)
    for i in range(4):
        plate(m, (1.3, 0.06), (0, 0.76 + i * 0.13, -4.64), "black", 180)
    m.rod((-0.8, 0.36, -4.5), (-0.8, 0.36, -4.82), 0.05, "rust", sides=5)


def side_details(m):
    # Drzwi z prawej strony (od pobocza), czyli od -X.
    for z in (3.88, -3.55):
        plate(m, (0.78, 1.95), (-1.235, 0.42, z), "metal_light", -90)
        for shift in (-0.18, 0.18):
            plate(m, (0.29, 1.6), (-1.24, 0.6, z + shift), "denim_dark", -90, 0.7)
    for side in (-1, 1):
        for z, wide in ((0.2, 1.5), (-1.0, 0.7)):
            plate(m, (wide, 0.42), (side * 1.225, 0.48, z), "can_red", side * 90, 0.45)
        for _, z in AXLES:
            # Nadkole i zardzewiały rant.
            plate(m, (1.3, 0.06), (side * 1.235, 1.12, z), "rust", side * 90)
            plate(m, (1.26, 0.7), (side * 1.01, 0.42, z), "black", side * 90, 0.2)


def lights(m):
    m.part = "LightFront"
    for side in (-1, 1):
        m.lathe([(0.15, 0), (0.12, 0.04)], (side * 0.95, 0.86, 4.6), "light_warm", sides=7, turn=(90, 0, 0))
    m.part = "LightBack"
    for side in (-1, 1):
        plate(m, (0.16, 0.36), (side * 1.05, 0.8, -4.62), "red_bright", 180, 0.8)
    m.part = "LightInside"
    m.box((0.2, 0.04, 7.0), (0, 2.46, 0), "light_warm", bevel=0)
    m.part = "Body"


def wheel(m, part, x, z):
    m.part = part
    m.pivots[part] = (x, WHEEL, z)
    side = 1 if x > 0 else -1
    turn = (0, 0, -90 * side)
    with m.at((x - side * 0.15, WHEEL, z), turn):
        m.lathe([(WHEEL, 0), (WHEEL, 0.3)], (0, 0, 0), "black", sides=10)
        m.lathe([(0.27, 0), (0.11, 0.05), (0, 0.05)], (0, 0.3, 0), "metal_light", sides=6, caps=False)
    m.part = "Body"
