"""Summarise fixed-view pairs with hardware data, preserving the raw samples."""
from pathlib import Path
import sys,csv
from statistics import mean
root=Path(__file__).resolve().parents[2]
tag=sys.argv[1]
samples=next((root/'.build-tools/overnight/current/.build-tools/test-runs'/tag).rglob('paired.csv'))
gpu=list(csv.DictReader((root/'.build-tools/graphics'/(tag+'.csv')).open()))
rows=list(csv.DictReader(samples.open()))
print('weather feature on_ms off_ms delta_ms cpu_on cpu_off tiler_on_pct tiler_off_pct renderer_on_pct renderer_off_pct on_draws off_draws on_tris off_tris')
for k in range(0,len(rows),4):
    parts=rows[k:k+4]
    assert [p['enabled'] for p in parts]==['1','0','0','1']
    pairs=[[parts[0],parts[3]],parts[1:3]]
    vals={key:[mean(float(p[key]) for p in pair) for pair in pairs] for key in ('ms','cpu','draws','triangles')}
    counters=[]
    for name in ('Tiler Utilization %','Renderer Utilization %'):
        for pair in pairs:
            counters.append(mean(int(r[name]) for p in pair for r in gpu if float(p['start'])<=float(r['time'])<=float(p['end'])))
    print(parts[0]['weather'],parts[0]['feature'],*[round(x,3) for x in [*vals['ms'],vals['ms'][0]-vals['ms'][1],*vals['cpu'],*counters,*vals['draws'],*vals['triangles']]])
assert len(rows)==52
