#!/usr/bin/env python3
"""改完遊戲之後的驗證：建置、實際執行、回報。缺 Godot 和匯出範本會自動下載。

用法：
  tools/verify.py                   全部跑一遍（建置網頁版、瀏覽器試玩、check.yml 的每一項）
  tools/verify.py --shots hud,tour  另外拍遊戲畫面（劇本名稱見 tools/dev_driver.gd 開頭；試玩版用 trial:shots:招式編號）
  tools/verify.py --only 自動對戰    只跑名稱含這些字的項目（逗號分隔），修好之後重跑用；加 --shots 就只另外拍照
  tools/verify.py --list            列出所有項目

自動測試的項目直接讀 .github/workflows/check.yml，和 GitHub 上跑的是同一份，不必兩邊維護。
記錄與截圖放在 export/verify/（不進倉庫），總表在 export/verify/result.md。有一項沒過，結束碼就是 1。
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
            done += [j.result() for j in jobs]
    ran = {d[0] for d in done}
    skipped = [n for n in names if n not in ran]
    notes = [version_note()]
    if git("status", "--porcelain") != before:
        notes.append("驗證途中有檔案被重新產生（多半是字表或 .uid、.import），看過 git status 再一起提交。")
    pics = sorted(OUT.rglob("*.png"))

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
