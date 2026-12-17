#!/usr/bin/env bash
# 前置门执行器 v2（2026-12-17 重写）：以 murus/.github/workflows/ci.yml 为**单一真源**。
#
# 用法：bash review/run-gates.sh          （从任意目录调用均可，脚本自己 cd 到 murus/）
# 输出：review/gates/<YYYYMMDD>-<commit>.log（原始逐条命令与退出码）
#       review/gates/ci-steps-<commit>/     （从 ci.yml 机读提取的每个 run 块，可单独复跑）
# 边界：只在 murus/target/（.gitignore 已覆盖）与 review/gates/ 内产生文件；
#       不修改 murus 任何被跟踪文件，不做 git 写操作（不 add/commit/checkout/clean）。
#
# ── 相对 v1（G1–G9b 手抄版）的三处修正，见 findings/20261217-gate-fidelity-ci-vs-local.md ──
# 1. **步骤同源**：G0 逐个提取 ci.yml 的 `run:` 块做 `bash -n`；G6（集成输出断言）、
#    G10（test-inject）、G11（geiger JSON 硬门 + 集合相等门）直接执行提取出的原文，
#    不再手抄。v1 只抄了 5 条 grep，漏掉 awk，导致 ci.yml 里「注释撇号截断 awk 程序」
#    这类壳层解析缺陷在本机连续两轮判绿（GitHub 上必红）。
# 2. **版本同源**：action 的主版本号跟随其内置工具主版本号（fsfe/reuse-action README）。
#    本机 reuse 6.3.0 只对 `@v6` 有判定力；与 ci.yml 的 tag 主号不一致时记 UNCHECKED(77)，
#    不记 PASS。G9b 的扫描对象改为 `git archive HEAD` 的干净树（等价 CI 的 `git clean -fdx`），
#    避免「工作树里有没有构建产物」改变结论。
# 3. **补缺失步骤**：G10/G11/G12 进脚本；G7a 改为 CI 原参数（不带 --release），
#    旧参数保留为 G7a-r 供跨轮比较；G99 只读自检（评审纪律）。
# 无法同源的项（Actions runner 实跑、真板、cargo-deny action 打包版本）一律记
# 「无法判定」，不写「满足」。
set -uo pipefail

WS=/home/nikos/Home/Documents/Hypervisor
REPO=$WS/murus
OUT=$WS/review/gates
CI=$REPO/.github/workflows/ci.yml

cd "$REPO" || exit 70
mkdir -p "$OUT"
COMMIT=$(git rev-parse --short HEAD)
BRANCH=$(git rev-parse --abbrev-ref HEAD)
LOG=$OUT/$(date +%Y%m%d)-$COMMIT.log
STEPS=$OUT/ci-steps-$COMMIT
TMP=$OUT/tmp-$COMMIT
RUNLOG=$TMP/test-run.log
INJLOG=$TMP/test-inject.log
mkdir -p "$STEPS" "$TMP"
: >"$LOG"
: >"$LOG.rc"

say() { printf '\n==== [%s] %s ====\n' "$(date +%H:%M:%S)" "$*" | tee -a "$LOG"; }
record() { printf '%s|%s|%s\n' "$1" "$2" "$3" >>"$LOG.rc"; }
run() { # run <标签> <备注> <命令...>
  local label=$1 note=$2; shift 2
  say "$label :: $*"
  (cd "$REPO" && "$@") >>"$LOG" 2>&1
  local rc=$?
  printf '[%s] exit=%s  (%s)\n' "$label" "$rc" "$note" | tee -a "$LOG"
  record "$label" "$rc" "$note"
}

# ---- ci.yml 机读提取：步骤名 / uses / run 块（不依赖 PyYAML，按本仓库缩进结构解析）----
python3 - "$CI" "$STEPS" <<'PY'
import os, re, sys

ci, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
lines = open(ci, encoding="utf-8").read().splitlines()
steps, cur, i = [], None, 0
while i < len(lines):
    line = lines[i]
    m = re.match(r"^\s{6}- name:\s*(.+?)\s*$", line)
    if m:
        cur = {"name": m.group(1).strip("'\""), "uses": None, "run": None}
        steps.append(cur)
        i += 1
        continue
    if cur is not None:
        mu = re.match(r"^\s{8}uses:\s*(\S+)\s*$", line)
        if mu:
            cur["uses"] = mu.group(1)
            i += 1
            continue
        mr = re.match(r"^\s{8}run:\s*\|\s*$", line)
        mi = re.match(r"^\s{8}run:\s*(\S.*)$", line)
        if mr:
            i += 1
            block = []
            while i < len(lines):
                l = lines[i]
                if l.strip() == "":
                    block.append("")
                    i += 1
                    continue
                if len(l) - len(l.lstrip(" ")) >= 10:
                    block.append(l[10:])
                    i += 1
                    continue
                break
            cur["run"] = "\n".join(block) + "\n"
            continue
        if mi:
            cur["run"] = mi.group(1) + "\n"
            i += 1
            continue
    i += 1

