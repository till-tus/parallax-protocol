"""Windows per-process GPU engine activity for standalone performance runs.

Read the English counter through PDH even on non-English installations. Only
keep intervals entirely inside the timed combat window of the exported game.
"""
import csv
import ctypes
from ctypes import wintypes
import statistics
import subprocess
import time

PDH = ctypes.WinDLL("pdh")
PDH_MORE_DATA = 0x800007D2
PDH_FMT_DOUBLE = 0x200


class Value(ctypes.Structure):
    _fields_ = [("status", wintypes.DWORD), ("value", ctypes.c_double)]


class Entry(ctypes.Structure):
    _fields_ = [("name", ctypes.c_wchar_p), ("data", Value)]


def check(status):
    if status:
        raise OSError(f"Cannot read GPU counters. PDH status {status & 0xFFFFFFFF:#x}")


def sample(counter, pid):
    size, count = wintypes.DWORD(), wintypes.DWORD()
    args = (counter, PDH_FMT_DOUBLE, ctypes.byref(size), ctypes.byref(count))
    status = PDH.PdhGetFormattedCounterArrayW(*args, None)
    if status & 0xFFFFFFFF != PDH_MORE_DATA:
        check(status)
        return None
    data = ctypes.create_string_buffer(size.value)
    status = PDH.PdhGetFormattedCounterArrayW(*args, data)
    if status & 0xFFFFFFFF == PDH_MORE_DATA:
        return None  # The list of active contexts grew between queries.
    check(status)
    entries = ctypes.cast(data, ctypes.POINTER(Entry))
    prefix = f"pid_{pid}_"
    return max((e.data.value for e in entries[:count.value]
                if e.name.startswith(prefix) and e.name.endswith("_engtype_3D")
                and e.data.status in (0, 1)), default=None)


def monitor(process):
    query, counter = wintypes.HANDLE(), wintypes.HANDLE()
    check(PDH.PdhOpenQueryW(None, None, ctypes.byref(query)))
    readings = []
    try:
        check(PDH.PdhAddEnglishCounterW(query, r"\GPU Engine(*)\Utilization Percentage", None,
                                       ctypes.byref(counter)))
        check(PDH.PdhCollectQueryData(query))
        previous = time.time()
        deadline = time.monotonic() + 600
        while process.poll() is None:
            try:
                process.wait(timeout=.25)
            except subprocess.TimeoutExpired:
                if time.monotonic() > deadline:
                    raise
                check(PDH.PdhCollectQueryData(query))
                now = time.time()
                busy = sample(counter, process.pid)
                if busy is not None:
                    readings.append((previous, now, busy))
                previous = now
    finally:
        PDH.PdhCloseQuery(query)
    return readings


def summarize(views, trace, readings, frames):
    with views.open(encoding="utf-8", newline="") as file:
        times = list(csv.DictReader(file))
    if len(times) != frames:
        raise ValueError(f"Missing GPU times in {views}")
    begin = float(times[0]["unix_seconds"])
    end = float(times[-1]["unix_seconds"])
    with trace.open("w", newline="", encoding="utf-8") as file:
        writer = csv.writer(file)
        writer.writerow(["start_s", "end_s", "engine_3d_percent", "included"])
        for a, b, busy in readings:
            writer.writerow([round(a-begin, 6), round(b-begin, 6), round(busy, 4), int(begin <= a < b <= end)])
    active = [(b-a, busy) for a, b, busy in readings if begin <= a < b <= end]
    duration = sum(s for s, _ in active)
    occupancy = (f"{sum(s * busy for s, busy in active)/duration:.2f}% over {duration:.2f}s"
                 if duration else "unavailable")
    means = [round(statistics.mean(float(t[key]) for t in times), 3)
             for key in ("room_gpu_ms", "weapon_gpu_ms", "render_cpu_ms")]
    print(f"  Game 3D engine {occupancy}, mean room GPU / weapon GPU / rendering CPU (ms) {means}", flush=True)

