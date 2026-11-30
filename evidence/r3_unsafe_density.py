#!/usr/bin/env python3
"""unsafe 落点／密度探针 v2（第三轮答疑期，2026-11-30 14:12 首版，14:3x 修 v2）。

用途：给 F4（unsafe 密度口径）提供一个**口径自证、可复算、且自身漏检会报错**的计数源。
定案形态是「落点清单集合相等制」，所以本脚本的 --sites 输出就是清单的真值来源；
任何一处 unsafe 都必须在清单里有一行，无法归属到函数的（宏模板、const 上下文）
记为 UNATTRIBUTED，**不允许静默消失**。

v2 修正（重要，v1 有漏检）：
  - v1 的签名正则不容 `extern "C"`，因此漏掉 4 个 `pub unsafe extern "C" fn`
    （hv-core/src/boot.rs:189/260/282/292 = hv_sync_handler / hv_irq_handler /
    el2_unexpected_handler / lower_unexpected_handler）——**恰好是异常与中断路径的入口**，
    即 F4 最需要论证义务的那几个函数。v1 报「18 个 unsafe fn 声明」实为 22 个。
  - 同时 v1 只记每个函数体内的第一个 `unsafe {`，粒度不足。
  - 该漏检同时污染了「geiger 17 vs 探针 13」的解读：差值 4 就是这 4 个 extern 函数，
    即 geiger 的 Functions 桶在这里是对的，错的是我的探针。详见 r3_unsafe_geiger_gap.md。

口径（--sites 的三列语义）：
  kind = unsafe-decl（`unsafe fn` / `unsafe extern "C" fn` 签名）
       | unsafe-block（`unsafe {`）
       | unsafe-impl（`unsafe impl`，本仓库实测 0 处）
       | unsafe-other（行内出现 `unsafe` 关键字但不属上述形态）
       | unsafe-attr（属性行，如 deny(unsafe_op_in_unsafe_fn)；**不计入落点**，单独报数）
  fn   = 包含该行的最小函数范围的名字；找不到则为 UNATTRIBUTED（宏模板／const 上下文等）

已知局限（勿当 soundness 判据，只当计数源）：
  - 花括号配平是文本级的：字符串字面量或字符常量里的 `{`/`}` 会干扰函数边界（本仓库实测未见命中）；
  - `unsafe` 出现在 `global_asm!` 的汇编字符串里不会被计（那不是 Rust 的 unsafe 使用点，但**是**
    汇编层面的裸操作，需由清单里的「分类」列单独覆盖）；
  - 宏模板里的 `unsafe {}` 只按定义处计一次，其展开处不计——所以「定义数 < 实际使用数」，
    评估论证范围时须按宏的调用点数放大（sysregs.rs 的 mrs!/msr! 即属此类）。

用法：
  python3 r3_unsafe_density.py <murus 仓库根> --density
  python3 r3_unsafe_density.py <murus 仓库根> --sites
"""
import re
import sys
from pathlib import Path

MODS = re.compile(
    r'^[ \t]*(?:pub(?:\([a-z]+\))?[ \t]+)?'
    r'(?:(?:const|async|unsafe|extern)\s+(?:"[^"]*"\s+)?)*'
    r'fn[ \t]+([A-Za-z_][A-Za-z0-9_]*)'
)
# 签名行内判断是否带 unsafe（修饰符序列里出现 unsafe）
SIG_UNSAFE = re.compile(r'\bunsafe\b')
STRIP_MARK = ('//', '/*', '*', '//!', '///')


def strip_comments(line, in_block):
    """去掉 // 行注释与 /* */ 块注释，避免把注释里的 unsafe 当成代码。"""
    out = []
    i = 0
    blk = in_block
    while i < len(line):
        if blk:
            if line.startswith('*/', i):
                blk = False
                i += 2
                continue
            i += 1
            continue
        if line.startswith('//', i):
            break
        if line.startswith('/*', i):
            blk = True
            i += 2
            continue
        out.append(line[i])
        i += 1
    return ''.join(out), blk


