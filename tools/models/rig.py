"""Własny szkielet i animacje dla zwierząt. Ludzie mają szkielet z assets/animations/people.glb, a zwierzę opisuje go
w swoim skrypcie i trzyma wszystko w jednym pliku .glb.

Kości w spoczynku nie są obrócone, więc w animacji obrót wokół X, Y, Z znaczy to samo co w całym modelu:
dodatni X pochyla przód w dół, dodatni Y skręca w lewo zwierzęcia, a dodatni Z przechyla na jego prawy bok.
"""

import math
import struct

from mathutils import Euler, Matrix, Quaternion, Vector

FPS = 24
# Godot przy imporcie wyrzuca ścieżki kości, które się nie ruszają. Kość zostałaby wtedy w pozie z poprzedniej
# animacji, więc nieruchoma dostaje obrót, którego nie widać.
NUDGE = math.radians(0.1)


class Rig:
    def __init__(self, bones):
        """`bones` to {nazwa: (rodzic, (x, y, z))}, od korzenia. Punkt to miejsce, wokół którego kość się obraca."""
        self.names = list(bones)
        self.parents = {name: parent for name, (parent, _) in bones.items()}
        self.heads = {name: Vector(head) for name, (_, head) in bones.items()}
        self._animations = []

    def joint(self, name):
        return self.names.index(name)

    def animate(self, name, seconds, make):
        """`make(pose, t)` ustawia pozę w chwili `t` od 0 do 1. Animacja w pętli musi mieć na końcu tę samą pozę co na początku."""
        frames = max(round(seconds * FPS), 1)
        poses = []
        for frame in range(frames + 1):
            pose = Pose(self)
            make(pose, frame / frames)
            poses.append(pose)
        self._animations.append((name, seconds, poses))

    def write(self, writer):
        """Dopisuje dane do pliku i zwraca węzły, skórę i animacje w układzie glTF. Węzeł 0 to "Rig", dalej są kości."""
        nodes = [{"name": "Rig", "children": [1]}]
        for name in self.names:
            node = {"name": name, "translation": list(self._local(name))}
            children = [self.joint(other) + 1 for other in self.names if self.parents[other] == name]
            if children:
                node["children"] = children
            nodes.append(node)
        # Macierze w glTF są zapisane kolumnami.
        binds = b"".join(struct.pack("<16f", *(value for column in Matrix.Translation(-self.heads[name]).transposed() for value in column))
                         for name in self.names)
        count = len(self.names)
        skin = {"name": "Rig", "joints": list(range(1, count + 1)),
                "inverseBindMatrices": writer.add(binds, {"componentType": 5126, "count": count, "type": "MAT4"})}
        return nodes, skin, [self._write_animation(writer, *animation) for animation in self._animations]

    def _write_animation(self, writer, title, seconds, poses):
        times = [seconds * i / (len(poses) - 1) for i in range(len(poses))]
        clock = writer.add(struct.pack(f"<{len(times)}f", *times),
                           {"componentType": 5126, "count": len(times), "type": "SCALAR", "min": [0], "max": [times[-1]]})
        samplers, channels = [], []

        def track(name, path, values, kind):
            data = b"".join(struct.pack(f"<{len(value)}f", *value) for value in values)
            samplers.append({"input": clock, "interpolation": "LINEAR",
                             "output": writer.add(data, {"componentType": 5126, "count": len(values), "type": kind})})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": self.joint(name) + 1, "path": path}})

        for name in self.names:
            turns = [pose.turns.get(name, Quaternion()) for pose in poses]
            if all(abs(turn.w) > 0.999999 for turn in turns):
                turns = [Euler((NUDGE, 0, 0)).to_quaternion()] * len(turns)
            for before, after in zip(turns, turns[1:]):
                if before.dot(after) < 0:
                    after.negate()
            track(name, "rotation", [(turn.x, turn.y, turn.z, turn.w) for turn in turns], "VEC4")
            # Przesunięcie ma mieć każda animacja albo żadna, z tego samego powodu.
            if any(name in pose.moves for _, _, others in self._animations for pose in others):
                rest = self._local(name) + Vector((0, 0.0005, 0))
                track(name, "translation", [tuple(rest + pose.moves.get(name, Vector())) for pose in poses], "VEC3")
        return {"name": title, "samplers": samplers, "channels": channels}

    def _local(self, name):
        parent = self.parents[name]
        return self.heads[name] - (self.heads[parent] if parent else Vector())


