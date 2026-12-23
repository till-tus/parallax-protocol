"""Aggregate generated combat data. Standard library only, no game access."""
import argparse
import collections
import json
import math
from pathlib import Path
import re
from statistics import median, mean

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / ".work"
def quant(nums, p):
    s = sorted(nums)
    return s[round((len(s)-1)*p)] if s else 0

def interval(n, trials):
    # Wilson score interval for a proportion, no continuity correction
    if not trials:
        return "n/a"
    z = 1.959964
    k = z**2/trials
    a = n/trials
    b = (a + k / 2) / (1 + k)
    w = z * math.sqrt((a*(1-a) + k/4)/trials) / (1+k)
    return f"{100*a:.2f}% [{100*max(0,b-w):.2f}, {100*min(1,b+w):.2f}]"

def collect(files, ext):
    for pattern in files:
        for path in sorted(OUT.glob(pattern+ext)):
            yield path

def build_data(files):
    for path in collect(files, ".jsonl"):
        for line in path.read_text("utf8").splitlines():
            if not line.endswith("}"):
                continue
            r = json.loads(line)
            t = r.get("test")
            if not t:
                continue
            r.update({"pass": t["both"], "amount": sum(r["research"].values())})
            for q in ["crowd", "boss"]:
                r[q] = t[q]["dps"]
                r[q+"_met"] = t[q]["met"]
            r["sum"] = min(r["boss"]/t["boss"]["hp"], r["crowd"]/t["crowd"]["hp"])*3.2
            yield r

def build_report(rows, extra):
    n = len(rows)
    wins = [r for r in rows if r["pass"]]
    seeds = set(r["seed"] for r in rows)
    if n == 0:
        print("No samples")
        return
    print(f"{n} routes, {len(seeds)} seeds, both {len(wins)}  {interval(len(wins),n)}")
    for key in ["crowd", "boss", "amount", "offers","prototypes","rerolls","credits"]:
        result = [r[key] for r in rows]
        m = sum(r.get(key+"_met",False) for r in rows)
        suffix = f" pass {m/n:.1%}" if key in ("crowd","boss") else ""
        print(f"{key:11s} mean {mean(result):6.2f} p10/50/90/97.5/99 {','.join(str(round(quant(result,p),1)) for p in [.1,.5,.9,.975,.99])}"+suffix)
    if not extra:
        return
    for category in ["weapon","hero","id","pair","research"]:
        if category not in rows[0]: continue
        segments=collections.defaultdict(list)
        for r in rows:
            for item in (r["research"] if category=="research" else [r[category]]):
                segments[item].append(r)
        print(f"{category:10} {'n':>5}  both   %      packs dps   boss dps   median power")
        for key, group in sorted(segments.items(), key=lambda kv: -mean(x["pass"] for x in kv[1])):
            total = sum(r["pass"] for r in group)
            def md(k):
                return median(r[k] for r in group)
            print(f"{str(key):10} {len(group):5}   {total:3d} {100*total/len(group):6.2f} {md('crowd'):10.0f} {md('boss'):10.0f}    {md('sum'):.2f}")
    print("Top samples by weaker test")
    for r in sorted(wins,key=lambda x:-x['sum'])[:8]:
        print(f"{r['seed']} {r['hero']} {r['weapon']} / {r['id']} {r['rank']} {r['sum']:.2f} {r['research']}")

RUN_RE = re.compile(r'^Seed (\d+) (.+?) / (\w+) skill (\d+) cleared (\d+) hp (\d+) kills (\d+) play (\d+)s bosses (\d+) data (\d+) won (\d+) gear (\w+) (\{.*?\})(.*)$')
def campaign_rows(files):
    for path in collect(files, ".log"):
        step = 0
        for line in path.read_text("utf8").splitlines():
            match=RUN_RE.match(line)
            if not match:
                continue
            step+=1
            g=match.groups()
            yield dict(log=path.stem, turn=step, seed=g[0], hero=g[1], level=g[2], skill=int(g[3]), cleared=int(g[4]), hp=int(g[5]), kills=int(g[6]),
                       elapsed=int(g[7]), bosses=int(g[8]), data=int(g[9]), win=int(g[10]), gun=g[11], gear=json.loads(g[12]),
                       **dict(zip(g[13].split()[::2],g[13].split()[1::2])))
