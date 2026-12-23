"""Klocki do budowania modeli w Blenderze. Układ jest taki jak w grze i w builder.gd:
X w prawo, Y w górę, Z do przodu, metry, a pozycja klocka to środek jego podstawy.
"""

import json
import math
import os
import random
import struct

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

import palette

# Gra -> Blender: przód modelu (+Z) to w Blenderze -Y, a eksport glTF odwraca to z powrotem.
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
# Krawędzie ostrzejsze niż ten kąt zostają twarde.
SHARP = math.radians(50)


class Model:
    """Zbiera klocki i zapisuje je jako jeden plik .glb.

    Klocki trafiają do wybranej części (`self.part = "Drzwi"`), a każda część to w grze osobny węzeł o tej nazwie.
    Osobnych części potrzebuje tylko to, co gra ma ruszać, chować albo zapalać. Część o nazwie zaczynającej się
    na "Glass" jest przezroczystą szybą, bez względu na podany kolor.
    """

    def __init__(self, seed=1410):
        self.part = "Body"
        self.random = random.Random(seed)
        self._parts = {}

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

    def lathe(self, profile, pos, color, sides=12, bevel=0.0, turn=(0, 0, 0)):
        """Bryła obrotowa, np. butelka. `profile` to punkty (promień, wysokość) od dołu do góry."""
        self._add(_revolve(profile, sides), pos, turn, color, bevel, 1)

    def ball(self, size, pos, color, sides=8, rings=5, turn=(0, 0, 0), wobble=0.0):
        """Elipsoida o wymiarach `size`. `wobble` rozrzuca wierzchołki, np. dla worka albo korony drzewa."""
        steps = [i / rings * math.pi for i in range(rings + 1)]
        mesh = _revolve([(math.sin(a) * 0.5, 0.5 - math.cos(a) * 0.5) for a in steps], sides)
        for vert in mesh.verts:
            shift = 1.0 + self.random.uniform(-wobble, wobble)
            vert.co = Vector((vert.co.x * size[0] * shift, ((vert.co.y - 0.5) * shift + 0.5) * size[1], vert.co.z * size[2] * shift))
        self._add(mesh, pos, turn, color, 0.0, 1)

    # --- składanie i zapis ---

    def _add(self, mesh, pos, turn, color, bevel, segments):
        bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
        edges = set()
        if bevel > 0:
            sharp = [e for e in mesh.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > SHARP]
            made = bmesh.ops.bevel(mesh, geom=sharp, offset=bevel, segments=segments, profile=0.5, affect="EDGES", clamp_overlap=True)
            edges = set(made["faces"])
        turned = Euler([math.radians(a) for a in turn], "XYZ").to_matrix().to_4x4()
        mesh.transform(Matrix.Translation(Vector(pos)) @ turned)

        # Gradient idzie od dołu do góry klocka, po obrocie, więc cień zawsze jest na dole.
        heights = [v.co.y for v in mesh.verts]
        low, span = min(heights), max(max(heights) - min(heights), 1e-5)
        uvs = mesh.loops.layers.uv.new("UVMap")
        for face in mesh.faces:
            face.smooth = True
            for loop in face.loops:
                loop[uvs].uv = palette.uv(color, (loop.vert.co.y - low) / span, face in edges)
        # Eksporter też dzieli ściany na trójkąty, ale za każdym razem trochę inaczej.
        bmesh.ops.triangulate(mesh, faces=mesh.faces, quad_method="FIXED", ngon_method="EAR_CLIP")
        for edge in mesh.edges:
            edge.smooth = len(edge.link_faces) == 2 and edge.calc_face_angle(0) < SHARP

        mesh.transform(TO_BLENDER)
        normals = _weighted_normals(mesh)
        data = bpy.data.meshes.new(self.part)
        mesh.to_mesh(data)
        mesh.free()
        data.normals_split_custom_set(normals)
        self._parts.setdefault(self.part, []).append(bpy.data.objects.new(self.part, data))

    def save(self, path, palette_path):
        """Zapisuje model. Paleta zostaje osobnym plikiem, do którego model tylko się odwołuje."""
        materials = {False: _palette_material(palette_path), True: _glass_material()}
        for name, pieces in self._parts.items():
            for piece in pieces:
                bpy.context.scene.collection.objects.link(piece)
                piece.data.materials.append(materials[name.startswith("Glass")])
            with bpy.context.temp_override(active_object=pieces[0], selected_editable_objects=pieces):
                bpy.ops.object.join()
            pieces[0].name = pieces[0].data.name = name
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_animations=False)
        _link_palette(path, os.path.relpath(palette_path, os.path.dirname(path)).replace(os.sep, "/"))


def _revolve(profile, sides):
    """Obraca punkty (promień, wysokość) wokół osi Y."""
    mesh = bmesh.new()
    rings = []
    for radius, height in profile:
        if radius <= 1e-5:
            rings.append([mesh.verts.new((0, height, 0))])
            continue
        # Pół kroku obrotu: płaska ścianka, a nie krawędź, jest z przodu.
        angles = [(i + 0.5) / sides * math.tau for i in range(sides)]
        rings.append([mesh.verts.new((math.sin(a) * radius, height, math.cos(a) * radius)) for a in angles])
    for low, high in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            corners = [low[i % len(low)], low[j % len(low)], high[j % len(high)], high[i % len(high)]]
            unique = list(dict.fromkeys(corners))
            if len(unique) > 2:
                mesh.faces.new(unique)
    for ring in (rings[0], rings[-1]):
        if len(ring) > 2:
            mesh.faces.new(ring)
    return mesh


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


def _palette_material(palette_path):
    material = bpy.data.materials.new("Palette")
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 1.0
    shader.inputs["Metallic"].default_value = 0.0
    image = material.node_tree.nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(palette_path)
    material.node_tree.links.new(image.outputs["Color"], shader.inputs["Base Color"])
    return material


def _glass_material():
    material = bpy.data.materials.new("Glass")
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    # Kolor GLASS z village.gd, przeliczony na liniowy.
    shader.inputs["Base Color"].default_value = (0.275, 0.451, 0.552, 1.0)
    shader.inputs["Alpha"].default_value = 0.35
    shader.inputs["Roughness"].default_value = 0.2
    return material


def _link_palette(path, uri):
    """Eksporter wkleja obrazek do każdego .glb. Wyrzuca go i zostawia adres wspólnego pliku."""
    with open(path, "rb") as file:
        data = file.read()
    length = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(data[20:20 + length])
    binary = data[20 + length + 8:]
    kept = bytearray()
    image_views = {image.pop("bufferView") for image in gltf.get("images", [])}
    views = []
    renumber = {}
    for i, view in enumerate(gltf["bufferViews"]):
        if i in image_views:
            continue
        start = view.get("byteOffset", 0)
        renumber[i] = len(views)
        view["byteOffset"] = len(kept)
        kept += binary[start:start + view["byteLength"]]
        kept += b"\0" * (-len(kept) % 4)
        views.append(view)
    gltf["bufferViews"] = views
    gltf["buffers"][0]["byteLength"] = len(kept)
    for accessor in gltf["accessors"]:
        accessor["bufferView"] = renumber[accessor["bufferView"]]
    for image in gltf.get("images", []):
        image.pop("mimeType", None)
        image["uri"] = uri
    text = json.dumps(gltf, separators=(",", ":"), sort_keys=True).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as file:
        file.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(kept)))
        file.write(struct.pack("<I4s", len(text), b"JSON") + text)
        file.write(struct.pack("<I4s", len(kept), b"BIN\0") + kept)
