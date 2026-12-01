#!/usr/bin/env bash
# 前置门执行器：在本机复现 murus/.github/workflows/ci.yml 的步骤 + 策略文档 §4 的其余门禁。
#
# 用法：bash review/run-gates.sh          （从任意目录调用均可，脚本自己 cd 到 murus/）
# 输出：review/gates/<YYYYMMDD>-<commit>.log（原始逐条命令与退出码），末尾打印可直接抄进 log.md §2 的摘要
# 边界：只在 murus/target/（.gitignore 已覆盖）内产生构建产物；不修改仓库任何被跟踪文件，不做 git 写操作。
set -uo pipefail

WS=/home/nikos/Home/Documents/Hypervisor
REPO=$WS/murus
OUT=$WS/review/gates
# 2026-11-28 14:2x 修正：脚本主体必须一开始就进仓库。此前只有 run() 内部子 shell cd，
# 导致脚本里所有不走 run() 的裸命令（G5b 循环、G8 geiger、G9a deny）都在 $WS 根执行：
#   G5b → make: 没有规则可制作目标“test-run”（假 rc=2）
#   G9a → cargo-deny: the directory .../Hypervisor doesn't contain a Cargo.toml file（假 rc=1）
#   G8  → rustup 按 $WS 解析工具链得到 default=stable，stable 未装 aarch64-unknown-none → E0463 can't find crate for core（假 rc=1）
# 这三条都是执行器缺陷，不是被审仓库缺陷，第一轮日志中的对应 rc 一律作废。
cd "$REPO" || exit 70
mkdir -p "$OUT"
COMMIT=$(git -C "$REPO" rev-parse --short HEAD)
LOG=$OUT/$(date +%Y%m%d)-$COMMIT.log
: >"$LOG"

say() { printf '\n==== [%s] %s ====\n' "$(date +%H:%M:%S)" "$*" | tee -a "$LOG"; }
run() { # run <标签> <命令...>
  local label=$1; shift
  say "$label :: $*"
  (cd "$REPO" && "$@") >>"$LOG" 2>&1
  local rc=$?
  printf '[%s] exit=%s\n' "$label" "$rc" | tee -a "$LOG"
  printf '%s|%s\n' "$label" "$rc" >>"$LOG.rc"
}

rm -f "$LOG.rc"
say "环境版本（结论互认的前提，必须入日志）"
{
  echo "host: $(uname -sr)"
  echo "rustc: $(rustc --version 2>&1)"
  echo "cargo: $(cargo --version 2>&1)"
  echo "qemu: $(qemu-system-aarch64 --version 2>&1 | head -1)"
  echo "llvm-objdump(toolchain): $(ls ~/.rustup/toolchains/1.99.1-*/lib/rustlib/*/bin/llvm-objdump 2>/dev/null || echo 无)"
  echo "objdump(host): $(command -v objdump || echo 无)"
  echo "cargo-geiger: $(command -v cargo-geiger || ls ~/.cargo/bin/cargo-geiger 2>/dev/null || echo 未安装)"
  echo "cargo-deny: $(command -v cargo-deny || ls ~/.cargo/bin/cargo-deny 2>/dev/null || echo 未安装)"
  echo "reuse: $(command -v reuse || echo 未安装)"
} | tee -a "$LOG"

run "G1-build" make build
run "G2-units" cargo test -p murus-hv-core
run "G3-doctests" cargo test --doc --workspace
run "G4-fp-audit" bash tools/fp-audit.sh
# 2026-12-01 修正：QEMU 的 `-nographic`（mon:stdio）在 stdin 为 pty 而进程组
# 非终端前台组时，tcsetattr 触发 SIGTTOU 被挂起——表现为 timeout 124 且零输出（本轮
# G5/G5b 4/4 复现；`< /dev/null` 与管道 stdin 下 8/8 通过）。这不是被测代码缺陷，
# 是执行器缺陷；test-run 不需要终端，故固定重定向 stdin。
run "G5-test-run" bash -c 'timeout 30s make test-run </dev/null'

say "G6-CI 输出断言（照抄 ci.yml 的 grep 项）"
for pat in "running at EL2" '\[switch 1[01]\]' "vm=0 counter=" "vm=1 counter=" "TEST PASS"; do
  if grep -qE "$pat" "$LOG"; then echo "命中: $pat"; else echo "未命中: $pat"; fi
done | tee -a "$LOG"
say "G6b-失败关键字（出现即为问题）"
grep -cnE "panic|unexpected sync trap|abort" "$LOG" | sed 's/^/命中行数: /' | tee -a "$LOG"

