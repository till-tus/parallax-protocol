"""Run one 1440p Cinematic replay on Direct3D 12 by default.

Six local co-op fights and a solo wave run with an in-memory profile.
Use Python 3.10+ and an exported Windows game. GPU work uses the real
card in an off-screen window. Raw timings and summaries go to .work.
"""
import argparse
import csv
import hashlib
import math
import re
import statistics
import subprocess
from collections import defaultdict
from pathlib import Path

from release_playtest import ROOT, OUT, FAIL, stage, external_scripts

GAME = "Parallax Protocol.exe"
SIZES = {1440: (2560, 1440), 1080: (1920, 1080)}
PRESETS = ["Economy", "Balanced", "Cinematic"]
ZONES = ["OPT", "EM", "THM", "GRV", "ACU", "SGR", "CON"]
ZONE_LINE = re.compile(
    r"^Zone (\w+) q([012]) (\(\d+, \d+\)) fps [\d.]+ median [\d.]+ms p95 [\d.]+ p99 [\d.]+ max [\d.]+ "
    r"start peak [\d.]+ build (\d+)ms sim_p95 [\d.]+ draw (\d+) tris (\d+) nodes (\d+) meshes (\d+) "
    r"MB (\d+) bots (\d+) projectiles (\d+) state (-?\d+)", re.M)
FIELDS = ["sample", "driver", "scene", "frames", "fps", "median_ms", "p95_ms", "p99_ms", "worst_ms",
          "over_60_budget", "over_120_budget", "slowest_1s_fps", "step_p95_ms", "start_peak_ms",
          "assembly_ms", "peak_draws", "peak_primitives", "peak_nodes", "mesh_cache", "gpu_mib", "peak_foes", "peak_shots",
          "state", "preset", "height", "low_5_fps", "low_1_fps"]


def slowest_second(times):
    # Minimum fractional frame completions in any full second. Examine
    # windows starting and ending at a frame boundary (piecewise linear).
    if sum(times) < 1000:
        return ""
    def scan(samples):
        worst, end, total = len(samples), 0, 0
        for start, ms in enumerate(samples):
            while end < len(samples) and total < 1000:
                total += samples[end]
                end += 1
            if total < 1000:
                break
            worst = min(worst, end - start - (total - 1000) / samples[end - 1])
            total -= ms
        return worst
    return round(min(scan(times), scan(times[::-1])), 2)


def pct(items, q):
    return round(sorted(items)[math.ceil(len(items) * q) - 1], 3)


def rates(times):
    # FPS sustained through the slowest fraction of frames. Pool timings
    # before sorting, not already-rounded scene rates or percentiles.
    ordered = sorted(times, reverse=True)
    return [round(1000/statistics.mean(ordered[:math.ceil(len(ordered)*part)]), 2)
            for part in (1, .05, .01)]


def read_trace(raw, log, tag, driver, zones, frames, preset, height, duo, cap, fsr=None):
    output = log.read_text(encoding="utf-8", errors="replace")
    size = SIZES[height]
    display = f"Render target {size} buffer {size} driver {driver}"
    settings = f"Preset {preset} paired {str(duo).lower()} viewmodel"
    expected_scale = fsr / 100 if fsr else (.78, 1, max(1, 1152/height))[preset]
    scale = re.search(r"^Cinematic (\w+) world scale ([\d.]+) TAA (\w+) sync (\d+) cap (\d+)$", output, re.M)
    cinematic = str(preset == 2).lower()
    if (FAIL.search(output) or display not in output or settings not in output
            or not scale or scale[1] != cinematic or scale.groups()[2:] != (cinematic, "0", str(cap))
            or not math.isclose(float(scale[2]), expected_scale, abs_tol=1e-5)
            or (fsr and f"Upscaling FSR {fsr}\n" not in output)
            or not re.search(rf"^{settings} .* msaa {preset}$", output, re.M)
            or "Forward+" not in output or "SHADER ERROR" in output):
        raise RuntimeError(f"Unverified renderer, dimensions or settings in {log}\n{output[-1300:]}")
    metrics = ZONE_LINE.findall(output)
    if [m[0] for m in metrics] != zones:
        raise RuntimeError(f"Missing scenes in {log}\n{output[-1000:]}")
    traces = defaultdict(list)
    with raw.open(encoding="utf-8", newline="") as file:
        for record in csv.DictReader(file):
            traces[record["scene"]].append(record)
    result = []
    pools = defaultdict(list)
    for name, quality, resolution, *counts in metrics:
        if int(quality) != preset or resolution != str(size):
            raise RuntimeError(f"Preset or size changed in {log}")
        trace = traces[name]
        if [int(s["frame"]) for s in trace] != list(range(-110, frames)):
            raise ValueError(f"{name} incomplete in {raw}")
        times = [float(s["frame_ms"]) for s in trace[110:]]
        if not all(math.isfinite(x) and x > 0 for x in times):
            raise ValueError(f"Invalid frame time in {raw}")
        pools["Continuum" if name == "CON" else "Campaign"].extend(times)
        steps = [float(s["step_ms"]) for s in trace[110:]]
        start = max(float(s["frame_ms"]) for s in trace[:110])
        row = [tag, driver, name, frames, round(1000/statistics.mean(times), 2),
               round(statistics.median(times), 3), pct(times, .95), pct(times, .99), max(times),
               sum(x > 1000/60 for x in times), sum(x > 1000/120 for x in times), slowest_second(times),
               pct(steps, .95), start, *counts, PRESETS[preset], height, *rates(times)[1:]]
        result.append(row)
    return result, pools


