#!/usr/bin/env python3
"""Round-4 F4 inventory audit: does each `evidence` pointer resolve?

unsafe_check.py proves set equality + non-empty evidence. It cannot tell whether
`self # Safety` points at a section that exists. This script checks:
  A. sites whose owner function has no `# Safety` doc section;
  B. UNATTRIBUTED rows (macro templates / const context) — evidence must name
     the macro, not `self # Safety`;
  C. category distribution + expansion claims vs actual macro call sites;
  D. every site's own line, with category, for eyeballing mis-classification.
Read-only; writes nothing.
"""
import importlib.util
import re
import sys
from pathlib import Path

ROOT = Path("/home/nikos/Home/Documents/Hypervisor/murus")
TOOLS = ROOT / "tools"

spec = importlib.util.spec_from_file_location("probe", TOOLS / "unsafe_sites.py")
probe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(probe)


def doc_block(lines, start_idx):
    """Return the contiguous `///`/`//!`/`#[...]` block immediately above start."""
    j = start_idx - 1
    out = []
    while j >= 0:
        s = lines[j].strip()
        if s.startswith("///") or s.startswith("//!") or s.startswith("#["):
            out.append(s)
            j -= 1
            continue
        break
    return list(reversed(out))


def has_safety(lines, fn_start, fn_end):
    # Doc section may sit above the fn (usual) or be the fn's inner docs.
    if any(re.match(r"\s*///\s*#\s*Safety", l) for l in doc_block(lines, fn_start)):
        return True
    return any(re.match(r"\s*///\s*#\s*Safety", l) for l in lines[fn_start:fn_end + 1])


def main():
    rows = probe.collect(str(ROOT))
    site_by_key = {}
    for crate, rel, _t, _u, raw in rows:
        for idx, kind, owner in raw:
            if kind == "unsafe-attr":
                continue
            site_by_key.setdefault((crate, rel.split("/src/", 1)[1], owner, kind), []).append(idx)

    inv_lines = [l for l in (TOOLS / "unsafe-inventory.tsv").read_text().splitlines()
                 if l.strip() and not l.startswith("#")]
    header = inv_lines[0].split("\t")
    entries = []
    for line in inv_lines[1:]:
        parts = line.split("\t")
        assert len(parts) == 8, line
        entries.append(dict(zip(header, parts)))

    no_safety, unattributed_bad, bad_cat = [], [], []
    for e in entries:
        f = ROOT / "crates" / e["crate"] / "src" / e["file"]
        lines = f.read_text().splitlines()
        # locate the owning fn: use probe's find_functions
        fns = probe.find_functions(lines)
        owner = e["fn"]
        span = [x for x in fns if x[2] == owner]
        if owner == "UNATTRIBUTED":
            if "self # Safety" in e["evidence"]:
                unattributed_bad.append(e)
            continue
        if not span:
            no_safety.append((e, "fn not found by probe"))
            continue
        ok = any(has_safety(lines, s, en) for s, en, _n, _u in span)
        if not ok:
            no_safety.append((e, "no '# Safety' doc section"))
        # category sanity: a fn whose only unsafe is a block should not be
        # labelled extern-asm-decl unless the line really is extern-related
        idxs = site_by_key.get((e["crate"], e["file"], e["fn"], e["kind"]), [])
        if e["category"] == "extern-asm-decl" and idxs:
            src = lines[idxs[int(e["seq"]) - 1]] if len(idxs) >= int(e["seq"]) else ""
            if "extern" not in src and "asm" not in src:
                bad_cat.append((e, src.strip()[:70]))

    print(f"inventory rows: {len(entries)}")
    from collections import Counter
    print("categories:", dict(Counter(e["category"] for e in entries)))
    print("kinds:", dict(Counter(e["kind"] for e in entries)))
    print(f"\n[A] rows whose fn has no '# Safety' section: {len(no_safety)}")
    for e, why in no_safety:
        print(f"  {e['crate']} {e['file']} {e['fn']} {e['kind']}#{e['seq']}  <- {why}")
    print(f"\n[B] UNATTRIBUTED rows pointing at 'self # Safety': {len(unattributed_bad)}")
    for e in unattributed_bad:
        print(f"  {e['crate']} {e['file']} #{e['seq']} evidence={e['evidence']!r}")
    print(f"\n[C] extern-asm-decl rows whose line has neither 'extern' nor 'asm': {len(bad_cat)}")
    for e, src in bad_cat:
        print(f"  {e['crate']} {e['file']} {e['fn']}#{e['seq']}: {src}")

    mrs = len(re.findall(r"\bmrs!", (ROOT / "crates/hv-core/src/arch/sysregs.rs").read_text()))
    msr = len(re.findall(r"\bmsr!", (ROOT / "crates/hv-core/src/arch/sysregs.rs").read_text()))
    print(f"\n[D] macro call sites in arch/sysregs.rs: mrs! {mrs}  msr! {msr} (inventory claims 24/20)")
    for e in entries:
        if e["expansion"] not in ("-", ""):
            print(f"  expansion claim: {e['file']}#{e['seq']} {e['kind']} -> {e['expansion']}")


if __name__ == "__main__":
    main()
