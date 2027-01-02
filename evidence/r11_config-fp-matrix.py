#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Murus contributors
# SPDX-License-Identifier: Apache-2.0
"""第十一轮（Phase 1 M1–M5 核实）：配置 × FP helper 开关矩阵。

只读扫描 murus 仓库 12 份场景配置，按 validator 规则（config.rs:1267
vcpus>1 必须全量 TDM）与 `arch/fp.rs` 的**实际** `enabled()` 判据推演
helper 开关，并标出「多 vCPU 分时复用 FP 寄存器但 helper 被禁用」的
结构性交集。

判据从 `fp.rs` 源码解析，不再硬编码：
  * `!has_smmu` / `has_smmu` 取反  → SMMU 配置禁用 helper（第十一轮 N-36 缺陷）；
  * 引用 `config.tdm` 与 `vcpus`    → 存在 TDM 或 vcpus>1 即启用 helper（现行判据）。

返回码：0 = 无冲突；1 = 存在冲突；2 = 无法识别 `enabled()` 判据。
用法：python3 r11_config-fp-matrix.py [murus 根]   默认 ../../murus
"""
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / "murus")
CFG = ROOT / "crates/platform-qemu-virt/config"


def strip_comment(line: str) -> str:
    return re.sub(r"#.*", "", line)


def parse_blocks(text: str):
    """返回 [(header, [lines])]；header 形如 'vm'、'tdm.slots'、'shim' 等。"""
    blocks = []
    cur = None
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        m = re.match(r"^\[\[([^\]]+)\]\]$", line)
        if m:
            cur = (m.group(1), [])
            blocks.append(cur)
            continue
        m = re.match(r"^\[([^\]]+)\]$", line)
        if m:
            cur = (m.group(1), [])
            blocks.append(cur)
            continue
        if cur is not None:
            cur[1].append(line)
    return blocks


def kv(lines):
    out = {}
    for l in lines:
        if "=" in l:
            k, v = l.split("=", 1)
            out[k.strip()] = v.strip().strip('"')
    return out


def fp_enabled_rule():
    """从 fp.rs 的实际 `fn enabled` 实现识别判据，返回 (rule, 源码行)。"""
    text = (ROOT / "crates/hv-core/src/arch/fp.rs").read_text()
    lines = text.splitlines()
    start = None
    for i, line in enumerate(lines):
        if re.search(r"\bfn\s+enabled\s*\(", line):
            start = i
            break
    if start is None:
        raise SystemExit("fp.rs: fn enabled() not found")
    depth = 0
    body = []
    for i in range(start, len(lines)):
        body.append(lines[i])
        depth += lines[i].count("{") - lines[i].count("}")
        if depth == 0 and "{" in "".join(body):
            break
    joined = "\n".join(body)
    impl = joined[joined.find("{") + 1: joined.rfind("}")] if "{" in joined else joined
    if re.search(r"!\s*has_smmu|!\s*[a-zA-Z_]*smmu", impl):
        rule = "not_has_smmu"
    elif "tdm" in impl and "vcpus" in impl:
        rule = "multiplex"
    elif re.search(r"enabled\s*\([^)]*\)\s*->\s*bool\s*\{\s*true\s*\}", impl):
        rule = "always"
    else:
        rule = "unknown"
    return rule, joined


def analyze(path: Path, rule: str):
    blocks = parse_blocks(path.read_text())
    vms = []
    sections = set()
    tdm_tables = []
    cur = None
    for name, lines in blocks:
        d = kv(lines)
        if name == "vm":
            vms.append(d)
        elif name == "tdm":
            cur = {"kv": d, "slots": []}
            tdm_tables.append(cur)
        elif name == "tdm.slots" and cur is not None:
            cur["slots"].append((d.get("vm"), int(d.get("vcpu", "0"), 0)))
        elif name != "tdm.slots":
            sections.add(name)
    has_smmu = "smmu" in sections
    multi = [(v.get("name"), int(v.get("vcpus", "1"), 0), int(v.get("pcpu", "0"), 0)) for v in vms
             if int(v.get("vcpus", "1"), 0) > 1]
    tdm_pcpus = sorted({int(t["kv"].get("pcpu", "0"), 0) for t in tdm_tables})
    # 每个 pCPU 上可被调度的 vCPU 数：TDM 槽位数（多 vCPU 必须全 TDM）。
    multiplexed_pcpus = {int(t["kv"].get("pcpu", "0"), 0) for t in tdm_tables if len(t["slots"]) > 1}
    if rule == "always":
        fp_enabled = True
    elif rule == "not_has_smmu":
        fp_enabled = not has_smmu
    elif rule == "multiplex":
        fp_enabled = bool(tdm_tables) or bool(multi)
    else:
        fp_enabled = None
    conflicted = [] if fp_enabled else [m for m in multi if m[2] in multiplexed_pcpus]
    return dict(name=path.name, has_smmu=has_smmu, fp=fp_enabled, multi=multi,
                tdm_pcpus=tdm_pcpus, conflict_pcpus=sorted(multiplexed_pcpus),
                conflicted=conflicted, nvms=len(vms))


def main():
    rule, enabled_src = fp_enabled_rule()
    print("# 第十一轮配置 × FP helper 开关矩阵（只读推演）")
    print(f"# murus 根：{ROOT}")
    print(f"# fp.rs enabled() 判据识别为：{rule}")
    if rule == "unknown":
        print("# 无法识别 fp.rs enabled() 判据；请人工核对。", file=sys.stderr)
        return 2
    print("# 规则来源：")
    for line in enabled_src.splitlines():
        print(f"#   {line.strip()}")
    for path, needle in [
        (ROOT / "crates/hv-core/src/boot.rs", "fp::enabled"),
        (ROOT / "crates/hv-core/src/config.rs", "vcpus > 1"),
    ]:
        lines = path.read_text().splitlines()
        hits = [f"{i + 1}: {l.strip()}" for i, l in enumerate(lines) if needle in l]
        print(f"#   {path.name} 命中 {len(hits)} 行: " + (" | ".join(hits[:4]) if hits else "-"))
    print()
    hdr = f"{'配置':38} {'VM':>2} {'smmu':>4} {'fp':>3} {'多vCPU(vm@pcpu)':28} {'TDM@pcpu':16} {'冲突':>4}"
    print(hdr)
    print("-" * len(hdr))
    conflicts = []
    for p in sorted(CFG.glob("*.toml")):
        a = analyze(p, rule)
        multi = ",".join(f"{n}@{pc}" for n, vc, pc in a["multi"]) or "-"
        tdm = ",".join(str(x) for x in a["tdm_pcpus"]) or "-"
        flag = "YES" if a["conflicted"] else "-"
        print(f"{a['name']:38} {a['nvms']:>2} {str(a['has_smmu']):>4} {str(a['fp']):>3} {multi:28} {tdm:16} {flag:>4}")
        if a["conflicted"]:
            conflicts.append((a["name"], a["multi"], a["conflict_pcpus"]))
    print()
    print("## 相交判定（fp 禁用且存在同核多 vCPU 分时）")
    for n, multi, pcpus in conflicts:
        print(f"  冲突: {n}  多vCPU={multi}  复用pcpu={pcpus}")
    print(f"  合计冲突配置数: {len(conflicts)}")
    return 1 if conflicts else 0


if __name__ == "__main__":
    sys.exit(main())
