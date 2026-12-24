"""Robi assets/animations/people.glb: sam szkielet i animacje, wyjęte z dowolnej postaci KayKit Adventurers.

Użycie: python3 tools/models/extract_animations.py Knight.glb
Samych postaci nie ma w repo. Paczkę (CC0) pobierzesz ze strony autora: kaylousberg.itch.io/kaykit-adventurers.
Potrzebny tylko wtedy, gdy brakuje jakiejś animacji: usuń ją z SKIP i uruchom skrypt jeszcze raz.
"""

import pathlib
import struct
import sys

import glb

OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "animations" / "people.glb"
# Kości, które służą tylko do animowania w Blenderze.
HELPERS = ("IK", "control-")
# Czary, strzelanie i walka bronią, której we wsi nie ma. Zamach oburącz zostaje, bo przydaje się do rąbania.
SKIP = ("Spellcast", "1H_Ranged", "2H_Ranged", "Dualwield", "Block", "2H_Melee_Attack_S")


def main(source):
    gltf, binary = glb.read(source)
    nodes = gltf["nodes"]
    skin = gltf["skins"][0]
    bones = [i for i in skin["joints"] if not any(word in nodes[i]["name"] for word in HELPERS)]
    rig = next(i for i, node in enumerate(nodes) if node["name"] == "Rig")
    kept = [rig, *bones]
    renumber = {old: new for new, old in enumerate(kept)}
    writer = glb.Writer()

    new_nodes = []
    for old in kept:
        node = {key: value for key, value in nodes[old].items() if key in ("name", "translation", "rotation", "scale")}
        children = [renumber[child] for child in nodes[old].get("children", []) if child in renumber]
        if children:
            node["children"] = children
        new_nodes.append(node)

    matrices = glb.view_bytes(gltf, binary, skin["inverseBindMatrices"])
    binds = b"".join(matrices[skin["joints"].index(bone) * 64:][:64] for bone in bones)
    bind_accessor = writer.add(binds, {"componentType": 5126, "count": len(bones), "type": "MAT4"})

    animations = []
    for animation in gltf["animations"]:
        if animation["name"].startswith(SKIP):
            continue
        samplers = []
        channels = []
        for channel in animation["channels"]:
            bone = channel["target"]["node"]
            sampler = animation["samplers"][channel["sampler"]]
            if bone not in renumber or _is_rest(gltf, binary, sampler, channel["target"]["path"], nodes[bone]):
                continue
            samplers.append({**sampler, "input": _copy_once(writer, gltf, binary, sampler["input"]),
                             "output": writer.copy(gltf, binary, sampler["output"])})
            channels.append({"sampler": len(samplers) - 1,
                             "target": {"node": renumber[bone], "path": channel["target"]["path"]}})
        animations.append({"name": animation["name"], "samplers": samplers, "channels": channels})

    OUT.parent.mkdir(parents=True, exist_ok=True)
    writer.save(OUT, {
        "asset": {"version": "2.0", "generator": "extract_animations.py", "copyright": "Kay Lousberg, CC0"},
        "scene": 0, "scenes": [{"nodes": [0]}], "nodes": new_nodes, "animations": animations,
        "skins": [{"name": "Rig", "joints": list(range(1, len(kept))), "inverseBindMatrices": bind_accessor}],
    })
    print(f"{OUT.name}: {len(bones)} kości, {len(animations)} animacji, {OUT.stat().st_size // 1024} KB")


_copied = {}


def _copy_once(writer, gltf, binary, accessor):
    """Czasy klatek są wspólne dla wielu kości."""
    if accessor not in _copied:
        _copied[accessor] = writer.copy(gltf, binary, accessor)
    return _copied[accessor]


def _is_rest(gltf, binary, sampler, path, node):
    """Czy ścieżka przez cały czas trzyma kość w spoczynku, czyli nic nie wnosi."""
    default = {"translation": [0, 0, 0], "rotation": [0, 0, 0, 1], "scale": [1, 1, 1]}[path]
    rest = node.get(path, default)
    data = glb.view_bytes(gltf, binary, sampler["output"])
    values = struct.unpack(f"<{len(data) // 4}f", data)
    return all(abs(value - rest[i % len(rest)]) < 1e-4 for i, value in enumerate(values))


main(sys.argv[1])
