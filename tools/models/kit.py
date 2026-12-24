"""Klocki do budowania modeli w Blenderze. Układ jest taki jak w grze i w builder.gd:
X w prawo, Y w górę, Z do przodu, metry, a pozycja klocka to środek jego podstawy.
"""

import contextlib
import math
import os
import pathlib
import random
import struct

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

import glb
import palette

# Szkielet wszystkich ludzi. Robi go extract_animations.py. Zwierzęta mają własny (patrz rig.py).
RIG = pathlib.Path(__file__).resolve().parents[2] / "assets" / "animations" / "people.glb"
# Gra -> Blender: przód modelu (+Z) to w Blenderze -Y, a eksport glTF odwraca to z powrotem.
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
# Krawędzie ostrzejsze niż ten kąt zostają twarde.
SHARP = math.radians(50)
# Dane o kościach w drodze przez eksporter Blendera (patrz _attach_rig).
MAX_BONES = 4
JOINTS = [f"_JOINT_{i}" for i in range(MAX_BONES)]
WEIGHTS = [f"_WEIGHT_{i}" for i in range(MAX_BONES)]
# Na jakiej szerokości wokół środka ciała ubranie dzieli się między lewą i prawą nogę.
SPLIT = 0.22


class Model:
    """Zbiera klocki i zapisuje je jako jeden plik .glb.

    Klocki trafiają do wybranej części (`self.part = "Drzwi"`), a każda część to w grze osobny węzeł o tej nazwie.
    Osobnych części potrzebuje tylko to, co gra ma ruszać, chować albo zapalać. Część o nazwie zaczynającej się
    na "Glass" jest przezroczystą szybą, bez względu na podany kolor, na "Light" świeci własnym światłem, a na "Leaves"
    ma osobny materiał, żeby gra mogła nią ruszać na wietrze.
    """

    def __init__(self, seed=1410):
        self.part = "Body"
        # Własny szkielet zwierzęcia (rig.Rig), ustawiany przed pierwszym klockiem. None to szkielet ludzi.
        self.rig = None
        self.random = random.Random(seed)
        self._parts = {}
        # Części, które gra obraca wokół własnego środka: nazwa -> punkt.
        self.pivots = {}
        self._bones = None
        self._axis = 1
        self._split = SPLIT
        self._boneless = False
        self._place = Matrix.Identity(4)
        self._shade = None

    # --- ustawianie grup klocków ---

    @contextlib.contextmanager
    def at(self, pos, turn=(0, 0, 0)):
        """Klocki w środku bloku `with` mają początek układu w `pos` i są razem obrócone. Można zagnieżdżać."""
        before = self._place
        self._place = before @ Matrix.Translation(Vector(pos)) @ _turn(turn)
        yield
        self._place = before

    @contextlib.contextmanager
    def shade(self, low, high):
        """Wspólny gradient od wysokości `low` do `high`. Ściana złożona z kilku klocków wygląda wtedy na jedną."""
        before, self._shade = self._shade, (low, high)
        yield
        self._shade = before

    # --- kości (tylko postacie) ---

    def bone(self, name):
        """Kolejne klocki ruszają się sztywno z tą kością."""
        self._bones = [(0.0, name)]

    def chain(self, axis, stops, split=SPLIT):
        """Kolejne klocki gną się między kośćmi. `stops` to rosnące pary (współrzędna na osi, kość).

        Między dwoma punktami wpływ płynnie przechodzi z jednej kości na drugą. Nazwa z gwiazdką, np. "upperleg.*",
        to lewa i prawa kość naraz, każda po swojej stronie. Tak dół spódnicy idzie za obiema nogami. `split` to szerokość
        pasa pośrodku, w którym lewa strona przechodzi w prawą: szeroki daje miękki materiał, wąski osobne nogawki.
        """
        assert [at for at, _ in stops] == sorted(at for at, _ in stops), stops
        self._axis = "xyz".index(axis)
        self._bones = list(stops)
        self._split = split

    # --- klocki ---

    def box(self, size, pos, color, bevel=0.02, turn=(0, 0, 0), top=(1, 1), segments=1):
        """Prostopadłościan. `top` zwęża górę w X i Z: (0, 1) daje dach dwuspadowy z kalenicą wzdłuż Z."""
        mesh = bmesh.new()
        bmesh.ops.create_cube(mesh, size=1.0)
        for vert in mesh.verts:
            wide = top if vert.co.y > 0 else (1, 1)
            vert.co = Vector((vert.co.x * size[0] * wide[0], (vert.co.y + 0.5) * size[1], vert.co.z * size[2] * wide[1]))
        if 0 in top:
            bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=1e-5)
        self._add(mesh, pos, turn, color, bevel, segments)

    def cylinder(self, radius, height, pos, color, top=None, sides=12, bevel=0.015, turn=(0, 0, 0)):
        """Walec albo ścięty stożek, gdy podasz promień góry `top` (0 daje szpic)."""
        self.lathe([(radius, 0), (radius if top is None else top, height)], pos, color, sides, bevel, turn)

    def rod(self, start, end, radius, color, sides=6, bevel=0.0, top=None, caps=True):
        """Pręt od punktu do punktu: drut, ołówek, kij. `caps=False` pomija końce, gdy chowają się w czymś innym."""
        along = Vector(end) - Vector(start)
        turn = Vector((0, 1, 0)).rotation_difference(along).to_euler("XYZ")
        end_radius = radius if top is None else top
        self._add(_loft([(0, radius, radius, 0), (along.length, end_radius, end_radius, 0)], sides, 0.0, caps),
                  start, [math.degrees(a) for a in turn], color, bevel, 1)

    def tube(self, points, radius, color, sides=6, closed=False):
        """Rurka przez kolejne punkty: sznurek, oprawka okularów, pasmo włosów. `radius` to liczba albo lista, osobna
        dla każdego punktu (0 daje szpic), a `closed` łączy koniec z początkiem.
        """
        sizes = radius if isinstance(radius, list) else [radius] * len(points)
        self._add(_tube([Vector(p) for p in points], sizes, sides, closed), (0, 0, 0), (0, 0, 0), color, 0.0, 1)

    def lathe(self, profile, pos, color, sides=12, bevel=0.0, turn=(0, 0, 0), caps=True):
        """Bryła obrotowa, np. butelka. `profile` to punkty (promień, wysokość) od dołu do góry."""
        self.loft([(height, radius, radius, 0) for radius, height in profile], pos, color, sides, bevel, turn, caps=caps)

    def loft(self, rings, pos, color, sides=12, bevel=0.0, turn=(0, 0, 0), square=0.0, caps=True):
        """Bryła z owalnych przekrojów od dołu do góry: (wysokość, promień X, promień Z, przesunięcie Z).

        `square` od 0 do 1 zmienia owal w zaokrąglony prostokąt.
        """
        self._add(_loft(rings, sides, square, caps), pos, turn, color, bevel, 1)

    def shell(self, rings, pos, color, arc, sides=8, depth=0.05, square=0.0, turn=(0, 0, 0)):
        """Wycinek takiej bryły, np. fartuch na brzuchu. `arc` to kąty (od, do) w stopniach, 0 to przód, 90 prawa strona,
        albo lista takich par, osobna dla każdego przekroju, np. dla linii włosów.

        Brzegi zawijają się do środka na głębokość `depth`, więc płat nałożony na ciało wygląda na gruby.
        """
        arcs = arc if isinstance(arc, list) else [arc] * len(rings)
        self._add(_shell(rings, sides, square, arcs, depth), pos, turn, color, 0.0, 1, closed=False)

    def ball(self, size, pos, color, sides=8, rings=5, turn=(0, 0, 0), wobble=0.0, square=0.0):
        """Elipsoida o wymiarach `size`. `wobble` rozrzuca wierzchołki, np. dla worka albo korony drzewa,
        a `square` od 0 do 1 zmienia ją w pudełko o miękkich rogach, np. głowę.
        """
        profile = []
        for i in range(rings + 1):
            angle = i / rings * math.pi
            radius = _bulge(math.sin(angle), square) * 0.5
            profile.append((0.5 - _bulge(math.cos(angle), square) * 0.5, radius, radius, 0))
        mesh = _loft(profile, sides, square)
        for vert in mesh.verts:
            shift = 1.0 + self.random.uniform(-wobble, wobble)
            vert.co = Vector((vert.co.x * size[0] * shift, ((vert.co.y - 0.5) * shift + 0.5) * size[1], vert.co.z * size[2] * shift))
        self._add(mesh, pos, turn, color, 0.0, 1)

    def prism(self, outline, depth, pos, color, bevel=0.0, turn=(0, 0, 0)):
        """Płaski kształt o grubości `depth`: szczyt domu, łuk okna, ząbek markizy. `outline` to punkty (x, y) po kolei,
        liczone od `pos`, a grubość rozkłada się po równo w przód i w tył."""
        mesh = bmesh.new()
        front, back = [[mesh.verts.new((x, y, side * depth * 0.5)) for x, y in outline] for side in (1, -1)]
        mesh.faces.new(front)
        mesh.faces.new(back[::-1])
        for i in range(len(outline)):
            j = (i + 1) % len(outline)
            mesh.faces.new([front[j], front[i], back[i], back[j]])
        self._add(mesh, pos, turn, color, bevel, 1, ordered=True)

    def wrap(self, outline, pos, radius, sides, color, lift=0.0015, turn=(0, 0, 0)):
        """Naklejka na bryle z `lathe` albo `cylinder` o tym samym promieniu i liczbie boków: etykieta, znaczek.
        `outline` to punkty (x, y) od środka przodu, a x idzie po obwodzie. Większe `lift` kładzie ją na poprzedniej."""
        mesh = bmesh.new()
        mesh.faces.new([mesh.verts.new((x, y, 0)) for x, y in outline])
        chord = 2 * radius * math.sin(math.pi / sides)
        reach = max(abs(x) for x, _ in outline)
        bmesh.ops.triangulate(mesh, faces=mesh.faces, ngon_method="EAR_CLIP")
        for i in range(math.ceil(reach / chord)):
            for x in (-(i + 0.5) * chord, (i + 0.5) * chord):
                bmesh.ops.bisect_plane(mesh, geom=mesh.verts[:] + mesh.edges[:] + mesh.faces[:], plane_co=(x, 0, 0), plane_no=(1, 0, 0))
        # Kawałki jednego koloru na tej samej ściance łączą się z powrotem, żeby nie mnożyć trójkątów.
        cuts = [(i + 0.5) * chord for i in range(-sides, sides)]
        inner = [e for e in mesh.edges if len(e.link_faces) == 2
                 and not any(all(abs(v.co.x - cut) < 1e-6 for v in e.verts) for cut in cuts)]
        bmesh.ops.dissolve_edges(mesh, edges=inner, use_verts=False)
        for vert in mesh.verts:
            facet = round(vert.co.x / chord)
            along = vert.co.x - facet * chord
            angle = facet * math.tau / sides
            out = radius * math.cos(math.pi / sides) + lift
            vert.co = Vector((math.sin(angle) * out + math.cos(angle) * along, vert.co.y, math.cos(angle) * out - math.sin(angle) * along))
        self._add(mesh, pos, turn, color, 0.0, 1, closed=False, tone=0.8, ordered=True)

    def flat(self, outline, pos, color):
        """Sam przód płaskiego kształtu, widoczny od +Z: firanka, plama. Tańszy od `prism`, bo nie ma grubości."""
        mesh = bmesh.new()
        turned = sum(x1 * y2 - x2 * y1 for (x1, y1), (x2, y2) in zip(outline, outline[1:] + outline[:1])) > 0
        mesh.faces.new([mesh.verts.new((x, y, 0)) for x, y in (outline if turned else outline[::-1])])
        self._add(mesh, pos, (0, 0, 0), color, 0.0, 1, closed=False)

    def ring(self, size, thick, depth, pos, color):
        """Prostokątna rama bez pleców: okno, obraz. `pos` to środek dolnej krawędzi, a `size` wymiar z zewnątrz."""
        mesh = bmesh.new()

        def loop(shrink, z):
            wide, low, high = size[0] / 2 - shrink, shrink, size[1] - shrink
            return [mesh.verts.new((x, y, z)) for x, y in ((-wide, low), (wide, low), (wide, high), (-wide, high))]

        rows = [loop(0, -depth / 2), loop(0, depth / 2), loop(thick, depth / 2), loop(thick, -depth / 2)]
        for near, far in zip(rows, rows[1:]):
            for i in range(4):
                j = (i + 1) % 4
                mesh.faces.new([near[i], near[j], far[j], far[i]])
        self._add(mesh, pos, (0, 0, 0), color, 0.0, 1, closed=False)

    def tile(self, size, pos, color, tone=0.75, turn=(0, 0, 0)):
        """Sam prostokąt widoczny z góry, dwa trójkąty: kafel, płyta chodnika, a z `turn=(90, 0, 0)` cegła na ścianie.
        `tone` od 0 do 1 rozjaśnia go w ramach koloru."""
        mesh = bmesh.new()
        wide, deep = size[0] * 0.5, size[1] * 0.5
        mesh.faces.new([mesh.verts.new((x, 0, z)) for x, z in ((-wide, deep), (wide, deep), (wide, -deep), (-wide, -deep))])
        self._add(mesh, pos, turn, color, 0.0, 1, closed=False, tone=tone)

    # --- składanie i zapis ---

    def _add(self, mesh, pos, turn, color, bevel, segments, closed=True, tone=None, ordered=False):
        if closed:
            bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
        edges = set()
        if bevel > 0:
            sharp = [e for e in mesh.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > SHARP]
            made = bmesh.ops.bevel(mesh, geom=sharp, offset=bevel, segments=segments, profile=0.5, affect="EDGES", clamp_overlap=True)
            edges = set(made["faces"])
        mesh.transform(self._place @ Matrix.Translation(Vector(pos)) @ _turn(turn))

        # Gradient idzie od dołu do góry klocka, po obrocie, więc cień zawsze jest na dole.
        heights = [v.co.y for v in mesh.verts]
        low, high = self._shade or (min(heights), max(heights))
        span = max(high - low, 1e-5)
        uvs = mesh.loops.layers.uv.new("UVMap")
        for face in mesh.faces:
            face.smooth = True
            for loop in face.loops:
                height = (loop.vert.co.y - low) / span if tone is None else tone
                loop[uvs].uv = palette.uv(color, height, face in edges)
        # Eksporter też dzieli ściany na trójkąty, ale za każdym razem trochę inaczej.
        bmesh.ops.triangulate(mesh, faces=mesh.faces, quad_method="FIXED", ngon_method="EAR_CLIP")
        if ordered:
            # Fazowanie wielokąta zwraca ściany za każdym razem w innej kolejności, a plik ma być zawsze ten sam.
            order = sorted(mesh.faces, key=lambda face: sorted(tuple(round(c, 5) for c in vert.co) for vert in face.verts))
            place = {face: i for i, face in enumerate(order)}
            mesh.faces.sort(key=lambda face: place[face])
        for edge in mesh.edges:
            edge.smooth = len(edge.link_faces) == 2 and edge.calc_face_angle(0) < SHARP
        if not self._bones:
            self._boneless = True
        else:
            layers = [mesh.verts.layers.float.new(name) for name in JOINTS + WEIGHTS]
            for vert in mesh.verts:
                shares = _shares(self._bones, vert.co[self._axis], vert.co.x, self._split, self.rig.joint if self.rig else _joint)
                shares += [(0, 0.0)] * (MAX_BONES - len(shares))
                for layer, value in zip(layers, [joint for joint, _ in shares] + [share for _, share in shares]):
                    vert[layer] = value

        pivot = Vector(self.pivots.get(self.part, (0, 0, 0)))
        mesh.transform(TO_BLENDER @ Matrix.Translation(-pivot))
        normals = _weighted_normals(mesh)
        data = bpy.data.meshes.new(self.part)
        mesh.to_mesh(data)
        mesh.free()
        data.normals_split_custom_set(normals)
        piece = bpy.data.objects.new(self.part, data)
        piece.location = TO_BLENDER @ pivot
        self._parts.setdefault(self.part, []).append(piece)

    def save(self, path, palette_path):
        """Zapisuje model. Paleta zostaje osobnym plikiem, do którego model tylko się odwołuje."""
        if self._bones and self._boneless:
            raise ValueError("część klocków postaci nie ma kości: użyj m.bone() albo m.chain() przed pierwszym klockiem")
        materials = {"Glass": _glass_material(), "Light": _palette_material(palette_path, "Light"), "Leaves": _palette_material(palette_path, "Leaves")}
        plain = _palette_material(palette_path, "Palette")
        for name, pieces in self._parts.items():
            for piece in pieces:
                bpy.context.scene.collection.objects.link(piece)
                piece.data.materials.append(next((made for start, made in materials.items() if name.startswith(start)), plain))
            with bpy.context.temp_override(active_object=pieces[0], selected_editable_objects=pieces):
                bpy.ops.object.join()
            pieces[0].name = pieces[0].data.name = name
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_animations=False, export_attributes=True)
        _finish(path, os.path.relpath(palette_path, os.path.dirname(path)).replace(os.sep, "/"), bool(self._bones), self.rig)


