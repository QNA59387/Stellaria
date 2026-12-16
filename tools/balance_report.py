#!/usr/bin/env python3
"""Balance report from tests/balance_matrix.gd runs (2026-12-15).

Reads the runs/*.json files that tests/balance_matrix.gd wrote and prints a Markdown report:
  1. power ratio per ship and difficulty (same formula as the matrix, P7-03),
  2. normal / hard detail (survival, final boss reach / kill, boss kill times, DPS, damage taken, score),
  3. start upgrades 1..5 against the plain ship (when --su points at a run with su=1..5),
  4. card dependence: the value card policy against the random one (when --random points at a policy=random run),
     the cards each ship takes most, and how much survival varies between seeds.

python3 tools/balance_report.py --base validation/balance/<base> [--su validation/balance/<su>] \
    [--random validation/balance/<random>] [--out docs/ai/BALANCE_REPORT_x.md] [--json out.json]
Only the Python standard library is used.
"""
import argparse
import glob
import json
import os
import re
import statistics
from collections import Counter, defaultdict

DIFFS = ["easy", "normal", "hard", "nightmare", "impossible"]
DIFF_KO = {"easy": "쉬움", "normal": "보통", "hard": "어려움", "nightmare": "악몽", "impossible": "불가능"}
GEM = {"spectre", "phantom", "graviton", "chronos"}
WEIGHTS = {"survival": 0.35, "dps": 0.30, "final": 0.20, "score": 0.15}
FINAL_SMOOTH = 0.1
# Shop tier of each ship (scripts/ui shop data as of 2026-12-15): used only to group the table.
TIER = {
    "orion": "기본", "flare": "1500C", "splitter": "1500C", "titan": "1500C", "swift": "1500C", "piercer": "1500C",
    "swarm": "1500C", "lumen": "1500C", "mirror": "3000C", "virus": "3000C", "colossus": "3000C", "seraphim": "3000C",
    "venom": "3000C", "flasker": "3000C", "bastion": "10000C", "phantom": "보석", "graviton": "보석", "spectre": "보석",
    "chronos": "보석", "reaper": "업적", "oracle": "업적", "valkyrie": "업적", "eclipse": "업적", "nova_core": "그리드",
}
ORDER = list(TIER.keys())


def load_runs(folder):
    runs = []
    for path in sorted(glob.glob(os.path.join(folder, "runs", "*.json"))):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        if isinstance(data, list):
            runs.extend(data)
    return runs


def names(repo):
    out = {}
    for rel in ("scripts/core/ships.gd", "scripts/core/start_upgrades.gd"):
        path = os.path.join(repo, rel)
        if not os.path.exists(path):
            continue
        text = open(path, encoding="utf-8").read()
        for m in re.finditer(r'\{"id": "([a-z0-9_]+)", "name": "([^"]+)"', text):
            out.setdefault(m.group(1), m.group(2))
    return out


def tiers(repo):
    """Shop tier per ship from scripts/meta/economy.gd SHIP_UNLOCK (falls back to TIER)."""
    path = os.path.join(repo, "scripts/meta/economy.gd")
    out = dict(TIER)
    if os.path.exists(path):
        kind_ko = {"default": "기본", "gem": "보석", "ach": "업적", "grid": "그리드"}
        for m in re.finditer(r'"([a-z0-9_]+)": \{"kind": "([a-z]+)", "coins": (\d+)', open(path, encoding="utf-8").read()):
            out[m.group(1)] = "%sC" % m.group(3) if m.group(2) == "coin" else kind_ko.get(m.group(2), m.group(2))
    return out


def mean(values):
    values = list(values)
    return sum(values) / len(values) if values else 0.0


