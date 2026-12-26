#!/usr/bin/env python3
"""改完遊戲之後的驗證：建置、實際執行、回報。缺 Godot 和匯出範本會自動下載。

用法：
  tools/verify.py                   全部跑一遍（建置網頁版、瀏覽器試玩、check.yml 的每一項）
  tools/verify.py --shots hud,tour  另外拍遊戲畫面（劇本名稱見 tools/dev_driver.gd 開頭；試玩版用 trial:shots:招式編號）
  tools/verify.py --visual          畫面比對：改之前、現在各拍一組固定畫面，列出哪幾張變了（多花約 3 分鐘；有差一點點的會再重拍，每組約多一分鐘）
  tools/verify.py --visual hud,stall  只比這幾組；沒寫就是 look,menu,hud，另外可以加 stall、party
  tools/verify.py --only 自動對戰    只跑名稱含這些字的項目（逗號分隔），修好之後重跑用；加 --shots 就只另外拍照
  tools/verify.py --list            列出所有項目

自動測試的項目直接讀 .github/workflows/check.yml，和 GitHub 上跑的是同一份，不必兩邊維護。
記錄與截圖放在 export/verify/（不進倉庫），總表在 export/verify/result.md。有一項沒過，結束碼就是 1。

畫面比對（做法取自《往日餘暉》與《零號病例・即時版》的 visual.sh）：測試全過但畫面是錯的那種問題，靠這個找出來。
「改之前」是這個分支從 main 分出來的那個提交，另外取出一份到暫存資料夾，換上現在的拍照劇本來拍，
所以差別只來自遊戲本身；兩邊都在這台機器上拍，不用在倉庫裡放基準圖。機器不忙時，同一份程式拍兩次會完全相同；
和測試擠在一起拍，偶爾有萬分之幾的像素不同，所以差一點點的那幾組，會等其他項目都跑完再重拍一次，還是不同就列出來。
只提醒，不算沒過：畫面本來就會改。看到「不同」要打開差異圖（桃紅色是不同的地方），確認是不是這次要改的。

繪圖負擔：畫面比對的每一張都順便記下繪圖次數與三角形數，和「改之前」比，多了一成以上就列出來，一樣只提醒。
只算 3D 畫面，按鍵、血條、選單這些介面不算在內。
這裡沒有手機的顯示晶片，量不到真的幀數；要畫的東西變多，手機就會變慢、發燙，所以先看這個。
"""
import argparse, io, os, re, shutil, subprocess, sys, tempfile, time, urllib.request, zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "export/verify"
FLOW = ROOT / ".github/workflows/check.yml"
# check.yml 裡只有 GitHub 的機器才要做的步驟，這裡由 setup() 和 version_note() 代替
SKIP = {"版本號", "下載 Godot", "安裝 Godot", "匯入資源"}
GAME = ["src", "assets", "shaders", "scenes", "tools/web", "tools/web_shell.html", "project.godot", "export_presets.cfg"]
BAD = re.compile(r"SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error")
SHOT_MAX = 900      # 一個拍照劇本最多幾秒
WEB_BUILD, WEB_PLAY = "建置網頁版", "瀏覽器試玩"
VISUAL = "look,menu,hud"      # --visual 沒寫劇本時比這幾組：場景與每個角色、選單五頁、戰鬥畫面
VIS_SURE = 0.0005      # 不同的像素超過萬分之五，不用重拍就算不同。低於這個可能是機器忙造成的（量到過萬分之三），也可能是真的（熟練度錯一個數字只有萬分之一）
DRIVER = "tools/dev_driver.gd"
MORE = 1.1      # 繪圖次數或三角形數多了一成以上就列出來


def flow():
    try:
        import yaml
    except ImportError:
        sys.exit("缺少 PyYAML：pip install pyyaml")
    y = yaml.safe_load(FLOW.read_text())
    steps = [(s["name"], s["run"]) for s in y["jobs"]["check"]["steps"] if "run" in s and s["name"] not in SKIP]
    if not steps:
        sys.exit("check.yml 讀不到任何測試項目")
    return str(y["env"]["GODOT_VERSION"]), steps


