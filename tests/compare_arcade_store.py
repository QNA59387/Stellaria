"""Differential check of local score storage against Arcade storage.py (P5-01).

Run with python -I -B tests/compare_arcade_store.py [--report].
Everything happens in a fresh temporary directory that is removed at the end;
neither the Arcade game's scores.json nor Godot's user:// directory is touched.
Godot is launched only through Run-QuietTest.ps1 and finds the directory in the
STELLARIA_STORE_TEST_DIR environment variable.

Compared: validation of 16 damaged or unusual files, rows after a series of
saves (order, trimming, duplicate run id), behavior on a corrupt file, and
both directions of file compatibility (each side loads the other's file).
"""
import json
import math
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference/arcade"))
from storage import Scores

work = Path(tempfile.mkdtemp(prefix="stellaria-store-"))
expected = {}

SAMPLES = {
    "not_json": "this is not json {",
    "root_is_object": '{"rows": []}',
    "root_is_number": "42",
    "row_is_list": '[["a", 1]]',
    "name_missing": '[{"score": 1, "time": 1.0}]',
    "name_not_text": '[{"name": 5, "score": 1, "time": 1.0}]',
    "score_fraction": '[{"name": "a", "score": 1.5, "time": 1.0}]',
    "score_negative": '[{"name": "a", "score": -1, "time": 1.0}]',
    "score_text": '[{"name": "a", "score": "9", "time": 1.0}]',
    "score_bool": '[{"name": "a", "score": true, "time": 1.0}]',
    "time_negative": '[{"name": "a", "score": 1, "time": -0.5}]',
    "time_missing": '[{"name": "a", "score": 1}]',
    "level_fraction": '[{"name": "a", "score": 1, "time": 1.0, "level": 2.5}]',
    "level_negative": '[{"name": "a", "score": 1, "time": 1.0, "level": -1}]',
    "empty_list": "[]",
    "valid_without_level": '[{"name": "b", "score": 5, "time": 2.0}, {"name": "a", "score": 9, "time": 3.5, "extra": {"k": [1, 2]}}]',
    "valid_whole_time": '[{"name": "a", "score": 3, "time": 7, "level": 4, "mid_boss_time": 40, "final_boss_time": null}]',
}
(work / "samples").mkdir()
for name, text in SAMPLES.items():
    path = work / "samples" / f"{name}.json"
    path.write_text(text, encoding="utf-8")
    store = Scores(path)
    rows = store.load()
    expected[f"sample_{name}"] = [len(rows), bool(store.warning), [[r["name"], r["score"], r["time"], r["level"]] for r in rows]]

SAVES = [
    ("  12345 홍길동  ", 5000, 123.4567, "run-1", dict(level=7, kills=40, badges=dict(score=1), mid_boss_time=None)),
    ("22222 Kim", 9000, 200.0, "run-2", dict(level=12, kills=90, badges=dict(score=2, kills=1), mid_boss_time=41.25)),
    ("", 9000, 150.0005, "run-3", dict(level=9)),
    ("x" * 30, 100, 10.0, "run-4", 3),
    ("12345 홍길동", 777777, 999.0, "run-1", dict(level=99)),   # duplicate run id: ignored
    ("33333 Lee", 9000, 150.0005, "run-5", dict(level=1)),
]
def strip(rows):
    out = []
    for r in rows:
        r = dict(r); has_date = isinstance(r.pop("date", None), str)
        out.append([sorted([k, sorted(v.items()) if isinstance(v, dict) else v] for k, v in r.items()), has_date])
    return out
(work / "py").mkdir()
store = Scores(work / "py" / "scores.json")
counts = []
for name, score, elapsed, run_id, build in SAVES:
    counts.append(len(store.save(name, score, elapsed, run_id, build)))
expected["save_counts"] = counts
expected["saved_rows"] = strip(store.load())
expected["no_temp_left"] = [(work / "py" / "scores.tmp").exists()]

(work / "py_corrupt").mkdir()
corrupt = work / "py_corrupt" / "scores.json"
corrupt.write_text("{ broken", encoding="utf-8")
store = Scores(corrupt)
rows = store.save("44444 Park", 10, 5.0, "run-c", dict(level=2))
backups = sorted(p for p in corrupt.parent.iterdir() if p.name.startswith("scores-corrupt-"))
expected["save_over_corrupt"] = [len(rows), len(backups), backups[0].read_text(encoding="utf-8") if backups else "", len(Scores(corrupt).load())]

# Godot repeats the same work in its own sub-directories and also loads py/scores.json.
expected["godot_reads_python_file"] = strip(Scores(work / "py" / "scores.json").load())
(work / "saves.json").write_text(json.dumps(SAVES, ensure_ascii=False), encoding="utf-8")

env = dict(os.environ, STELLARIA_STORE_TEST_DIR=str(work))
proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "score_store_snapshot.gd", "-TimeoutSeconds", "60"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=90, env=env,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0,
)
try:
    if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
        print(proc.stdout + proc.stderr)
        sys.exit(2)
    actual = json.loads(next(line.removeprefix("SCORE_STORE_SNAPSHOT:")
                             for line in proc.stdout.splitlines()
                             if line.startswith("SCORE_STORE_SNAPSHOT:")))
    # The source must accept the file Godot wrote, and read the same rows from it.
    godot_file = work / "gd" / "scores.json"
    reader = Scores(godot_file)
    expected["python_reads_godot_file"] = [bool(reader.warning)] + strip(Scores(work / "py" / "scores.json").load())
    actual["python_reads_godot_file"] = [bool(reader.warning)] + json.loads(json.dumps(strip(reader.load())))
finally:
    shutil.rmtree(work, ignore_errors=True)

def close(left, right):
    if isinstance(left, (list, tuple)):
        return isinstance(right, list) and len(left) == len(right) and all(close(a, b) for a, b in zip(left, right))
    if left is None or isinstance(left, str):
        return left == right
    if right is None or isinstance(right, (str, list)):
        return False
    return math.isclose(left, right, rel_tol=1e-12, abs_tol=1e-9)

report = "--report" in sys.argv
failed = [name for name, value in expected.items() if name not in actual or not close(value, actual[name])]
extra = sorted(set(actual) - set(expected))
for name in expected:
    if name in failed: print(f"FAIL {name}\n  Arcade={expected[name]}\n  Godot ={actual.get(name)}")
    elif report: print(f"PASS {name}")
if extra: print("FAIL unmatched Godot keys", extra)
problems = len(failed) + (1 if extra else 0)
print(f"ARCADE_STORE_DIFFERENTIAL checks={len(expected)} failures={problems}")
sys.exit(1 if problems else 0)
