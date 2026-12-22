"""Throwaway: early-pacing numbers for docs/research/pacing-2026-12.md.
Reads econ_sim.py (which reads src/shared/Config/Economy.json). Overrides: key=value args patch E in memory only.
Usage: python tools/scratch/pacing_numbers.py [key=value ...]"""
import os, sys, statistics
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import econ_sim as S

for arg in [a for a in sys.argv[1:] if "=" in a]:
    k, v = arg.split("=", 1); assert k in S.E, k; S.E[k] = float(v)
E = S.E
N_COLS = 200  # columns simulated for the discrete model (col i = index i-1)


def eff_dmg(L):  # expected swing damage per column per swing, crit included (as econ_sim.dps)
    return E["blade_dmg0"] * E["blade_dmg_growth"] ** L * (1 + E["crit_chance"] * (E["crit_mult"] - 1))


def sps(speed=0):
    return E["swing_base"] * (1 + E["swing_per_lvl"] * min(E["speed_max"], speed))


def width(L):
    return int(min(E["width_max"], 1 + L // E["width_every"]))


def sim_clear_s(L, metres, speed=0):
    """econ_sim model: time per metre = HP / (dmg x swings/s x width)."""
    dps = eff_dmg(L) * sps(speed) * width(L)
    return sum(S.hp(d) / dps for d in range(metres))


def discrete_clear(L, metres, speed=0, dt=0.002, limit_s=900):
    """Lane mechanic: walker stops 2 m past the first living column; each swing hits the first living
    column and the next width-1 columns for eff_dmg each, at sps swings/s; walks 8 m/s when free.
    Returns (time when columns 1..metres are all dead, time x reaches metres, coins from those columns)."""
    hp = [S.hp(i) for i in range(N_COLS)]
    dmg, rate, W = eff_dmg(L), sps(speed), width(L)
    x, t, next_swing = 0.0, 0.0, 0.0
    dead_at = [None] * N_COLS
    first = 0
    t_clear = t_reach = None
    while t < limit_s:
        while first < N_COLS and hp[first] <= 0:
            first += 1
        if first >= metres and t_clear is None:
            t_clear = t
        if x >= metres and t_reach is None:
            t_reach = t
        if t_clear is not None and t_reach is not None:
            break
        lim = first + 1 + 2 - 1  # front edge of column (first+1) is `first` m; reach 2 m past it
        if x < lim:
            x = min(lim, x + E["walk_mps"] * dt)
        if t >= next_swing and first < N_COLS:
            for k in range(first, min(N_COLS, first + W)):
                if hp[k] > 0:
                    hp[k] -= dmg
                    if hp[k] <= 0:
                        dead_at[k] = t
            next_swing = t + 1.0 / rate
        t += dt
    coins = sum(S.coin(i) for i in range(metres))
    return t_clear, t_reach, coins


def max_depth_fresh(L=0):
    """Spore-limited depth of one delve at Blade L with no squad (econ_sim.delve, real code path)."""
    p = S.Player(); p.lv["blade"] = L
    t = S.delve(p)
    return p.best, t


def main():
    print("== column HP (vine_hp0 x vine_hp_growth^d), coins per column, 1-based column i")
    for i in (1, 2, 3, 5, 10, 15, 20, 25, 30):
        print(f"col {i:2d}  HP {S.hp(i - 1):9.1f}  coins {S.coin(i - 1):9.2f}  sim-s at Blade0 {S.hp(i - 1) / (eff_dmg(0) * sps() * width(0)):6.2f}")
    print()
    print("== swing damage, rate, width (speed 0 = 2.0 swings/s)")
    for L in (0, 5, 10):
        print(f"Blade {L:2d}: base dmg {E['blade_dmg0'] * E['blade_dmg_growth'] ** L:7.2f}  expected (x crit) {eff_dmg(L):7.2f}"
              f"  swings/s {sps():.2f}  cut width {width(L)}  dmg/s per column {eff_dmg(L) * sps():7.2f}")
    print()
    print("== effective metres per second at column i (econ_sim model: width x dmg x swings/s / HP)")
    for L in (0, 5, 10):
        row = [f"Blade {L:2d}:"]
        for i in (1, 10, 20, 30):
            row.append(f"col{i} {width(L) * eff_dmg(L) * sps() / S.hp(i - 1):.3f} m/s")
        print("  ".join(row))
    print()
    print("== seconds to clear first 10 m and 30 m (sim model | discrete lane model) and coins from those columns")
    for L in (0, 5, 10):
        a10, a30 = sim_clear_s(L, 10), sim_clear_s(L, 30)
        d10, r10, c10 = discrete_clear(L, 10)
        d30, r30, c30 = discrete_clear(L, 30)
        print(f"Blade {L:2d}: sim 10 m {a10:7.1f} s  30 m {a30:8.1f} s | discrete 10 m {d10:7.1f} s (x=10 at {r10:7.1f})  30 m {d30:8.1f} s (x=30 at {r30:8.1f})"
              f" | coins 10 m {c10:,.1f}  30 m {c30:,.1f}")
    print()
    print("== Spore")
    print(f"Spore cap at Lungs 0: {E['spore_base_s'] + E['spore_per_lungs_s'] * 0:.0f} s; drain at d m: (1 + d/{E['drain_div']:g}) per s")
    dpt, t = max_depth_fresh(0)
    print(f"one delve from Blade 0, no squad (econ_sim.delve): reaches {dpt} m, {t:.1f} s incl. walk home")
    print()
    print("== first affordable upgrade: cheapest card (Blade L0 =", S.cost("blade", 0), "coins); coins to afford it by columns cut in one run:")
    cum, n = 0.0, 0
    while cum < S.cost("blade", 0):
        cum += S.coin(n); n += 1
    d10, _, _ = discrete_clear(0, n)
    print(f"  {n} columns ({cum:.1f} coins) take {d10:.1f} s to clear (discrete), then walk home {n / E['walk_mps']:.2f} s to bank")
    print()
    print("== econ_sim report (seeds 1-30, 10 h) first upgrade:")
    runs = [S.sim(s, 10.0) for s in range(1, 31)]
    firsts = [r[0] for r in runs]
    print(f"  median first upgrade {statistics.median(firsts):.1f} s (p10 {sorted(firsts)[2]:.1f}, p90 {sorted(firsts)[27]:.1f})")


if __name__ == "__main__":
    main()
