"""Czytanie i zapis plików .glb bez dodatkowych bibliotek."""

import json
import struct


def read(path):
    """Zwraca opis (słownik glTF) i dane binarne."""
    with open(path, "rb") as file:
        data = file.read()
    length = struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20:20 + length]), data[20 + length + 8:]


def view_bytes(gltf, binary, accessor):
    """Surowe dane jednego akcesora. Zakłada, że nie są przeplecione z innymi."""
    view = gltf["bufferViews"][gltf["accessors"][accessor]["bufferView"]]
    start = view.get("byteOffset", 0)
    return binary[start:start + view["byteLength"]]


class Writer:
    """Składa dane binarne nowego pliku od zera, więc nie zostaje w nim nic zbędnego."""

    def __init__(self):
        self.binary = bytearray()
        self.views = []
        self.accessors = []

    def add(self, data, accessor, target=None):
        view = {"buffer": 0, "byteOffset": len(self.binary), "byteLength": len(data)}
        if target is not None:
            view["target"] = target
        self.binary += data + b"\0" * (-len(data) % 4)
        self.views.append(view)
        self.accessors.append({**accessor, "bufferView": len(self.views) - 1, "byteOffset": 0})
        return len(self.accessors) - 1

    def copy(self, gltf, binary, accessor):
        """Przenosi akcesor z innego pliku."""
        old = gltf["accessors"][accessor]
        view = gltf["bufferViews"][old["bufferView"]]
        return self.add(view_bytes(gltf, binary, accessor), old, view.get("target"))

    def save(self, path, gltf):
        gltf["bufferViews"] = self.views
        gltf["accessors"] = self.accessors
        gltf["buffers"] = [{"byteLength": len(self.binary)}]
        text = json.dumps(gltf, separators=(",", ":"), sort_keys=True).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as file:
            file.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(self.binary)))
            file.write(struct.pack("<I4s", len(text), b"JSON") + text)
            file.write(struct.pack("<I4s", len(self.binary), b"BIN\0") + self.binary)
