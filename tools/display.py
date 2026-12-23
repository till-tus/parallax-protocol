"""Probe real HUD and menu layouts on the local Windows renderer.

All sizes are native windows. The menu probe renders the three interface
scales, records extents of the labels and traverses keyboard and pad focus.
"""
import argparse
from pathlib import Path
import sys
from verify import check, DEFAULT, OUT

WINDOWS = ("850x485","1280x960","1440x900","1920x1080","1920x810","2560x720","2560x1440")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, default=DEFAULT)
    parser.add_argument("--sizes", nargs="+", choices=WINDOWS, default=WINDOWS)
    parser.add_argument("--only", choices=["hud","menus"])
    args = parser.parse_args()
    godot = args.godot.resolve(strict=True)
    OUT.mkdir(exist_ok=True)
    results = []
    for size in args.sizes:
        if args.only != "menus":
            results.append(check("hud_positions", "--quiet --tag sights" + size, godot,
                                 gpu=True, size=size, label="sights" + size))
        if args.only != "hud":
            results.append(check("menu_matrix", "--all --strict --hover --captions --tag layouts" + size,
                                 godot, gpu=True, size=size, label="layouts" + size))
    print(f"{sum(results)}/{len(results)} display probes passed")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
