"""Taczka z budowy, której nikt nie skończył. Uchwyty są z tyłu (+Z), od strony gracza, koło z przodu (-Z)."""


def build(m):
    # Misa: szersza u góry, z pochyłym przodem.
    low, high, y0, y1 = (0.2, -0.36, 0.2), (0.34, -0.66, 0.34), 0.36, 0.62
    corners = [(-1, 1), (1, 1), (1, 2), (-1, 2)]
    bottom = [(sx * low[0], y0, low[k]) for sx, k in corners]
    top = [(sx * high[0], y1, high[k]) for sx, k in corners]
    m.box((0.42, 0.02, 0.58), (0, y0 + 0.01, -0.08), "green", bevel=0)
    for i in range(4):
        a, b, c, d = bottom[i], bottom[(i + 1) % 4], top[(i + 1) % 4], top[i]
        for k in range(5):
            s, t = k / 5, (k + 1) / 5
            left = [a[j] + (d[j] - a[j]) * (s + t) / 2 for j in range(3)]
            right = [b[j] + (c[j] - b[j]) * (s + t) / 2 for j in range(3)]
            m.rod(left, right, 0.034, "rust" if (i * 5 + k) % 7 == 3 else "green", sides=4)
    m.tube(top, 0.022, "metal_light", sides=4, closed=True)
    # Rama: dwa dyszle zbiegające się przy kole.
    for side in (-1, 1):
        m.tube([(side * 0.07, 0.2, -0.82), (side * 0.17, 0.33, -0.36), (side * 0.22, 0.36, 0.22), (side * 0.29, 0.72, 0.86)], 0.02, "metal", sides=5)
        m.rod((side * 0.28, 0.66, 0.76), (side * 0.3, 0.76, 0.94), 0.028, "can_red", sides=6)
        m.tube([(side * 0.21, 0.36, 0.1), (side * 0.24, 0.02, 0.26), (side * 0.22, 0.36, 0.36)], 0.016, "metal", sides=4)
    m.rod((-0.23, 0.03, 0.26), (0.23, 0.03, 0.26), 0.014, "metal", sides=4)
    # Koło lekko scentrowane, więc skrzypi.
    with m.at((0, 0.2, -0.82), (0, 4, 3)):
        m.cylinder(0.2, 0.09, (-0.045, 0, 0), "black", sides=12, bevel=0.015, turn=(0, 0, -90))
        m.cylinder(0.1, 0.1, (-0.05, 0, 0), "can_yellow", sides=8, bevel=0, turn=(0, 0, -90))
    m.rod((-0.09, 0.2, -0.82), (0.09, 0.2, -0.82), 0.014, "metal_light", sides=5)
