#!/usr/bin/env bash
# 第六轮核实（murus/ develop @ 6bc9193）汇总数复算脚本 · CAL-06 的落成物
#
# 作用：把 findings/20261203-round6-develop-verification.md §1 的汇总数字与四张明细表
#       做机判绑定；另加 4 项现场复算（E1 三口径、单数、'# 示例'、TAB）与 1 项门禁 rc，
#       共 17 项期望。改表或换被审 commit 后重跑即可发现不一致。
# 作用域纪律（CAL-05）：每条统计先用 sed 截取小节，再在段内 awk 取列，禁止全文匹配。
# 与 r5_tally.sh 的差异：
#   1) §2 是 5 行（round-5 五步），判定列是第 4 列（表为 5 列：步|动作|判定|证据|缺口）;
#   2) §2.1 是本轮新增的「handoff 外提交」表（2 行），首格带反引号，用 .(f3e1b3d|6bc9193).
#      匹配；判定列是第 3 列，判定词是「合理」/「合理，未弱化门禁」；
#   3) §4 是本轮新增发现的 2 行 P3；
#   4) 现场复算绑定 murus @ 6bc9193——murus 前进后本脚本必红，这是预期行为。
# 行首模式里的竖线一律写成 `[|]` 而不是 `\|`（awk -v 会把反斜杠降级，见 log.md §3）。
# 用法：bash r6_tally.sh [报告路径]   默认取 ../findings/20261203-round6-develop-verification.md
# 退出码：0＝17 项期望值全部一致；1＝有不一致（表被增删行或 §1 数字过期）
set -u
D=$(cd "$(dirname "$0")" && pwd)
F=${1:-"$D/../findings/20261203-round6-develop-verification.md"}
M=$D/../../murus
[ -r "$F" ] || { echo "找不到报告：$F" >&2; exit 2; }

sec() { sed -n "/$1/,/$2/p" "$F"; }          # 参数自带 ^ 锚点，函数内不再补
# $1/$2=小节区间参数对，$3=行首模式，$4=列号
col() { sec "$1" "$2" | awk -F'|' -v re="$3" -v c="$4" '$0 ~ re {print $c}'; }

rc=0
T2=$(col '^## 2\.' '^### 2\.1' '^[|] [1-5] [|]' 4)
T21=$(col '^### 2\.1' '^## 3\.' '^[|] .(f3e1b3d|6bc9193). ' 3)
T4=$(col '^## 4\.' '^## 5\.' '^[|] N-[0-9]+ [|]' 3)
T6=$(sec '^## 6\.' '^## 7\.' | grep -E '^[0-9]+\. ')

n() { grep -c . <<<"$1"; }
c() { grep -c "$2" <<<"$1"; }

printf '§2 round-5 五步施工    已修 %s  部分 %s  未修 %s  行数 %s\n' \
  "$(c "$T2" 已修)" "$(c "$T2" 部分)" "$(c "$T2" 未修)" "$(n "$T2")"
printf '§2.1 handoff 外提交    合理 %s   行数 %s\n' \
  "$(c "$T21" 合理)" "$(n "$T21")"
printf '§4 本轮新增发现        P2 %s    P3 %s   行数 %s\n' \
  "$(c "$T4" P2)" "$(c "$T4" P3)" "$(n "$T4")"
printf '§6 无法判定            行数 %s\n' "$(n "$T6")"

# --- 现场复算（绑定 murus @ 6bc9193）---
E1_ALL=$(cd "$M" && grep -rh '/// # Examples' crates --include='*.rs' | wc -l)
E1_COL0=$(cd "$M" && grep -rh '^/// # Examples' crates --include='*.rs' | wc -l)
E1_IND4=$(cd "$M" && grep -rh '^    /// # Examples' crates --include='*.rs' | wc -l)
E1_SING=$(cd "$M" && grep -rn '/// # Example$' crates --include='*.rs' | wc -l)
ZH=$(cd "$M" && grep -rn '# 示例' crates doc tools Makefile .github 2>/dev/null | wc -l)
TAB=$(cd "$M" && grep -rnP '\t' crates --include='*.rs' doc/requirements.md | wc -l)
GATE_FILE="$D/../gates/20261203-6bc9193.log.rc"
if [ -r "$GATE_FILE" ]; then GATE_BAD=$(grep -cv '|0$' "$GATE_FILE" || true); else GATE_BAD=missing; fi
printf '现场复算                E1 %s／%s／%s  单数 %s  中文段 %s  TAB %s  gates 非 0 行 %s\n' \
  "$E1_ALL" "$E1_COL0" "$E1_IND4" "$E1_SING" "$ZH" "$TAB" "$GATE_BAD"

echo "=== 期望值对照（§1 的汇总数）==="
exp() { [ "$2" = "$3" ] && echo "  ok   $1 = $2" || { echo "  MISMATCH $1 实测 $2 / §1 写 $3"; rc=1; }; }
exp "§2 已修"        "$(c "$T2" 已修)"   4
exp "§2 部分"        "$(c "$T2" 部分)"   1
exp "§2 未修"        "$(c "$T2" 未修)"   0
exp "§2 行数"        "$(n "$T2")"        5
exp "§2.1 合理"      "$(c "$T21" 合理)"  2
exp "§2.1 行数"      "$(n "$T21")"       2
exp "§4 P2"          "$(c "$T4" P2)"     0
exp "§4 P3"          "$(c "$T4" P3)"     2
exp "§4 行数"        "$(n "$T4")"        2
exp "§6 行数"        "$(n "$T6")"        3
exp "E1 all"         "$E1_ALL"           47
exp "E1 col0"        "$E1_COL0"          28
exp "E1 ind4"        "$E1_IND4"          19
exp "E1 单数"        "$E1_SING"          0
exp "中文段名"       "$ZH"               0
exp "TAB"            "$TAB"              0
exp "gates 非 0 行"  "$GATE_BAD"         0
exit $rc
