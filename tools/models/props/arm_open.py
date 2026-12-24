"""Ta sama ręka gracza co arm, ale z otwartą dłonią i rozstawionymi palcami (gest „Pomachaj”).

Palce idą w stronę +Z, a wierzch dłoni patrzy w górę.
"""

GRIP = 0.1
# Palec od wskazującego: skąd i dokąd (x, z).
FINGERS = [((0.02, 0.05), (-0.035, 0.285)), ((0.068, 0.07), (0.047, 0.335)), ((0.116, 0.065), (0.132, 0.32)), ((0.158, 0.04), (0.212, 0.245))]


def build(m):
    with m.shade(-0.1, 0.24):
        m.ball((0.215, 0.105, 0.24), (0.09, GRIP - 0.0525, -0.02), "skin", sides=10, rings=6, square=0.35)
        for (x, z), (to_x, to_z) in FINGERS:
            m.tube([(x, GRIP, z - 0.04), ((x + to_x) / 2, GRIP + 0.014, (z + to_z) / 2), (to_x, GRIP - 0.004, to_z)], 0.0285, "skin", sides=7)
        m.tube([(0.03, GRIP - 0.01, -0.09), (-0.05, GRIP, -0.02), (-0.11, GRIP + 0.004, 0.075)], 0.031, "skin", sides=7)
        m.rod((0.1, GRIP, -0.07), (0.17, GRIP - 0.01, -0.24), 0.062, "skin", sides=9, top=0.07)
    m.part = "Sleeve"
    m.rod((0.142, GRIP - 0.006, -0.17), (0.46, GRIP, -1.0), 0.088, "tint", sides=10, top=0.11)
    m.rod((0.128, GRIP - 0.004, -0.137), (0.146, GRIP - 0.007, -0.18), 0.095, "tint", sides=10, top=0.095)
