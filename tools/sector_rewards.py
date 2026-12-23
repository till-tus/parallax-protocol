"""Compare first-sector loot in two exported games using the same seeds."""
import argparse
import csv
from pathlib import Path
from statistics import mean
import subprocess

from results import ROOT, OUT
from study import DEFAULT


def run_trial(executable, name, engine, samples):
    out = OUT / "rewards"
    out.mkdir(exist_ok=True, parents=True)
    tag = "optics_" + name
    cmd = [str(engine), "--headless", "--quit-after", "10", "--path", str(ROOT),
           "--log-file", str(out / (tag + ".log")), "--main-pack", str(executable.resolve(strict=True)),
           "--script", str(ROOT / "tests" / "sector_loot.gd"), "--", str(samples), tag, out.as_posix()]
    result = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, cwd=ROOT, timeout=600)
    log = result.stdout.decode("utf-8", errors="replace")
    if result.returncode or "SCRIPT ERROR" in log or f"Sector loot {2*samples} attempts, 0 failures" not in log:
        raise RuntimeError(log[-1000:])
    with (out / (tag + ".csv")).open(encoding="utf-8") as file:
        rows = [{key: int(value) for key, value in row.items()} for row in csv.DictReader(file)]
    if len({(row["seed"], row["sweep"]) for row in rows}) != 2 * samples:
        raise ValueError(f"{name} produced duplicate or missing seeds")
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--before", type=Path, default=ROOT / "dist/Balance11/Parallax Protocol.exe")
    parser.add_argument("--after", type=Path, default=ROOT / "dist/Parallax Protocol.exe")
    parser.add_argument("--godot", type=Path, default=DEFAULT)
    parser.add_argument("--samples", type=int, default=512)
    args = parser.parse_args()
    if args.samples < 1:
        parser.error("Use a positive sample count.")
    before = run_trial(args.before, "before", args.godot, args.samples)
    after = run_trial(args.after, "after", args.godot, args.samples)
    for old, new in zip(before, after):
        for key in ["seed", "sweep", "clears", "kills", "archive"]:
            if old[key] != new[key]:
                raise ValueError(f"Different {key} on seed {old['seed']}")
    summary = []
    for sweep in (0, 1):
        for name, dataset in [("before", before), ("after", after)]:
            group = [row for row in dataset if row["sweep"] == sweep]
            stats = {key: round(mean(row[key] for row in group), 4) for key in group[0] if key not in ("seed", "sweep")}
            stats["full_count"] = sum(row["full"] for row in group)
            stats["max_slots"] = max(row["slots"] for row in group)
            row = dict(route="all" if sweep else "direct", version=name, samples=len(group), **stats)
            print(row, flush=True)
            summary.append(row)
    path = OUT / "rewards" / "Optics.csv"
    with path.open("w", newline="", encoding="utf-8") as file:
        writer = csv.DictWriter(file, fieldnames=summary[0].keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(summary)


if __name__ == "__main__":
    main()