def summary(rows,key):
    n=len(rows)
    wins = [r for r in rows if r["win"]]
    return (f"{key:18} {n:4} games {len(wins):3} wins {100*len(wins)/n:5.1f}%  "
            f"{mean(r['cleared'] for r in rows):4.1f} rooms {mean(r['bosses'] for r in rows):.2f} bosses  "
            f"{mean(r['data'] for r in rows):4.1f} data {mean(r['elapsed'] for r in rows):4.0f}s  "
            f"{mean(int(r.get('upgrades',0)) for r in rows):4.1f} ranks")
def career_report(logs):
    # A career is the unit of observation. Later victories by the same
    # character selection policy do not narrow the first-clear interval.
    counts=collections.Counter(len(rows) for rows in logs.values())
    length=min(counts)
    n=len(logs)
    first=[next((r["turn"] for r in seq if r["win"]),None) for seq in logs.values()]
    firsts=sorted(turn for turn in first if turn is not None and turn<=length)
    print(f"Series {n}, lengths {dict(counts)}, no win by attempt {length}: {n-len(firsts)}")
    if len(firsts)*2>=n:
        print("First attempt by which at least half the careers cleared:",firsts[(n-1)//2])
    else:
        print("Half have not yet cleared by the end of observation.")
    print("By attempt     cumulative share (Wilson 95%)          bucket wins   opening ranks   rooms")
    for start in range(1,length+1,5):
        end=min(length,start+4)
        sample=[r for seq in logs.values() for r in seq[start-1:end]]
        m=sum(x<=end for x in firsts)
        ranks=mean(int(r.get("labs",0)) for r in sample)
        print(f"{end:10}  {m:3}/{n:<3} {interval(m,n):27}  {sum(r['win'] for r in sample):4}/{len(sample):<4} {ranks:14.1f} {mean(r['cleared'] for r in sample):8.1f}")
    print("First successes in order, truncated at the common follow-up:",firsts)

def campaign_report(files,full):
    rows = list(campaign_rows(files))
    if not rows:
        print("No runs")
        return
    print(summary(rows,"All"))
    wins = [r for r in rows if r["win"]]
    print("Unique seeds",len(set(r['seed'] for r in rows)),"Guardians defeated (cumulative)",
        [sum(r["bosses"]>=b for r in rows) for b in range(1,6)])
    tested=[r for r in rows if r.get("peak","-1")!="-1"]
    if tested:
        peak=[r for r in tested if r.get("peak")=="1"]
        print("Reached the firing test:",len(tested),"both challenges:",len(peak),"won among these:",sum(r['win'] for r in peak))
    logs=collections.defaultdict(list)
    for row in rows:
        logs[row["log"]].append(row)
    if len(logs)>1:
        career_report(logs)
    for key in (["hero","gun","pendant","skill","level"] if full else ["hero"]):
        for label in sorted(set(r.get(key,"") for r in rows)):
            print(summary([r for r in rows if r.get(key,"")==label],str(label)))
    if full:
        print("At final observed loadout (acquisition and survival are confounded):")
        for label in ["shield","twin","ice","clover"]:
            print(summary([r for r in rows if label in r["gear"]],label) if any(label in r["gear"] for r in rows) else "")
        print("Deaths",collections.Counter(r.get("death","?") for r in rows if not r["win"]).most_common(10))
        print("Winners",collections.Counter(c for r in wins for c in r["gear"]).most_common(15))

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="+", help="Basenames under .work, may include glob patterns")
    parser.add_argument("--full",action="store_true")
    parser.add_argument("--campaigns",action="store_true")
    args = parser.parse_args()
    if args.campaigns:
        campaign_report(args.files,args.full)
    else:
        build_report(list(build_data(args.files)),args.full)
if __name__=="__main__":
    main()
