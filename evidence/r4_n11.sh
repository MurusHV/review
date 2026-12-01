#!/usr/bin/env bash
# Round-4 N-11 injection: workspace `missing_docs = "deny"` must be live.
# Runs in the isolated copy (.firecrawl/rc/mut); never touches murus/.
set -u
cd "$(dirname "$0")/mut" || exit 1
LOG=../r4_n11.log
: > "$LOG"
LIB=crates/hv-core/src/lib.rs
cp "$LIB" /tmp/r4_n11_lib.bak
echo "=== N-11：加一个无文档 pub fn，clippy（同 CI 的 host 命令）应报 missing documentation ===" >>"$LOG"
printf '\npub fn r4_undoc() {}\n' >> "$LIB"
echo "--- with undocumented pub fn ---" >>"$LOG"
cargo clippy -p murus-hv-core --all-targets -- -D warnings >>"$LOG" 2>&1
echo "clippy_rc=$?" >>"$LOG"
cp /tmp/r4_n11_lib.bak "$LIB"
rm -f /tmp/r4_n11_lib.bak
echo "--- restored ---" >>"$LOG"
cargo clippy -p murus-hv-core --all-targets -- -D warnings >>"$LOG" 2>&1
echo "clippy_rc=$?" >>"$LOG"
tail -25 "$LOG"
