"""Reproduce the art review viewpoints on a Windows machine with Vulkan.

This is an on-demand test. It writes native frames under .work/gallery and
never replaces the checked-in captures, baked game artwork or player saves.
"""
import argparse
import csv
from pathlib import Path
import re
import subprocess
import sys
import time

from verify import CAPTURE_FAILURE, DEFAULT, OUT, ROOT

FOCUS = (
    "crew0.hero_7,crew3.paint_6,crew2.inspect_starter,crew3.tier_2,"
    "locked.paint_8,equipment.inspect_row_1,equipment.inspect_charm,map.goto_0,"
    "research.invest_6,research.invest_1,supply.pick_3,pendant.pick_1,"
    "guide0.index_2,guide1.index_2,guide2.index_8,guide3.index_5,"
    "guide4.index_8,guide5.index_9,board1.record_3,win.unlocks,"
    "settings1.slider_stereo,preview2.toggle_flashes,bindings.bind_switch,lost.retry,"
    "pause.retire,early.inspect_gun_0"
)
# Script, resolution, flags, expected summary and minimum capture count.
CASES = {
    "poses": ("collection", "1600x900", "--all", "Collection ", 116),
    "lab": ("lab_views", "1600x900", "--active", "Lab ", 83),
    "services": ("lab_views", "1600x900", "--services", "Lab ", 20),
    "walk": ("architecture", "1600x900", "--all", "Structure ", 66),
    "prism": ("prism_walk", "1600x900", "", "PRISM motion checks ", 98),
    "hands": ("hand_fit", "1280x720", "--all", "Hand and grip poses ", 104),
    "guardians": ("guardians", "1280x720", "--all", "Guardians and material response ", 102),
    "arena": ("arena_view", "1280x720", "--all --art", "Arena UI ", 36),
    "abilities": ("power_views", "1280x720", "--all", "POWERS ", 104),
    "signals": ("signals", "1600x900", "", "Signals ", 16),
    "chart": ("chart", "850x485", "", "Chart ", 30),
    "menu": ("menu_matrix", "1440x810", "--scale 1 --all --strict --gallery --hover --captions --details " + FOCUS, "MATRIX ", 220),
    "readouts": ("lcd", "1600x900", "--all", "Readouts ", 72),
    "radio": ("on_air", "1440x810", "", "On air ", 14),
    "attacks": ("tells", "1600x900", "--capture", "Attack cues ", 82),
    "departures": ("partings", "1600x900", "--capture", "Departures ", 112),
    "overhead": ("ceiling", "1600x900", "--all", "Canopies ", 84),
    "apparatus": ("apparatus", "1600x900", "--all", "Apparatus ", 55),
    "lighting": ("lighting", "1600x900", "--all", "Lighting ", 28),
    "course": ("wayfinding", "1440x810", "", "Wayfinding ", 84),
    "timing": ("benchmark", "1600x900", "", "Zone CON ", 21),
}


def capture(engine, name, folder):
    script, res, options, marker, count = CASES[name]
    case = folder / name
    case.mkdir()
    prefix = case.relative_to(OUT).as_posix() + "/"
    log = case / "renderer.log"
    driver = (["2", "420", "all", prefix, "--loop"] if name == "timing" else
              ["--audio-test", "--tag", prefix, *options.split()])
    args = [str(engine), "--path", str(ROOT), "--windowed", "--resolution", res,
            "--position", "-3400,-2100", "--rendering-driver", "vulkan",
            "--audio-driver", "Dummy", "--disable-vsync", "--log-file", str(log),
            "--script", "res://tests/" + script + ".gd", "--quit-after", "24000", "--", *driver]
    print(f"Capturing {name} at {res} ...", flush=True)
    job = subprocess.run(args, cwd=ROOT, timeout=600, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    output = job.stdout.decode("utf8", errors="replace")
    matches = [line for line in output.splitlines() if line.startswith(marker)]
    found = len(list(case.glob("*.png")))
    if job.returncode or CAPTURE_FAILURE.search(output) or not matches or found < count:
        print(output[-1500:], file=sys.stderr)
        raise RuntimeError(f"{name} exited with {job.returncode}, {found}/{count} captures. See {log}")
    print(f"{found} frames. {matches[-1][:148]}", flush=True)
    if name == "poses":
        reference = ROOT / "docs" / "evidence" / "CameraViews.csv"
        with reference.open(encoding="utf-8", newline="") as file:
            canonical = list(csv.reader(file))
        with (case / "views.csv").open(encoding="utf-8", newline="") as file:
            actual = list(csv.reader(file))
        if actual != canonical:
            raise RuntimeError("The camera or equipment changed. Check views.csv before comparing poses.")
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, default=DEFAULT)
    parser.add_argument("--tag", default=time.strftime("%Y%m%d-%H%M%S"))
    parser.add_argument("--cases", choices=CASES, nargs="+", default=list(CASES))
    args = parser.parse_args()
    if not re.fullmatch(r"[a-zA-Z0-9_-]+", args.tag):
        parser.error("Use letters, numbers, underscores and dashes for the tag.")
    engine = args.godot.resolve(strict=True)
    directory = OUT / "gallery" / args.tag
    if directory.exists():
        parser.error(f"Choose a fresh tag to preserve {directory}")
    directory.mkdir(parents=True)
    print(directory, flush=True)
    count = sum(capture(engine, name, directory) for name in dict.fromkeys(args.cases))
    print(f"Gallery completed with {count} in-engine PNGs.")


if __name__ == "__main__":
    main()
