"""Zeszyt z długami, przywiązany sznurkiem do gwoździa, żeby nikt go nie wyniósł. Obok ogryzek ołówka."""


def build(m):
    m.box((0.23, 0.035, 0.31), (0, 0, 0), "white", bevel=0, turn=(0, 14, 0))
    m.box((0.245, 0.012, 0.325), (0, 0.035, 0), "blue", bevel=0.004, turn=(0, 14, 0))
    m.box((0.14, 0.004, 0.08), (-0.02, 0.047, -0.06), "white", bevel=0, turn=(0, 14, 0))
    for z in (-0.075, -0.05):
        m.box((0.1, 0.002, 0.008), (-0.02, 0.051, z), "red", bevel=0, turn=(0, 14, 0))
    m.rod((-0.03, 0.058, 0.13), (0.09, 0.058, 0.03), 0.011, "yellow_bright", sides=6)
    m.rod((0.09, 0.058, 0.03), (0.11, 0.058, 0.013), 0.011, "bread", sides=6, top=0.002)
    # Sznurek: od okładki, po blacie, do gwoździa.
    points = [(-0.09, 0.05, -0.13), (-0.16, 0.012, -0.18), (-0.25, 0.008, -0.13), (-0.3, 0.008, -0.02), (-0.36, 0.008, 0.02), (-0.4, 0.05, -0.02)]
    for start, end in zip(points, points[1:]):
        m.rod(start, end, 0.008, "straw", sides=4, caps=False)
    m.rod((-0.4, 0, -0.02), (-0.41, 0.075, -0.02), 0.009, "metal_light", sides=5)
    m.cylinder(0.022, 0.01, (-0.411, 0.073, -0.02), "metal", sides=6, bevel=0)