class Remote(io.RawIOBase):
    """只讀遠端 zip 需要的部分：匯出範本整包 1.2 GB，網頁版只用到 10 MB。"""
    def __init__(self, url):
        self.url, self.pos = url, 0
        self.size = int(self._get(0, 0).headers["Content-Range"].split("/")[1])

    def _get(self, a, b):
        return urllib.request.urlopen(urllib.request.Request(self.url, headers={"Range": f"bytes={a}-{b}"}), timeout=60)

    def seekable(self): return True
    def readable(self): return True
    def tell(self): return self.pos

    def seek(self, n, whence=0):
        self.pos = n + (0, self.pos, self.size)[whence]
        return self.pos

    def readinto(self, buf):
        if self.pos >= self.size or not len(buf):
            return 0
        data = self._get(self.pos, min(self.size, self.pos + len(buf)) - 1).read()
        buf[:len(data)] = data
        self.pos += len(data)
        return len(data)


def setup(ver):
    """準備 Godot 與網頁匯出範本，回傳執行時的環境變數。"""
    base = f"https://github.com/godotengine/godot-builds/releases/download/{ver}-stable/Godot_v{ver}-stable_"
    home = Path.home() / ".cache/lunexia-verify" / ver
    exe = home / "godot"
    if not exe.exists():
        print(f"下載 Godot {ver}")
        home.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(dir=home) as t:
            z = Path(t) / "g.zip"
            with urllib.request.urlopen(base + "linux.x86_64.zip", timeout=60) as r, open(z, "wb") as f:
                shutil.copyfileobj(r, f)
            with zipfile.ZipFile(z) as g:
                g.extract(g.namelist()[0], t)
                (Path(t) / g.namelist()[0]).chmod(0o755)
                (Path(t) / g.namelist()[0]).rename(exe)
    tpl = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / f"godot/export_templates/{ver}.stable"
    need = ["version.txt", "web_nothreads_release.zip"]
    if not all((tpl / n).exists() for n in need):
        print("下載網頁匯出範本")
        tpl.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(io.BufferedReader(Remote(base + "export_templates.tpz"), 1 << 22)) as z:
            for n in need:
                (tpl / (n + ".part")).write_bytes(z.read("templates/" + n))
                (tpl / (n + ".part")).rename(tpl / n)
    return dict(os.environ, PATH=f"{home}:{os.environ['PATH']}", GODOT=str(exe))


def git(*a):
    return subprocess.run(["git", "-c", "core.quotePath=false", *a], cwd=ROOT, capture_output=True, text=True).stdout


def version_note():
    """遊戲內容有改但版本沒加：開發途中不算失敗，但是開 PR 時檢查不會過。"""
    subprocess.run(["git", "fetch", "-q", "origin", "main"], cwd=ROOT, capture_output=True)
    base = git("merge-base", "HEAD", "origin/main").strip() or "origin/main"      # 只看自己改的，main 後來的更新不算
    changed = git("diff", "--name-only", base, "--", *GAME) + git("ls-files", "-o", "--exclude-standard", "--", *GAME)
    find = lambda s: tuple(map(int, re.search(r'^const VERSION := "([\d.]+)"', s, re.M)[1].split(".")))
    new, old = find((ROOT / "src/core/game.gd").read_text()), find(git("show", "origin/main:src/core/game.gd"))
    if changed and new <= old:
        return "遊戲內容有改，但是版本沒有比 main 新。開 PR 前要改 src/core/game.gd 的 VERSION，否則檢查不會過。"


def run(name, cmd, env, own_save=True):
    """跑一項，回傳（名稱、過了沒、秒數、錯誤或最後幾行）。每項用自己的存檔資料夾，同時跑才不會互相蓋掉。"""
    log = OUT / (re.sub(r"[^\w-]+", "_", name) + ".log")
    t = time.time()
    with tempfile.TemporaryDirectory() as tmp:
        e = dict(env, XDG_DATA_HOME=tmp) if own_save else env
        try:
            p = subprocess.run(["bash", "-e", "-o", "pipefail", "-c", cmd], cwd=ROOT, env=e, text=True, errors="replace",
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=1500)
            text, ok = p.stdout, p.returncode == 0
        except subprocess.TimeoutExpired as x:
            text, ok = (x.stdout or b"").decode(errors="replace") + "\n超過 25 分鐘", False
    if BAD.search(text):
        ok = False
    log.write_text(text)
    lines = [l for l in text.splitlines() if l.strip()]
    hits = [l for i, l in enumerate(lines) if BAD.search(l) or i and BAD.search(lines[i - 1])]      # 錯誤和下一行的檔名行號
    r = (name, ok, time.time() - t, (hits or lines[-20:])[:20])
    print(f"{'✓' if ok else '✗'} {name}（{r[2]:.0f} 秒）", flush=True)
    if not ok:
        print("\n".join("    " + l for l in r[3]) + f"\n    完整記錄：{log.relative_to(ROOT)}", flush=True)
    return r


