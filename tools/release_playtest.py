"""Replay the actual scripts and assets in the exported EXE.

The benchmark runs inside the executable. For external test scripts on
stock Godot 4.8 releases, the editor mounts that same embedded pack.
"""
from functools import cache
from pathlib import Path
import argparse
import re
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / ".work"
GODOT = ROOT / ".tools/Godot_v4.8-stable_win64_console.exe"
FIXTURES = ("flight_control", "flight", "survival", "closing", "benchmark", "first_session", "controls",
            "transactions", "lifecycle", "switching")
FAIL = re.compile(r"^(?:FAIL |ERROR:|SCRIPT ERROR|CrashHandlerException)", re.MULTILINE)


@cache
def external_scripts(binary):
    # Older builds need the external replay, while official 4.8 release
    # templates intentionally disable --script and --main-pack.
    help_text = subprocess.check_output([str(binary), "--headless", "--help"], cwd=ROOT,
                                        creationflags=subprocess.CREATE_NO_WINDOW, timeout=15)
    return b"-s, --script " in help_text


def stage():
    OUT.mkdir(exist_ok=True)
    for name in FIXTURES:
        script = (ROOT / "tests" / f"{name}.gd").read_text(encoding="utf-8")
        script = script.replace("res://tests/", OUT.as_posix() + "/export_")
        script = script.replace("res://.work/", OUT.as_posix() + "/")
        if name == "benchmark":
            script = script.replace("res://game/benchmark.gd", (ROOT / "game/benchmark.gd").as_posix())
        (OUT / f"export_{name}.gd").write_text(script, encoding="utf-8")


def launch(path, case, tag, options, backend=None):
    label = tag + "_" + case
    check = {"closing": "CLOSE ", "survival": "SURVIVAL ", "flight": "FLIGHT ", "benchmark": "Zone CON ",
             "transactions": "TRANSACTIONS ", "first_session": "First session ", "controls": "Controls, dialogue and sound ",
             "lifecycle": "LIFECYCLE ", "switching": "Weapon switches "}[case]
    log = OUT / (label + ".log")
    start = time.monotonic()
    hidden = subprocess.STARTUPINFO()
    hidden.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    hidden.wShowWindow = subprocess.SW_HIDE
    # Reproduce the full load-then-close sequence at its captured size.
    size = "2560x1440" if case == "benchmark" else "1280x720"
    driver = [*options] if case == "benchmark" else ["--test", "--audio-test", "--out", OUT.as_posix(), "--tag",label, *options]
    args = [str(path), "--windowed", "--resolution", size, "--position", "-3400,-2100",
            "--audio-driver", "Dummy", "--disable-vsync", "--log-file", log.as_posix(), "--quit-after", "32000"]
    if case == "benchmark" and not external_scripts(path):
        args.extend(["--borderless", "--", "--benchmark", *driver])
    else:
        if not external_scripts(path):
            args[:1] = [str(GODOT.resolve(strict=True)), "--main-pack", str(path)]
        args.extend(["--script", (OUT / f"export_{case}.gd").as_posix(), "--", *driver])
    if backend:
        args[1:1] = ["--rendering-driver", backend]
    proc = subprocess.run(args, cwd=ROOT, timeout=600, startupinfo=hidden)
    output = log.read_text(encoding="utf-8", errors="replace") if log.exists() else ""
    lines = [s for s in output.splitlines() if s.startswith((check, "Pilot ", "Defeated "))]
    ok = not proc.returncode and not FAIL.search(output) and any(x.startswith(check) for x in lines)
    print(f"{label} exit {proc.returncode} after {time.monotonic()-start:.1f}s", flush=True)
    print("\n".join(lines) if ok else output[-1400:], flush=True)
    return ok


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "dist")
    parser.add_argument("--cases", nargs="+", choices=("session","controls","transactions","flight","survival","shutdown","benchmark","lifecycle","switching"),
                        default=["session","controls","transactions","shutdown","survival","flight"])
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("--tag",default="shipped")
    parser.add_argument("--driver", choices=("d3d12","vulkan"), help="Override the project driver for a diagnostic replay")
    args = parser.parse_args()
    path = (args.build / "Parallax Protocol.exe").resolve(strict=True)
    if not re.fullmatch(r"[a-zA-Z0-9_]+",args.tag) or args.repeat<1:
        parser.error("Use a positive repeat count and a simple test name.")
    stage()
    print(path,flush=True)
    for i in range(args.repeat):
        tag = f"{args.tag}_{i:02}"
        for case in args.cases:
            if case in ("session","controls","transactions","lifecycle","switching"):
                if not launch(path,"first_session" if case == "session" else case,tag,[],args.driver):
                    return 1
            elif case == "shutdown":
                for mode in ["home","play","pause","map","lost"]:
                    opts = ["--at",mode]
                    if i%2:opts.append("--quiet-video")
                    if not launch(path,"closing",tag+"_"+mode,opts,args.driver):
                        return 1
            elif case == "benchmark":
                if not launch(path,case,tag,["--audio-test"],args.driver or "d3d12"):
                    return 1
            elif case == "survival":
                if not launch(path,case,tag,["--hero","7","--tier","1","--lab","--limit","40","--seed","129623","--stride","10"],args.driver):
                    return 1
            else:
                if not launch(path,case,tag,["--hero","0","--stride","10"],args.driver):
                    return 1
    return 0


if __name__=="__main__":
    sys.exit(main())
