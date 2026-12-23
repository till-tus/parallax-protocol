"""Run the Parallax Protocol headless regression suite and optional replay checks."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / ".work"
DEFAULT = ROOT / ".tools/Godot_v4.5.1-stable_win64_console.exe"
UNITS = [("smoke",""),("fillet",""),("pendant",""),("thermal_layout",""),("handling",""),("ranks",""),("ratings",""),("loadouts",""),("threats",""),("interactions",""),("pairs",""),("specialists",""),("persistence",""),("continuity","short"),
         ("recovery",""),("economy","36"),("pacing",""),("sector_loot","12"),("sectors",""),("arenas","24"),("collision","20"),("spatial",""),
         ("optics","80"),("continuum","61"),("chambers",""),("experiments",""),("combat_timing",""),("dialogue",""),("coop",""),
         ("pilot_contact",""),("crew_motion","")]
REPLAYS = [("assembly",""),("lcd",""),("on_air","--tag qaRadio"),("tells",""),("partings",""),("ceiling",""),("apparatus",""),("lighting",""),("first_session",""),("controls",""),("mixer",""),("journey",""),("transactions",""),("lifecycle","--cycles 3"),("milestones","--all --tag qaMilestone"),
           ("arena_view","--all --tag qaLoop"),("signals","--tag qaSignals"),("chart","--quiet"),("wayfinding","--quiet"),("power_views","--all --tag qaDeflect"),
           ("chamber_views",""),("survival","--stride 10 --seed 771898 --limit 20 --tag qaSurvive"),
           ("flight","--stride 10 --tag qaFlight"),("closing","--at lost"),
           ("menu_matrix","--strict --all --hover --tag qaMenu"),("switching",""),("display",""),("hud_positions","--quiet"),("readouts",""),
           ("loading","--test")]
CAPTURE_FAILURE = re.compile(r"SCRIPT ERROR|SHADER ERROR|^FAIL |^Failed |^TEST FAILED|^ERROR: (?!Failed to read the root certificate store)",re.M)


def check(name, options, engine, gpu=False, pack=None, size="1280x720", label=None, driver=None):
    label = label or name
    log = OUT / ("qa_" + label + ".log")
    cmd = [str(engine), "--path", str(ROOT), "--log-file", str(log)]
    if gpu:
        cmd += ["--windowed","--resolution",size,"--position","-3400,-2100",
                "--audio-driver","Dummy","--disable-vsync","--quit-after","24000"]
        if driver:
            cmd += ["--rendering-driver",driver]
    else:
        cmd += ["--headless", "--quit-after", "24000" if name in ("coop","lan_session") else "50"]
    if pack is None:
        cmd += ["--script", f"res://tests/{name}.gd", "--"]
        if gpu:
            cmd += ["--audio-test"]
    else:
        cmd += ["--main-pack",str(pack),"--script",str(ROOT / "tools/preview_fixture.gd"),"--",OUT.as_posix()]
    cmd += options.split()
    window = None
    if gpu and sys.platform == "win32":
        window = subprocess.STARTUPINFO()
        window.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        window.wShowWindow = subprocess.SW_HIDE
    job = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, cwd=ROOT, timeout=600, startupinfo=window)
    output=job.stdout.decode("utf8",errors="replace")
    fail=CAPTURE_FAILURE.search(output)
    summary = [s for s in output.splitlines() if s and not s.startswith(("Godot Engine","D3D12 ","WARNING:","   at:","ERROR: Failed to read"))]
    final={"lcd":"Readouts ","on_air":"On air ","tells":"Attack cues ","partings":"Departures ","ceiling":"Canopies ","apparatus":"Apparatus ","lighting":"Lighting ","assembly":"Assembly ","first_session":"First session ","controls":"Controls, dialogue and sound","mixer":"Mixer checks","journey":"14/14",
           "milestones":"Milestones ","power_views":"POWERS ","arena_view":"Arena UI ","lifecycle":"LIFECYCLE ","flight":"FLIGHT ","survival":"SURVIVAL ","menu_matrix":"MATRIX ","chamber_views":"Chamber views ",
           "transactions":"TRANSACTIONS ", "closing":"CLOSE ", "hud_positions":"HUD passed ","signals":"Signals ","chart":"Chart ","wayfinding":"Wayfinding "}
    final.update(switching="Weapon switches ",display="Display limits ",readouts="Retained HUD ",coop="LAN co-op ",
                 lan_session="LAN session ",combat_timing="COMBAT TIMING failures 0",loading="LOADING ",
                 pilot_contact="Pilot contact ",crew_motion="Crew motion ")
    if job.returncode or fail or not summary or (name in final and final[name] not in output):
        print(f"FAILED {label} - see {log}\n{output[-1100:]}",file=sys.stderr)
        return False
    print(f"{label:15} {summary[-1]}", flush=True)
    return True


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot",type=Path,default=DEFAULT)
    parser.add_argument("--migrate",action="store_true",help="Generate checkpoint fixtures with the three station previews and the 1.0 and 1.1 releases.")
    parser.add_argument("--native",action="store_true",help="Include the default renderer, audio, input and gameplay replays.")
    parser.add_argument("--driver",choices=["d3d12","vulkan"],help="Choose the native renderer.")
    parser.add_argument("--lan",action="store_true",help="Test two local peers, including a TCP connection and reconnect.")
    args=parser.parse_args()
    engine=args.godot.resolve(strict=True)
    OUT.mkdir(exist_ok=True)
    successes=[]
    for name,options in UNITS:
        successes.append(check(name,options,engine))
    if args.lan:
        successes.append(check("lan_session","",engine))
    if args.migrate:
        for folder in ("StationPreview","LabPreview","FieldPreview","Wave2","Balance11"):
            exe=ROOT / "dist" / folder / "Parallax Protocol.exe"
            if not exe.is_file():
                raise FileNotFoundError(exe)
            tag=folder.removesuffix("Preview").lower()
            successes.append(check("fixture_"+tag,tag+" all",engine,pack=exe))
        successes.append(check("migrate","",engine))
    if args.native:
        for name,options in REPLAYS:
            successes.append(check(name,options,engine,gpu=True,driver=args.driver))
    print(f"{sum(successes)}/{len(successes)} suites passed")
    return 0 if all(successes) else 1


if __name__=="__main__":
    sys.exit(main())
