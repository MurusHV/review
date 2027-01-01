#!/usr/bin/env bash
# 前置门执行器 v3（2027-01-01 重写）：以 murus/.github/workflows/ci.yml 为**单一真源**。
#
# 用法：bash review/run-gates.sh          （从任意目录调用均可，脚本自己 cd 到 murus/）
# 输出：review/gates/<YYYYMMDD>-<commit>.log（原始逐条命令与退出码）
#       review/gates/ci-steps-<commit>/     （从 ci.yml 机读提取的每个 run 块，可单独复跑）
# 边界：只在 murus/target/（.gitignore 已覆盖）与 review/gates/ 内产生文件；
#       不修改 murus 任何被跟踪文件，不做 git 写操作（不 add/commit/checkout/clean）。
#
# ── 相对 v2（2026-12-17）的修正，见 findings/20270101-round10-*.md ──
# CI 在 Phase 1 重构中改名/重组了步骤：make test-run 与 test-inject 目标删除；
# build-and-test 改为「Host gates (make check) + 5 个无产物场景」；Linux 场景拆到
# qemu-guest-scenarios job。v2 的 G5/G6/G7a/G10/G11a 仍硬编码旧步骤名与旧命令，
# 2027-01-01 首跑因此得到 2×exit 2/101 + 3×UNCHECKED(76)（记于同目录 run1 日志）。
# v3：
# 1. G5 改为原样执行 ci.yml 步骤「No-artifact scenarios (make test SCENARIO=...)」；
# 2. G6 改为原样执行步骤「Host gates (make check)」；原独立 grep/awk 断言步骤已不存在；
# 3. G7a 采用当前 CI/Makefile 的 `-p` 子集（config-tool 是 host-only，不能进 cross workspace）；
# 4. G8 扩到 4 个 crate（hv-core/platform-qemu-virt/guest-stub/smmu-shim）；
# 5. G10 改为本机补充：qemu-4vm-image-reload-reject（CI 已无 Fault-injection regression
#    步骤；gdb 注入现由该场景承载），缺产物/gdb 记 75/76 不记绿；
# 6. G11a 按新步骤名「Unsafe hard gate (guest-stub and smmu-shim forbid unsafe)」；
# 7. 新增 G13：有 guest 产物时原样执行 qemu-guest-scenarios 的两段场景清单，缺产物记 75；
# 8. 不再保留 G7a-r（旧 cross workspace 参数对重构后的 workspace 结构不适用）。
# 9. （CAL-21，2027-01-01 补）执行提取步骤统一改为 `bash -eo pipefail`：GitHub Actions 的
#    默认 shell 是 `bash -eo pipefail`，而 v3 首跑用 `bash`（无 -e），多行 `run:` 块（如步骤 17
#    的 15 行 make test）中间失败会被后续行掩盖（合成两向证明与逐行复跑见
#    findings/20270101-round10-*.md；首跑日志 20270101-1cafb61 中 G13 为 75 缺产物，
#    补产物后的逐行复跑结果另记 evidence/r10_g13-*）。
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
run_step() { # run_step <标签> <备注> <ci 步骤名> <fallback_rc> [输出文件]
  local label=$1 note=$2 name=$3 fallback=$4 outfile=${5:-}
  local f; f=$(step_file "$name")
  if [ -z "$f" ] || [ "$f" = "-" ]; then
    say "$label :: ci.yml 中找不到可执行的步骤「$name」→ 无法判定"
    record "$label" "$fallback" "ci.yml 步骤缺失 → 无法判定"
    return 0
  fi
  say "$label :: 原样执行 ci.yml 步骤「$name」（$STEPS/$f）"
  if [ -n "$outfile" ]; then
    (cd "$REPO" && env PYTHONDONTWRITEBYTECODE=1 bash -eo pipefail "$STEPS/$f" </dev/null >"$outfile" 2>&1)
    local rc=$?
    cat "$outfile" >>"$LOG"
  else
    (cd "$REPO" && env PYTHONDONTWRITEBYTECODE=1 bash -eo pipefail "$STEPS/$f" </dev/null) >>"$LOG" 2>&1
    local rc=$?
  fi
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

# ---- G1–G4：本机拆分的构建/单测/doctest/fp-audit（CI 已并入「Host gates (make check)」）----
run "G1-build"    "本机补充：release hypervisor 构建（CI 由场景构建）" make build
run "G2-units"    "ci.yml: Host gates 内的 Host unit tests"          cargo test -p murus-hv-core
run "G2b-units-config" "ci.yml: Host gates 内的 config-tool 单测"    cargo test -p murus-config
run "G3-doctests" "ci.yml: Host gates 内的 Doctests"                 cargo test --doc --workspace
run "G4-fp-audit" "ci.yml: Host gates 内的 fp-audit gate"            bash tools/fp-audit.sh

# ---- G5：原样执行 ci.yml 步骤「No-artifact scenarios」（stdin=/dev/null 修 pty 挂起）----
# QEMU 的 `-nographic`（mon:stdio）在 stdin 为 pty 而进程组非终端前台组时，tcsetattr 触发
# SIGTTOU 被挂起；`</dev/null` 下正常。run_step 已固定 </dev/null 与 PYTHONDONTWRITEBYTECODE。
run_step "G5-noartifact" "ci.yml 步骤原文：5 个无产物场景（qemu-4vm/smoke/image-reject/stage2-fault/nested-el2-fault）" \
  "No-artifact scenarios (make test SCENARIO=...)" 76 "$RUNLOG"
say "G5b-失败关键字（只扫本次无产物场景输出）"
grep -cnE "panic|unexpected sync trap|abort|guest fault|all VMs halted" "$RUNLOG" 2>/dev/null \
  | sed 's/^/命中行数: /' | tee -a "$LOG"

# ---- G6：原样执行 ci.yml 步骤「Host gates (make check)」----
run_step "G6-make-check" "ci.yml 步骤原文：make check（fmt/clippy/单测/check-rename/traceability/fp-audit/unsafe/deny/geiger/reuse）" \
  "Host gates (make check)" 76

# ---- G7：clippy（与 Makefile/CI 的 -p 子集一致；config-tool 为 host-only）----
run "G7a-clippy-cross" "Makefile/CI: cross clippy（hv-core/platform-qemu-virt/guest-stub/smmu-shim）" \
  cargo clippy --target aarch64-unknown-none -p murus-hv-core -p murus-platform-qemu-virt -p murus-guest-stub -p murus-smmu-shim --lib --bins -- -D warnings
run "G7b-clippy-host" "Makefile/CI: host clippy（hv-core all-targets）" \
  cargo clippy -p murus-hv-core --all-targets -- -D warnings
run "G7c-clippy-config" "Makefile/CI: host clippy（config-tool all-targets）" \
  cargo clippy -p murus-config --all-targets -- -D warnings

# ---- G8：geiger 表值。G8 = CI 口径（逐 crate manifest、不带 -a）；G8b = 往轮口径 ----
say "G8-geiger 表值（判据取表格 x/y，不取 rc；rc=1 常属 benign「never scanned」warnings）"
export PATH="$HOME/.cargo/bin:$PATH"
if command -v cargo-geiger >/dev/null; then
  for c in hv-core platform-qemu-virt guest-stub smmu-shim; do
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

# ---- G10：故障注入回归（CI 已删除 test-inject 步骤；改跑 ci.yml 场景清单里的 gdb 注入场景）----
say "G10-image-reload-reject :: 本机补充：qemu-4vm-image-reload-reject（gdb 注入 + reset_vm 校验）"
if command -v gdb-multiarch >/dev/null; then
  if [ -f "$WS/tarball/artifacts/guest1-linux.img" ] && [ -f "$WS/tarball/artifacts/primacy-stub.img" ] && [ -f "$REPO/target/murus-images/smmu-shim.mimg" ]; then
    (cd "$REPO" && env PYTHONDONTWRITEBYTECODE=1 timeout 300 make test SCENARIO=qemu-4vm-image-reload-reject </dev/null) >>"$LOG" 2>&1
    rc=$?
    printf '[G10-image-reload-reject] exit=%s\n' "$rc" | tee -a "$LOG"
    record "G10-image-reload-reject" "$rc" "本机补充：ci.yml qemu-guest-scenarios 清单内的 gdb 注入场景"
  else
    say "G10：缺 guest 产物或 shim 镜像 → 无法判定"
    record "G10-image-reload-reject" 75 "缺 guest 产物 → 无法判定"
  fi
else
  say "G10：本机无 gdb-multiarch → 无法判定（不得记通过）"
  record "G10-image-reload-reject" 75 "无 gdb-multiarch → 无法判定"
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
  (cd "$REPO" && env "$@" RUSTUP_TOOLCHAIN=1.99.1 PYTHONDONTWRITEBYTECODE=1 bash -eo pipefail "$STEPS/$f") >>"$LOG" 2>&1
  local rc=$?
  printf '[%s] exit=%s\n' "$label" "$rc" | tee -a "$LOG"
  record "$label" "$rc" "ci.yml 步骤原文"
}
run_ci_step "G11a-geiger-json" "Unsafe hard gate (guest-stub and smmu-shim forbid unsafe)" \
  CARGO_BUILD_TARGET=aarch64-unknown-none
