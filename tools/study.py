"""Reproduce the two independent Parallax Protocol balance studies."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import subprocess

from results import ROOT, OUT, build_data, build_report, campaign_report

DEFAULT = ROOT / ".tools/Godot_v4.5.1-stable_win64_console.exe"
# Each tier has 64 attempts. Fresh uses the starting crew and max all eight.
TIERS = {"novice": "16 0 0 fresh", "early": "16 0 1 fresh", "skilled": "16 0 2 fresh",
         "experienced": "8 0 1 max", "expert": "8 0 2 max", "overdrive": "8 1 2 max",
         "meltdown": "8 2 2 max", "redline": "8 1 2 max"}


def launch(godot, trial):
    name, args, builds = trial
    log = OUT / (name + ".log")
    scene = "builds" if builds else "balance"
    cmd = [str(godot), "--headless", "--path", str(ROOT), "--log-file", str(log),
           "--script", f"res://tests/{scene}.gd", "--", *args.split()]
    print(f"Starting {name}", flush=True)
    job = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, cwd=ROOT, timeout=3600)
    output = job.stdout.decode("utf8", errors="replace")
    matches = re.findall(r"^(?:Routes|Attempts) (\d+) .+$", output, flags=re.MULTILINE)
    failed = re.search(r"SCRIPT ERROR|STALLED|TRAVEL FAILED|^FAIL ", output, flags=re.MULTILINE)
    count = int(args.split()[0])
    if not builds and "series" not in args and args.split()[5]=="-1":
        count *= 8 if " all " in args else 4
    if job.returncode or failed or not matches or int(matches[-1]) != count:
        raise RuntimeError(f"Trial failed, inspect {log}\n{output[-750:]}")
    print(f"Finished {name}, {count} observations", flush=True)


def schedule(mode):
    trials = []
    if mode == "paired":
        # Complete 1.2 evidence set, with the same offsets for all reruns.
        trials.extend(schedule("builds")[:8])
        trials.extend(schedule("careers"))
        trials.extend(schedule("rotating"))
        for level, roster, style in [("skilled", 8, "2 fresh"), ("veteran", 8, "1 max")]:
            for hero in range(roster):
                trials.append((f"local_{level}_{hero}", f"16 0 {style} 357211 {hero} pilot all range", False))
        return trials
    if mode == "sample":
        trials += [("local_sample", "128 222000 local_sample general 4", True),
                   ("local_sample_balance", "1 0 1 fresh 553241 -1 pilot", False)]
    if mode in ("all", "builds"):
        for i in range(8):
            ident = f"local_build_{i}"
            trials.append((ident, f"3000 {222000+i*3000} {ident} general 4", True))
        for style in ["random", "offense", "starters", "max"]:
            ident = f"local_style_{style}"
            method = style if style in ("random", "offense") else "general"
            suffix = {"starters":"starters fresh", "max":"max"}.get(style,"")
            trials.append((ident, f"3000 222000 {ident} {method} 4 {suffix}", True))
    if mode in ("all", "careers"):
        # An attempt with a different specialist advances another ledger.
        # Measure the target learning curve with one starter per career,
        # then exercise a separate group that changes specialist regularly.
        for i in range(48):
            first = 105887 + ((119779*i+222000) % 858453)
            trials.append((f"local_career_{i:02}", f"40 0 1 series {first} {i%4} pilot range", False))
    if mode in ("all", "rotating"):
        for i in range(12):
            first = 105887 + ((119779*i+676133) % 858453)
            trials.append((f"local_rotation_{i:02}", f"32 0 1 series {first} -1 pilot roster range", False))
    if mode in ("all", "specialists"):
        for hero in [0,2,4,6,7]:
            trials.append((f"local_specialist_{hero}", f"72 0 1 max 216413 {hero} pilot all range", False))
    if mode in ("all", "tiers"):
        for name, spec in TIERS.items():
            suffix = " all range" if "max" in spec else ""
            if name == "redline":
                suffix += " redline"
            trials.append((f"local_tier_{name}", spec + " 553241 -1 pilot" + suffix, False))
    return trials


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("study", nargs="?", default="sample",
                        choices=["sample","all","builds","careers","rotating","specialists","tiers","paired"])
    parser.add_argument("--godot", type=Path, default=DEFAULT)
    parser.add_argument("--jobs", type=int, default=1, choices=range(1,9))
    args = parser.parse_args()
    godot = args.godot.resolve(strict=True)
    OUT.mkdir(exist_ok=True)
    trials = schedule(args.study)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        list(pool.map(lambda job: launch(godot, job), trials))
    if args.study == "paired":
        print("Export the samples with tools/evidence.py --rotation local_rotation_* --controls local")
    if args.study == "sample":
        build_report(list(build_data(["local_sample"])), False)
        campaign_report(["local_sample_balance"], False)
    if args.study in ("all", "builds"):
        build_report(list(build_data(["local_build_*"])), True)
        for tag in ["local_build_0"]+[t[0] for t in trials if t[0].startswith("local_style")]:
            print(tag)
            build_report(list(build_data([tag])), False)
    if args.study in ("all", "careers"):
        campaign_report(["local_career_*"], True)
    if args.study in ("all", "rotating"):
        campaign_report(["local_rotation_*"], True)
    if args.study in ("all", "specialists"):
        for name, _, _ in trials:
            if name.startswith("local_specialist_"):
                print(name)
                campaign_report([name],False)
    if args.study in ("all", "tiers"):
        for name in TIERS:
            print(name)
            campaign_report(["local_tier_"+name],False)


if __name__ == "__main__":
    main()
