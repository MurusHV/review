#!/usr/bin/env bash
# 第十一轮（murus/ develop @ 1cafb61，Phase 1 / M1–M5 首次功能核实）汇总数复算脚本 · CAL-06／CAL-22 的落成物
#
# 作用：把 findings/20270102-round11-phase1-m1-m5-verification.md 的 §1 结论列、§2／§3 N 标题、
#       §4 门禁表、§5 观察、§6 无法判定、§8 取证索引逐项机判，并与现场复算（配置×FP 矩阵冲突数、
#       19 场景复跑、陈旧引用计数、四仓 HEAD 与干净度、r11 证据件数、台账编号）对照，共 30 项期望。
# 作用域纪律（CAL-05）：每条统计先用 sed 截取小节再取列，禁止全文匹配。
# 行首模式里的竖线一律写成 `[|]` 而不是 `\|`（awk -v 会降级反斜杠，见 log.md §3）。
# 字段号注意：`-F'|'` 下 `| a | b |` 的 $1 为空串，故「第 N 列表格」的判定列在 $N+1。
# 用法：bash r11_tally.sh [报告路径]   默认取 ../findings/20270102-round11-phase1-m1-m5-verification.md
# 退出码：0＝30 项期望值全部一致；1＝有不一致（表被增删行或汇报数字过期）
set -u
D=$(cd "$(dirname "$0")" && pwd)
F=${1:-"$D/../findings/20270102-round11-phase1-m1-m5-verification.md"}
H=$D/../handoff-20270102-round11.md
W=$D/../..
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
# §4 表 3 列：门禁 | rc | 关键输出
T4=$(sec '^## 4\.' '^## 5\.' | grep -E '^[|] G' || true)
# §5 观察表 O-1.. 行数；§6 无判定 bullet 行数；§8 取证索引 `r11_` 行数
T5=$(sec '^## 5\.' '^## 6\.' | grep -cE '^[|] O-[0-9]' || true)
T6=$(sec '^## 6\.' '^## 7\.' | grep -cE '^- ' || true)
T8=$(sec '^## 8\.' '^## 9\.' | grep -cE '^[|] `r11_' || true)

# 全文 N 标题（§2 四条 + §3 三条）
NALL=$(grep -cE '^### N-[0-9]+' "$F" || true)
NP1=$(grep -cE '^### N-[0-9]+（P1）' "$F" || true)
NP2=$(grep -cE '^### N-[0-9]+（P2）' "$F" || true)
NP3=$(grep -cE '^### N-[0-9]+（P3）' "$F" || true)
HSTEPS=$(grep -cE '^[|] [0-9]+ [|] N-' "$H" 2>/dev/null || true)

printf '§1 需求层        行数 %s  成立(含括注) %s  部分成立 %s\n' \
  "$(n "$T1")" "$(grep -cE '^成立' <<<"$T1" || true)" "$(c "$T1" '部分成立')"
printf '§4 门禁表        行数 %s\n' "$(n "$T4")"
printf 'N 条目           P1 %s  P2 %s  P3 %s  合计 %s\n' "$NP1" "$NP2" "$NP3" "$NALL"
printf '§5／§6／§8       观察 %s  无法判定 %s  取证索引 %s  handoff 步骤 %s\n' "$T5" "$T6" "$T8" "$HSTEPS"