class Pose:
    """Jedna klatka animacji."""

    def __init__(self, rig):
        self.rig = rig
        self.turns = {}
        self.moves = {}

    def turn(self, name, x=0.0, y=0.0, z=0.0):
        """Obrót w stopniach. Kolejne obroty tej samej kości się składają."""
        extra = Euler([math.radians(a) for a in (x, y, z)]).to_quaternion()
        self.turns[name] = self.turns.get(name, Quaternion()) @ extra

    def move(self, name, x=0.0, y=0.0, z=0.0):
        self.moves[name] = self.moves.get(name, Vector()) + Vector((x, y, z))

    def place(self, name):
        """Położenie i obrót kości w układzie modelu."""
        parent = self.rig.parents[name]
        before = self.place(parent) if parent else Matrix.Identity(4)
        return before @ Matrix.Translation(self.rig._local(name) + self.moves.get(name, Vector())) @ self.turns.get(name, Quaternion()).to_matrix().to_4x4()

    def step(self, bones, to, pitch=0.0):
        """Stawia łapę w punkcie `to` (układ modelu) i zgina nogę tak, jak jest zgięta w spoczynku.

        `bones` to (udo, łydka, stopa). `pitch` to pochylenie stopy względem ziemi. Tułów ustaw wcześniej.
        """
        upper, lower, foot = bones
        heads = self.rig.heads
        body = self.place(self.rig.parents[upper])
        goal = body.inverted() @ Vector(to) - self.rig._local(upper)
        thigh, shin = heads[lower] - heads[upper], heads[foot] - heads[lower]
        rest = heads[foot] - heads[upper]
        # Noga pracuje w płaszczyźnie YZ, a w bok tylko się wychyla.
        lean = math.atan2(goal.x - rest.x, -goal.y)
        a, b = math.hypot(thigh.y, thigh.z), math.hypot(shin.y, shin.z)
        distance = min(max(math.hypot(goal.y, goal.z), abs(a - b) + 0.001), a + b - 0.001)
        side = 1.0 if rest.y * thigh.z - rest.z * thigh.y > 0 else -1.0
        aim = math.atan2(goal.z, goal.y) + side * math.acos((a * a + distance * distance - b * b) / (2 * a * distance))
        knee = Vector((math.cos(aim) * a, math.sin(aim) * a))
        toward = math.atan2(goal.z, goal.y)
        end = Vector((math.cos(toward) * distance, math.sin(toward) * distance))
        first = aim - math.atan2(thigh.z, thigh.y)
        whole = math.atan2(end.y - knee.y, end.x - knee.x) - math.atan2(shin.z, shin.y)
        self.turns[upper] = Euler((first, 0, lean)).to_quaternion()
        self.turns[lower] = Euler((whole - first, 0, 0)).to_quaternion()
        level = self.place(lower).to_quaternion().inverted()
        self.turns[foot] = level @ Euler((math.radians(pitch), 0, 0)).to_quaternion()


def stride(t, planted, reach, lift):
    """Krok w kółko: (Z względem spoczynku, wysokość). Przez część `planted` cyklu stopa stoi na ziemi i cofa się równo, więc przy
    prędkości `pace()` nie ślizga się, a potem wraca górą."""
    t %= 1.0
    if t < planted:
        return reach * (1.0 - 2.0 * t / planted), 0.0
    back = (t - planted) / (1.0 - planted)
    return reach * -math.cos(back * math.pi), lift * math.sin(back * math.pi)


def pace(seconds, planted, reach):
    """Przy tej prędkości (jednostki modelu na sekundę) stopy się nie ślizgają."""
    return 2.0 * reach / (planted * seconds)


def wave(t, turns=1, shift=0.0):
    """Sinus, który na końcu animacji wraca do początku."""
    return math.sin((t * turns + shift) * math.tau)


def ease(t, low, high):
    """Płynne przejście od 0 do 1 między chwilami `low` i `high`."""
    t = min(max((t - low) / (high - low), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)
