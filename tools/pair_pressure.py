"""Match late-sector encounters across all ten pairs. Requires the sampled build logs."""
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from statistics import median, mean
import argparse
import json
import random
import subprocess

from evidence import write_csv
from results import ROOT, OUT, build_data, campaign_rows
from study import DEFAULT
from verify import CAPTURE_FAILURE


def cases(pattern, draws):
    pool = defaultdict(lambda: defaultdict(list))
    for record in build_data([pattern]):
        (pool[record["hero"], record["weapon"]][record["pair"]]
         .append({key: record[key] for key in ("seed", "hero", "weapon", "mods", "id",
                   "second", "rank", "second_rank", "pair", "research")}))
    if len(pool) != 32:
        raise ValueError("Expected 32 specialist and gun combinations")
    rng = random.Random(460661)
    blocks = []
    for key in sorted(pool):
        group = pool[key]
        if len(group) != 10 or min(map(len, group.values())) < draws:
            raise ValueError(f"Not enough eligible builds for {key}")
        for pair in sorted(group):
            rng.shuffle(group[pair])
        for i in range(draws):
            code = 100000 + (len(blocks) * 51749 + 216413) % 900000
            blocks.append([dict(route=code, **group[p][i]) for p in sorted(group)])
    return blocks


def launch(job):
    godot, tag, batch = job
    source = OUT / (tag + ".jsonl")
    log = OUT / (tag + ".log")
    source.write_text("".join(json.dumps(row) + "\n" for row in batch), encoding="utf-8")
    args = [str(godot), "--headless", "--path", str(ROOT), "--log-file", str(log),
            "--script", "res://tests/balance.gd", "--", "fixed", str(source)]
    process = subprocess.run(args, cwd=ROOT, timeout=1800, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    result = process.stdout.decode("utf8", errors="replace")
    if process.returncode or CAPTURE_FAILURE.search(result) or f"Attempts {len(batch)} " not in result:
        raise ValueError(tag+" failed\n"+result[-900:])
    rows = list(campaign_rows([tag]))
    if len(rows) != len(batch):
        raise ValueError(tag+" missing outcomes")
    for row, build in zip(rows, batch):
        if (row["pair"] != build["pair"] or int(row["seed"]) != build["route"]
                or row["gun"] != build["weapon"] or row["gear"] != build["research"]):
            raise ValueError(f"Changed build {row['seed']}")
    print(tag, len(batch), "trials", sum(row["win"] for row in rows), "survived", flush=True)
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, default=DEFAULT)
    parser.add_argument("--builds", default="local_build_*")
    parser.add_argument("--draws", type=int, default=3, choices=range(1,13))
    parser.add_argument("--jobs", type=int, default=4, choices=range(1,9))
    parser.add_argument("--out", type=Path, default=OUT / "evidence")
    args = parser.parse_args()
    blocks = cases(args.builds, args.draws)
    tasks = [(args.godot.resolve(strict=True), "matched_%d_%02d" % (args.draws, i),
              [row for block in blocks[i::args.jobs] for row in block]) for i in range(args.jobs)]
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        outcomes = [r for result in pool.map(launch, tasks) for r in result]
    by_pair = defaultdict(list)
    by_route = defaultdict(list)
    for row in outcomes:
        by_pair[row["pair"]].append(row)
        by_route[row["seed"]].append(row)
    for code, results in by_route.items():
        if (len({r["pair"] for r in results}) != 10 or len(results) != 10
                or len({(r["hero"], r["gun"]) for r in results}) != 1):
            raise ValueError(f"Bad match on sector seed {code}")
    summary = []
    for pair, rows in sorted(by_pair.items()):
        summary.append(dict(pair=pair, samples=len(rows), wins=sum(row["win"] for row in rows),
                    rooms=round(mean(row["cleared"]-32 for row in rows), 2),
                    median_kills=median(row["kills"] for row in rows),
                    median_finding_ranks=median(sum(row["gear"].values()) for row in rows)))
    args.out.mkdir(exist_ok=True, parents=True)
    write_csv(args.out / "Pressure.csv", summary)
    print(f"{len(outcomes)} final sectors, {len(blocks)} matched blocks")
    print((args.out / "Pressure.csv").read_text(encoding="utf-8"))


if __name__ == "__main__":
    main()
