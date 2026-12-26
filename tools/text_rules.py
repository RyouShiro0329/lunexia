#!/usr/bin/env python3
"""用語檢查：遊戲文字、文件與工具裡不能有簡體字和中國大陸用語（AGENTS.md 硬規則 1）。
做法取自《零號病例》的 tests/guard.test.cjs 與《零號病例・即時版》的 tests/unit/text-rules.test.cjs，詞表照主人在那兩邊定的。

用法：tools/text_rules.py            檢查倉庫裡每個文字檔，有問題結束碼 1
      tools/text_rules.py 檔案…      只檢查這幾個檔（寫完新文字先自己查）

- 真的要用到被擋的字詞（引用主人的原話、物理上的「質量」、人名），在同一行加上「用語檢查：略過」：
  程式寫在行尾的註解，.md 寫 <!-- 用語檢查：略過 -->，畫面上看不到。
- 只擋抓得準的：詞表以外的大陸用語、語氣像不像 AI，要照 docs/WRITING_STYLE.md 自己讀過。
"""
import subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORDS = ["視頻", "視屏", "軟件", "硬件", "激活", "網絡", "默認", "鼠標", "屏幕", "文件夾", "信息", "菜單", "用戶", "登錄",
         "反饋", "質量", "渠道", "攝像頭", "充電寶", "打車", "暴擊", "優化"]      # 那兩邊還有「點擊」，這裡不收：主人自己常這樣說，台灣也通用
# 簡體字分兩批擋：
# 1. 台灣字集（cp950，Python 內建）收不到的漢字，都不是台灣用字：簡體字、日文漢字與罕用字。
# 2. 台灣字集剛好也收、但現在只有簡體才這樣寫的字，列在 SIMP（照 OpenCC 的簡繁對照表挑）。
#    台灣也通用的寫法（峰、群、秘、霉、洒、荐、庄）和繁體本來就有的字（斗、里、后、松、几、云、余、只、干、面、台、划、仆、丰）不收。
SIMP = set("么优体儿凄吨听圣坏复宁岭并异忏怀怜恒惊扑扰机构栖气泞洁洼炖瓮痒离篱网羡肮茧蚕触赶与万党厂极据确种筑适虫蜡价胜涂淀冲")
KINDS = {".gd", ".md", ".py", ".sh", ".js", ".html", ".yml", ".json", ".cfg", ".godot", ".tscn", ".txt", ".gdshader", ".gdshaderinc", ".c"}
SKIP = "用語檢查：略過"


def files():
    out = subprocess.run(["git", "-c", "core.quotePath=false", "ls-files", "-co", "--exclude-standard"], cwd=ROOT, capture_output=True, text=True).stdout
    return [ROOT / f for f in out.splitlines() if Path(f).suffix in KINDS]


def simp(c):
    return c in SIMP or ("\u3400" <= c <= "\u9fff" and not c.encode("cp950", "ignore"))


def check(p):
    rel, bad = p.relative_to(ROOT) if p.is_relative_to(ROOT) else p, []
    for i, ln in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        if SKIP in ln:
            continue
        bad += [f"{rel}:{i} 大陸用語「{w}」" for w in WORDS if w in ln]
        s = sorted(c for c in set(ln) if simp(c))
        if s:
            bad.append(f"{rel}:{i} 簡體字「{''.join(s)}」")
    return bad


def main():
    me = Path(__file__).resolve()
    todo = [Path(a).resolve() for a in sys.argv[1:]] or [f for f in files() if f != me]
    lost = [str(p) for p in todo if not p.is_file()]
    if lost and sys.argv[1:]:
        print("找不到這幾個檔，沒有檢查：" + "、".join(lost))
        sys.exit(2)
    todo = [p for p in todo if p.is_file()]      # 整個倉庫一起查時，剛刪掉還沒提交的檔會在清單裡
    bad = [b for p in todo for b in check(p)]
    if bad:
        print("\n".join(bad[:60]) + (f"\n…還有 {len(bad) - 60} 處" if len(bad) > 60 else ""))
        print(f"用語檢查沒過：{len(bad)} 處")
        sys.exit(1)
    print(f"用語檢查通過：{len(todo)} 個檔案沒有簡體字與大陸用語")


if __name__ == "__main__":
    main()