# clippy 必须分两次跑：交叉目标（aarch64-unknown-none）上不存在 std/test，
# 用 --all-targets 会把 #[test] 代码编进交叉构建，产生成百条 "cannot find crate for std/test" 伪报（2026-11-28 实测踩过）。
say "G5b-test-run 稳定性复跑（首次出现 timeout 124 且零输出，需判定是 flake 还是缺陷）"
for i in 1 2 3; do
  timeout 30s make test-run </dev/null >>"$LOG" 2>&1; rc=$?
  # 2026-12-01 修正：原写法 `grep -c 'TEST PASS' "$LOG"` 会把 G6 自己打印的
  # “未命中: TEST PASS”也算进去，导致 QEMU 零输出时仍报 TEST_PASS=1（本轮实测踩中）。
  # 改为锚定行首的真实判决行。
  printf 'G5b#%s exit=%s TEST_PASS=%s\n' "$i" "$rc" "$(grep -c '^\[Murus\] TEST PASS' "$LOG")" | tee -a "$LOG"
done

run "G7a-clippy-cross" cargo clippy --release --target aarch64-unknown-none --workspace --lib --bins -- -D warnings
run "G7b-clippy-host" cargo clippy -p murus-hv-core --all-targets -- -D warnings
say "G8-geiger / G9-许可合规：本机无工具则记「无法判定」，不得当作通过"
# --- 2026-11-28 11:19 重写（工具已装：cargo-geiger、cargo-deny 走 cargo install；reuse 6.3.0 走 pip --user）---
# 教训 1：原来的 `cargo geiger`（不带目标、在 virtual workspace 根跑）会得到 **假绿**——
#   geiger 实际按 host 构建，hv-core 里 #[cfg(target_arch = "aarch64")] 的 boot/arch 整层被 cfg 掉，
#   报告成 "0/15 函数、0/290 表达式" 且符号是 ❓（像是干净）。必须显式 CARGO_BUILD_TARGET=aarch64-unknown-none。
# 教训 2：根清单是 virtual manifest，geiger 直接拒绝 → 必须逐 crate 传 **绝对** --manifest-path。
# 教训 3：geiger 的报告正常时也可能 rc=1（"WARNING: Dependency file was never scanned: <root>/Cargo.toml" → "error: Found 1 warnings"），
#   所以 G8 的判据取表格里的 x/y，不取退出码。
export PATH="$HOME/.cargo/bin:$PATH"
if command -v cargo-geiger >/dev/null; then
  # 必须显式锁 1.99.1：cargo-geiger 是真二进制（非 rustup shim），不走 rust-toolchain.toml 的目录解析，
  # 会回落到 default=stable，而 stable 未装 aarch64-unknown-none → 三个 crate 全部 E0463 假红。
  for c in hv-core platform-qemu-virt guest-stub; do
    RUSTUP_TOOLCHAIN=1.99.1 CARGO_BUILD_TARGET=aarch64-unknown-none timeout 600 cargo geiger \
      --manifest-path "$REPO/crates/$c/Cargo.toml" --frozen --output-format GitHubMarkdown -a >>"$LOG" 2>&1
    printf 'G8-geiger[%s] rc=%s（判据取上表 x/y，不取 rc）\n' "$c" "$?" | tee -a "$LOG"
  done
else
  echo "G8-geiger: 工具未安装 → 无法判定" | tee -a "$LOG"
fi

say "G9a-cargo-deny（判据：先看仓库有无 deny.toml，再看 rc；rc=1 需区分 advisories/bans/licenses 哪一段红）"
if command -v cargo-deny >/dev/null; then
  timeout 600 cargo deny check >>"$LOG" 2>&1; echo "G9a-deny rc=$?（4=license 被拒）" | tee -a "$LOG"
else
  echo "G9a-deny: 工具未安装 → 无法判定" | tee -a "$LOG"
fi

say "G9b-reuse（ADR-011 许可边界唯一可机判的门禁；cargo-deny 覆盖不到仓库内的非 Rust 资料）"
if [ -x "$HOME/.local/bin/reuse" ]; then
  (cd "$REPO" && "$HOME/.local/bin/reuse" lint) >>"$LOG" 2>&1
  echo "G9b-reuse rc=$?" | tee -a "$LOG"
else
  echo "G9b-reuse: 未安装（pip install --user reuse）→ 无法判定" | tee -a "$LOG"
fi

say "摘要（抄进 review/log.md §2）"
echo "| 门禁 | 退出码 |"
echo "| --- | --- |"
[ -f "$LOG.rc" ] && while IFS='|' read -r label rc; do echo "| $label | $rc |"; done <"$LOG.rc"
echo "原始日志：$LOG"
echo "commit：$COMMIT"
