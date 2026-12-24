"""Dwa metry rowu wzdłuż drogi (X). Rów leży na z od -0.7 (droga) do 0.7 (posesje) i nie ma dziury w ziemi,
bo ta jest płaska: głębię udaje ciemne dno między trawiastymi brzegami. Dno jest na ziemi, żeby było widać puszki."""

import parts


def build(m):
    pick = m.random.uniform
    parts.ground(m, [(-1, -0.58), (1, -0.58), (1, 0.4), (-1, 0.4)], 0.008, "grass", tone=0.12)
    # Woda stoi tylko w połowie.
    edge = [(-1, -0.2), (-0.5, -0.3), (0.1, -0.24), (0.6, -0.3), (1, -0.2)]
    parts.ground(m, edge + [(1, 0.12), (0.5, 0.2), (-0.1, 0.14), (-0.6, 0.2), (-1, 0.12)], 0.012, "dirt", tone=0.15)
    parts.ground(m, [(-0.85, -0.1), (-0.3, -0.16), (0.35, -0.12), (0.7, 0.0), (0.3, 0.07), (-0.4, 0.06)], 0.016, "denim", tone=0.45)
    bank(m, -0.55, 0.16, 0.045)
    bank(m, 0.55, 0.3, 0.12)
    for i in range(7):
        x, z = pick(-0.95, 0.95), pick(0.34, 0.66)
        for lean in (-1, 0, 1):
            m.rod((x + lean * 0.04, 0.06, z), (x + lean * 0.12, pick(0.2, 0.34), z + pick(-0.08, 0.05)), 0.02, ("leaves", "grass", "green")[i % 3], sides=3, top=0, caps=False)


def bank(m, z, wide, high):
    """Garb ziemi z trawą, o stałych końcach, żeby kolejne odcinki się schodziły."""
    rings = [(-1, 1), (-0.5, 0.8), (0, 1.15), (0.5, 0.85), (1, 1)]
    for (x1, a), (x2, b) in zip(rings, rings[1:]):
        for (z1, y1), (z2, y2) in (((-1, 0), (-0.3, 1)), ((-0.3, 1), (0.35, 0.9)), ((0.35, 0.9), (1, 0))):
            slab(m, [(x1, z + z1 * wide / 2 * a, y1 * high * a), (x1, z + z2 * wide / 2 * a, y2 * high * a),
                     (x2, z + z2 * wide / 2 * b, y2 * high * b), (x2, z + z1 * wide / 2 * b, y1 * high * b)], high)


def slab(m, corners, high):
    import bmesh
    mesh = bmesh.new()
    mesh.faces.new([mesh.verts.new((x, y, z)) for x, z, y in corners])
    with m.shade(-high * 0.8, high * 1.4):
        m._add(mesh, (0, 0, 0), (0, 0, 0), "grass", 0.0, 1, closed=False)
