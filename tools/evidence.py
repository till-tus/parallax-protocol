"""Condense the campaign, build and optional roster samples into portable evidence files."""
import argparse
from collections import Counter
import csv
from pathlib import Path
from statistics import median

from results import OUT, build_data, campaign_rows, quant


def write_csv(path, rows):
    with path.open("w", newline="", encoding="utf-8") as file:
        writer = csv.DictWriter(file, fieldnames=rows[0].keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def careers(pattern, series_count=48, attempts=40):
    rows = list(campaign_rows([pattern]))
    lengths = Counter(row["log"] for row in rows)
    if (len(lengths) != series_count or set(lengths.values()) != {attempts}
            or len({r["seed"] for r in rows}) != series_count * attempts):
        raise ValueError(f"Expected {series_count} distinct careers of {attempts} attempts each. Got {lengths}")
    series = {key: i for i, key in enumerate(sorted(lengths), 1)}
    records = []
    for r in rows:
        result = {key: r[key] for key in ("seed", "hero", "labs", "cleared", "bosses",
                 "kills", "data", "funds", "upgrades", "win", "death", "revive", "damage", "heal", "activated",
                 "spent", "money", "gun", "pendant", "tier", "peak", "elapsed", "hp", "salvage", "refresh")}
        for key in ("other", "stier", "pair", "mods"):
            if key in r:
                result[key] = r[key]
        result["purchased_ranks"] = int(r["upgrades"]) - int(r["labs"])
        result["findings"] = " ".join(f"{key}={value}" for key, value in r["gear"].items())
        records.append(dict(career=series[r["log"]], attempt=r["turn"], **result))
    return records


def skills(prefix):
    """Match fixed seeds across all crew, independently of campaign research."""
    result = []
    codes = [357211 + i * 731 for i in range(16)]
    for level, count, labs, skill in [("skilled", 8, 0, 2), ("veteran", 8, 37, 1)]:
        names = set()
        for h in range(count):
            rows = list(campaign_rows([f"{prefix}_{level}_{h}"]))
            names.update(r["hero"] for r in rows)
            if [int(r["seed"]) for r in rows] != codes or len(names) != h + 1:
                raise ValueError(f"Unmatched seeds or crew for {level}, specialist {h}")
            if any(r["skill"] != skill or int(r["labs"]) != labs for r in rows):
                raise ValueError(f"Wrong research level or pilot setting for {level} {h}")
            result.append(dict(group=level, hero=rows[0]["hero"], labs=labs, attempts=len(rows),
                first_guardian=sum(r["bosses"] > 0 for r in rows),
                last_sector=sum(r["bosses"] >= 4 for r in rows),
                wins=sum(r["win"] for r in rows), median_rooms=median(r["cleared"] for r in rows)))
    return result


def builds(pattern):
    rows = list(build_data([pattern]))
    if len(rows) != 24000 or len({r["seed"] for r in rows}) != 24000:
        raise ValueError("Expected 24,000 distinct builds")
    parts = [("all", "all", rows)]
    for i in range(8):
        parts.append(("sample", str(222000+i*3000), rows[3000*i:3000*(i+1)]))
    for key in ["hero","weapon","id","second","pair"]:
        if key not in rows[0]:
            continue
        for element in sorted({r[key] for r in rows}):
            parts.append(("first_charm" if key=="id" else ("second_charm" if key=="second" else key),element,[r for r in rows if r[key]==element]))
    summary = []
    for category, label, group in parts:
        dps = [r["boss"] for r in group]
        summary.append(dict(group=category, label=label, builds=len(group),
            crowd=sum(r["crowd_met"] for r in group), boss=sum(r["boss_met"] for r in group),
            both=sum(r["pass"] for r in group), boss_dps_p50=round(median(dps), 2),
            boss_dps_p975=round(quant(dps, 0.975), 2),
            crowd_dps_p50=round(median(r["crowd"] for r in group), 2)))
    return summary


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--builds", default="local_build_*")
    parser.add_argument("--careers", default="local_career_*")
    parser.add_argument("--rotation", help="Also include 12 careers of 32 attempts rotating among unlocked crew")
    parser.add_argument("--controls", help="Prefix for the two groups of matched skill checks")
    parser.add_argument("--out", type=Path, default=OUT / "evidence")
    options = parser.parse_args()
    records = careers(options.careers)
    summary = builds(options.builds)
    target = options.out.resolve()
    target.mkdir(exist_ok=True, parents=True)
    if options.controls:
        controls = skills(options.controls)
        write_csv(target / "Controls.csv", controls)
        for level in ("skilled", "veteran"):
            sets = [r for r in controls if r["group"] == level]
            print(level, sum(r["wins"] for r in sets), "wins in", sum(r["attempts"] for r in sets), "attempts")
    if options.rotation:
        rotating = careers(options.rotation, 12, 32)
        write_csv(target / "Rotation.csv", rotating)
        print(f"{len(rotating)} runs with specialist changes")
    write_csv(target / "Careers.csv", records)
    write_csv(target / "Builds.csv", summary)
    print(f"{len(records)} runs, {summary[0]['builds']} builds, {summary[0]['both']} exceptional. See {target}")