# --- 现场复算（绑定四仓 HEAD 与 r11_* 证据）---
MATRIX="$D/r11_config-fp-matrix.log"
MX_YES=$(grep -cE 'YES$' "$MATRIX" 2>/dev/null || true)
MX_SUM=$(grep -c '合计冲突配置数: 3' "$MATRIX" 2>/dev/null || true)
SCEN="$D/r11_scenarios.log"
SC_RC=$(grep -c '^RC=' "$SCEN" 2>/dev/null || true)
SC_RC0=$(grep -c '^RC=0' "$SCEN" 2>/dev/null || true)
SC_PASS=$(grep -c 'RESULT: PASS' "$SCEN" 2>/dev/null || true)
STALE="$D/r11_stale-doc-refs.log"
ST_FILES=$(sed -n '/^## 3b/,/^## 4/p' "$STALE" 2>/dev/null | grep -cE '行$' || true)
ST_LINES=$(sed -n '/^## 3b/,/^## 4/p' "$STALE" 2>/dev/null | grep -E '行$' | awk '{s+=$(NF-1)} END{print s+0}')
ST_REF=$(grep -c '文件数: 3  行数: 58' "$STALE" 2>/dev/null || true)
ST_M5=$(grep -c 'test-m5.*不存在' "$STALE" 2>/dev/null || true)
STATIC="$D/r11_static-evidence.log"
ST_FP0=$(grep -c '(命中行数: 0)' "$STATIC" 2>/dev/null || true)
EVID_ALL=$(ls "$D"/r11_* 2>/dev/null | wc -l)
EVID_NO_TALLY=$(ls "$D"/r11_* 2>/dev/null | grep -vc 'r11_tally.sh$' || true)
m_head() { git -C "$W/$1" rev-parse --short HEAD 2>/dev/null || echo missing; }
m_dirty() { git -C "$W/$1" status --porcelain -uall 2>/dev/null | wc -l; }
M_HEAD=$(m_head murus); G_HEAD=$(m_head guests); S_HEAD=$(m_head service-vm); D_HEAD=$(m_head docs)
DIRTY_SUM=$(( $(m_dirty murus) + $(m_dirty guests) + $(m_dirty service-vm) + $(m_dirty docs) ))
N42=$(grep -c '### 0.3 N 编号（42 条）' "$D/../open-items.md" 2>/dev/null || true)

printf '现场复算         矩阵 YES %s  合计行 %s\n' "$MX_YES" "$MX_SUM"
printf '                 场景 RC %s（rc0 %s / PASS %s）\n' "$SC_RC" "$SC_RC0" "$SC_PASS"
printf '                 陈旧引用 文件 %s  行 %s  refactor 行 %s  test-m5 不存在 %s  静态 FP0 %s\n' \
  "$ST_FILES" "$ST_LINES" "$ST_REF" "$ST_M5" "$ST_FP0"
printf '                 r11 件 %s（不含 tally %s）  open-items N42 %s\n' "$EVID_ALL" "$EVID_NO_TALLY" "$N42"
printf '                 HEAD murus %s  guests %s  service-vm %s  docs %s  脏行合计 %s\n' \
  "$M_HEAD" "$G_HEAD" "$S_HEAD" "$D_HEAD" "$DIRTY_SUM"

echo "=== 期望值对照（报告汇总数）==="
exp() { [ "$2" = "$3" ] && echo "  ok   $1 = $2" || { echo "  MISMATCH $1 实测 $2 / 期望 $3"; rc=1; }; }
exp "§1 行数"             "$(n "$T1")"                                  11
exp "§1 成立(含括注)"     "$(grep -cE '^成立' <<<"$T1" || true)"        8
exp "§1 部分成立"         "$(c "$T1" '部分成立')"                        3
exp "§4 门禁行数"         "$(n "$T4")"                                  15
exp "N 合计"              "$NALL"                                        7
exp "N P1"                "$NP1"                                         1
exp "N P2"                "$NP2"                                         4
exp "N P3"                "$NP3"                                         2
exp "§5 观察"             "$T5"                                          3
exp "§6 无法判定"         "$T6"                                          5
exp "§8 取证索引"         "$T8"                                          5
exp "handoff 步骤"        "$HSTEPS"                                      7
exp "矩阵 YES 行"         "$MX_YES"                                      3
exp "矩阵合计行"          "$MX_SUM"                                      1
exp "场景 RC 行"          "$SC_RC"                                      19
exp "场景 rc=0"           "$SC_RC0"                                     19
exp "场景 PASS"           "$SC_PASS"                                    19
exp "陈旧引用 文件"       "$ST_FILES"                                    7
exp "陈旧引用 行"         "$ST_LINES"                                   37
exp "refactor 历史行"     "$ST_REF"                                      1
exp "test-m5 不存在断言"  "$ST_M5"                                       2
exp "静态 FP 关键词 0"    "$ST_FP0"                                      1
exp "r11 件（含 tally）"  "$EVID_ALL"                                    8
exp "r11 件（不含tally）" "$EVID_NO_TALLY"                               7
exp "murus HEAD"          "$M_HEAD"                               1cafb61
exp "guests HEAD"         "$G_HEAD"                               d0df691
exp "service-vm HEAD"     "$S_HEAD"                              4cfbe15
exp "docs HEAD"           "$D_HEAD"                              50306cb
exp "四仓脏行合计"        "$DIRTY_SUM"                                   0
exp "open-items N42"      "$N42"                                         1
exit $rc