rows = []
for idx, s in enumerate(steps, 1):
    slug = re.sub(r"[^A-Za-z0-9]+", "-", s["name"]).strip("-").lower()
    fn = f"{idx:02d}-{slug}.sh"
    if s["run"] is not None:
        with open(os.path.join(out, fn), "w", encoding="utf-8") as fh:
            fh.write(s["run"])
    rows.append(f"{idx}\t{s['name']}\t{s['uses'] or '-'}\t{fn if s['run'] is not None else '-'}")
open(os.path.join(out, "index.tsv"), "w", encoding="utf-8").write("\n".join(rows) + "\n")
PY

if [ ! -f "$STEPS/index.tsv" ]; then
  say "致命：ci.yml 提取失败（$CI）"
  exit 71
fi
step_field() { awk -F'\t' -v n="$2" -v c="$1" '$2==n{print $c}' "$STEPS/index.tsv"; }
step_file()  { step_field 4 "$1"; }
step_uses()  { step_field 3 "$1"; }

ver_of() { "$@" 2>/dev/null | head -1; }
rustc_ver=$(ver_of rustc --version)
cargo_ver=$(ver_of cargo --version)
qemu_ver=$(ver_of qemu-system-aarch64 --version)
reuse_bin=$HOME/.local/bin/reuse
[ -x "$reuse_bin" ] || reuse_bin=$(command -v reuse || true)
reuse_ver=$([ -n "$reuse_bin" ] && ver_of "$reuse_bin" --version | sed -nE 's/.*version ([0-9]+\.[0-9]+\.[0-9]+).*/\1/p')
deny_ver=$(ver_of "$HOME/.cargo/bin/cargo-deny" --version)
geiger_ver=$(ver_of "$HOME/.cargo/bin/cargo-geiger" --version)
gdb_ver=$(command -v gdb-multiarch >/dev/null && ver_of gdb-multiarch --version || echo 未安装)
ci_rust=$(grep -oE 'toolchain: [0-9.]+' "$CI" | awk '{print $NF}' | head -1)
ci_geiger=$(grep -oE 'cargo-geiger --locked --version [0-9.]+' "$CI" | awk '{print $NF}' | head -1)
ci_reuse_uses=$(step_uses "REUSE lint")
ci_deny_uses=$(step_uses "cargo deny (license check)")
ci_reuse_major=$(printf '%s' "$ci_reuse_uses" | sed -nE 's#.*@v([0-9]+).*#\1#p')
local_reuse_major=$(printf '%s' "$reuse_ver" | cut -d. -f1)

say "环境与同源前提（结论互认的必需项）"
{
  echo "repo:   $REPO  分支 $BRANCH  commit $COMMIT"
  echo "host:   $(uname -sr)"
  echo "rustc:  $rustc_ver   （ci.yml 要求 $ci_rust）"
  echo "cargo:  $cargo_ver"
  echo "qemu:   $qemu_ver"
  echo "reuse:  ${reuse_ver:-未安装}  ${reuse_bin:-}   （ci.yml: $ci_reuse_uses → 主号 ${ci_reuse_major:-?}）"
  echo "deny:   ${deny_ver:-未安装}   （ci.yml: $ci_deny_uses，打包版本离线不可映射）"
  echo "geiger: ${geiger_ver:-未安装}   （ci.yml 固定 $ci_geiger）"
  echo "gdb:    $gdb_ver"
  echo "actions 版本同源判据：action 主版本号 = 其内置工具主版本号；不一致的门禁记 UNCHECKED(77)，不记 PASS"
} | tee -a "$LOG"

say "ci.yml 步骤清单（机读提取，单一真源）"
awk -F'\t' '{printf "%2s  %-58s %s\n", $1, $2, $3}' "$STEPS/index.tsv" | tee -a "$LOG"