def cell(runs):
    n = len(runs)
    finals = [r["final_time"] for r in runs if r.get("final_killed")]
    mids = [r["mid_time"] for r in runs if r.get("mid_killed")]
    times = [r["time"] for r in runs]
    return {
        "runs": n,
        "survival": mean(times),
        "survival_sd": statistics.pstdev(times) if n > 1 else 0.0,
        "final_reach": mean(1.0 if r.get("final_reached") else 0.0 for r in runs),
        "final_kill": mean(1.0 if r.get("final_killed") else 0.0 for r in runs),
        "mid_kill": mean(1.0 if r.get("mid_killed") else 0.0 for r in runs),
        "final_time": mean(finals) if finals else None,
        "mid_time": mean(mids) if mids else None,
        "dps": mean(r["dps"] for r in runs),
        "score": mean(r["score"] for r in runs),
        "damage_taken": mean(r["damage_taken"] for r in runs),
        "taken_per_min": mean(60.0 * r["damage_taken"] / max(1.0, r["time"]) for r in runs),
        "alive": mean(1.0 if r.get("alive") else 0.0 for r in runs),
        "level": mean(r["level"] for r in runs),
        "mech": mean(r.get("mech", 0) for r in runs),
    }


def group(runs, slot=None):
    out = defaultdict(list)
    for r in runs:
        if slot is not None and int(r.get("slot", 0)) != slot:
            continue
        out[(r["ship"], r["difficulty"])].append(r)
    return {k: cell(v) for k, v in out.items()}


def means_by_diff(cells):
    """Reference means per difficulty over the non-gem ships (the matrix formula)."""
    ref = {}
    for d in DIFFS:
        row = [c for (s, dd), c in cells.items() if dd == d and s not in GEM] or [c for (s, dd), c in cells.items() if dd == d]
        if not row:
            continue
        ref[d] = {k: mean(c[k] for c in row) for k in ("survival", "dps", "final_kill", "score")}
    return ref


def power(c, m):
    return (WEIGHTS["survival"] * c["survival"] / max(0.001, m["survival"])
            + WEIGHTS["dps"] * c["dps"] / max(0.001, m["dps"])
            + WEIGHTS["final"] * (c["final_kill"] + FINAL_SMOOTH) / (m["final_kill"] + FINAL_SMOOTH)
            + WEIGHTS["score"] * c["score"] / max(0.001, m["score"]))


def verdict(ship, p):
    lo, hi = (1.05, 1.10) if ship in GEM else (0.95, 1.05)
    if p > hi + 0.15:
        return "강함"
    if p > hi:
        return "약간 강함"
    if p < lo - 0.15:
        return "약함"
    if p < lo:
        return "약간 약함"
    return "적정"


