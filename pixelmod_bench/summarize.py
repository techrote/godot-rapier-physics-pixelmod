import csv,json,pathlib,sys,statistics
root=pathlib.Path(sys.argv[1])
rows=[]
for p in sorted(root.glob("*.log")):
    mode,repeat,variant=p.stem.split("-")
    matches=[json.loads(l.split(" ",1)[1]) for l in p.read_text(errors="replace").splitlines() if l.startswith("BENCH_RESULT ")]
    assert len(matches)==1, p
    r=matches[0]
    assert r["display"]!="headless" and not r["smoke"], p
    assert r["steps"]==200 and r["mode"]==mode, p
    rows.append(dict(mode=mode,repeat=int(repeat),variant=variant,particles=r["particles"],mean_ms=r["mean_ms"],p95_ms=r["p95_ms"],max_escapes=r["max_escapes"],authored_tiles=r["authored_tiles"],authored_large_shapes=r["authored_large_shapes"],display=r["display"]))
assert len(rows)==18, len(rows)
w=csv.DictWriter(sys.stdout,fieldnames=list(rows[0]))
w.writeheader()
w.writerows(rows)