# ---- G0：每个 run 块过 bash -n（专治「YAML 里看不出来、shell 才解析」的引号类缺陷）----
say "G0-ci.yml 语法自检（对每个提取出的 run 块做 bash -n）"
g0rc=0
{
  while IFS=$'\t' read -r idx name uses file; do
    if [ "$file" = "-" ]; then
      printf '%2s  %-58s uses=%s（无 run 块，跳过）\n' "$idx" "$name" "$uses"
      continue
    fi
    if bash -n "$STEPS/$file" 2>>"$LOG"; then
      printf '%2s  %-58s bash -n rc=0\n' "$idx" "$name"
    else
      printf '%2s  %-58s bash -n **FAIL**\n' "$idx" "$name"
      g0rc=1
    fi
  done <"$STEPS/index.tsv"
} >"$TMP/g0.out" 2>&1
cat "$TMP/g0.out" | tee -a "$LOG"
printf '[G0-ci-syntax] exit=%s（任一 run 块解析失败即 1）\n' "$g0rc" | tee -a "$LOG"
record "G0-ci-syntax" "$g0rc" "ci.yml 全部 run 块 bash -n"

# ---- G1–G5：与 ci.yml 同名步骤原文等价（make build / cargo test / doctest / fp-audit / test-run）----
run "G1-build"    "ci.yml: Build hypervisor (cross-compile)"    make build
run "G2-units"    "ci.yml: Host unit tests"                     cargo test -p murus-hv-core
run "G3-doctests" "ci.yml: Doctests"                            cargo test --doc --workspace
run "G4-fp-audit" "ci.yml: fp-audit gate"                       bash tools/fp-audit.sh
# QEMU 的 `-nographic`（mon:stdio）在 stdin 为 pty 而进程组非终端前台组时，tcsetattr 触发
# SIGTTOU 被挂起——表现为 timeout 124 且零输出（2026-12-01 4/4 复现；`</dev/null` 下 8/8 通过）。
# 这是执行器缺陷，不是被测代码缺陷；test-run 不需要终端，故固定重定向 stdin。
# 本轮起单独 tee 到 $RUNLOG：G6 的 CI 断言只读「本次」输出，不再扫整份累积日志。
run "G5-test-run" "ci.yml: Integration test（stdin=/dev/null 修 pty 挂起）" \
  bash -c "set -o pipefail; timeout 30s make test-run </dev/null 2>&1 | tee '$RUNLOG'"

# ---- G6：原样执行 ci.yml 的断言块（grep + awk；路径替换为本次日志）----
cd "$REPO" || exit 70
g6_file=$(step_file "Assert integration output")
g6_rc=76
if [ -n "$g6_file" ] && [ "$g6_file" != "-" ] && [ -s "$RUNLOG" ]; then
  say "G6-CI 断言 :: 原样执行 ci.yml 步骤「Assert integration output」（$STEPS/$g6_file）"
  sed "s#/tmp/test-run.log#$RUNLOG#g" "$STEPS/$g6_file" >"$TMP/g6-assert.sh"
  (cd "$REPO" && bash "$TMP/g6-assert.sh") >>"$LOG" 2>&1
  g6_rc=$?
  printf '[G6-CI-assert] exit=%s（0=五条 grep + awk 单调/量子/双 VM 全过）\n' "$g6_rc" | tee -a "$LOG"
  record "G6-CI-assert" "$g6_rc" "ci.yml 断言块原文（grep+awk）"
else
  say "G6-CI 断言 :: 步骤缺失或本次 test-run 无输出 → 无法判定"
  record "G6-CI-assert" 76 "步骤缺失或 RUNLOG 为空 → 无法判定"
fi
say "G6b-失败关键字（只扫本次 test-run 输出）"
grep -cnE "panic|unexpected sync trap|abort|guest fault|all VMs halted" "$RUNLOG" 2>/dev/null \
  | sed 's/^/命中行数: /' | tee -a "$LOG"

# ---- G5b：稳定性复跑（每次单独落盘，计数不再跨次累计）----
say "G5b-test-run 稳定性复跑 3 次（逐次独立判定）"
for i in 1 2 3; do
  g5b=$TMP/test-run-$i.log
  timeout 30s make test-run </dev/null >"$g5b" 2>&1
  rc=$?
  cat "$g5b" >>"$LOG"
  printf 'G5b#%s exit=%s TEST_PASS=%s\n' "$i" "$rc" "$(grep -c '^\[Murus\] TEST PASS' "$g5b")" | tee -a "$LOG"
done

# ---- G7：clippy 两向。G7a 用 CI 原参数（无 --release）；G7a-r 沿用旧参数供跨轮比较 ----
run "G7a-clippy-cross" "ci.yml: Clippy (cross, aarch64) 原参数" \
  cargo clippy --target aarch64-unknown-none --workspace --lib --bins -- -D warnings