def fmt(v, spec="{:.0f}", none="-"):
    return none if v is None else spec.format(v)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True)
    ap.add_argument("--su")
    ap.add_argument("--random")
    ap.add_argument("--whatif", action="append", default=[],
                    help="a matrix run with tweak=...; its tweak line is read from summary.json (repeat for more rounds)")
    ap.add_argument("--package", default="",
                    help="ship=round,... (round = 1-based --whatif index): every ship's power with those trials applied together "
                         "and the reference means recomputed (stronger ships coming down lowers the average the others are compared with)")
    ap.add_argument("--repo", default=".")
    ap.add_argument("--out")
    ap.add_argument("--json")
    args = ap.parse_args()

    nm = names(args.repo)
    TIER.update(tiers(args.repo))
    label = lambda s: "%s (%s)" % (nm.get(s, s), s)
    base_runs = [r for r in load_runs(args.base) if int(r.get("slot", 0)) == 0]
    cells = group(base_runs)
    ref = means_by_diff(cells)
    diffs = [d for d in DIFFS if d in ref]
    ships = [s for s in ORDER if any((s, d) in cells for d in diffs)] + sorted({s for s, _ in cells} - set(ORDER))
    pw = {}
    for (s, d), c in cells.items():
        c["power"] = power(c, ref[d])
        pw.setdefault(s, {})[d] = c["power"]
    # The verdict uses easy / normal / hard: on nightmare and impossible the bot dies in the first 20-40 s (no meta, no human
    # dodging), so those columns are shown but are mostly noise.
    main_diffs = [d for d in ("easy", "normal", "hard") if d in diffs] or diffs
    mean_pw = {s: mean(pw[s][d] for d in main_diffs if d in pw[s]) for s in pw}
    all_pw = {s: mean(pw[s].values()) for s in pw}
    rank = sorted(mean_pw, key=lambda s: -mean_pw[s])
    seeds = sorted({r.get("seed") for r in base_runs})
    seconds = max((r["time"] for r in base_runs), default=0)

    L = []
    L.append("## 1. 기체별 전투력 비율 (난이도별)")
    L.append("")
    L.append("전투력 = 0.35×생존/평균 + 0.30×DPS/평균 + 0.20×최종 보스 처치율/평균 + 0.15×점수/평균 (평균은 보석 기체를 뺀 기체들). "
             "목표: 보석 기체 1.05~1.10, 나머지 0.95~1.05. 런 %d판(시드 %s), 판당 최대 %.0f초." % (len(base_runs), ",".join(str(x) for x in seeds), seconds))
    L.append("")
    L.append("판정과 순위는 쉬움·보통·어려움 평균으로 냅니다. 악몽·불가능에서는 자동 조종이 20~40초 만에 떨어져(메타 강화 없음) 차이가 대부분 잡음입니다.")
    L.append("")
    L.append("| 순위 | 기체 | 구분 | " + " | ".join(DIFF_KO[d] for d in diffs) + " | 평균(쉬움~어려움) | 5난이도 평균 | 판정 |")
    L.append("|---|---|---|" + "---|" * len(diffs) + "---|---|---|")
    for i, s in enumerate(rank, 1):
        L.append("| %d | %s | %s | %s | **%.2f** | %.2f | %s |" % (i, label(s), TIER.get(s, "?"),
                 " | ".join(fmt(pw[s].get(d), "{:.2f}") for d in diffs), mean_pw[s], all_pw[s], verdict(s, mean_pw[s])))
    L.append("")
    L.append("난이도별 평균 (전 기체): " + ", ".join(
        "%s 생존 %.0f초·최종 처치 %.0f%%" % (DIFF_KO[d], mean(c["survival"] for (s, dd), c in cells.items() if dd == d),
                                     100 * mean(c["final_kill"] for (s, dd), c in cells.items() if dd == d)) for d in diffs))
    L.append("")

    for d in [x for x in ("normal", "hard") if x in diffs]:
        L.append("## 2-%s. %s 상세" % ("1" if d == "normal" else "2", DIFF_KO[d]))
        L.append("")
        L.append("| 기체 | 생존(초) | 생존 편차 | 중간 보스 처치 | 중간 처치 시간 | 최종 도달 | 최종 처치 | 최종 처치 시간 | DPS | 분당 받은 피해 | 점수 | 전투력 |")
        L.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
        for s in sorted([s for s in ships if (s, d) in cells], key=lambda s: -cells[(s, d)]["power"]):
            c = cells[(s, d)]
            L.append("| %s | %.0f | ±%.0f | %.0f%% | %s | %.0f%% | %.0f%% | %s | %.0f | %.0f | %.0f | %.2f |" % (
                label(s), c["survival"], c["survival_sd"], 100 * c["mid_kill"], fmt(c["mid_time"], "{:.0f}초"),
                100 * c["final_reach"], 100 * c["final_kill"], fmt(c["final_time"], "{:.0f}초"), c["dps"], c["taken_per_min"], c["score"], c["power"]))
        L.append("")

    report = {"power": mean_pw, "power_all": all_pw, "power_by_difficulty": pw, "cells": {"%s|%s" % k: v for k, v in cells.items()}}

    if args.su:
        su_runs = load_runs(args.su)
        su_cells = defaultdict(list)
        for r in su_runs:
            su_cells[(r["ship"], r["difficulty"], int(r.get("slot", 0)), r.get("start_upgrade", ""))].append(r)
        su_diffs = sorted({k[1] for k in su_cells}, key=DIFFS.index)
        report["start_upgrades"] = {}
        for d in su_diffs:
            seeds_su = sorted({r.get("seed") for r in su_runs if r["difficulty"] == d})
            L.append("## 3. 시작 강화 1~5번 효과 (%s, 시드 %s)" % (DIFF_KO[d], ",".join(str(x) for x in seeds_su)))
            L.append("")
            L.append("같은 시드의 강화 없는 기체(0번) 대비 전투력 변화. 강화 없는 기체도 같은 시드만 골라 비교합니다. "
                     "4번은 기체 Lv.10, 5번은 Lv.20에 열립니다.")
            L.append("")
            L.append("| 기체 | 0번 전투력 | 1번 | 2번 | 3번 | 4번 (Lv10) | 5번 (Lv20) | 가장 센 강화 |")
            L.append("|---|---|---|---|---|---|---|---|")
            for s in ships:
                plain = [r for r in base_runs if r["ship"] == s and r["difficulty"] == d and r.get("seed") in seeds_su]
                if not plain or d not in ref:
                    continue
                p0 = power(cell(plain), ref[d])
                row = []
                best = None
                for slot in range(1, 6):
                    key = [k for k in su_cells if k[0] == s and k[1] == d and k[2] == slot]
                    if not key:
                        row.append("-")
                        continue
                    c = cell(su_cells[key[0]])
                    p = power(c, ref[d])
                    delta = (p / p0 - 1.0) * 100 if p0 > 0 else 0.0
                    row.append("%+.0f%%" % delta)
                    report["start_upgrades"]["%s|%s|%d" % (s, d, slot)] = {"id": key[0][3], "power": p, "delta_pct": delta,
                                                                          "survival": c["survival"], "dps": c["dps"], "final_kill": c["final_kill"]}
                    if best is None or delta > best[1]:
                        best = (key[0][3], delta)
                L.append("| %s | %.2f | %s | %s |" % (label(s), p0, " | ".join(row),
                                                      "%s %+.0f%%" % (nm.get(best[0], best[0]), best[1]) if best else "-"))
            L.append("")
            ids = {k[3]: (k[0], k[2]) for k in su_cells}
            L.append("강화 이름: " + "; ".join("%s %d번 %s" % (nm.get(s, s), slot, nm.get(i, i))
                                           for i, (s, slot) in sorted(ids.items(), key=lambda kv: (ORDER.index(kv[1][0]) if kv[1][0] in ORDER else 99, kv[1][1]))))
            L.append("")

    if args.whatif:
        rounds = []
        for wdir in args.whatif:
            wf_runs = load_runs(wdir)
            tweak = ""
            sp = os.path.join(wdir, "summary.json")
            if os.path.exists(sp):
                tweak = json.load(open(sp, encoding="utf-8")).get("options", {}).get("tweak", "")
            factors = {}
            for part in tweak.split(","):
                bits = part.split(":")
                if len(bits) == 3:
                    factors.setdefault(bits[0], []).append("%s ×%s" % ({"damage": "피해", "hp": "최대 체력"}.get(bits[1], bits[1]), bits[2]))
            rounds.append((wf_runs, group(wf_runs), factors))
        all_wf = [r for rr in rounds for r in rr[0]]
        wf_seeds = sorted({r.get("seed") for r in all_wf})
        wf_diffs = [d for d in main_diffs if any(r["difficulty"] == d for r in all_wf)]
        L.append("## 4. 조정 시험 (수치를 바꾸면 얼마나 움직이나)")
        L.append("")
        seed_note = ", ".join("%d차 시드 %s" % (i + 1, ",".join(str(x) for x in sorted({r.get("seed") for r in rr[0]})))
                              for i, rr in enumerate(rounds))
        L.append("게임 데이터는 그대로 두고 측정할 때만 기체의 피해 또는 최대 체력에 배율을 곱해 다시 돌린 결과입니다(%s). "
                 "전투력은 %s 평균, 기준선은 같은 시드의 원래 기체입니다. 한 기체를 여러 번 시험했으면 줄이 여러 개이고, 위에서부터 1차, 2차 순서입니다."
                 % (seed_note, "·".join(DIFF_KO[d] for d in wf_diffs)))
        L.append("")
        L.append("| 기체 | 시험한 변경 | 원래 전투력 | 변경 후 | 목표 |")
        L.append("|---|---|---|---|---|")
        report["whatif"] = {}
        for s in ships:
            for wf_runs, wf, factors in rounds:
                if not any((s, d) in wf for d in wf_diffs):
                    continue
                seeds_here = {r.get("seed") for r in wf_runs if r["ship"] == s}
                before, after = [], []
                for d in wf_diffs:
                    plain = [r for r in base_runs if r["ship"] == s and r["difficulty"] == d and r.get("seed") in seeds_here]
                    if not plain or (s, d) not in wf:
                        continue
                    before.append(power(cell(plain), ref[d]))
                    after.append(power(wf[(s, d)], ref[d]))
                b, a = mean(before), mean(after)
                change = ", ".join(factors.get(s, ["?"]))
                report["whatif"].setdefault(s, []).append({"change": factors.get(s, []), "before": b, "after": a})
                L.append("| %s | %s | %.2f | **%.2f** | %s |" % (label(s), change, b, a, "1.05~1.10" if s in GEM else "0.95~1.05"))
        L.append("")
        if args.package:
            pick = {}
            for part in args.package.split(","):
                ship_id, _, idx = part.partition("=")
                if ship_id and idx.isdigit() and 1 <= int(idx) <= len(rounds):
                    pick[ship_id.strip()] = int(idx) - 1
            seeds_all = set(wf_seeds)
            now_cells, pkg_cells = {}, {}
            for (s, d) in cells:
                if d not in wf_diffs:
                    continue
                plain = [r for r in base_runs if r["ship"] == s and r["difficulty"] == d and r.get("seed") in seeds_all]
                if not plain:
                    continue
                now_cells[(s, d)] = cell(plain)
                pkg_cells[(s, d)] = rounds[pick[s]][1].get((s, d), now_cells[(s, d)]) if s in pick else now_cells[(s, d)]
            ref_now, ref_pkg = means_by_diff(now_cells), means_by_diff(pkg_cells)
            L.append("### 4-1. 묶음으로 적용했을 때 (평균을 다시 계산)")
            L.append("")
            L.append("위 시험 중 아래 기체의 것을 한꺼번에 적용했다고 보고, 기준 평균도 바뀐 값으로 다시 낸 전투력입니다. "
                     "강한 기체가 내려오면 평균이 내려가서 다른 기체의 전투력이 저절로 조금 오릅니다. 같은 시드(%s), %s 평균."
                     % (",".join(str(x) for x in wf_seeds), "·".join(DIFF_KO[d] for d in wf_diffs)))
            L.append("")
            L.append("| 기체 | 적용한 시험 | 지금 | 묶음 적용 후 | 판정 |")
            L.append("|---|---|---|---|---|")
            report["package"] = {}
            for s in ships:
                now_p = [power(now_cells[(s, d)], ref_now[d]) for d in wf_diffs if (s, d) in now_cells and d in ref_now]
                pkg_p = [power(pkg_cells[(s, d)], ref_pkg[d]) for d in wf_diffs if (s, d) in pkg_cells and d in ref_pkg]
                if not now_p:
                    continue
                a, b = mean(now_p), mean(pkg_p)
                change = ", ".join(rounds[pick[s]][2].get(s, ["?"])) if s in pick else "-"
                report["package"][s] = {"change": change, "now": a, "after": b}
                L.append("| %s | %s | %.2f | **%.2f** | %s |" % (label(s), change, a, b, verdict(s, b)))
            L.append("")

    L.append("## 5. 카드 의존도")
    L.append("")
    if args.random:
        rnd_runs = load_runs(args.random)
        rnd = group(rnd_runs)
        r_seeds = sorted({r.get("seed") for r in rnd_runs})
        r_diffs = sorted({d for _, d in rnd}, key=DIFFS.index)
        L.append("카드를 추천대로 고를 때(value)와 무작위로 고를 때(random)의 전투력, 같은 시드(%s)끼리 비교. "
                 "차이가 클수록 맞는 카드를 뽑아야만 버티는 기체입니다." % ",".join(str(x) for x in r_seeds))
        L.append("")
        L.append("| 기체 | " + " | ".join("%s value / random / 차이" % DIFF_KO[d] for d in r_diffs) + " |")
        L.append("|---|" + "---|" * len(r_diffs))
        report["card_policy"] = {}
        gaps = {}
        for s in ships:
            cols = []
            for d in r_diffs:
                if (s, d) not in rnd or (s, d) not in cells:
                    cols.append("-")
                    continue
                plain = [r for r in base_runs if r["ship"] == s and r["difficulty"] == d and r.get("seed") in r_seeds]
                pv = power(cell(plain), ref[d])
                pr = power(rnd[(s, d)], ref[d])
                gaps.setdefault(s, []).append(pv - pr)
                report["card_policy"]["%s|%s" % (s, d)] = {"value": pv, "random": pr}
                cols.append("%.2f / %.2f / %+.2f" % (pv, pr, pv - pr))
            L.append("| %s | %s |" % (label(s), " | ".join(cols)))
        L.append("")
        if gaps:
            top = sorted(gaps, key=lambda s: -mean(gaps[s]))
            L.append("카드에 가장 많이 기대는 기체: " + ", ".join("%s %+.2f" % (nm.get(s, s), mean(gaps[s])) for s in top[:5])
                     + ". 가장 덜 기대는 기체: " + ", ".join("%s %+.2f" % (nm.get(s, s), mean(gaps[s])) for s in top[-3:]) + ".")
            L.append("")
    L.append("기체별로 가장 자주 가진 카드·특전 (보통·어려움 판 기준, 가진 판 비율):")
    L.append("")
    L.append("| 기체 | 자주 가진 카드 | 생존 편차(보통) |")
    L.append("|---|---|---|")
    for s in ships:
        own = [r for r in base_runs if r["ship"] == s and r["difficulty"] in ("normal", "hard")]
        if not own:
            continue
        cnt = Counter()
        for r in own:
            for cid in r.get("owned", {}):
                if not cid.startswith("supply") and not cid.startswith("power_"):
                    cnt[cid] += 1
        top = ", ".join("%s %d%%" % (cid, round(100 * n / len(own))) for cid, n in cnt.most_common(5))
        c = cells.get((s, "normal"))
        L.append("| %s | %s | %s |" % (label(s), top, "±%.0f초" % c["survival_sd"] if c else "-"))
    L.append("")
    L.append("## 6. 기체 고유 조작 사용 횟수 (자동 조종, 판당 평균)")
    L.append("")
    L.append(", ".join("%s %.1f" % (nm.get(s, s), mean(cells[(s, d)]["mech"] for d in diffs if (s, d) in cells))
                       for s in ships if mean(cells[(s, d)]["mech"] for d in diffs if (s, d) in cells) > 0))
    L.append("")
    text = "\n".join(L) + "\n"
    if args.out:
        with open(args.out, "w", encoding="utf-8") as f:
            f.write(text)
    else:
        print(text)
    if args.json:
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump(report, f, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
