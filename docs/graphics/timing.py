"""Summarise one or more runs of the same packaged route or waterfront flight."""
import csv
from pathlib import Path
from statistics import median,mean
import math,sys

root=Path(__file__).resolve().parents[2]/".build-tools/graphics/profiles"
def profile(tag):
    folder=root/tag
    log=(folder/"run.log").read_text()
    assert "PASS route" in log and "High + RT" in log and "ERROR" not in log,tag
    result={}
    file=next(folder.rglob("route.csv"))
    with file.open() as stream:
        for row in csv.DictReader(stream):
            key=(row.pop("weather"),row.pop("route"))
            result.setdefault(key,[]).append({k:float(v) for k,v in row.items()})
    street={(w,r) for w in ("day","sunset","rain") for r in ("street","rail")}
    coast={("night",r) for r in ("island","bridge","avenue","roof")}|{("day","pier")}
    assert set(result) in (street,coast) and log.count(" submitted ")==len(result),tag
    if set(result)==coast:
        assert "vsync 0" in log,tag
        for _,route in coast:
            assert file.with_name(route+".jpg").stat().st_size>0,(tag,route)
    build=next(line.split()[2] for line in log.splitlines() if line.startswith("DATA BUILD "))
    return build,result

def describe(rows):
    ms=[r['ms'] for r in rows]
    ordered=sorted(ms)
    p95=ordered[math.ceil(len(ms)*.95)-1]
    tail=ordered[-math.ceil(len(ms)*.01):]
    # Find the slowest complete one-second window by timestamp, not frame count.
    t=[0]+[r['elapsed_us'] for r in rows]
    # The orbit behind the tank can face open water, with only the
    # vehicle and dock in view. Check actual geometry in that direction.
    assert t[-1]>=6e6 and all(r["draws"]>0 and r["triangles"]>10000 for r in rows)
    end=0
    sustained=[]
    for i,start in enumerate(t):
        while end<len(t) and t[end]-start<1e6:end+=1
        if end==len(t):break
        sustained.append((1e6*(end-i)/(t[end]-start),start*1e-6))
    rate,at=min(sustained)
    metrics=[median(r[k] for r in rows) for k in ['render_cpu','gpu','script','draws','triangles','shadow']]
    return [1000/mean(ms),1000/mean(tail),rate,at,*metrics,p95]

def summary(tags):
    if not tags:raise SystemExit("Supply a profile name from route.sh")
    builds,samples=zip(*(profile(t) for t in tags))
    if len(set(builds))>1:raise SystemExit("Summarise each game version separately")
    if any(s.keys()!=samples[0].keys() for s in samples):
        raise SystemExit("Summarise waterfront and street routes separately")
    print('weather route run mean_fps low1_fps worst1s_fps at_s cpu_ms gpu_ms sim_ms draws tris shadows p95_ms')
    def output(row):
        return ['n/a' if i==5 and v==0 else round(v,2) for i,v in enumerate(row)]
    for key in samples[0]:
        data=[describe(p[key]) for p in samples]
        for tag,row in zip(tags,data):print(*key,tag,*output(row))
        print(*key,"median",*output([median(v) for v in zip(*data)]))
if __name__=='__main__':summary(sys.argv[1:])
