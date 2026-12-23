"""Log GPU utilisation alongside the paired test. The counters cover the device,
including the desktop. The Godot CPU timer is scoped to the viewport."""
from pathlib import Path
import csv, re, subprocess, sys, time
root=Path(__file__).resolve().parents[2]
tag=sys.argv[1]
assert re.fullmatch('[a-zA-Z0-9_]+',tag)
out=root/'.build-tools/graphics'
out.mkdir(parents=True,exist_ok=True)
keys=['Tiler Utilization %','Renderer Utilization %','Device Utilization %']
with (out/(tag+'.csv')).open('w') as fd:
    writer=csv.writer(fd)
    writer.writerow(['time',*keys])
    p=subprocess.Popen(['bash','docs/overnight/run.sh','current',tag,'docs/overnight/graphics_cost.gd'],cwd=root)
    while p.poll() is None:
        output=subprocess.check_output(['/usr/sbin/ioreg','-r','-c','AGXAccelerator','-d','1','-l']).decode('utf8','replace')
        metrics={k:int(v) for k,v in re.findall(r'"([^"]*?Utilization %)"=(\d+)',output)}
        if all(k in metrics for k in keys):
            writer.writerow([time.time(),*[metrics[k] for k in keys]])
            fd.flush()
        time.sleep(.23)
sys.exit(p.returncode)
