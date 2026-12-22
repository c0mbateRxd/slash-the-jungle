"""Throwaway: first-120-s outcome of econ_sim's bot under in-memory key=value overrides (no file changes).
Usage: python tools/scratch/first2min.py [key=value ...]"""
import os, statistics, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import econ_sim as S

over = [a for a in sys.argv[1:] if "=" in a]
for arg in over:
    k, v = arg.split("=", 1); assert k in S.E, k; S.E[k] = float(v)

runs = [S.sim(s, 120 / 3600) for s in range(1, 31)]
def spent(p):
    return sum(sum(S.cost(n, l) for l in range(p.lv[n])) for n in S.COST)
banked = [r[2].coins + spent(r[2]) for r in runs]
blade = [r[2].lv["blade"] for r in runs]
speed = [r[2].lv["speed"] for r in runs]
best = [r[2].best for r in runs]
firsts = [r[0] for r in runs if r[0] is not None]
label = " ".join(over) or "baseline"
print(f"{label:55s} coins@120s median {statistics.median(banked):9.1f}  Blade {statistics.median(blade):.0f}  Speed {statistics.median(speed):.0f}"
      f"  depth {statistics.median(best):.0f} m  first upgrade {statistics.median(firsts):.1f} s (n={len(firsts)})")
