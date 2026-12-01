#!/usr/bin/env bash
# Round-4 C2 injection: Makefile derives -m from RAM_SIZE_MIB in memory.rs.
# Runs in the isolated copy (.firecrawl/rc/mut); never touches murus/.
set -u
cd "$(dirname "$0")/mut" || exit 1
LOG=../r4_c2.log
: > "$LOG"
MEM=crates/platform-qemu-virt/src/memory.rs
cp "$MEM" /tmp/r4_mem.bak
echo "=== C2：单一真值 RAM_SIZE_MIB -> Makefile -m (反向注入三态) ===" >>"$LOG"
echo "--- state0: 原样 2048 ---" >>"$LOG"
make -n test-run 2>&1 | grep -E '^[[:space:]]*-m |qemu-system' | head -4 >>"$LOG"
echo "--- state1: 常量改 1024（README/代码未动）---" >>"$LOG"
sed -i 's/^const RAM_SIZE_MIB: u64 = 2048;/const RAM_SIZE_MIB: u64 = 1024;/' "$MEM"
make -n test-run 2>&1 | grep -E '^[[:space:]]*-m |qemu-system' | head -4 >>"$LOG"
echo "--- state2: 常量改名（Makefile 的 sed 不再匹配）---" >>"$LOG"
cp /tmp/r4_mem.bak "$MEM"
sed -i 's/^const RAM_SIZE_MIB: u64 = 2048;/const RAM_MIB_TYPO: u64 = 2048;/' "$MEM"
make -n test-run >>"$LOG" 2>&1
echo "make_rc=$?" >>"$LOG"
cp /tmp/r4_mem.bak "$MEM"
rm -f /tmp/r4_mem.bak
echo "--- state3: 恢复 ---" >>"$LOG"
make -n test-run 2>&1 | grep -E '^[[:space:]]*-m |qemu-system' | head -4 >>"$LOG"
cat "$LOG"
