"""Rootbound economy sim v2: big numbers, hero summons, rebirth.
A greedy bot plays delve runs; prints milestone times + coin magnitudes.
python econ_sim2.py [hours] [seed]"""
import math, random, sys

SUF = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "De"]
def fmt(x):
    if x < 1000: return f"{x:.0f}"
    e = min(int(math.log10(x) // 3), len(SUF) - 1)
    return f"{x / 10 ** (3 * e):.3g}{SUF[e]}"
def round3(x):  # costs stored at 3 significant digits -> shown number == charged number
    if x < 1000: return math.ceil(x)
    p = 10 ** (int(math.log10(x)) - 2); return math.ceil(x / p) * p

C = dict(  # all tunables -> Config/Economy.luau
    WALK=8.0, HP0=6.0, HP_G=1.10, COIN0=1.5, COIN_G=1.095, DEPTH_BONUS=25.0,
    REGROW_S=20.0, REGROW_HP=0.25, REGROW_COIN=2.0, DRAIN_DIV=40.0,
    BLADE_DMG_G=1.13, BLADE_COST0=12, BLADE_COST_G=1.21,
    LUNG_COST0=20, LUNG_COST_G=1.23, LUNG_S=4,
    SPEED_COST0=50, SPEED_COST_G=1.35, SPEED_MAX=20,
    ZONE_LEN=100, BOSS_COLS=80,
    REBIRTH_DEPTH=200, REBIRTH_ADD=0.5, RB_COST0=1e9, RB_COST_G=6.0,  # Treasure-Hunt style: +0.5x per rebirth, cost x6 each
    GEMS_PER_MIN=4, GEMS_BOSS=150, PULL=50, DAILY_GEMS=300,     # gems
)
ODDS = [("Rare", 0.7445, 0.10), ("Epic", 0.20, 0.30), ("Legendary", 0.05, 0.80),
        ("Mythic", 0.005, 2.0), ("Secret", 0.0005, 6.0)]   # name, chance, dmg bonus
PITY_LEG, PITY_MYTH = 50, 400

class P:
    def __init__(s): s.blade = s.lungs = s.speed = 0; s.rebirths = 0; s.heroes = []; s.pulls_since_leg = s.pulls_since_myth = 0
    def hero_mult(s): return 1 + sum(sorted(s.heroes, reverse=True)[:3])
    def dmg(s): return 2 * C["BLADE_DMG_G"] ** s.blade * s.hero_mult() * (1 + C["REBIRTH_ADD"] * s.rebirths)
    def width(s): return min(6, 1 + s.blade // 5)
    def spore(s): return 25 + C["LUNG_S"] * s.lungs
    def sps(s): return 2 * (1 + 0.05 * min(C["SPEED_MAX"], s.speed))
    def coin_mult(s): return (1 + C["REBIRTH_ADD"] * s.rebirths)

def hp(d): return C["HP0"] * C["HP_G"] ** d
def coin(d): return C["COIN0"] * C["COIN_G"] ** d * (1 + d / C["DEPTH_BONUS"])
def drain(d): return 1 + d / C["DRAIN_DIV"]
COST = {"blade": ("BLADE_COST0", "BLADE_COST_G"), "lungs": ("LUNG_COST0", "LUNG_COST_G"), "speed": ("SPEED_COST0", "SPEED_COST_G")}
def cost(n, l): b, g = COST[n]; return round3(C[b] * C[g] ** l)

def run(p, cap):
    t, d, bag, s, cut = 0.0, 0, 0.0, p.spore(), {}
    dps = p.dmg() * p.sps() * p.width()
    while d < cap:
        need = hp(d) / dps
        back = d / C["WALK"]
        if need > 3 or s - need * drain(d) < back * drain(d) * 1.2: break
        s -= need * drain(d); t += need; bag += coin(d); cut[d] = t; d += 1
    for x in range(d - 1, -1, -1):
        if t - cut[x] > C["REGROW_S"]:
            t += C["REGROW_HP"] * hp(x) / dps; bag += C["REGROW_COIN"] * C["REGROW_HP"] * coin(x)
        t += 1 / C["WALK"]
    return t + 3, bag * p.coin_mult(), d

def pull(p, rng):
    p.pulls_since_leg += 1; p.pulls_since_myth += 1
    r, acc = rng.random(), 0
    for name, ch, b in ODDS:
        acc += ch
        if r < acc: break
    if p.pulls_since_myth >= PITY_MYTH and b < 2.0: name, b = "Mythic", 2.0
    elif p.pulls_since_leg >= PITY_LEG and b < 0.8: name, b = "Legendary", 0.8
    if b >= 0.8: p.pulls_since_leg = 0
    if b >= 2.0: p.pulls_since_myth = 0
    p.heroes.append(b)

def sim(hours=6, seed=1, quiet=False):
    rng = random.Random(seed); p = P(); coins = gems = 0.0; T = 0.0
    best = 0; marks = {}; first = None; bosses_this_life = 0
    while T < hours * 3600:
        cap = min(bosses_this_life + 1, 2) * C["ZONE_LEN"] + (10**9 if bosses_this_life >= 2 else 0)   # can't pass a zone until its boss dies
        dt, g, d = run(p, cap); T += dt; coins += g; gems += C["GEMS_PER_MIN"] * dt / 60
        best = max(best, d)
        if d >= cap and p.dmg() * p.sps() * p.width() * 45 >= C["BOSS_COLS"] * hp(cap):
            bosses_this_life += 1; gems += C["GEMS_BOSS"] if p.rebirths == 0 else 25
            k = f"boss{bosses_this_life}_r{p.rebirths}"; marks.setdefault(k, (T / 60, fmt(coins)))
        if int((T - dt) // 86400) != int(T // 86400) or T == dt: gems += C["DAILY_GEMS"]
        while gems >= C["PULL"]: gems -= C["PULL"]; pull(p, rng)
        while True:
            opts = [(cost(n, getattr(p, n)), n) for n in COST if not (n == "speed" and p.speed >= C["SPEED_MAX"])]
            c, n = min(opts)
            if c > coins: break
            coins -= c; setattr(p, n, getattr(p, n) + 1); first = first or T
        rbc = C["RB_COST0"] * C["RB_COST_G"] ** p.rebirths
        if bosses_this_life >= 2 and coins >= rbc:   # rebirth: reset coins/upgrades/zones, keep heroes
            p.rebirths += 1; marks[f"rebirth{p.rebirths}"] = (T / 60, fmt(coins))
            coins = 0; p.blade = p.lungs = p.speed = 0; bosses_this_life = 0; best = 0
        for m in (1e3, 1e6, 1e9, 1e12, 1e15):
            if coins >= m: marks.setdefault(f"hold {fmt(m)}", (T / 60, ""))
    if not quiet:
        print(f"first upgrade {first:.0f}s; heroes pulled {len(p.heroes)}, best3 mult x{p.hero_mult():.2f}")
        for k, (m, c) in sorted(marks.items(), key=lambda kv: kv[1][0]): print(f"  {k:14} {m:7.1f} min {c}")
    return first, marks

if __name__ == "__main__":
    sim(float(sys.argv[1]) if len(sys.argv) > 1 else 6, int(sys.argv[2]) if len(sys.argv) > 2 else 1)
