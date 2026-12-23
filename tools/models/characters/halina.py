"""Pani Halina, wiejskie radio: wałki nad czołem, okulary, a na szyi lornetka. Do ptaków."""

import people


def build(m):
    people.body(m, top="white", legs="wall_pink", shoes="wine", sleeves="purple")
    people.skirt(m, "cloth_grey")
    people.jacket(m, "purple", lapels="purple", buttons="gold", bottom=0.5, open_to=0.9, out=0.055)
    people.head(m, brows="hair_grey", mood=-6, nose=(0.13, 0.14, 0.24), lift=(0.075, 0.045))
    people.smile(m, "red", width=0.16)
    people.hair(m, "hair_white")
    people.low_bun(m, "hair_white")
    people.curlers(m, "pink", "hair_white")
    people.glasses(m, "wine")
    _binoculars(m)


def _binoculars(m):
    m.chain("y", people.SPINE)
    for side in (1, -1):
        m.tube([(side * 0.09, 0.98, 0.345), (side * 0.14, 1.07, 0.295), (side * 0.17, 1.14, 0.235), (side * 0.17, 1.24, 0.1)], 0.02, "wood_dark", sides=5)
    m.bone("spine")
    tilt = (-32, 0, 0)
    for side in (1, -1):
        m.lathe([(0.085, 0), (0.09, 0.02), (0.09, 0.09), (0.062, 0.14), (0.06, 0.22), (0.07, 0.225), (0.07, 0.26)], (side * 0.095, 0.78, 0.415), "black",
                sides=10, turn=tilt)
        m.cylinder(0.068, 0.012, (side * 0.095, 0.772, 0.42), "blue_light", sides=10, bevel=0, turn=tilt)
    m.box((0.1, 0.09, 0.06), (0, 0.89, 0.345), "metal", bevel=0.01, turn=tilt)