def launch(binary, name, driver, frames, zone, gpu, default, preset, height, duo, cap, late, fsr=None,
           measure_load=False):
    log = OUT / f"{name}.log"
    raw = OUT / f"{name}.csv"
    scenes = ZONES if zone is None else [ZONES[zone]]
    extra = ["all", "--loop"] if zone is None else [str(zone)]
    cmd = [str(binary), "--windowed", "--borderless", "--resolution", f"{SIZES[height][0]}x{height}",
           "--position", "-3400,-2100", "--audio-driver", "Dummy", "--disable-vsync",
           "--log-file", log.as_posix(), "--quit-after", "18000"]
    if not default:
        cmd.extend(["--rendering-driver", driver])
    if gpu:
        cmd.append("--gpu-profile")
    legacy = external_scripts(binary)
    if legacy:
        cmd.extend(["--script", (OUT/"export_benchmark.gd").as_posix(), "--"])
    else:
        cmd.extend(["--", "--benchmark"])
    # Exercise the portable launcher's defaults on the ordinary path.
    # Only send positional overrides for custom runs and older releases.
    if legacy or (preset, frames, zone, height, duo) != (2, 420, None, 1440, True):
        cmd.extend([str(preset), str(frames), *extra, f"--native{height}"])
        if duo:
            cmd.append("--duo")
    if not legacy:
        cmd.extend(["--report", (OUT / f"{name}.txt").as_posix()])
    cmd.extend(["--audio-test", "--timings", raw.as_posix()])
    if late:
        cmd.append("--late")
    if cap:
        cmd.extend(["--cap", str(cap)])
    if fsr:
        cmd.extend(["--fsr", str(fsr)])
    if measure_load:
        import gpu_load
        views = OUT / f"{name}_views.csv"
        cmd.extend(["--view-times", views.as_posix()])
    hidden = subprocess.STARTUPINFO()
    hidden.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    hidden.wShowWindow = subprocess.SW_HIDE
    print(name, flush=True)
    with subprocess.Popen(cmd, cwd=ROOT, startupinfo=hidden) as process:
        try:
            if measure_load:
                counters = gpu_load.monitor(process)
            process.wait(timeout=600)
        except BaseException:
            process.kill()
            raise
    if process.returncode:
        reason = "presentation unavailable" if process.returncode == 3 else f"exit {process.returncode}"
        raise SystemExit(f"{name} excluded ({reason}). See {log}")
    rows, pools = read_trace(raw, log, name, driver, scenes, frames, preset, height, duo, cap, fsr)
    if measure_load:
        gpu_load.summarize(views, OUT / f"{name}_engines.csv", counters, frames)
    for r in rows:
        print(f"  {r[2]:3s} {r[4]:6.1f} fps   P95 {r[6]:6.2f} ms   P99 {r[7]:6.2f} ms   "
              f"max {r[8]:6.2f} ms   low 1s {r[11]}   start {r[13]}", flush=True)
    for scene, times in pools.items():
        print(f"  {scene}: {len(times)} frames, avg / 5% / 1% low {rates(times)}", flush=True)
    return rows, pools


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "dist")
    parser.add_argument("--make-kit", action="store_true", help="Place the one-click 1440p launcher beside the Windows game, then exit")
    parser.add_argument("--tag", default="compare")
    parser.add_argument("--drivers", nargs="+", choices=("vulkan", "d3d12"))
    parser.add_argument("--rounds", default=1, type=int)
    parser.add_argument("--frames", type=int, default=420)
    parser.add_argument("--zone", type=int, choices=range(len(ZONES)))
    parser.add_argument("--presets", nargs="+", type=int, choices=range(3), default=[2])
    parser.add_argument("--height", type=int, choices=SIZES, default=1440)
    seats = parser.add_mutually_exclusive_group()
    seats.add_argument("--duo", action="store_true", default=True, help="Use two pilots in campaign fights (default)")
    seats.add_argument("--solo", dest="duo", action="store_false", help="Use one pilot in campaign fights")
    parser.add_argument("--late", action="store_true", help="Use fifth-sector Meltdown formations and upgraded loadouts with --duo")
    parser.add_argument("--cap", type=int, default=0, help="Exercise the in-game limiter with V-Sync off")
    parser.add_argument("--fsr", type=int, choices=(85, 70), help="Override the preset room resolution with first-generation FSR")
    parser.add_argument("--compare", type=Path, help="Alternate with a second build in reverse order each round")
    parser.add_argument("--gpu-profile", action="store_true")
    parser.add_argument("--gpu-load", action="store_true", help="Measure the game's Windows 3D engine use and both viewport timings in one --zone")
    parser.add_argument("--default", action="store_true", help="Check the configured renderer without overriding it")
    args = parser.parse_args()
    if not args.drivers:
        args.drivers = ["vulkan" if args.default else "d3d12"]
    if args.make_kit:
        game = (args.build / GAME).resolve(strict=True)
        if external_scripts(game):
            parser.error("The one-click launcher needs the embedded replay. Use the Python runner for older builds.")
        folder = game.parent
        launcher = (ROOT/"tools"/"Benchmark.cmd").read_text(encoding="ascii")
        (folder/"Benchmark 1440p.cmd").write_bytes(launcher.replace("\n", "\r\n").encode("ascii"))
        print("1440p replay ready in", folder)
        return
    if not re.fullmatch(r"[a-zA-Z0-9_]+", args.tag) or not 1 <= args.rounds <= 20 or not 20 <= args.frames <= 900:
        parser.error("Use a simple test name, 1–20 rounds and 20–900 frames.")
    if len(set(args.drivers)) != len(args.drivers) or (args.default and len(args.drivers) != 1):
        parser.error("Specify each driver once. Use one expected driver with --default.")
    if len(set(args.presets)) != len(args.presets):
        parser.error("Specify each preset once.")
    if args.cap and not 30 <= args.cap <= 360:
        parser.error("Use a limit of 30–360 FPS, or 0 to run uncapped.")
    if args.late and not args.duo:
        parser.error("--late requires --duo.")
    if args.gpu_load and args.zone is None:
        parser.error("Use --zone with --gpu-load to isolate one scene.")
    builds = [("before", args.build), ("after", args.compare)] if args.compare else [("game", args.build)]
    OUT.mkdir(exist_ok=True)
    if any(external_scripts((path / GAME).resolve(strict=True)) for _, path in builds):
        stage()
    for key, path in builds:
        binary = (path / GAME).resolve(strict=True)
        print(key, binary, hashlib.sha256(binary.read_bytes()).hexdigest(), flush=True)
    totals = defaultdict(list)
    workload = {}
    with (OUT / f"{args.tag}_summary.csv").open("w", newline="", encoding="utf-8") as file:
        results = csv.writer(file)
        results.writerow(FIELDS)
        for i in range(args.rounds):
            for driver in (args.drivers[::-1] if i % 2 else args.drivers):
                for preset in (args.presets[::-1] if i % 2 else args.presets):
                    for key, path in (builds[::-1] if i % 2 else builds):
                        label = f"{args.tag}_{i:02}_{driver}_q{preset}_{key}"
                        rows, pools = launch((path / GAME).resolve(), label, driver, args.frames, args.zone,
                                             args.gpu_profile, args.default, preset, args.height, args.duo, args.cap, args.late,
                                             args.fsr, args.gpu_load)
                        for row in rows:
                            scene = row[2]
                            signature = tuple(row[FIELDS.index(k)] for k in ("peak_foes", "peak_shots", "state"))
                            if workload.setdefault(scene, signature) != signature:
                                raise RuntimeError(f"Different combat workload in {label}, scene {scene}")
                        results.writerows(rows)
                        file.flush()
                        for scene, times in pools.items():
                            totals[driver, scene, PRESETS[preset], key].extend(times)
    with (OUT / f"{args.tag}_fps.csv").open("w", newline="", encoding="utf-8") as file:
        results = csv.writer(file)
        results.writerow(["driver", "scene", "preset", "build", "frames", "avg_fps", "low_5_fps", "low_1_fps"])
        for key, times in totals.items():
            print(*key, len(times), *rates(times), flush=True)
            results.writerow([*key, len(times), *rates(times)])


if __name__ == "__main__":
    main()
