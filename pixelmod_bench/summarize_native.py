"""Native per-step timing, actual registered boundary counts and per-run escapes."""
import csv,json,math,pathlib,statistics,sys
root=pathlib.Path(sys.argv[1])
rows=[]
raw=[]
for path in sorted(root.glob("*.log")):
    mode,rep,variant=path.stem.split("-")
    lines=path.read_text(errors="replace").splitlines()
    result=[json.loads(l.split(" ",1)[1]) for l in lines if l.startswith("BENCH_RESULT ")]
    assert len(result)==1,path
    r=result[0]
    assert r["display"]!="headless" and not r["smoke"],path
    # The GDScript reports before the backend step on its last physics callback.
    # Select the most recent 200 completed native steps before the result marker.
    end=next(i for i,l in enumerate(lines) if l.startswith("BENCH_RESULT "))
    native=[list(map(int,l.split(",")[1:])) for l in lines[:end] if l.startswith("FLUID_STEP,")]
    registration=[int(l.split(",")[1]) for l in lines[:end] if l.startswith("FLUID_REGISTER,")]
    assert 200<=len(native)<=r["warmup"]+r["steps"]+5,(path,len(native))
    selected=native[-200:]
    assert all(len(x)==6 and x[0]>0 and x[4]==r["particles"] for x in selected),path
    assert all(x[1]>0 and x[2]>=0 and x[3]>0 for x in selected),path
    times=[x[0]/1e6 for x in selected]
    p95=sorted(times)[math.ceil(len(times)*.95)-1]
    rows.append(dict(mode=mode,repeat=int(rep),variant=variant,particles=r["particles"],native_samples=len(times),mean_fluid_ms=statistics.mean(times),p95_fluid_ms=p95,boundaries_min=min(x[1] for x in selected),boundaries_max=max(x[1] for x in selected),mean_boundary_points=statistics.mean(x[2] for x in selected),colliders_max=max(x[3] for x in selected),mean_contacts=statistics.mean(x[5] for x in selected),registration_calls=len(registration),registration_total_ms=sum(registration)/1e6,max_escapes=r["max_escapes"],coarse_monitor_mean_ms=r["mean_ms"]))
    for i,x in enumerate(selected):
        raw.append([mode,rep,variant,r["particles"],i,*x])
assert len(rows)==30,len(rows)
with (root/"native-rows.csv").open("w") as f:
    w=csv.writer(f);w.writerow(["mode","repeat","variant","particles","step","fluid_ns","boundaries","boundary_points","colliders","particle_count","contacts"]);w.writerows(raw)
w=csv.DictWriter(sys.stdout,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
