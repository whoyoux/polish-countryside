"""Inspektor z gminy: szary garnitur, łysina z zaczeską, okulary na czubku nosa i teczka pod pachą.
Pomarańczowa kamizelka z odblaskami ostrzega, że idzie kontrola."""

import people


def build(m):
    people.body(m, top="white", legs="cloth_grey", shoes="black", sleeves="cloth_grey")
    people.tie(m, "wine")
    people.jacket(m, "orange", lapels="orange", open_to=0.95)
    people.head(m, brows="hair_grey", mood=12, nose=(0.17, 0.2, 0.2), lift=(0.05, 0.0), nose_color="skin_red")
    people.comb_over(m, "hair_grey")
    people.glasses(m, "black", radius=0.125)
    people.mustache(m, "hair_grey")
    _reflectors(m)
    _badge(m)
    _clipboard(m)


def _reflectors(m):
    """Srebrny pas dookoła kamizelki."""
    m.chain("y", people.HEM + people.SPINE[1:])
    for low in (0.52, 0.74):
        m.shell([people.torso("slim", height, 0.045) for height in (low, low + 0.06)], (0, 0, 0), "metal_light", arc=(16, 344), sides=18, depth=0.02, square=people.SQUARE)


def _badge(m):
    m.bone("chest")
    people.stud(m, people.on_torso("slim", 0.05), 0.98, 36, (0.14, 0.18, 0.03), "white", sides=4)
    people.stud(m, people.on_torso("slim", 0.065), 1.0, 36, (0.07, 0.07, 0.03), "red", sides=6)


def _clipboard(m):
    """Podkładka z protokołem w lewej ręce. W pozie wyjściowej ręka jest w bok, więc dół dłoni to potem przód."""
    m.bone("hand.l")
    m.box((0.34, 0.03, 0.44), (0.86, 0.93, 0.16), "wood_light", bevel=0.008)
    m.box((0.29, 0.012, 0.36), (0.86, 0.92, 0.17), "white", bevel=0)
    for row in range(4):
        m.box((0.2, 0.006, 0.02), (0.86, 0.916, 0.06 + row * 0.07), "grey_dark", bevel=0)
    m.box((0.12, 0.03, 0.05), (0.86, 0.91, -0.03), "metal", bevel=0.006)
