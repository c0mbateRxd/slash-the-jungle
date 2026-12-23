"""Rootbound Heroes economy simulator v3. Reads src/shared/Config/Economy.json (the single source of numbers).
A greedy bot plays delve runs second by second, 60 min of play per day, with offline Dojo income between days.
Usage: python tools/econ_sim.py [seeds=20] [play_hours=10]
Self-check: python tools/econ_sim.py --test
Parity: python tools/econ_sim.py --parity"""
import json, math, os, random, statistics, sys

CFG = os.path.join(os.path.dirname(__file__), "..", "src", "shared", "Config")
E = json.load(open(os.path.join(CFG, "Economy.json"), encoding="utf-8"))
SUF = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "De"]

def fmt(x):
    if x < 1000: return f"{x:.0f}"
    e = min(int(math.log10(x) // 3), len(SUF) - 1)
    return f"{x / 10 ** (3 * e):.3g}{SUF[e]}"

def round3(x):  # store costs at 3 significant digits so shown == charged
    if x < 1000: return math.ceil(x)
    p = 10 ** (int(math.log10(x)) - 2); return math.ceil(x / p) * p

def odds(luck):
    """Luck multiplies Legendary+ weights, then all weights are normalised to sum to 1 (policy: odds sum to 100%)."""
    luck = min(luck, E["luck_cap"]); start = [o[0] for o in E["odds"]].index(E["luck_affects_from"])
    w = [o[1] * (luck if i >= start else 1) for i, o in enumerate(E["odds"])]
    s = sum(w); return [x / s for x in w]

def final_luck(rebirths=0, index_add=0.0, add=0.0, bonus=False, elixir=0.0, lucky=False, vip=False):
    """Mirror of SummonOdds.finalLuck. add = potions + server + event. Pass lucky/vip=False for restricted players."""
    S = E["summon"]; base = E["rebirth_luck"] * rebirths + index_add + add
    luck = (1 + base) * (S["bonus_mult"] if bonus else 1) + elixir
    if lucky: luck *= E["passes"]["lucky"]["luck_mult"]
    if vip: luck *= E["passes"]["vip"]["luck_mult"]
    return min(luck, E["luck_cap"])

def index_luck(unique):
    return max([a for n, a in E["summon"]["index_luck"] if unique >= n], default=0.0)

def banner_shares(luck, rarity, roster):
    """Hero shares inside the featured rarity: [center, side, side, rest each...] times that rarity's odds."""
    S = E["summon"]["banner"]; p = odds(luck)[rarity]; rest = (1 - S["center"] - 2 * S["side"]) / (roster - 3)
    return [p * S["center"], p * S["side"], p * S["side"]] + [p * rest] * (roster - 3)

def format_odds(p):
    """Percent with at least 4 significant digits after the first non-zero digit (SummonOdds.formatOdds)."""
    pct = p * 100
    return "0%" if pct <= 0 else f"{pct:.{max(0, 4 - math.floor(math.log10(pct)))}f}%"

def pv(name, key, default=1.0):
    """Value of a pass effect if the bot owns the pass (economy.json passes; CLI owned=a+b)."""
    return E["passes"][name][key] if name in E["owned"] else default

hp = lambda d: E["vine_hp0"] * E["vine_hp_growth"] ** d
coin = lambda d: E["coin0"] * E["coin_growth"] ** d * (1 + d / E["depth_bonus_div"])
drain = lambda d: (1 + d / E["drain_div"]) * E["zones"][min(int(d // 100), len(E["zones"]) - 1)]["drain_mult"]
COST = ("blade", "lungs", "speed")
cost = lambda n, l: round3(E[f"{n}_cost0"] * E[f"{n}_cost_growth"] ** l)  # read live so tuning takes effect

class Player:
    def __init__(s):
        s.lv = dict(blade=0, lungs=0, speed=0); s.rebirths = 0; s.heroes = []
        s.pity_l = s.pity_m = 0; s.scrolls = 0; s.pity_t = 0; s.offline_share = []; s.auto_share = []; s.day_active = 0.0; s.coins = s.gems = 0.0; s.zone_cleared = 0; s.best = 0; s.max_zone = 0
    def hero_bonus(s, h):  # h = [rarity, shiny, stars, trait_mult]; mods apply to that hero's bonus only
        return E["odds"][h[0]][2] * (E["shiny_mult"] if h[1] else 1) * (1 + E["awaken_per_star"] * h[2]) * h[3]
    def squad(s): return sorted(s.heroes, key=s.hero_bonus, reverse=True)[:E["squad_size"] + int(pv("extra_slot", "squad_add", 0))]
    def dps(s):
        dmg = E["blade_dmg0"] * E["blade_dmg_growth"] ** s.lv["blade"]
        dmg *= (1 + sum(s.hero_bonus(h) for h in s.squad())) * (1 + E["rebirth_add"] * s.rebirths)
        dmg *= math.prod(z["tier_mult"] for z in E["zones"][:s.zone_cleared])  # step multiplier per boss cleared this life
        dmg *= 1 + E["crit_chance"] * (E["crit_mult"] - 1)
        sps = E["swing_base"] * (1 + E["swing_per_lvl"] * min(E["speed_max"], s.lv["speed"]))
        return dmg * sps * min(E["width_max"], 1 + s.lv["blade"] // E["width_every"])
    def spore(s): return (E["spore_base_s"] + E["spore_per_lungs_s"] * s.lv["lungs"]) * pv("deep_lungs", "spore_mult")
    def coin_mult(s): return (1 + E["rebirth_add"] * s.rebirths) * pv("coins2x", "coin_mult")
    # shortcut: no bonus-roll or index luck here (about +10% / +5-15% on BaseLuck); add them if pacing needs them.
    def luck(s): return final_luck(s.rebirths, lucky="lucky" in E["owned"], vip="vip" in E["owned"])
    def dojo_per_s(s):
        idle = sorted(s.heroes, key=s.hero_bonus, reverse=True)[E["squad_size"] + int(pv("extra_slot", "squad_add", 0)):E["squad_size"] + int(pv("extra_slot", "squad_add", 0)) + E["dojo_slots"]]
        return sum(E["odds"][h[0]][3] for h in idle) * E["dojo_rate"] * coin(s.best)  # base rarity factor only

def delve(p, auto=False):
    """One run. Returns seconds used; banks coins; may kill the zone boss.
    auto=True is the Auto-Delve bot: returns (seconds, coins) and leaves p unchanged (no boss, regrowth or Gems)."""
    A = E["auto_delve"]; margin = A["safety_mult"] if auto else 1.2
    cap = E["zones"][p.zone_cleared]["depth"][1] if p.zone_cleared < len(E["zones"]) else 10 ** 9
    t, d, bag, s, cut, dps = 0.0, 0, 0.0, float(p.spore()), {}, p.dps()
    if auto: cap = min(cap, max(A["min_depth_m"], int(A["depth_frac"] * p.best)))
    while d < cap:
        need = hp(d) / dps; back = d / E["walk_mps"]
        if need > 3 or s - need * drain(d) < back * drain(d) * margin: break
        s -= need * drain(d); t += need; bag += coin(d); cut[d] = t; d += 1
    if auto: return t + d / E["walk_mps"] + 3, bag * p.coin_mult() * A["coin_mult"]
    if d >= cap:  # boss: fight budget is the Spore left after keeping the walk home
        need = E["boss_cols"] * hp(cap) / dps
        if (s - (cap / E["walk_mps"]) * drain(cap) * 1.2) / drain(cap) >= need:
            t += need; p.zone_cleared += 1
            first = p.zone_cleared > p.max_zone; p.max_zone = max(p.max_zone, p.zone_cleared)  # first-ever kill of this zone, any life
            p.gems += E["gems_boss_first"] if first else E["gems_boss_repeat"]
            if first: p.scrolls += E["trait_scrolls_per_boss_first"]
    for x in range(d - 1, -1, -1):
        if t - cut[x] > E["regrow_s"]:
            t += E["regrow_hp"] * hp(x) / dps; bag += E["regrow_coin"] * E["regrow_hp"] * coin(x)
        t += 1 / E["walk_mps"]
    p.coins += bag * p.coin_mult(); p.best = max(p.best, d)
    return t + 3

def summon(p, rng):
    p.pity_l += 1; p.pity_m += 1; r, acc = rng.random(), 0.0
    for i, pr in enumerate(odds(p.luck())):
        acc += pr
        if r < acc: break
    if p.pity_m >= E["pity_mythic"] and i < 3: i = 3
    elif p.pity_l >= E["pity_legendary"] and i < 2: i = 2
    if i >= 2: p.pity_l = 0
    if i >= 3: p.pity_m = 0
    add_hero(p, i, rng.random() < E["shiny_chance"], rng)

def add_hero(p, rarity, shiny, rng=None, idx=None):
    """Picks one roster hero of that rarity. Duplicates (same hero, same shiny) merge into
    Awakening stars (max 5); overflow converts to Gems. h = [rarity, shiny, stars, trait_mult, hero_idx]."""
    if idx is None: idx = rng.randrange(E["roster"][rarity])
    for h in p.heroes:
        if h[0] == rarity and h[1] == shiny and h[4] == idx:
            if h[2] < E["awaken_max"]: h[2] += 1
            else: p.gems += E["dupe_overflow_gems"][rarity]
            return
    p.heroes.append([rarity, shiny, 0, 1.0, idx])

def roll_traits(p, rng):
    """Spend trait scrolls on the best squad hero; keep the better trait."""
    while p.scrolls > 0 and p.heroes:
        p.scrolls -= 1; h = p.squad()[0]; r, acc = rng.random(), 0.0
        p.pity_t += 1
        for name, ch, mult in E["traits"]:
            acc += ch
            if r < acc: break
        if p.pity_t >= E["trait_pity"]: name, ch, mult = E["traits"][-1]  # forced top trait
        if name == E["traits"][-1][0]: p.pity_t = 0
        h[3] = max(h[3], mult)

def sim(seed=1, hours=10.0):
    rng = random.Random(seed); p = Player(); T = 0.0; marks = {}; first = None; banked_once = False
    day_len = E["play_min_per_day"] * 60; next_day = 0.0
    def mark(k):
        marks.setdefault(k, T / 60)
    while T < hours * 3600:
        if T >= next_day:  # new play day: daily gems + offline Dojo income (8 h cap)
            if next_day > 0:
                off = min(p.dojo_per_s() * E["offline_cap_h"] * 3600, E["dojo_cap_last_session"] * p.day_active); p.coins += off  # Dojo pays at most half of the last session that banked anything (every sim day banks)
                p.offline_share.append(off / max(1.0, p.day_active))
            p.day_active = 0.0
            day1 = next_day == 0  # session 1: no login card until the first bank (GDD 06), so the streak starts on play day 2
            if not day1: p.gems += E["login"]["day_gems"] + pv("vip", "daily_gems", 0)
            next_day += day_len
            if int(next_day // day_len) == 8: add_hero(p, 2, False, idx=0)  # login day 7 (play day 8): Hayate (roster index 0)
            for _ in range(1 if day1 else int(E["free_summons_per_day_assumed"])): summon(p, rng)  # free summon every 4 h; day 1 only the FTUE one, then assume 2 claimed/day
        if T >= E["ftue_epic_s"] and "ftue_epic" not in marks:
            add_hero(p, 1, False, idx=0); mark("ftue_epic")  # scripted Epic at 45 s: always Ryo (ftue_epic_id), roster index 0
        a = delve(p, auto=True) if p.max_zone >= 1 and p.best > 0 else None  # unlocked by the zone 1 boss
        c0 = p.coins; dt = delve(p)
        if a and p.coins > c0: p.auto_share.append((a[1] / a[0]) / ((p.coins - c0) / dt))
        T += dt; p.day_active += p.coins - c0; p.gems += E["gems_per_min"] * pv("vip", "gem_mult") * dt / 60
        if not banked_once: p.gems += E["gems_first_bank"]; banked_once = True
        while p.gems >= E["summon_cost"]: p.gems -= E["summon_cost"]; summon(p, rng)
        roll_traits(p, rng)
        while True:
            opts = [(cost(n, p.lv[n]), n) for n in COST if not (n == "speed" and p.lv[n] >= E["speed_max"])]
            c, n = min(opts)
            if c > p.coins: break
            p.coins -= c; p.lv[n] += 1; first = first or T
        if p.zone_cleared >= 1: mark(f"boss1_r{p.rebirths}")
        if p.zone_cleared >= 2: mark(f"boss2_r{p.rebirths}")
        rb = round3(E["rebirth_cost0"] * E["rebirth_cost_growth"] ** p.rebirths)
        if p.zone_cleared >= 2 and p.coins >= rb:
            p.rebirths += 1; mark(f"rebirth{p.rebirths}")
            p.coins = 0.0; p.lv = dict(blade=0, lungs=0, speed=0); p.zone_cleared = 0; p.best = 0
        for m in (1e3, 1e6, 1e9, 1e12, 1e15):
            if p.coins >= m: mark(f"hold {fmt(m)}")
    return first, marks, p

def report(seeds=20, hours=10.0):
    keys = ["hold 1K", "hold 1M", "boss1_r0", "hold 1B", "boss2_r0", "rebirth1", "rebirth2", "hold 1T", "rebirth3", "rebirth5", "hold 1Qa"]
    runs = [sim(s, hours) for s in range(1, seeds + 1)]
    print(f"first upgrade (s): median {statistics.median(r[0] for r in runs):.0f}")
    for k in keys:
        v = sorted(r[1].get(k, float("inf")) for r in runs)
        q = lambda f: v[min(len(v) - 1, int(f * len(v)))]
        f = lambda x: "  never" if x == float("inf") else f"{x:7.1f}"
        print(f"{k:10} p10 {f(q(0.1))}  median {f(q(0.5))}  p90 {f(q(0.9))} min   (reached by {sum(x != float('inf') for x in v)}/{len(v)})")
    sh = [x for r in runs for x in r[2].offline_share]
    print(f"offline Dojo income / previous day's active income: median {statistics.median(sh):.2f}, p90 {sorted(sh)[int(0.9*len(sh))]:.2f}")
    au = sorted(x for r in runs for x in r[2].auto_share)
    if au: print(f"Auto-Delve income / active income, per second: median {statistics.median(au):.2f}, p90 {au[int(0.9*len(au))]:.2f}")
    print(f"unique heroes owned (median): {statistics.median(len(r[2].heroes) for r in runs)}")
    print(f"squad bonus sum (median): {statistics.median(sum(r[2].hero_bonus(h) for h in r[2].squad()) for r in runs):.2f}")

# Mirrors of Formulas.luau (docs/gdd/math-spec.md). Constants live in Economy.json "math"; read live like everything else.
def pet_stat(arch, rarity, stars=0, shiny=False):  # rarity = tier index 1..5; one value per bucket the archetype feeds
    row = E["math"]["pet_archetypes"][arch]; scale = E["math"]["pet_scale_" + row["scale"]]
    mult = scale[rarity - 1] * (1 + E["math"]["pet_star_add"] * stars) * (E["math"]["pet_shiny_mult"] if shiny else 1)
    return {b: v * mult for b, v in row["base"].items()}

def pet_stack(raw, T):  # linear to T, then a log tail with 1/3 of the slope growth; continuous at T
    return raw if raw <= T else (3 * T + T * math.log((3 * raw - 2 * T) / T)) / 3

def pet_buffs(pets):  # pets = [(archetype, rarity, stars, shiny)]
    M = E["math"]; raw = dict.fromkeys(M["pet_stack_T"], 0.0)
    for pet in pets:
        for b, v in pet_stat(*pet).items(): raw[b] += v
    out = {b: pet_stack(s, M["pet_stack_T"][b]) for b, s in raw.items()}
    out["hazardResist"] = min(out["hazardResist"], M["hazard_resist_max"]); out["bossMult"] += 1
    return out

def armor_mult(armor, pen=0): return E["math"]["armor_K"] / (E["math"]["armor_K"] + max(0, armor - pen))
def crit_mult(tier): return 1 + tier * (E["crit_mult"] - 1)

_prd = {}
def prd_c(f):  # PRD constant C: hit chance min(1, n*C) on the n-th swing since the last hit gives a long-run rate f
    if f <= 0: return 0.0
    if f >= 1: return 1.0
    if f in _prd: return _prd[f]
    def rate(c):
        by = sn = 0.0
        for n in range(1, math.ceil(1 / c) + 1):
            on = min(1, n * c) * (1 - by); by += on; sn += n * on
        return 1 / sn
    lo, hi = 0.0, f
    for _ in range(int(E["math"]["prd_iterations"])):
        mid = (lo + hi) / 2
        if rate(mid) < f: lo = mid
        else: hi = mid
    _prd[f] = (lo + hi) / 2; return _prd[f]

def multi_strike(f_raw, f_cap, roll):  # (swings per second, hits per swing); 0 hits = no extra, one plain hit
    if f_raw <= f_cap: return f_raw, 0
    m = f_raw / f_cap; base = math.floor(m)
    return f_cap, base + (1 if roll < m - base else 0)

def return_spore_cost(depth, drain_mult=None, speed=None):  # Spore to walk back out from `depth` m
    speed = speed or E["math"]["retreat_speed"]
    return sum((1 + i / E["drain_div"]) * (drain_mult if drain_mult is not None else E["zones"][min(i // 100, len(E["zones"]) - 1)]["drain_mult"]) / speed
               for i in range(1, math.ceil(depth) + 1))

def combo_mult(k): return 1 + E["math"]["combo_max"] * (k / (k + E["math"]["combo_half"]))

def hazard_loss(flat, pct_cap, spore_cap, resists):
    loss = flat + pct_cap * spore_cap
    for r in resists: loss *= 1 - min(max(r, 0), E["math"]["hazard_resist_max"])
    return loss

def soft_cap(x, threshold, exp): return x if x <= threshold else threshold * (x / threshold) ** exp
def expected_pulls(p, pity): return (1 - (1 - p) ** pity) / p
def coupon_collector(m): return m * sum(1 / k for k in range(1, m + 1))

def diagnostics():
    """Prints and returns the headline numbers of the math core (guardrails checked in _test)."""
    M = E["math"]; out = {}
    two_ss = pet_buffs([("ferocity", 5, 0, False)] * 2)["dmg"]; raw = 2 * pet_stat("ferocity", 5)["dmg"]
    out["pets: 2 SS ferocity dmg (raw -> stacked)"] = (raw, two_ss)
    rng = random.Random(M["sample_seed"]); means = {}
    for c in (0.25, 1.4):  # overcrit through PRD: mean multiplier must equal 1 + c (M - 1)
        f = c - math.floor(c); n = 1; tot = 0.0
        for _ in range(int(M["sample_swings"])):
            hit = rng.random() < min(1, n * prd_c(f)); n = 1 if hit else n + 1
            tot += crit_mult(math.floor(c) + (1 if hit else 0))
        means[c] = (tot / M["sample_swings"], 1 + c * (E["crit_mult"] - 1))
    out["overcrit mean (sim, want)"] = means
    out["multi-strike expected hits at 6.5 swings/s over cap 2"] = (lambda lo, hi, fr: lo + fr * (hi - lo))(multi_strike(6.5, 2, 1)[1], multi_strike(6.5, 2, 0)[1], 6.5 / 2 - 3)
    out["return trip Spore from 100 m / 300 m"] = (return_spore_cost(100), return_spore_cost(300))
    out["soft cap elasticity above threshold (d ln y / d ln x)"] = (lambda e: (math.log(soft_cap(2 * 1.01, 1, e)) - math.log(soft_cap(2, 1, e))) / math.log(1.01))(0.5)
    out["coupon collector: summons to see all 6 heroes of a rarity"] = coupon_collector(6)
    for k, v in out.items(): print(f"{k}: {v}")
    return out

def zone_at(i):  # 1-based column index, as Formulas.zoneAt
    return min(max(math.ceil(max(i, 1) / 100), 1), len(E["zones"]))

def boss_dps(blade, speed):  # sim side of the boss fight: no squad, pets, combo or Slams
    p = Player(); p.lv.update(blade=blade, speed=speed); return p.dps()

def _parity():
    out = {
        "bossDps": [{"blade": b, "speed": s, "output": boss_dps(b, s)} for b, s in ((33, 18), (47, 20))],
        "hp": [{"d": d, "output": hp(d)} for d in (0, 1, 10, 99, 199)],
        "coin": [{"d": d, "output": coin(d)} for d in (0, 1, 10, 99, 199)],
        "cost": [{"card": n, "level": l, "output": cost(n, l)} for n, l in (("blade", 0), ("blade", 20), ("lungs", 0), ("lungs", 10), ("speed", 19))],
        "odds": [{"luck": l, "output": odds(l)} for l in (1, 2, 5, 10, 50)],
        "finalLuck": [{"args": a, "output": final_luck(**a)} for a in (
            {"rebirths": 0}, {"rebirths": 4, "index_add": 0.1, "add": 0.5}, {"bonus": True},
            {"bonus": True, "elixir": 4.0}, {"elixir": 4.0, "lucky": True, "vip": True}, {"add": 50})],
        "bannerShares": [{"luck": l, "rarity": r, "roster": E["roster"][r], "output": banner_shares(l, r, E["roster"][r])} for l, r in ((1, 2), (5, 3), (25, 4))],
        "formatOdds": [{"input": x, "output": format_odds(x)} for x in (0, 0.0001, 0.5, 0.0003333, 1)],
        "round3": [{"input": x, "output": round3(x)} for x in (0, 999, 1000, 123456, 123456789012345)],
        "zoneAt": [{"index": i, "output": zone_at(i)} for i in (100, 101, 102)],
        "petStack": [{"raw": r, "T": T, "output": pet_stack(r, T)} for r, T in ((0.5, 1.0), (1.0, 1.0), (2.0, 1.0), (4.0, 1.0), (90, 30))],
        "comboMult": [{"k": k, "output": combo_mult(k)} for k in (0, 1, 25, 100)],
        "hazardLoss": [{"args": a, "output": hazard_loss(*a)} for a in ((4, 0, 100, [0.5]), (4, 0.1, 100, [0.99, 0.99]), (1, 0, 50, [5]))],
        "returnSporeCost": [{"depth": d, "output": return_spore_cost(d)} for d in (1, 100, 101, 350)],
        "prdC": [{"f": f, "output": prd_c(f)} for f in (0.05, 0.25, 0.4)],
    }
    with open(os.path.join(CFG, "Parity.json"), "w", encoding="utf-8") as f:
        json.dump(out, f, indent=1)
    print("wrote src/shared/Config/Parity.json")

def _test():
    for luck in (1, 5, 10, 50):
        o = odds(luck); assert abs(sum(o) - 1) < 1e-12 and min(o) > 0, (luck, o)
    assert final_luck(bonus=True, elixir=4.0) == 6.0 and final_luck(elixir=4.0, lucky=True) == 10.0 and final_luck(add=50) == E["luck_cap"]
    assert index_luck(9) == 0 and index_luck(10) == 0.05 and index_luck(30) == 0.15
    for l, r in ((1, 2), (5, 3), (25, 4)):
        assert abs(sum(banner_shares(l, r, E["roster"][r])) - odds(l)[r]) < 1e-12
    assert format_odds(0.0001) == "0.010000%" and format_odds(0.5) == "50.000%"
    assert round3(123456) == 124000 and round3(999) == 999 and cost("blade", 0) == 90
    assert zone_at(100) == 1 and zone_at(101) == 2 and zone_at(102) == 2
    assert fmt(1.5e12) == "1.5T"
    au = [x for s in range(1, 6) for x in sim(s, 3.0)[2].auto_share]  # guardrail 7: risk-free income at most half of active
    assert au and statistics.median(au) <= E["dojo_cap_last_session"], statistics.median(au) if au else "no Auto runs"
    for T in (1.0, 30.0):  # pet stacking: continuous at T, compressed after
        assert abs(pet_stack(T + 1e-9, T) - T) < 1e-8 and pet_stack(2 * T, T) < 2 * T
    assert pet_buffs([])["bossMult"] == 1 and pet_buffs([("endurance", 5, 5, True)] * 40)["hazardResist"] <= E["math"]["hazard_resist_max"]
    d = diagnostics()
    for c, (got, want) in d["overcrit mean (sim, want)"].items(): assert abs(got / want - 1) < 0.01, (c, got, want)
    assert abs(d["multi-strike expected hits at 6.5 swings/s over cap 2"] - 6.5 / 2) < 1e-9
    r = [return_spore_cost(x) for x in range(1, 501)]; assert all(b > a for a, b in zip(r, r[1:]))
    assert hazard_loss(1, 0.1, 100, [0.99] * 3) > 0 and armor_mult(1e9) > 0 and combo_mult(0) == 1 and abs(d["soft cap elasticity above threshold (d ln y / d ln x)"] - 0.5) < 0.01
    raw, stacked = d["pets: 2 SS ferocity dmg (raw -> stacked)"]; assert stacked < raw  # stacking compresses once past T
    assert abs(coupon_collector(6) - 14.7) < 1e-9
    print("self-test ok; odds at luck 10:", [f"{x:.4%}" for x in odds(10)])

if __name__ == "__main__":
    for arg in [a for a in sys.argv[1:] if "=" in a]:  # overrides: key=number, or owned=vip+coins2x
        k, v = arg.split("=", 1); assert k in E, k
        E[k] = v.split("+") if k == "owned" else float(v); sys.argv.remove(arg)
    if "--parity" in sys.argv: _parity()
    elif "--test" in sys.argv: _test()
    else: report(int(sys.argv[1]) if len(sys.argv) > 1 else 20, float(sys.argv[2]) if len(sys.argv) > 2 else 10.0)
