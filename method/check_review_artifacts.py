"""review 工件自检：链接可解析 / 表格列数 / 漏字与错字扫描。

用法：cd <工作区根> && python3 .firecrawl/check_review_artifacts.py
工件位置约定（2026-11-27 裁决）：方法文档在 ./doc/，执行工件在 ./review/，两者都在 murus 仓库之外。
"""
import pathlib
import re

WS = pathlib.Path("/home/nikos/Home/Documents/Hypervisor")
FILES = [
    WS / "doc" / "code-review-strategy.md",
    WS / "doc" / "project-vision.md",
    WS / "review" / "rules.md",
    WS / "review" / "log.md",
    WS / "review" / "findings" / "_template.md",
    # 2026-11-28 首轮后扩：reviewer 报告与投喂包同样要过列数/漏字检查
    *sorted((WS / "review" / "findings").glob("20*.md")),
    WS / "review" / "round1" / "README.md",
    *sorted((WS / "review").glob("handoff-*.md")),
    *sorted((WS / "review" / "round1").glob("packet-*.md")),
]

LINK = re.compile(r"\]\(([^)#]+)\)")
GONGQU_BAD = re.compile("(?<!\u4f5c)\u5de5\u533a")       # 工区 without 作 in front
CJK_SPACE_CJK = re.compile("[\u4e00-\u9fff] [\u4e00-\u9fff]")
BAD_CHARS = {
    "\u9ab6\u67b6": "CORRUPT skeleton",                  # 骶架
    "\u4e0b\u9666": "CORRUPT below",                     # 下陦
    "\u9f13\u8bb8": "CORRUPT allow",                     # 鼓许
    "\u5904\u5904\u7406": "SUSPECT duplicate chu",        # 处处理
    "\u6b64\u4e2d\u7b2c": "SUSPECT cizhong",              # 此中第
    "\u4e24\u5916": "SUSPECT liangwai",                  # 两外
    "\u7bd6": "CORRUPT mask(\u63a9)->\u7bd6",                    # 篖：编辑器把「掩」替换成「篖」（2026-11-28 实测）
    "\u9ab6": "CORRUPT bone(\u9aa8)->\u9ab6",                   # 骶：同上，曾把「骨架」写成「骶架」
}

problems = 0
warns = 0

for f in FILES:
    if not f.exists():
        print(f"MISSING FILE  {f}")
        problems += 1
        continue
    text = f.read_text(encoding="utf-8")
    rel = f.relative_to(WS)

    for m in LINK.finditer(text):
        target = m.group(1).strip()
        if target.startswith(("http://", "https://", "<")):
            continue
        if not (f.parent / target).resolve().exists():
            print(f"BROKEN LINK  {rel}: {target}")
            problems += 1

    for i, line in enumerate(text.splitlines(), 1):
        if GONGQU_BAD.search(line):
            print(f"GONGQU  {rel}:{i}")
            problems += 1
        if CJK_SPACE_CJK.search(line):
            print(f"CJK-SPACE(warn)  {rel}:{i}: {CJK_SPACE_CJK.search(line).group()!r}")
            warns += 1
        # 自检规则自身的说明行（记录「掩→篖」「骨→骶」的教训）不算污染
        SELFDOC = "编辑工具在长段中文"
        for bad, label in BAD_CHARS.items():
            if bad in line and SELFDOC not in line:
                print(f"{label}  {rel}:{i}")
                problems += 1

    # 表格列数一致性
    hdr = None
    for i, line in enumerate(text.splitlines(), 1):
        s = line.strip()
        if s.startswith("|") and s.endswith("|"):
            cells = s.replace("\\|", "").count("|") - 1  # \| 是单元格内的转义竖线，不是列分隔符
            body = s.strip("|").replace("-", "").replace(":", "").replace("|", "").replace(" ", "")
            if body == "":
                continue
            if hdr is None:
                hdr = cells
            elif cells != hdr:
                print(f"COLUMN MISMATCH  {rel}:{i}  {cells} != {hdr}")
                problems += 1
        else:
            hdr = None

# murus 仓库必须保持只读、零新增
print(f"murus/review 是否残留: {(WS / 'murus' / 'review').exists()}")
print(f"murus/doc/code-review-strategy.md 是否残留: {(WS / 'murus' / 'doc' / 'code-review-strategy.md').exists()}")
print(f"exclude 行数: {len((WS / 'murus' / '.git' / 'info' / 'exclude').read_text().splitlines())}")

print("warnings:", warns, "（中文间空格，多为正常语义分隔，需人工判读）")
print("problems:", problems)