run "G7a-r-clippy-release" "本机补充：v1 沿用的 --release 交叉口径（CI 无此项）" \
  cargo clippy --release --target aarch64-unknown-none --workspace --lib --bins -- -D warnings
run "G7b-clippy-host" "ci.yml: Clippy (host, hv-core all-targets)" \
  cargo clippy -p murus-hv-core --all-targets -- -D warnings

# ---- G8：geiger 表值。G8 = CI 口径（逐 crate manifest、不带 -a）；G8b = 往轮口径 ----
say "G8-geiger 表值（判据取表格 x/y，不取 rc；rc=1 常属 benign「never scanned」warnings）"
export PATH="$HOME/.cargo/bin:$PATH"
if command -v cargo-geiger >/dev/null; then
  for c in hv-core platform-qemu-virt guest-stub; do
    say "G8-geiger[$c] :: CI 口径（无 -a，见 ci.yml 步骤 Unsafe audit）"
    RUSTUP_TOOLCHAIN=1.99.1 CARGO_BUILD_TARGET=aarch64-unknown-none timeout 600 cargo geiger \
      --manifest-path "$REPO/crates/$c/Cargo.toml" >>"$LOG" 2>&1
    printf 'G8-geiger[%s] rc=%s（判据取上表 x/y）\n' "$c" "$?" | tee -a "$LOG"
    say "G8b-geiger[$c] :: 往轮口径（-a --frozen GitHubMarkdown，供跨轮比较）"
    RUSTUP_TOOLCHAIN=1.99.1 CARGO_BUILD_TARGET=aarch64-unknown-none timeout 600 cargo geiger \
      --manifest-path "$REPO/crates/$c/Cargo.toml" --frozen --output-format GitHubMarkdown -a >>"$LOG" 2>&1
    printf 'G8b-geiger[%s] rc=%s\n' "$c" "$?" | tee -a "$LOG"
  done
  # ci.yml 里 G8 也是记录型的（硬判据是 G11a 的 JSON forbids_unsafe 与 G11b 的集合相等）
  record "G8-geiger" 0 "记录型（CI 同）：表值见日志；硬判据在 G11a/G11b"
else
  say "G8-geiger：工具未安装 → 无法判定"
  record "G8-geiger" 75 "工具未安装 → 无法判定"
fi

# ---- G9a：cargo deny（CI 用 EmbarkStudios/cargo-deny-action，打包版本离线不可映射）----
say "G9a-cargo-deny（rc=4=license 被拒；advisories 段需网络，失败须区分网络与策略）"
if command -v cargo-deny >/dev/null; then
  timeout 600 cargo deny check >>"$LOG" 2>&1
  rc=$?
  printf 'G9a-deny rc=%s（ci.yml: %s；本机 %s）\n' "$rc" "$ci_deny_uses" "${deny_ver:-未知}" | tee -a "$LOG"
  record "G9a-deny" "$rc" "ci.yml: $ci_deny_uses；本机 ${deny_ver:-未知}（action 打包版本离线不可映射）"
else
  say "G9a-deny：工具未安装 → 无法判定"
  record "G9a-deny" 75 "工具未安装 → 无法判定"
fi

# ---- G9b：REUSE。干净树（git archive HEAD）+ 主版本号同源才判 PASS ----
say "G9b-reuse :: 干净树扫描（等价 CI 的 git clean -fdx 后 lint）"
if [ -z "$reuse_ver" ]; then
  say "G9b-reuse：本机未安装 reuse → 无法判定"
  record "G9b-reuse" 75 "未安装 → 无法判定"
elif [ -n "$ci_reuse_major" ] && [ "$ci_reuse_major" != "$local_reuse_major" ]; then
  say "G9b-reuse：版本不同源（ci.yml=$ci_reuse_uses ⇒ reuse $ci_reuse_major.x；本机 $reuse_ver）→ 不判 PASS"
  record "G9b-reuse" 77 "版本不同源 action v$ci_reuse_major vs 本机 $reuse_ver → 无法判定"