def base_tree(env, driver=DRIVER):
    """取出「改之前」的遊戲，換上現在的測試劇本 driver。回傳（資料夾、提交、是不是只能用舊版自己的劇本）。"""
    subprocess.run(["git", "fetch", "-q", "origin", "main"], cwd=ROOT, capture_output=True)
    base = git("merge-base", "HEAD", "origin/main").strip() or git("rev-parse", "origin/main").strip()
    for p in Path(tempfile.gettempdir()).glob("lunexia-base-*"):      # 上次跑到一半被中斷留下的；檔名裡的編號還在執行就是別人正在用
        try:
            os.kill(int(p.name.split("-")[2]), 0)
        except (ProcessLookupError, ValueError):
            shutil.rmtree(p, ignore_errors=True)
        except PermissionError:
            pass
    subprocess.run(["git", "worktree", "prune"], cwd=ROOT, capture_output=True)
    d = Path(tempfile.mkdtemp(prefix=f"lunexia-base-{os.getpid()}-"))
    subprocess.run(["git", "worktree", "add", "-q", "--detach", str(d), base], cwd=ROOT, check=True, capture_output=True)
    go = lambda *a: subprocess.run(["godot", "--headless", *a], cwd=d, env=env, text=True, errors="replace", timeout=600,
                                   stdout=subprocess.PIPE, stderr=subprocess.STDOUT).stdout
    text = (ROOT / driver).read_text()
    for f in [driver] + re.findall(r'preload\("res://(tools/[^"]+)"\)', text):      # 劇本分出去的那幾支也要一起換，少一支就編譯不過
        shutil.copy(ROOT / f, d / f)
    go("--import")
    own = bool(BAD.search(go("-s", "res://tools/load_all.gd")))
    if own:      # 現在的劇本用到舊版沒有的東西，在舊版編譯不過：退回舊版自己的劇本
        subprocess.run(["git", "checkout", "-q", "--", driver], cwd=d)
        go("--import")
    return d, base[:7], own


def drop_tree(d):
    subprocess.run(["git", "worktree", "remove", "--force", str(d)], cwd=ROOT, capture_output=True)
    shutil.rmtree(d, ignore_errors=True)


def vshot(old, tree, name, env, again=""):
    d = OUT / "visual" / ("old" if old else "new") / name
    shutil.rmtree(d, ignore_errors=True)
    d.mkdir(parents=True)
    # 一定要 --fixed-fps：每一格走固定的時間，風吹的樹、水面才會每次都停在同一個樣子
    # 劇本跑到最後才會印亂數檢查碼。拍到一半當掉或時間到，已經拍好的圖還在，只看有沒有圖會誤以為過了
    cmd = (f"{tree}/tools/run_local.sh {SHOT_MAX} --fixed-fps 30 -- --dev={name} | tee /dev/stderr | grep 亂數檢查碼 >/dev/null"
           f" || {{ echo 沒拍完：遊戲中途停掉或時間到; exit 1; }}; ls {d}/*.png >/dev/null")
    return run(f"畫面比對 {name}（{'改之前' if old else '現在'}{again}）", cmd, dict(env, SHOT_DIR=str(d), STILL="1"))


def vdiff(name, env):
    """一張圖：回傳（名稱、不同的像素比例；改之前沒有這張就是 None）。只有每個位元組都相同才是 0。"""
    new, old, diff = (OUT / "visual" / k / name for k in ("new", "old", "diff"))
    if not old.exists():
        return name, None
    if new.read_bytes() == old.read_bytes():
        return name, 0.0
    diff.parent.mkdir(parents=True, exist_ok=True)
    out = subprocess.run(["godot", "--headless", "-s", "res://tools/visual_diff.gd", "--", str(old), str(new), str(diff)],
                         cwd=ROOT, env=env, capture_output=True, text=True, errors="replace").stdout
    m = re.search(r"^比對 ([\d.]+) ", out, re.M)
    return name, max(float(m[1]), 1e-6) if m else 1.0      # 大小不同、讀不到：當成整張不同


