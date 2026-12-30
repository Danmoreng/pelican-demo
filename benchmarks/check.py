"""Check the public run index, source evidence and comparison files offline."""
import hashlib
import json
from pathlib import Path
import re
import statistics

ROOT = Path(__file__).resolve().parents[1]
BENCH = ROOT / "benchmarks"
NEMO = BENCH / "nemochonk"


def check(ok, label):
    if not ok:
        raise SystemExit(f"Benchmark check failed: {label}")


def load(path):
    return json.loads(path.read_bytes())


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def file(name):
    path = (ROOT / name).resolve()
    check(path.is_relative_to(ROOT) and path.is_file(), name)
    return path


index = load(BENCH / "runs.json")
runs = {run["id"]: run for run in index["runs"]}
check(len(runs) == len(index["runs"]), "duplicate run ID")
check(index["reference"] in runs, "missing reference")
check(index["native_limit_bytes"] == 20 * 1024, "budget")
for key, run in runs.items():
    for field in ("prompt", "source", "evidence", "transcript", "trace"):
        if run[field] is not None:
            file(run[field])
    stages = run["submissions"]
    check(stages and len({s["stage"] for s in stages}) == len(stages), key)
    for s in stages:
        size = s["native_bytes"]
        if size is None:
            print(key, s["stage"], "no native binary")
            continue
        check(size > 0 and re.fullmatch("[a-f0-9]{64}", s["sha256"]), key)
        # Keep over-budget entries visible in future runs.
        spare = index["native_limit_bytes"] - size
        print(f'{key} / {s["stage"]}: {size:,} bytes ({spare:+,} remaining)')
    port = run.get("browser_port")
    if port:
        path = file(port["path"])
        check(path.stat().st_size == port["bytes"] and digest(path) == port["sha256"], key + " port")

a, n = runs["astra"], runs["nemochonk"]
original = file(a["prompt"])
published = file(a["evidence"]).read_text(encoding="utf-8")
check(digest(original) in published and a["submissions"][0]["sha256"] in published, "Astra digests")
before, after = [p.read_text(encoding="utf-8").splitlines() for p in (original, file(n["prompt"]))]
diff = [i for i, (x, y) in enumerate(zip(before, after, strict=True), 1) if x != y]
check(diff == [3, 242], "brief differences")
timings = file("docs/measurements/gpu-1080p.txt").read_text(encoding="utf-8").splitlines()[1:]
check(len(timings) == index["duration_seconds"], "Astra timing count")
check(round(statistics.mean(float(s.split()[1]) for s in timings), 2) == a["mean_frame_ms"], "Astra timing")

summary = load(file(n["inference"]["details"]))
for k, value in n["inference"].items():
    if k != "details":
        check(summary[k] == value, k)
check(n["model_id"] == summary["model"] and n["input_images"] == summary["user_images"], "model inputs")
check(n["feedback_rounds"] == len(summary["stages"]) - 1, "review count")
for row, recorded in zip(n["submissions"], summary["stages"], strict=True):
    for k, field in [("stage", "stage"), ("native_bytes", "program_bytes"), ("sha256", "program_sha256")]:
        check(row[k] == recorded[field], row["stage"] + " " + k)
native = load(NEMO / "stats/native.json")
check(native["sha256"] == n["submissions"][-1]["sha256"] and native["seam_exact"], "Linux program")
for result, height in [("full_hd_fps", 1080), ("default_fps", 540)]:
    check(load(NEMO / f"stats/fps-{height}p.json")["fps"] == n[result], result)
check(load(NEMO / "stats/live-audio.json")["exact"], "final virtual audio")

site = ROOT / "docs/benchmarks"
for key in ("astra", "nemochonk"):
    check((site / "media" / (key + ".mp4")).is_file(), key + " preview")
pairs = [{p.stem for p in (site / "media" / name).glob("*.webp")} for name in ("astra", "nemochonk")]
check(pairs[0] == pairs[1] and len(pairs[0]) == 14, "matching stills")
html = (site / "trace/index.html").read_text(encoding="utf-8")
data = json.loads(html.split('<script type="application/json" id="data">', 1)[1].split("</script>", 1)[0])
records = [json.loads(line) for line in file(n["trace"]).read_bytes().splitlines()]
check(data["session"] == records and data["summary"] == summary, "public viewer")
print("Verified run index, two prompt edits, reference HTML, paired stills and public viewer.")
