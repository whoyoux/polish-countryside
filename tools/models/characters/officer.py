"""Dzielnicowy Pałka: szeroka czapka, ciemne okulary, wąs i pałka przy pasie. Białe rękawice, pas i otok widać z daleka,
żeby gracz zdążył schować puszkę."""

import people

BUILD = "broad"


def build(m):
    people.body(m, top="blue_light", legs="navy", shoes="black", build=BUILD, sleeves="uniform", gloves="white", footwear="boots")
    people.tie(m, "navy", build=BUILD, bottom=0.94)
    people.jacket(m, "uniform", build=BUILD, lapels="uniform", open_to=0.98)
    people.belt(m, "white", build=BUILD, out=0.06, buckle="gold")
    people.cross_belt(m, "white", build=BUILD, out=0.05)
    people.head(m, brows="hair_brown", mood=16, nose=(0.19, 0.16, 0.18), lift=(0.035, 0.035))
    people.hair(m, "hair_brown", bottom=1.42, hat=True)
    people.glasses(m, "gold", radius=0.14, lenses="black")
    people.mustache(m, "hair_brown")
    people.peaked_cap(m, "uniform", band="white")
    _frown(m)
    _patches(m)
    _baton(m)
    _notebook(m)


def _frown(m):
    m.bone("head")
    m.tube([(-0.07, 1.275, 0.315), (0, 1.29, 0.33), (0.07, 1.275, 0.315)], [0.012, 0.02, 0.012], "skin_red", sides=6)


def _patches(m):
    """Zmyślone naszywki. W pozie wyjściowej ręce są w bok, więc góra rękawa to potem jego zewnętrzna strona."""
    for side, name in ((1, "l"), (-1, "r")):
        m.bone(f"upperarm.{name}")
        m.box((0.13, 0.03, 0.13), (side * 0.36, 1.25, 0), "gold", bevel=0.01, top=(0.8, 0.8))


def _baton(m):
    m.bone("hips")
    x, _, z = people.spot(people.on_torso(BUILD, 0.09), 0.7, 62)[0]
    m.rod((x, 0.8, z), (x + 0.06, 0.26, z + 0.04), 0.045, "black", sides=8, bevel=0.012)
    m.rod((x + 0.005, 0.7, z), (x + 0.012, 0.64, z + 0.005), 0.06, "gold", sides=8)


def _notebook(m):
    """Notes w kieszeni na piersi. Słaby długopis też tam jest."""
    m.chain("y", people.SPINE)
    (x, y, z), turn = people.spot(people.on_torso(BUILD, 0.045), 0.9, 34)
    m.box((0.13, 0.15, 0.04), (x, y, z), "yellow", bevel=0.01, turn=turn)
    m.shell([people.torso(BUILD, height, 0.085) for height in (0.83, 0.97)], (0, 0, 0), "uniform", arc=(21, 47), sides=3, square=people.SQUARE)
    m.rod((x + 0.085, y + 0.03, z - 0.02), (x + 0.085, y + 0.19, z - 0.03), 0.016, "red", sides=6)