def _turn(degrees):
    return Euler([math.radians(a) for a in degrees], "XYZ").to_matrix().to_4x4()


def _bulge(value, square):
    """Wypycha sinus albo cosinus w stronę rogów: 0 zostawia koło, 1 daje prawie prostokąt."""
    return math.copysign(abs(value) ** (1.0 - 0.65 * square), value)


def _loft(rings, sides, square, caps=True):
    mesh = bmesh.new()
    made = []
    # Pół kroku obrotu: płaska ścianka, a nie krawędź, jest z przodu.
    angles = [(i + 0.5) / sides * math.tau for i in range(sides)]
    for height, wide, deep, shift in rings:
        if wide <= 1e-5:
            made.append([mesh.verts.new((0, height, shift))])
            continue
        made.append([mesh.verts.new((_bulge(math.sin(a), square) * wide, height, _bulge(math.cos(a), square) * deep + shift)) for a in angles])
    for low, high in zip(made, made[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            corners = [low[i % len(low)], low[j % len(low)], high[j % len(high)], high[i % len(high)]]
            unique = list(dict.fromkeys(corners))
            if len(unique) > 2:
                mesh.faces.new(unique)
    for ring in (made[0], made[-1]):
        if caps and len(ring) > 2:
            mesh.faces.new(ring)
    return mesh


def _tube(points, sizes, sides, closed):
    mesh = bmesh.new()
    count = len(points)
    made = []
    normal = None
    for i, point in enumerate(points):
        before = points[i - 1] if i > 0 or closed else point
        after = points[(i + 1) % count] if i < count - 1 or closed else point
        along = (after - before).normalized()
        # Przekrój przechodzi z punktu na punkt bez skręcania się wokół rurki.
        start = normal or (Vector((0, 1, 0)) if abs(along.y) < 0.9 else Vector((0, 0, 1)))
        normal = (start - along * start.dot(along)).normalized()
        if sizes[i] <= 1e-5:
            made.append([mesh.verts.new(point)])
            continue
        side = along.cross(normal)
        angles = [(k + 0.5) / sides * math.tau for k in range(sides)]
        made.append([mesh.verts.new(point + (normal * math.cos(a) + side * math.sin(a)) * sizes[i]) for a in angles])
    for low, high in zip(made, made[1:] + made[:1] if closed else made[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            unique = list(dict.fromkeys([low[i % len(low)], low[j % len(low)], high[j % len(high)], high[i % len(high)]]))
            if len(unique) > 2:
                mesh.faces.new(unique)
    if not closed:
        for ring in (made[0], made[-1]):
            if len(ring) > 2:
                mesh.faces.new(ring)
    return mesh


def _shell(rings, sides, square, arcs, depth):
    mesh = bmesh.new()
    start, end = min(arc[0] for arc in arcs), max(arc[1] for arc in arcs)

    def row(height, wide, deep, shift, arc):
        # Pionowe linie siatki są wspólne dla wszystkich przekrojów, a te spoza wycinka zbiegają się na jego brzegu.
        angles = [math.radians(min(max(start + (end - start) * i / sides, arc[0]), arc[1])) for i in range(sides + 1)]
        return [mesh.verts.new((_bulge(math.sin(a), square) * wide, height, _bulge(math.cos(a), square) * deep + shift)) for a in angles]

    outer = [row(*ring, arc) for ring, arc in zip(rings, arcs)]
    # Od spodu płat jest pusty, bo leży na ciele. Zostaje tylko zawinięty brzeg.
    inner = [row(height, max(wide - depth, 0.001), max(deep - depth, 0.001), shift, arc) for (height, wide, deep, shift), arc in zip(rings, arcs)]
    for low, high in zip(outer, outer[1:]):
        for i in range(sides):
            mesh.faces.new([low[i], low[i + 1], high[i + 1], high[i]])
    for i in range(sides):
        mesh.faces.new([inner[0][i], inner[0][i + 1], outer[0][i + 1], outer[0][i]])
        mesh.faces.new([outer[-1][i], outer[-1][i + 1], inner[-1][i + 1], inner[-1][i]])
    for i in range(len(rings) - 1):
        if all(arc[1] - arc[0] >= 360 for arc in arcs[i:i + 2]):
            continue
        mesh.faces.new([inner[i][0], outer[i][0], outer[i + 1][0], inner[i + 1][0]])
        mesh.faces.new([outer[i][-1], inner[i][-1], inner[i + 1][-1], outer[i + 1][-1]])
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=1e-5)
    return mesh


def _shares(stops, at, x, split, joint):
    """Pary (numer kości, udział) dla punktu o współrzędnej `at` na osi łańcucha."""
    named = [(stops[-1][1], 1.0)]
    if at <= stops[0][0]:
        named = [(stops[0][1], 1.0)]
    else:
        for (low, first), (high, second) in zip(stops, stops[1:]):
            if at <= high:
                blend = (at - low) / max(high - low, 1e-6)
                named = [(first, 1.0 - blend), (second, blend)]
                break
    result = []
    for name, share in named:
        if name.endswith("*"):
            left = min(max(x / split + 0.5, 0.0), 1.0)
            result += [(joint(name[:-1] + "l"), share * left), (joint(name[:-1] + "r"), share * (1.0 - left))]
        else:
            result.append((joint(name), share))
    return [(number, share) for number, share in result if share > 1e-4]


_joints = {}


def _joint(name):
    if not _joints:
        gltf, _ = glb.read(RIG)
        _joints.update({gltf["nodes"][node]["name"]: i for i, node in enumerate(gltf["skins"][0]["joints"])})
    return _joints[name]


def _weighted_normals(mesh):
    """Normalne kolejnych rogów ścian. Duże ściany decydują o cieniowaniu, a fazki tylko łagodzą krawędź.

    Modyfikator Weighted Normal robi to samo, ale za każdym razem daje odrobinę inny plik.
    """
    mesh.normal_update()
    mesh.faces.index_update()
    result = []
    for face in mesh.faces:
        for loop in face.loops:
            # Wszystkie ściany wokół wierzchołka, do których da się przejść przez gładkie krawędzie.
            fan = [face]
            for near in fan:
                for edge in near.edges:
                    if edge.smooth and loop.vert in edge.verts:
                        fan += [other for other in edge.link_faces if other not in fan]
            fan.sort(key=lambda other: other.index)
            normal = sum((other.normal * other.calc_area() for other in fan), Vector())
            result.append(normal.normalized() if normal.length > 1e-9 else face.normal)
    return result


def _palette_material(palette_path, name):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 1.0
    shader.inputs["Metallic"].default_value = 0.0
    image = material.node_tree.nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(palette_path)
    material.node_tree.links.new(image.outputs["Color"], shader.inputs["Base Color"])
    if name == "Light":
        material.node_tree.links.new(image.outputs["Color"], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = 1.0
    return material


def _glass_material():
    material = bpy.data.materials.new("Glass")
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    # Kolor GLASS z village.gd, przeliczony na liniowy.
    shader.inputs["Base Color"].default_value = (0.275, 0.451, 0.552, 1.0)
    shader.inputs["Alpha"].default_value = 0.22
    shader.inputs["Roughness"].default_value = 0.2
    return material


def _finish(path, palette_uri, with_rig, own_rig):
    """Poprawia plik po eksporterze: paleta zostaje wspólnym plikiem, a postać dostaje szkielet."""
    gltf, binary = glb.read(path)
    writer = glb.Writer()
    for mesh in gltf["meshes"]:
        for primitive in mesh["primitives"]:
            attributes = primitive["attributes"]
            bones = [struct.unpack(f"<{gltf['accessors'][attributes[name]]['count']}f", glb.view_bytes(gltf, binary, attributes.pop(name)))
                     for name in JOINTS + WEIGHTS] if with_rig else []
            for name in sorted(attributes):
                attributes[name] = writer.copy(gltf, binary, attributes[name])
            primitive["indices"] = writer.copy(gltf, binary, primitive["indices"])
            if bones:
                attributes["JOINTS_0"], attributes["WEIGHTS_0"] = _skin_accessors(writer, bones)
    # Eksporter wkleja obrazek do każdego pliku.
    for image in gltf.get("images", []):
        image.pop("bufferView")
        image.pop("mimeType")
        image["uri"] = palette_uri
    if with_rig:
        _attach_rig(gltf, writer, own_rig)
    writer.save(path, gltf)


def _skin_accessors(writer, columns):
    count = len(columns[0])
    joints = b"".join(struct.pack("<4B", *(round(c) for c in row)) for row in zip(*columns[:MAX_BONES]))
    weights = b"".join(struct.pack("<4f", *(c / sum(row) for c in row)) for row in zip(*columns[MAX_BONES:]))
    return (writer.add(joints, {"componentType": 5121, "count": count, "type": "VEC4"}, 34962),
            writer.add(weights, {"componentType": 5126, "count": count, "type": "VEC4"}, 34962))


def _attach_rig(gltf, writer, own_rig):
    """Kopiuje szkielet co do liczby. Przepuszczony przez Blendera miałby inaczej obrócone kości i animacje by nie pasowały."""
    if own_rig:
        bones, skin, gltf["animations"] = own_rig.write(writer)
    else:
        rig, binary = glb.read(RIG)
        bones, skin = rig["nodes"], dict(rig["skins"][0])
        skin["inverseBindMatrices"] = writer.copy(rig, binary, skin["inverseBindMatrices"])
    first = len(bones)
    bodies = gltf["nodes"]
    for body in bodies:
        body["skin"] = 0
    nodes = bones + bodies
    nodes[0]["children"] = nodes[0]["children"] + list(range(first, len(nodes)))
    gltf["nodes"] = nodes
    gltf["skins"] = [skin]
    gltf["scenes"][0]["nodes"] = [0]
