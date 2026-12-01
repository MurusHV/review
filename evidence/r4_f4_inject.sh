#!/usr/bin/env bash
# Round-4 F4 four-state injection, run inside .firecrawl/rc/mut (isolated copy).
# Never touches murus/.  Baseline: 61 sites == 61 inventory rows.
set -u
cd "$(dirname "$0")/mut" || exit 1
LOG=../r4_f4_inject.log
: > "$LOG"
LIB=crates/hv-core/src/lib.rs
INV=tools/unsafe-inventory.tsv
cp "$LIB" /tmp/r4_lib.bak
cp "$INV" /tmp/r4_inv.bak
run() {
  echo "--- $1 ---" >>"$LOG"
  PYTHONDONTWRITEBYTECODE=1 python3 tools/unsafe_check.py >>"$LOG" 2>&1
  echo "rc=$?" >>"$LOG"
}
echo "=== F4 四态注入（副本 .firecrawl/rc/mut，基线 61/61）===" >>"$LOG"
run state0_baseline
cat >> "$LIB" <<'EOF'

/// Round-4 injection probe (temporary).
pub fn r4_probe() {
    unsafe { core::arch::asm!("nop") }
}
EOF
run state1_add_code_no_row
printf 'hv-core\tlib.rs\tr4_probe\tunsafe-block\t1\tasm\tself # Safety\t-\n' >> "$INV"
run state2_add_row_synced
cp /tmp/r4_lib.bak "$LIB"
run state3_remove_code_keep_row
cp /tmp/r4_inv.bak "$INV"
run state4_restore
rm -f /tmp/r4_lib.bak /tmp/r4_inv.bak
cat "$LOG"
