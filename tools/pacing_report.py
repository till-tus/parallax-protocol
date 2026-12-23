"""Audit specialist campaign receipts and report purchases from the portable study CSV."""
import argparse
import csv
from collections import Counter, defaultdict
from pathlib import Path
from statistics import median, mean

DEFAULT = Path(__file__).resolve().parents[1] / "docs/evidence/v1.2/Careers.csv"
FIELDS = "career attempt seed cleared bosses data win labs funds upgrades purchased_ranks".split()


def read_ledger(path, count=48, length=40, rotation=False):
    careers = defaultdict(list)
    with path.open(encoding="utf-8", newline="") as handle:
        for record in csv.DictReader(handle):
            r = {key: int(record[key]) for key in FIELDS}
            r["hero"] = record["hero"] if "pair" in record else "shared"
            careers[r["career"]].append(r)
    if len(careers) != count or len({r["seed"] for seq in careers.values() for r in seq}) != length * count:
        raise ValueError(f"Expected {count} careers with {count * length} unique run seeds")
    for career, seq in careers.items():
        if [r["attempt"] for r in seq] != list(range(1, length + 1)):
            raise ValueError(f"Missing, duplicate or out of order attempt in career {career}")
        books = {}
        for r in seq:
            grant, ranks, bank = books.get(r["hero"], (False, 0, 0))
            clears = r["cleared"]
            data = int(clears > 0) + clears // 5 + (0, 1, 3, 7, 14, 24)[r["bosses"]]
            if clears >= 3 and not grant:
                data += 8
                grant = True
            bought = r["purchased_ranks"]
            spent = bank + data - r["funds"]
            if data != r["data"] or r["labs"] != ranks or ranks + bought != r["upgrades"]:
                raise ValueError(f"Data or research continuity error on seed {r['seed']}")
            if r["funds"] < 0 or bought < 0 or not 5 * bought <= spent <= 36 * bought:
                raise ValueError(f"Bad purchase total on seed {r['seed']}")
            books[r["hero"]] = (grant, r["upgrades"], r["funds"])
        if rotation and len(books) < 4:
            raise ValueError(f"Too few specialists in rotating series {career}")
    return list(careers.values())


def report(careers):
    first = [seq[0] for seq in careers]
    later = [r for seq in careers for r in seq[1:]]
    print(f"Verified {len(first) + len(later)} income records over {len(careers)} careers")
    for label, rows in [("First", first), ("Subsequent", later)]:
        gains = [r["purchased_ranks"] for r in rows]
        print(f"{label} runs {len(rows)}, median data {median(r['data'] for r in rows):g}, "
              f"median purchases {median(gains):g}, mean purchases {mean(gains):.3f}, "
              f"at most one {mean(x <= 1 for x in gains):.2%}, counts {dict(sorted(Counter(gains).items()))}")
    print("First-attempt funds for two 5-data ranks", sum(r["data"] >= 10 for r in first))
    print("First-attempt funds for Biosuit and Amplifier", sum(r["data"] >= 11 for r in first))
    for n in range(6):
        group = [r for r in later if r["bosses"] == n]
        if group:
            print(f"{n} guardians, {len(group)} attempts, median data {median(r['data'] for r in group):g}")
    # Missing victories remain in the denominator after attempt 40.
    wins = [next((r["attempt"] for r in seq if r["win"]), 41) for seq in careers]
    half = next((i for i in range(1, 41) if sum(w <= i for w in wins) * 2 >= len(wins)), ">40")
    print(f"First win by attempt 25 in {sum(w <= 25 for w in wins)}, "
          f"by 40 in {sum(w <= 40 for w in wins)}, half of careers by {half}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path, default=DEFAULT, nargs="?")
    parser.add_argument("--rotation", type=Path, help="Also verify the alternate specialist file")
    args = parser.parse_args()
    report(read_ledger(args.file))
    if args.rotation:
        sample = read_ledger(args.rotation, count=12, length=32, rotation=True)
        ledgers = sum(len({r['hero'] for r in seq}) for seq in sample)
        swaps = sum(a['hero'] != b['hero'] for seq in sample for a, b in zip(seq, seq[1:]))
        print(f"Verified {sum(map(len, sample))} rotating attempts, {ledgers} separate labs and {swaps} specialist changes")
