"""Buduje modele ze skryptów w tools/models. Uruchamia go tools/models/build.sh, w środku Blendera."""

import importlib.util
import pathlib
import sys

import bpy

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parents[1] / "assets" / "models"
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True

import kit  # noqa: E402
import palette  # noqa: E402


def available():
    return sorted(str(p.relative_to(HERE).with_suffix("")).replace("\\", "/") for p in HERE.glob("*/*.py"))


def build(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    spec = importlib.util.spec_from_file_location("model", HERE / f"{name}.py")
    script = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(script)
    model = kit.Model()
    script.build(model)
    path = OUT / f"{name}.glb"
    path.parent.mkdir(parents=True, exist_ok=True)
    model.save(str(path), str(OUT / "palette.png"))
    print(f"MODEL {name}: {path.stat().st_size // 1024} KB")


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
unknown = [name for name in names if name not in available()]
if unknown:
    sys.exit(f"Nie ma skryptu: {', '.join(unknown)}. Są: {', '.join(available())}")
OUT.mkdir(parents=True, exist_ok=True)
palette.write_png(OUT / "palette.png")
for wanted in names or available():
    build(wanted)
