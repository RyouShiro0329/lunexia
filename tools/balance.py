#!/usr/bin/env python3
"""平衡比對：改武器、招式、巨熊的數值之後，用很多場自動對戰看哪一種打法變強變弱。做法取自業界用大量機器人試打來抓平衡的方式。

用法：
  tools/balance.py                  全部武器的每一條路線各打巨熊 12 場，和改之前（從 main 分出來的那個提交）比，約 5 分鐘
  tools/balance.py dao,bow          只比這幾種武器
  tools/balance.py dao --runs 40    多打幾場，看得出比較小的差別
  tools/balance.py --lv 40          換一種熟練度（沒寫是 22）

每一場是 --trial=bear：自動操作照一鍵配點打巨熊，最多 90 秒，帶三個蜜鹽角。第幾場用第幾組亂數種子，改之前和現在相同，
所以沒有影響到戰鬥的修改，每一場都會一模一樣。自動操作不會像人一樣閃躲與接招，數字只能拿來比「改之前和現在」，不能拿來比兩種武器誰強。
只打巨熊：改了別的敵人，這裡量不到。
差距大於誤差的三倍、而且超過 5% 才算有變。試過把刀的招式全部調強兩成，量到 +16%，誤差 ±4%；只改普通攻擊佔的比例小，要多打幾場。只提醒，結束碼是 0；有一邊跑不起來才是 1。
"""
import argparse, os, statistics as st, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import verify

ARMS = "dao,sword,greatsword,hammer,spear,dagger,bow,fist,staff,relic,ryohaku"
LEAST = 0.05      # 差不到 5% 不提


def fights(tree, arm, a, env):
    """一種武器全部路線打完，回傳 {路線: [(每秒傷害, 剩下的生命, 打倒了沒), …]}。跑不起來就回傳那一段記錄。"""
    with tempfile.TemporaryDirectory() as home:      # 每次都用乾淨的存檔
        out = subprocess.run(["godot", "--headless", "--fixed-fps", "30", "res://src/trial/trial.tscn", "--", f"--trial=bear:{arm}"],
                             cwd=tree, text=True, errors="replace", timeout=3000, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                             env=dict(env, EACH="1", N=str(a.runs), LV=str(a.lv), KIT="3", XDG_DATA_HOME=home)).stdout
    got = {}
    for l in out.splitlines():
        w = l.split()
        if len(w) == 6 and w[0] == "場" and w[1] == arm:
            secs, dealt, hp = (float(x) for x in w[3:])
            got.setdefault(w[2], []).append((dealt / max(secs, 0.1), hp, hp > 0 and secs < 89.9))
    if not got or "SCRIPT ERROR" in out or "亂數檢查碼" not in out:
        return out[-1500:]
    return got


def shift(old, new):
    """兩組數字差多少：回傳（平均、平均、差距的誤差）。"""
    return st.mean(old), st.mean(new), (st.variance(old) / len(old) + st.variance(new) / len(new)) ** 0.5


def whole(name, ups, errs, hps, hers):
    """好幾條路線合起來印一行，回傳有變的項目。"""
    pool = lambda l: sum(e * e for e in l) ** 0.5 / len(l)
    up, err, hp, her = st.mean(ups), pool(errs), st.mean(hps), pool(hers)
    say = (["傷害"] if abs(up) > max(3 * err, LEAST) else []) + (["損血"] if abs(hp) > max(3 * her, 100 * LEAST) else [])
    print(f"| **{name} 整體** | {up:+.1%}，誤差 ±{err:.1%} | {hp:+.0f}，誤差 ±{her:.0f} | | {'**' + '、'.join(say) + '有變**' if say else '差別在誤差以內'} |")
    return [f"{name}（傷害 {up:+.0%}、剩下的生命 {hp:+.0f}）"] if say else []


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("arms", nargs="?", default=ARMS)
    ap.add_argument("--runs", type=int, default=12)
    ap.add_argument("--lv", type=int, default=22)
    a = ap.parse_args()
    arms = a.arms.split(",")
    if set(arms) - set(ARMS.split(",")):
        sys.exit(f"沒有這種武器。可用的：{ARMS}")
    if a.runs < 3:
        sys.exit("至少要 3 場才算得出誤差")
    env = verify.setup(verify.flow()[0])
    start = time.time()
    subprocess.run(["godot", "--headless", "--import"], cwd=verify.ROOT, env=env, capture_output=True)
    tree, base, own = verify.base_tree(env, "tools/trial_driver.gd")
    try:
        if own:
            sys.exit("現在的測試劇本在改之前那一版編譯不過，沒得比。把 tools/trial_driver.gd 裡用到新東西的那幾行改成動態讀取再試。")
        with ThreadPoolExecutor(os.cpu_count() or 2) as pool:
            jobs = {(w, old): pool.submit(fights, tree if old else verify.ROOT, w, a, env) for w in arms for old in (True, False)}
            got = {k: j.result() for k, j in jobs.items()}
    finally:
        verify.drop_tree(tree)
    for (w, old), r in got.items():
        if isinstance(r, str):
            sys.exit(f"{'改之前' if old else '現在'}的 {w} 跑不起來：\n{r}")
    print(f"平衡比對：和 main 的 {base} 比，熟練度 {a.lv}，每條路線打巨熊 {a.runs} 場，共 {time.time() - start:.0f} 秒\n")
    print("| 打法 | 每秒傷害 | 剩下的生命 | 打倒 | 結論 |\n|---|---|---|---|---|")
    moved, every = [], []
    for w in arms:
        old, new = got[w, True], got[w, False]
        same = [k for k in new if k in old]
        if old == new:
            print(f"| {w} 全部 {len(new)} 條路線 | | | {sum(r[2] for l in new.values() for r in l)} | 每一場都相同 |")
            continue
        rows, ups, errs, hps, hers = [], [], [], [], []
        for k in same:
            x, y, e = shift(*([r[0] for r in s[k]] for s in (old, new)))
            h, i, f = shift(*([r[1] for r in s[k]] for s in (old, new)))
            ups.append(y / x - 1)
            errs.append(e / x)
            hps.append(i - h)
            hers.append(f)
            say = (["傷害"] if abs(y / x - 1) > max(3 * e / x, LEAST) else []) + (["損血"] if abs(i - h) > max(3 * f, 100 * LEAST) else [])
            rows.append((k, f"{x:.0f} → {y:.0f}（{y / x - 1:+.0%}）", f"{h:.0f} → {i:.0f}", f"{sum(r[2] for r in old[k])} → {sum(r[2] for r in new[k])}", say))
        moved += whole(w, ups, errs, hps, hers)      # 整把武器：各路線一起看，誤差比單一路線小
        every.append((ups, errs, hps, hers))
        for k, d, h, n, say in rows:
            print(f"| {k} | {d} | {h} | {n} | {'**' + '、'.join(say) + '有變**' if say else ''} |")
            moved += [f"{k}（{'、'.join(say)}）"] if say else []
        for k in sorted(set(old) ^ set(new)):
            print(f"| {k} | | | | {'改之前沒有' if k in new else '現在沒有'}這條路線 |")
    if len(every) > 1:      # 改了巨熊，每把武器都會一起變，合起來才看得出來
        moved += whole("全部武器", *(sum(c, []) for c in zip(*every)))
    print("\n" + ("有變的：" + "、".join(moved) + "。確認是不是這次要改的。" if moved else "沒有哪一種打法明顯變強或變弱。"))


if __name__ == "__main__":
    main()