run_ci_step "G11b-unsafe-inventory" "Unsafe inventory set-equality (F4)"

# ---- G12：fmt（CI 间接经 make check 执行；本机单独记录）----
run "G12-fmt-check" "Makefile/CI make check 内的 cargo fmt --check" cargo fmt --all -- --check

# ---- G13：有 guest 产物时原样执行 qemu-guest-scenarios 的两段场景清单 ----
say "G13-guest-scenarios :: ci.yml qemu-guest-scenarios 的两段场景清单（需 tarball/artifacts）"
if [ -f "$WS/tarball/artifacts/guest1-linux.img" ] && [ -f "$WS/tarball/artifacts/service-linux.img" ] && [ -f "$WS/tarball/artifacts/guest2-linux.img" ]; then
  g13_rc=0
  for stepname in "Four-VM guest scenarios (make test SCENARIO=...)" \
                  "Console scenarios, default and non-default escape"; do
    f=$(step_file "$stepname")
    if [ -z "$f" ] || [ "$f" = "-" ]; then
      say "G13 :: ci.yml 中找不到可执行的步骤「$stepname」→ 无法判定（rc 记 76）"
      record "G13-guest-scenarios" 76 "ci.yml 步骤缺失 → 无法判定"
      g13_rc=76
      continue
    fi
    say "G13 :: 原样执行 ci.yml 步骤「$stepname」（$STEPS/$f）"
    g13log=$TMP/g13-$(printf '%s' "$f" | cut -d- -f1).log
    (cd "$REPO" && env PYTHONDONTWRITEBYTECODE=1 bash -eo pipefail "$STEPS/$f" </dev/null >"$g13log" 2>&1)
    rc=$?
    cat "$g13log" >>"$LOG"
    printf '[G13 %s] exit=%s\n' "$stepname" "$rc" | tee -a "$LOG"
    [ "$rc" -eq 0 ] || g13_rc=$rc
  done
  record "G13-guest-scenarios" "$g13_rc" "ci.yml 步骤原文：15 个四 VM 场景 + 4 个 console 场景"
else
  say "G13：tarball/artifacts 缺角色镜像 → 无法判定"
  record "G13-guest-scenarios" 75 "缺 guest 产物 → 无法判定"
fi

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
