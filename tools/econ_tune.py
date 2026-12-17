import random, math, econ_sim as E
# targets in minutes (our pacing goals)
TGT = {"hold 1K": 1.5, "hold 1M": 10, "boss1_r0": 15, "hold 1B": 45, "boss2_r0": 100, "rebirth1": 180, "rebirth2": 260, "rebirth3": 380, "hold 1T": 300}
SPACE = dict(HP_G=(1.08, 1.16), COIN_G=(1.08, 1.17), BLADE_DMG_G=(1.10, 1.25), BLADE_COST_G=(1.15, 1.35),
             LUNG_COST_G=(1.15, 1.35), LUNG_S=(3, 8), RB_COST_G=(3.0, 12.0), RB_COST0=(2e8, 5e10), REBIRTH_ADD=(0.3, 1.0))
def score(marks, first):
    s = 0 if first and first <= 30 else 4
    for k, t in TGT.items():
        m = marks.get(k, (600, ""))[0]
        s += math.log(m / t) ** 2
    return s
base = dict(E.C); rng = random.Random(7); best = (1e9, None)
for i in range(400):
    cand = {k: (rng.uniform(*v) if isinstance(v[0], float) else rng.randint(*v)) for k, v in SPACE.items()}
    if best[1] and i > 150:  # local refine around best
        cand = {k: (min(max(best[1][k] * rng.uniform(0.97, 1.03), SPACE[k][0]), SPACE[k][1]) if isinstance(SPACE[k][0], float) else best[1][k]) for k in SPACE}
    E.C.update(base); E.C.update(cand)
    try: first, marks = E.sim(8, 1, quiet=True)
    except Exception: continue
    sc = score(marks, first)
    if sc < best[0]: best = (sc, cand)
print("score", round(best[0], 3)); print({k: round(v, 4) for k, v in best[1].items()})
E.C.update(base); E.C.update(best[1])
for seed in (1, 2, 3): print("--- seed", seed); E.sim(10, seed)
