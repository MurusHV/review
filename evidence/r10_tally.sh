#!/usr/bin/env bash
# 第十轮（murus/ develop @ 1cafb61，Phase 1.5 / ADR-019 四 VM 独立镜像）汇总数复算脚本 · CAL-06 的落成物
#
# 作用：把 findings/20270101-round10-phase1-5-verification.md 的 §1 结论列、§3／§2 N 标题、
#       §4 门禁表、§5 观察、§6 无法判定、§8 取证索引逐项机判，并与现场复算（artifacts SHA、
#       四角色镜像互异、gates rc 文件、run-gates 管道化、G13 逐行汇总、murus HEAD/干净度）
#       对照，共 25 项期望。
# 作用域纪律（CAL-05）：每条统计先用 sed 截取小节再取列，禁止全文匹配。
# 行首模式里的竖线一律写成 `[|]` 而不是 `\|`（awk -v 会降级反斜杠，见 log.md §3）。
# 字段号注意：`-F'|'` 下 `| a | b |` 的 $1 为空串，故「第 N 列表格」的判定列在 $N+1。
# 用法：bash r10_tally.sh [报告路径]   默认取 ../findings/20270101-round10-phase1-5-verification.md
# 退出码：0＝25 项期望值全部一致；1＝有不一致（表被增删行或汇报数字过期）
set -u
D=$(cd "$(dirname "$0")" && pwd)
F=${1:-"$D/../findings/20270101-round10-phase1-5-verification.md"}
M=$D/../../murus
[ -r "$F" ] || { echo "找不到报告：$F" >&2; exit 2; }

sec() { sed -n "/$1/,/$2/p" "$F"; }
col() {
  sec "$1" "$2" | awk -F'|' -v re="$3" -v c="$4" \
    '$0 ~ re { v=$c; gsub(/^[ \t]+|[ \t]+$/, "", v); print v }'
}

rc=0
n() { grep -c . <<<"$1"; }
c() { grep -c -e "$2" <<<"$1" || true; }

# §1 表 4 列：# | 判据（来源） | 实测 | 结论  -> 结论在 $5
T1=$(col '^## 1\.' '^## 2\.' '^[|] [0-9]+ [|]' 5)
# §4 表 3 列：门禁 | rc | 关键输出  -> rc 在 $3
T4=$(col '^## 4\.' '^## 5\.' '^[|] G[0-9]' 3)
# §5 观察表 O-1.. 行数；§6 无判定 bullet 行数；§8 取证索引 `r10_` 行数
T5=$(sec '^## 5\.' '^## 6\.' | grep -cE '^[|] O-[0-9]' || true)
T6=$(sec '^## 6\.' '^## 7\.' | grep -cE '^- ' || true)
T8=$(sec '^## 8\.' '^## 9\.' | grep -cE '^[|] `r10_' || true)

# 全文 N 标题（§2 两条 + §3 三条）
NALL=$(grep -cE '^### N-[0-9]+' "$F" || true)
NP1=$(grep -cE '^### N-[0-9]+（P1）' "$F" || true)
NP2=$(grep -cE '^### N-[0-9]+（P2）' "$F" || true)
NP3=$(grep -cE '^### N-[0-9]+（P3）' "$F" || true)

printf '§1 需求层        行数 %s  成立(含括注) %s  部分成立 %s  未完全成立 %s\n' \
  "$(n "$T1")" "$(grep -cE '^成立' <<<"$T1" || true)" "$(c "$T1" '部分成立')" "$(c "$T1" '未完全成立')"
printf '§4 门禁表        行数 %s  rc 全绿型 %s  rc=75 %s\n' \
  "$(n "$T4")" "$(grep -cE '^0([ ／/]*0)*$' <<<"$T4" || true)" "$(c "$T4" '^75$')"
printf 'N 条目           P1 %s  P2 %s  P3 %s  合计 %s\n' "$NP1" "$NP2" "$NP3" "$NALL"
printf '§5／§6／§8       观察 %s  无法判定 %s  取证索引 %s\n' "$T5" "$T6" "$T8"

