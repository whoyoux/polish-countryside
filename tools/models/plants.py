"""Części roślin: gałęzie świerka, źdźbła, kłosy. Wszystko, czym ma ruszać wiatr, trafia do części Leaves.

Drzewo ma początek pnia w zerze, około 6 metrów wysokości i koronę zaczynającą się nad głową gracza."""

from math import cos, pi, sin

import bmesh


def tier(m, radius, height, y, color, sides=12, droop=0.25, lean=(0, 0), turn=0.0):
    """Jedno piętro świerka: stożek z ząbkami, których czubki zwisają, i ciemnym spodem."""
    mesh = bmesh.new()
    rim = []
    for i in range(sides):
        angle = i / sides * 2 * pi + turn
        far = radius * (1.0 if i % 2 else 0.74) * m.random.uniform(0.92, 1.08)
        rim.append(mesh.verts.new((cos(angle) * far, y - (droop if i % 2 else 0), sin(angle) * far)))
    top = mesh.verts.new((lean[0], y + height, lean[1]))
    under = mesh.verts.new((0, y + height * 0.22, 0))
    for i in range(sides):
        j = (i + 1) % sides
        mesh.faces.new((rim[j], rim[i], top))
        mesh.faces.new((rim[i], rim[j], under))
    m._add(mesh, (0, 0, 0), (0, 0, 0), color, 0.0, 1)


def blade(m, foot, tip, width, color):
    """Źdźbło: trójkątna igła, trzy trójkąty."""
    m.rod(foot, tip, width, color, sides=3, top=0, caps=False)


def tuft(m, count, reach, height, width, colors):
    """Kępa źdźbeł rozchylonych na boki."""
    pick = m.random.uniform
    for i in range(count):
        angle = i / count * 2 * pi + pick(-0.3, 0.3)
        near, far, tall = reach * pick(0.1, 0.5), reach * pick(0.7, 1.2), height * pick(0.65, 1.1)
        blade(m, (cos(angle) * near, width * 0.6, sin(angle) * near), (cos(angle) * far, tall, sin(angle) * far), width, colors[i % len(colors)])


def crown(m, balls, colors):
    """Korona z kilku nieforemnych brył: (środek X, dół, środek Z, szerokość, wysokość)."""
    for i, (x, y, z, wide, tall) in enumerate(balls):
        m.ball((wide, tall, wide * 0.94), (x, y, z), colors[i % len(colors)], sides=7, rings=4, wobble=0.09, turn=(0, i * 67, 0))


def apples(m, spots):
    """Jabłka na wierzchu korony. Co trzecie jest jeszcze żółte."""
    for i, (x, y, z) in enumerate(spots):
        m.ball((0.2, 0.2, 0.2), (x, y, z), "red_bright" if i % 3 else "yellow_bright", sides=5, rings=2)


# Czarne kreski na brzozie: wysokość i kąt.
MARKS = ((0.55, 20), (0.95, 200), (1.3, 95), (1.75, 310), (2.1, 40), (2.5, 160))


def bark_marks(m, radius):
    for y, turn in MARKS:
        with m.at((0, y, 0), (0, turn, 0)):
            m.tile((radius * 1.1, 0.07), (0, 0, radius * 0.96), "black", turn=(90, 0, 0))
