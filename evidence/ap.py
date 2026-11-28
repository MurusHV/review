#!/usr/bin/env python3
# ap.py SECTION -- append stdin lines to the end of the markdown table under "## SECTION"
import sys
P="/home/nikos/Home/Documents/Hypervisor/review/findings/20261128-milestone-regression-concurrency.md"
sec=sys.argv[1]
new=[l.rstrip("\n") for l in sys.stdin.read().splitlines() if l.strip()]
src=open(P).read().splitlines()
try:
    h=next(i for i,l in enumerate(src) if l.strip().startswith("## ") and sec in l)
except StopIteration:
    sys.exit("section not found: "+sec)
last=None
for i in range(h+1,len(src)):
    s=src[i]
    if s.startswith("|"): last=i
    elif last is not None and s.strip()=="" : continue
    elif s.startswith("## "): break
    elif last is not None: break
if last is None: sys.exit("no table under "+sec)
open(P,"w").write("\n".join(src[:last+1]+new+src[last+1:])+"\n")
print("inserted %d row(s) under %s after line %d"%(len(new),sec,last+1))