def vcompare(looks, pool, env):
    new = OUT / "visual/new"
    return list(pool.map(lambda p: vdiff(str(p.relative_to(new)), env), sorted(p for s in looks for p in (new / s).glob("*.png"))))


def cost(looks):
    """每張畫面要畫多少東西，和改之前比。回傳（比得到的張數、變重的、兩邊的總和）。"""
    both = []
    for s in looks:
        a, b = ({l.split()[0]: [int(x) for x in l.split()[1:]] for l in f.read_text().splitlines()} if f.exists() else {}
                for f in (OUT / "visual" / k / s / "cost.txt" for k in ("old", "new")))
        both += [(f"{s}/{n}", a[n], b[n]) for n in b if n in a]
    heavy = [(n, a, b) for n, a, b in both if any(y > x * MORE for x, y in zip(a[:2], b[:2]))]
    return len(both), heavy, [[sum(r[k][i] for r in both) for i in (0, 1)] + [max((r[k][2] for r in both), default=0) / 1024] for k in (1, 2)]


def shot(name, env):
    d = OUT / "shots" / re.sub(r"[^\w-]+", "_", name)
    d.mkdir(parents=True)
    args = f"res://src/trial/trial.tscn -- --trial={name[6:]}" if name.startswith("trial:") else f"-- --dev={name}"
    # run_local.sh 時間到也當成正常結束，所以自己確認有拍到、而且不是拍到一半被中斷
    cmd = f"tools/run_local.sh {SHOT_MAX} {args}; ls {d}/*.png; [ $SECONDS -lt {SHOT_MAX} ] || {{ echo 時間到，只拍了一部分; exit 1; }}"
    return run("拍照 " + name, cmd, dict(env, SHOT_DIR=str(d)))


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--shots", default="")
    a.add_argument("--visual", nargs="?", const=VISUAL, default="")
    a.add_argument("--only")
    a.add_argument("--list", action="store_true")
    a = a.parse_args()
    ver, steps = flow()
    names = [WEB_BUILD, WEB_PLAY] + [n for n, _ in steps]
    if a.list:
        return print("\n".join(names))
    keys = [k for k in (a.only or "").split(",") if k]
    for k in keys:
        if not any(k in n for n in names):
            sys.exit(f"沒有名稱含「{k}」的項目。可用的：" + "、".join(names))
    want = [n for n in names if a.only is None or any(k in n for k in keys)]
    shots = [s for s in a.shots.split(",") if s]
    looks = [s for s in a.visual.split(",") if s]

    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    env = setup(ver)
    before = git("status", "--porcelain")
    start = time.time()
    done = [run("匯入與編譯", "godot --headless --import; godot --headless -s res://tools/load_all.gd 2>&1 | tee /dev/stderr | grep -q 已載入", env)]
    if done[0][1]:
        if WEB_BUILD in want or WEB_PLAY in want:      # 建置會重新匯入，不能和測試同時跑
            done.append(run(WEB_BUILD, "tools/build_web.sh", env, own_save=False))
        with ThreadPoolExecutor(os.cpu_count() or 2) as pool:
            jobs = []
            if WEB_PLAY in want and done[-1][1]:
                jobs.append(pool.submit(run, WEB_PLAY, f"node tools/verify_web.js export/web {OUT}", env, False))
            jobs += [pool.submit(run, n, c, env) for n, c in steps if n in want]
            jobs += [pool.submit(shot, s, env) for s in shots]
            if looks:
                tree, base, own = base_tree(env)
                try:
                    olds = [pool.submit(vshot, True, tree, s, env) for s in looks]
                    jobs += [pool.submit(vshot, False, ROOT, s, env) for s in looks]
                    done += [j.result() for j in jobs]
                    lost = [s for s, j in zip(looks, olds) if not j.result()[1]]      # 改之前拍不到不算沒過，只是沒得比
                    vis = vcompare([s for s in looks if s not in lost], pool, env)
                    for s in sorted({n.split("/")[0] for n, r in vis if r and r <= VIS_SURE}):      # 測試都跑完了，機器閒著，一次只重拍一組
                        old, new = [pool.submit(vshot, o, t, s, env, "，重拍") for o, t in ((True, tree), (False, ROOT))]
                        done.append(new.result())
                        if not old.result()[1]:
                            lost.append(s)
                        vis = [v for v in vis if v[0].split("/")[0] != s] + ([] if s in lost else vcompare([s], pool, env))
                finally:
                    drop_tree(tree)
            else:
                done += [j.result() for j in jobs]
    ran = {d[0] for d in done}
    skipped = [n for n in names if n not in ran]
    notes = [version_note()]
    if git("status", "--porcelain") != before:
        notes.append("驗證途中有檔案被重新產生（多半是字表或 .uid、.import），看過 git status 再一起提交。")
    pics = sorted(p for p in OUT.rglob("*.png") if OUT / "visual" not in p.parents)
    if looks and done[0][1]:
        diff = [(n, r) for n, r in vis if r]
        fresh = [n for n, r in vis if r is None]
        gone = sorted({f"{p.parent.name}/{p.stem}" for p in (OUT / "visual/old").rglob("*.png") if p.parent.name not in lost} - {n[:-4] for n, _ in vis})
        notes.append(f"畫面比對：和 main 的 {base} 比，{len(vis)} 張裡 {sum(r == 0 for _, r in vis)} 張完全相同。"
                     + ("改之前那一份用的是舊版自己的拍照劇本（現在的劇本在舊版編譯不過），鏡位可能不同。" if own else ""))
        if diff:
            notes.append("畫面不同（確認是不是這次要改的）：" + "、".join(f"{n[:-4]} {f'{r:.2%}' if r >= 0.0001 else '不到 0.01%'}" for n, r in diff))
        if fresh:
            notes.append("新的畫面（改之前沒有）：" + "、".join(n[:-4] for n in fresh))
        if gone:
            notes.append("改之前有、現在沒拍到（確認是不是故意拿掉的）：" + "、".join(gone))
        n, heavy, (a, b) = cost([s for s in looks if s not in lost])
        if n:
            notes.append(f"繪圖負擔：{n} 張加起來，繪圖次數 {a[0]:,} → {b[0]:,}（{b[0] / a[0] - 1:+.1%}），三角形 {a[1]:,} → {b[1]:,}（{b[1] / a[1] - 1:+.1%}），貼圖記憶體最多 {a[2]:.0f} → {b[2]:.0f} MB。"
                         + ("變重的畫面：" + "、".join(f"{m} 繪圖次數 {x[0]:,} → {y[0]:,}、三角形 {x[1]:,} → {y[1]:,}" for m, x, y in heavy) if heavy else "沒有哪一張多出一成以上。"))
        elif any((OUT / "visual/new").rglob("*.png")):
            notes.append("繪圖負擔：沒得比（改之前用的是舊版自己的拍照劇本，沒有記錄）。")
        if lost:
            notes.append("改之前拍不到，沒得比：" + "、".join(lost) + "（記錄在 export/verify/畫面比對_*改之前*.log）")
        pics += [OUT / "visual" / k / n for n, _ in diff for k in ("diff", "new")]

    bad = [d for d in done if not d[1]]
    head = git("rev-parse", "--short", "HEAD").strip() + ("（含未提交的修改）" if before else "")
    md = [f"# 驗證結果：{'有 %d 項沒過' % len(bad) if bad else '跑過的都通過'}", "",
          f"{git('branch', '--show-current').strip() or '（沒有分支）'} {head}，共 {time.time() - start:.0f} 秒", "",
          "| 項目 | 結果 | 秒 |", "|---|---|---|"]
    md += [f"| {n} | {'通過' if ok else '**沒過**'} | {s:.0f} |" for n, ok, s, _ in done]
    md += [f"| {n} | 未測試 | |" for n in skipped] + [""]
    md += ["- 注意：" + n for n in notes if n]
    md += ["- 要打開來看的截圖：" + "、".join(str(p.relative_to(ROOT)) for p in pics)] if pics else []
    md += ["- 手機實機：待主人實機驗收"]
    (OUT / "result.md").write_text("\n".join(md) + "\n")
    print("\n" + "\n".join(md))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