# --- 现场复算（绑定 murus @ 1cafb61 与 tarball/artifacts）---
ART=$(cd "$D/../../tarball/artifacts" 2>/dev/null && LC_ALL=C sha256sum -c SHA256SUMS 2>/dev/null)
ART_OK=$(grep -c ': OK$' <<<"$ART" || true)
(cd "$D/../../tarball/artifacts" 2>/dev/null && LC_ALL=C sha256sum -c SHA256SUMS >/dev/null 2>&1); ART_RC=$?
ART_DIST=$(sha256sum "$D"/../../tarball/artifacts/{primacy-stub.img,service-linux.img,guest1-linux.img,guest2-linux.img} 2>/dev/null \
  | awk '{print $1}' | sort -u | wc -l)
GATE_FILE="$D/../gates/20270101-1cafb61.log.rc"
if [ -r "$GATE_FILE" ]; then
  GATE_LINES=$(grep -c . "$GATE_FILE" || true)
  GATE_BAD=$(awk -F'|' '$2 != "0" {k++} END {print k+0}' "$GATE_FILE")
else
  GATE_LINES=missing; GATE_BAD=missing
fi
PIPE_SH=$(grep -cE 'bash -eo pipefail "\$STEPS' "$D/../run-gates.sh" || true)
EVID=$(ls "$D"/r10_* 2>/dev/null | grep -vc 'r10_tally.sh$' || true)
EVID_ALL=$(ls "$D"/r10_* 2>/dev/null | wc -l)
G13="$D/r10_g13-summary.txt"
G13_ALL=$(grep -c '^RC=' "$G13" 2>/dev/null || true)
G13_OK=$(grep -c '^RC=0' "$G13" 2>/dev/null || true)
G13_BAD=$(grep -c '^RC=2' "$G13" 2>/dev/null || true)
M_HEAD=$(git -C "$M" rev-parse --short HEAD 2>/dev/null || echo missing)
M_DIRTY=$(git -C "$M" status --porcelain -uall 2>/dev/null | wc -l)
printf '现场复算         artifacts OK %s  rc %s  角色镜像互异 %s\n' "$ART_OK" "$ART_RC" "$ART_DIST"
printf '                 gates 行 %s  非 0 行 %s  pipefail 命令位 %s\n' "$GATE_LINES" "$GATE_BAD" "$PIPE_SH"
printf '                 G13 逐行 %s（rc0 %s / rc2 %s） r10 件 %s（不含 tally 脚本 %s）\n' \
  "$G13_ALL" "$G13_OK" "$G13_BAD" "$EVID_ALL" "$EVID"
printf '                 murus HEAD %s  脏行 %s\n' "$M_HEAD" "$M_DIRTY"

echo "=== 期望值对照（报告汇总数）==="
exp() { [ "$2" = "$3" ] && echo "  ok   $1 = $2" || { echo "  MISMATCH $1 实测 $2 / 期望 $3"; rc=1; }; }
exp "§1 行数"             "$(n "$T1")"                                  11
exp "§1 成立(含括注)"     "$(grep -cE '^成立' <<<"$T1" || true)"        8
exp "§1 部分成立"         "$(c "$T1" '部分成立')"                        2
exp "§1 未完全成立"       "$(c "$T1" '未完全成立')"                      1
exp "§4 门禁行数"         "$(n "$T4")"                                  14
exp "§4 rc 全绿型"        "$(grep -cE '^0([ ／/]*0)*$' <<<"$T4" || true)" 10
exp "§4 rc=75"            "$(c "$T4" '^75$')"                            1
exp "N 合计"              "$NALL"                                        5
exp "N P1"                "$NP1"                                         2
exp "N P2"                "$NP2"                                         2
exp "N P3"                "$NP3"                                         1
exp "§5 观察"             "$T5"                                          4
exp "§6 无法判定"         "$T6"                                          3
exp "§8 取证索引"         "$T8"                                          15
exp "artifacts SHA OK"    "$ART_OK"                                     22
exp "artifacts 校验 rc"   "$ART_RC"                                      0
exp "四角色镜像互异"      "$ART_DIST"                                    4
exp "gates rc 行"         "$GATE_LINES"                                 19
exp "gates 非 0 行"       "$GATE_BAD"                                    2
exp "run-gates pipefail"  "$PIPE_SH"                                     4
exp "G13 逐行"            "$G13_ALL"                                    19
exp "G13 rc=0"            "$G13_OK"                                     16
exp "G13 rc=2"            "$G13_BAD"                                     3
exp "murus HEAD"          "$M_HEAD"                             1cafb61
exp "murus 脏行"          "$M_DIRTY"                                     0
exit $rc