def find_functions(lines):
    """返回 [(start_idx, end_idx, name, sig_unsafe)]，end_idx 为闭区间。"""
    fns = []
    for i, raw in enumerate(lines):
        m = MODS.match(raw)
        if not m:
            continue
        code, blk = strip_comments(raw, False)
        depth = 0
        started = False
        end = i
        for j in range(i, len(lines)):
            c, blk = strip_comments(lines[j], blk)
            depth += c.count('{') - c.count('}')
            if '{' in c:
                started = True
            if started and depth <= 0:
                end = j
                break
        fns.append((i, end, m.group(1), bool(SIG_UNSAFE.search(code))))
    return fns


def classify(seg):
    s = seg.lstrip()
    if s.startswith('#'):
        # 属性行：deny(unsafe_op_in_unsafe_fn) / forbid(unsafe_code) / cfg_attr 等。
        # 它们是策略声明，不是论证义务点，故不计入落点，但单独报数以免隐形。
        return 'unsafe-attr'
    if re.search(r'\bunsafe\s*\{', seg):
        return 'unsafe-block'
    if re.search(r'\bunsafe\s+(?:extern\s+"[^"]*"\s+)?fn\b', seg):
        return 'unsafe-decl'
    if re.search(r'\bunsafe\s+extern\b', seg):
        return 'unsafe-decl'
    if re.search(r'\bunsafe\s+impl\b', seg):
        return 'unsafe-impl'
    return 'unsafe-other'


def scan_file(path, root):
    lines = path.read_text().splitlines()
    fns = find_functions(lines)
    raw = []          # (line_idx, kind, fn_name)
    blk = False
    for i, seg in enumerate(lines):
        code, blk = strip_comments(seg, blk)
        if 'unsafe' not in code:
            continue
        kind = classify(code)
        owner = 'UNATTRIBUTED'
        best = None
        for s, e, name, _su in fns:
            if s <= i <= e:
                width = e - s
                if best is None or width < best:
                    best = width
                    owner = name
        raw.append((i, kind, owner))
    names = {n for _s, _e, n, _u in fns}
    unsafed = {o for _i, _k, o in raw if o != 'UNATTRIBUTED'}
    return len(fns), len(unsafed & names), raw, fns, path.relative_to(root).as_posix()


def collect(root):
    out = []
    for c in sorted((Path(root) / 'crates').iterdir()):
        src = c / 'src'
        if not src.is_dir():
            continue
        for p in sorted(src.rglob('*.rs')):
            if '/tests/' in str(p):
                continue
            t, u, raw, fns, rel = scan_file(p, Path(root))
            if t or raw:
                out.append((c.name, rel, t, u, raw))
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    mode = '--sites' if '--sites' in sys.argv else '--density'
    root = args[0] if args else '.'
    rows = collect(root)
    if mode == '--density':
        per = {}
        for crate, _rel, t, u, _raw in rows:
            a, b = per.get(crate, (0, 0))
            per[crate] = (a + t, b + u)
        gt = gu = 0
        for crate in sorted(per):
            t, u = per[crate]
            gt += t
            gu += u
            print(f'{crate:<22} 函数/方法 {t:>3}  含 unsafe {u:>3}  密度 {100.0*u/t if t else 0:5.1f}%')
        print(f'{"合计":<22} 函数/方法 {gt:>3}  含 unsafe {gu:>3}  密度 {100.0*gu/gt:5.1f}%')
    else:
        print('# crate\tfile\tfn\tkind\tline')
        n = un = attr = 0
        for crate, rel, _t, _u, raw in rows:
            for idx, kind, owner in raw:
                if kind == 'unsafe-attr':
                    attr += 1
                    continue
                n += 1
                if owner == 'UNATTRIBUTED':
                    un += 1
                print(f'{crate}\t{rel}\t{owner}\t{kind}\t{idx + 1}')
        print(f'# 落点合计 {n}（其中 UNATTRIBUTED {un}：宏模板／const 上下文，必须仍进清单）')
        print(f'# 另有属性行 {attr} 处提及 unsafe（策略声明，不计入落点）')


if __name__ == '__main__':
    main()
