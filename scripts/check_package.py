"""Check shipped source/assets without loading clinical models or data."""
from pathlib import Path
import ast
import hashlib
import json
import re

ROOT = Path(__file__).resolve().parents[1]
files = {
    'assets/models/tbai_africa_model.tflite': 'dee87507d9732083683e834132e74db6187d7d761c10f312a955330114a9c972',
    'assets/models/tbai_africa_cam_model.tflite': '7300255927f4195587cc558eacf689a2ff391b6c85b3ba75e4d3e3518b7fab15',
    'assets/models/cam_meta.json': '3ee0902fffc31d9fa6ce4f84c8de8420db591ae70a7c39e12e10107be0f7637a',
    'assets/models/labels.txt': '02069ce41babd40f3f4b18b815064a2f6afeff20472cb756dfd9154d29552c97',
}
for name, expected in files.items():
    path = ROOT / name
    assert path.is_file(), f"Missing {name}"
    assert hashlib.sha256(path.read_bytes()).hexdigest() == expected, f"Changed asset: {name}"
    if path.suffix == ".tflite":
        assert path.read_bytes()[4:8] == b"TFL3", f"Invalid TFLite identifier: {name}"
nb = json.loads((ROOT / "notebooks/TBAI_Africa_TB_Kaggle_Notebook.ipynb").read_text())
for cell in nb["cells"]:
    if cell["cell_type"] == "code":
        assert cell["execution_count"] is None and not cell["outputs"]
        ast.parse("".join(cell["source"]))
    assert not re.search(r"[A-Z]:\\", "".join(cell["source"])), "Local drive path remains"
ast.parse((ROOT / "scripts/export_tflite_and_cam.py").read_text())
assert (ROOT / "android/gradle/wrapper/gradle-wrapper.jar").is_file()
assert (ROOT / "pubspec.yaml").is_file()
assert (ROOT / "lib/main.dart").is_file()
print("PASS: asset checksums, TFLite identifiers, cleaned notebook and Python syntax, required project files.")