else
  # 干净树必须落在 git 仓库之外：reuse 会向上发现 .git 并把上层仓库当项目根。
  # 首跑放在 review/gates/tmp-*/tree-HEAD，被 review/ 自己的 .git 劫持，
  # 扫成「MISSING LICENSES」假红（2026-12-17 实测，CAL-20）。
  TREE=$(mktemp -d /tmp/murus-clean-tree.XXXXXX)
  git -C "$REPO" archive --format=tar HEAD | tar -x -C "$TREE"
  nfiles=$(find "$TREE" -type f | wc -l)
  printf 'G9b 干净树：%s 个文件（tracked-only，无构建产物）\n' "$nfiles" | tee -a "$LOG"
  (cd "$TREE" && "$reuse_bin" lint) >>"$LOG" 2>&1
  rc=$?
  printf '[G9b-reuse] exit=%s（版本同源：action v%s ≡ 本机 %s）\n' "$rc" "$local_reuse_major" "$reuse_ver" | tee -a "$LOG"
  record "G9b-reuse" "$rc" "干净树 + 版本同源（action v$local_reuse_major）"
fi

# ---- G10：故障注入回归（ci.yml 原文；本机无 gdb 则无法判定）----
say "G10-test-inject :: ci.yml 步骤「Fault-injection regression」原文"
if command -v gdb-multiarch >/dev/null; then
  inj_file=$(step_file "Fault-injection regression (make test-inject)")
  if [ -n "$inj_file" ] && [ "$inj_file" != "-" ]; then
    sed "s#/tmp/test-inject.log#$INJLOG#g" "$STEPS/$inj_file" >"$TMP/g10-inject.sh"
    (cd "$REPO" && bash "$TMP/g10-inject.sh") >>"$LOG" 2>&1
    rc=$?
    printf '[G10-test-inject] exit=%s（0=注入后 TEST FAIL 且 QEMU rc=4 断言过）\n' "$rc" | tee -a "$LOG"
    record "G10-test-inject" "$rc" "ci.yml 步骤原文"
  else
    say "G10：ci.yml 中找不到该步骤"
    record "G10-test-inject" 76 "ci.yml 步骤缺失 → 无法判定"
  fi
else
  say "G10：本机无 gdb-multiarch → 无法判定（不得记通过）"
  record "G10-test-inject" 75 "无 gdb-multiarch → 无法判定"
fi

# ---- G11：F4 两道硬门（ci.yml 原文；禁写字节码缓存，保护只读纪律）----
run_ci_step() { # run_ci_step <标签> <ci 步骤名> [env 赋值...]
  local label=$1 name=$2; shift 2
  local f; f=$(step_file "$name")
  if [ -z "$f" ] || [ "$f" = "-" ]; then
    say "$label :: ci.yml 中找不到可执行的步骤「$name」→ 无法判定"
    record "$label" 76 "ci.yml 步骤缺失 → 无法判定"
    return 0
  fi
  say "$label :: 原样执行 ci.yml 步骤「$name」"
  (cd "$REPO" && env "$@" RUSTUP_TOOLCHAIN=1.99.1 PYTHONDONTWRITEBYTECODE=1 bash "$STEPS/$f") >>"$LOG" 2>&1
  local rc=$?
  printf '[%s] exit=%s\n' "$label" "$rc" | tee -a "$LOG"
  record "$label" "$rc" "ci.yml 步骤原文"
}
run_ci_step "G11a-geiger-json" "Unsafe hard gate (guest-stub forbids unsafe)" \
  CARGO_BUILD_TARGET=aarch64-unknown-none
run_ci_step "G11b-unsafe-inventory" "Unsafe inventory set-equality (F4)"

# ---- G12：fmt（CI 没有这一步，仅作补充记录；不参与 CI 同源判定）----
run "G12-fmt-check" "本机补充项：CI 无 cargo fmt --check 步骤" cargo fmt --all -- --check

# ---- G99：只读自检（评审纪律：murus 跟踪文件 0 改动）----
say "G99-只读自检"
{
  echo "git status --porcelain -uall 行数: $(git -C "$REPO" status --porcelain -uall | wc -l)"
  echo "git diff HEAD --stat 行数:      $(git -C "$REPO" diff HEAD --stat | wc -l)"
  echo "tools/__pycache__ 目录数:       $(find "$REPO/tools" -name __pycache__ -type d 2>/dev/null | wc -l)"
} | tee -a "$LOG"

say "摘要（抄进 review/log.md §2）"
printf '| 门禁 | 退出码 | 说明 |\n| --- | --- | --- |\n'
while IFS='|' read -r label rc note; do
  printf '| %s | %s | %s |\n' "$label" "$rc" "$note"
done <"$LOG.rc"
echo "原始日志：$LOG"
echo "提取的 CI 步骤：$STEPS/"
echo "分支：$BRANCH  commit：$COMMIT"
