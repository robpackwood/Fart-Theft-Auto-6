"""Summarise the six route segments in one or more signed-app runs."""
import csv
from pathlib import Path
from statistics import median,mean
import math,sys

root=Path(__file__).resolve().parents[2]/".build-tools/graphics/profiles"
def profile(tag):
    folder=root/tag
    log=(folder/"run.log").read_text()
    assert "PASS route" in log and "High + RT" in log and log.count(" submitted ")==6 and "ERROR:" not in log
    result={}
    file=next(folder.rglob("route.csv"))
    with file.open() as stream:
        for row in csv.DictReader(stream):
            key=(row.pop("weather"),row.pop("route"))
            result.setdefault(key,[]).append({k:float(v) for k,v in row.items()})
    assert len(result)==6
    return result

def describe(rows):
    ms=[r['ms'] for r in rows]
    tail=sorted(ms,reverse=True)[:math.ceil(len(ms)*.01)]
    # Find the slowest complete one-second window by timestamp, not frame count.
    t=[0]+[r['elapsed_us'] for r in rows]
    assert t[-1]>=6e6 and min(r["draws"] for r in rows)>50
    end=0
    sustained=[]
    for i,start in enumerate(t):
        while end<len(t) and t[end]-start<1e6:end+=1
        if end==len(t):break
        sustained.append((1e6*(end-i)/(t[end]-start),start*1e-6))
    rate,at=min(sustained)
    metrics=[median(r[k] for r in rows) for k in ['render_cpu','gpu','script','draws','triangles','shadow']]
    return [1000/mean(ms),1000/mean(tail),rate,at,*metrics]

def summary(tags):
    samples=[profile(t) for t in tags]
    print('weather route run mean_fps low1_fps worst1s_fps at_s cpu_ms gpu_ms sim_ms draws tris shadows')
    def output(row):
        return ['n/a' if i==5 and v==0 else round(v,2) for i,v in enumerate(row)]
    for key in samples[0]:
        data=[describe(p[key]) for p in samples]
        for tag,row in zip(tags,data):print(*key,tag,*output(row))
        print(*key,"median",*output([median(v) for v in zip(*data)]))
if __name__=='__main__':summary(sys.argv[1:])
