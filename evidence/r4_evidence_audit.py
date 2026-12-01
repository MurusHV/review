#!/usr/bin/env python3
"""Round-4: for inventory rows whose evidence says `self # Safety`, check whether
the owner function actually has a `/// # Safety` doc section and/or an inline
`// SAFETY:` note. Read-only."""
import importlib.util
import re
from pathlib import Path

ROOT = Path("/home/nikos/Home/Documents/Hypervisor/murus")
spec = importlib.util.spec_from_file_location("probe", ROOT / "tools/unsafe_sites.py")
probe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(probe)

inv = [l for l in (ROOT / "tools/unsafe-inventory.tsv").read_text().splitlines()
       if l.strip() and not l.startswith("#")]
header = inv[0].split("\t")
rows = [dict(zip(header, l.split("\t"))) for l in inv[1:]]

self_rows = [r for r in rows if "self # Safety" in r["evidence"]]
print(f"rows total: {len(rows)}; evidence contains 'self # Safety': {len(self_rows)}")

no_doc_no_inline, doc_ok, inline_only = [], [], []
for r in self_rows:
    f = ROOT / "crates" / r["crate"] / "src" / r["file"]
    lines = f.read_text().splitlines()
    fns = [x for x in probe.find_functions(lines) if x[2] == r["fn"]]
    if not fns:
        no_doc_no_inline.append((r, "fn not found"))
        continue
    s, e, _n, _u = fns[0]
    # Contiguous doc/attribute block immediately above the fn (no fixed window).
    j = s - 1
    doc_lines = []
    while j >= 0 and lines[j].strip().startswith(("///", "//!", "#[")):
        doc_lines.append(lines[j])
        j -= 1
    block = "\n".join(doc_lines + lines[s:e + 1])
    has_doc = bool(re.search(r"^\s*///\s*#\s*Safety", block, re.M))
    has_inline = "// SAFETY:" in block
    if has_doc:
        doc_ok.append(r)
    elif has_inline:
        inline_only.append(r)
    else:
        no_doc_no_inline.append((r, "neither doc nor inline"))

print(f"  doc '# Safety' present: {len(doc_ok)}")
print(f"  only inline '// SAFETY:' : {len(inline_only)}")
print(f"  neither                  : {len(no_doc_no_inline)}")
for r, why in no_doc_no_inline:
    print(f"    {r['crate']} {r['file']} {r['fn']} {r['kind']}#{r['seq']}  ({why})")
print("\ninline-only rows (pointer should name the inline note, not 'self # Safety'):")
for r in inline_only:
    print(f"    {r['crate']} {r['file']} {r['fn']} {r['kind']}#{r['seq']}")
