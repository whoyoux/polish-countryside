"""Regał chłodniczy na piwo: pięć półek, podświetlany kaseton na napis i jedna szyba, której nikt nie domyka.
Wierzch półki numer i jest na wysokości 0.27 + 0.5 * i, a jej przednia krawędź na z = 0.3."""


def build(m):
    m.box((3.6, 2.7, 0.06), (0, 0.0, -0.32), "white", bevel=0)
    for side in (-1, 1):
        m.box((0.1, 2.78, 0.72), (side * 1.83, 0, 0), "metal_light", bevel=0.02)
        m.box((0.02, 0.5, 0.4), (side * 1.885, 1.6, 0.02), "blue_bright", bevel=0)
    m.box((3.56, 0.14, 0.62), (0, 0, 0), "grey_dark", bevel=0)
    for i in range(10):
        m.box((0.2, 0.05, 0.02), (-1.58 + i * 0.35, 0.045, 0.315), "metal", bevel=0)
    for i in range(5):
        y = 0.15 + i * 0.5
        m.box((3.56, 0.12, 0.56), (0, y, 0), "metal_light", bevel=0)
        m.box((3.56, 0.12, 0.025), (0, y, 0.295), "white", bevel=0)
        m.box((3.56, 0.02, 0.03), (0, y - 0.01, 0.3), "blue_bright", bevel=0)
    # Kaseton: gra pisze na nim na wysokości 3.02, z = 0.42.
    m.box((3.76, 0.1, 0.74), (0, 2.7, 0), "metal_light", bevel=0.02)
    m.box((3.76, 0.46, 0.5), (0, 2.79, 0.1), "blue_bright", bevel=0.03)
    m.part = "LightHeader"
    m.box((3.56, 0.34, 0.02), (0, 2.85, 0.35), "blue_bright", bevel=0)
    # Świetlówki: pod dachem i w pionie przy bokach.
    m.part = "LightTube"
    m.cylinder(0.03, 3.4, (1.7, 2.66, 0.24), "light_cold", sides=6, bevel=0, turn=(0, 0, 90))
    for x in (-1.75, 1.75):
        m.cylinder(0.022, 2.3, (x, 0.3, 0.26), "light_cold", sides=5, bevel=0)
    m.part = "Body"
    # Szyba zsunięta na lewo, na szynach u góry i u dołu.
    for y in (0.12, 2.68):
        m.box((3.6, 0.04, 0.08), (0, y, 0.37), "metal", bevel=0)
    for x in (-1.76, -0.96):
        m.box((0.06, 2.54, 0.04), (x, 0.15, 0.37), "metal", bevel=0)
    m.box((0.05, 0.4, 0.06), (-0.95, 1.2, 0.4), "grey_dark", bevel=0.01)
    # Szron, którego nikt nie skrobie, i kałuża pod spodem.
    for x, wide in ((1.2, 0.5), (1.55, 0.35), (0.7, 0.3)):
        m.ball((wide, 0.12, 0.2), (x, 2.6, -0.14), "light_cold", sides=6, rings=3, wobble=0.1)
    m.prism([(0.34, 0), (0.25, 0.14), (0.02, 0.17), (-0.2, 0.12), (-0.36, 0.02), (-0.22, -0.1), (0.1, -0.13)], 0.012, (1.0, 0.036, 0.5), "sky", turn=(90, 0, 0))
    m.part = "Glass"
    m.box((0.76, 2.5, 0.012), (-1.36, 0.17, 0.37), "blue_light", bevel=0)
