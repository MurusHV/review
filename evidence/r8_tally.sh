#!/usr/bin/env bash
# 第八轮（murus/ main @ e11b08b，tag v0.2.0）汇总数复算脚本 · CAL-06 的落成物
#
# 作用：把 findings/20261203-round8-main-release-verification.md §1 的汇总数字与明细表
#       做机判绑定；另加现场复算（E1 三口径、单数、'# 示例'、TAB、--list、unsafe）、
#       门禁 rc、merge 树等价、release 净改动面与 test-inject 三连跑，共 20 项期望。
# 作用域纪律（CAL-05）：每条统计先用 sed 截取小节，再在段内 awk 取列，禁止全文匹配。
# 与 r7_tally.sh 的差异：本轮是「合并后核实」，新增 merge 树等价／祖先／净改动面三项；
#       门禁文件与证据全部换成 e11b08b 一组；§2/§3 判定列位置不同（见下）。
# 行首模式里的竖线一律写成 `[|]` 而不是 `\|`（awk -v 会降级反斜杠，见 log.md §3）。
# 用法：bash r8_tally.sh [报告路径]   默认取 ../findings/20261203-round8-main-release-verification.md
# 退出码：0＝20 项期望值全部一致；1＝有不一致（表被增删行或 §1 数字过期）
set -u
D=$(cd "$(dirname "$0")" && pwd)
F=${1:-"$D/../findings/20261203-round8-main-release-verification.md"}
M=$D/../../murus
[ -r "$F" ] || { echo "找不到报告：$F" >&2; exit 2; }

sec() { sed -n "/$1/,/$2/p" "$F"; }
col() { sec "$1" "$2" | awk -F'|' -v re="$3" -v c="$4" '$0 ~ re {print $c}'; }

rc=0
# §2 表 5 列：# | 核验项 | 命令 | 实测 | 判定  -> 判定=第 6 字段
T2=$(col '^## 2\.' '^## 3\.' '^[|] [1-5] [|]' 6)
# §3 表 4 列：提交 | 性质 | 判定 | 依据 -> 判定=第 4 字段
T3=$(col '^## 3\.' '^## 4\.' '^[|] `[0-9a-f]{7}`' 4)
T4=$(sec '^## 4\.' '^## 5\.' | grep -cE '^[|] G[0-9]|^[|] test-inject|^[|] unsafe_check' || true)
T5=$(sec '^## 5\.' '^## 6\.' | grep -cE '^[|] [^-|]' || true)
T6=$(sec '^## 6\.' '^## 7\.' | grep -E '^[0-9]+\. ')

n() { grep -c . <<<"$1"; }
c() { grep -c "$2" <<<"$1"; }

printf '§2 合并结构            成立 %s  行数 %s\n' "$(c "$T2" 成立)" "$(n "$T2")"
printf '§3 release 三提交      合理 %s  行数 %s\n' "$(c "$T3" 合理)" "$(n "$T3")"
printf '§4 门禁表              行数 %s\n' "$T4"
printf '§5 抽查表              行数 %s\n' "$((T5 - 1))"
printf '§6 无法判定            行数 %s\n' "$(n "$T6")"

# --- 现场复算（绑定 murus @ e11b08b）---
E1_ALL=$(cd "$M" && grep -rh '/// # Examples' crates --include='*.rs' | wc -l)
E1_COL0=$(cd "$M" && grep -rh '^/// # Examples' crates --include='*.rs' | wc -l)
E1_IND4=$(cd "$M" && grep -rh '^    /// # Examples' crates --include='*.rs' | wc -l)
E1_SING=$(cd "$M" && grep -rn '/// # Example$' crates --include='*.rs' | wc -l)
ZH=$(cd "$M" && grep -rn '# 示例' crates doc tools Makefile .github 2>/dev/null | wc -l)
TAB=$(cd "$M" && grep -rnP '\t' crates --include='*.rs' doc/requirements.md | wc -l)
LIST=$(cd "$M" && env -u CARGO_BUILD_TARGET cargo test --doc --workspace -- --list 2>/dev/null | grep -c ': test' || true)
UNSAFE=$(cd "$M" && python3 tools/unsafe_check.py 2>/dev/null | grep -c '61 unsafe sites match the inventory exactly' || true)
GATE_FILE="$D/../gates/20261203-e11b08b.log.rc"
if [ -r "$GATE_FILE" ]; then GATE_BAD=$(grep -cv '|0$' "$GATE_FILE" || true); else GATE_BAD=missing; fi
printf '现场复算                E1 %s／%s／%s  单数 %s  中文 %s  TAB %s  --list %s  unsafe %s  gates 非 0 行 %s\n' \
  "$E1_ALL" "$E1_COL0" "$E1_IND4" "$E1_SING" "$ZH" "$TAB" "$LIST" "$UNSAFE" "$GATE_BAD"

# --- merge 核验（CAL-19）---
MERGE_TREE=$(cd "$M" && git diff 19baa86 e11b08b | wc -l)
MAIN_DEV=$(cd "$M" && git diff 714b670 e11b08b | wc -l)
REL_FILES=$(cd "$M" && git diff 0628e91 e11b08b --name-only | grep -c . || true)
INJ_PASS=$(grep -h 'PASS: injected stage-2 fault surfaced' "$D"/r8_inject_*.log 2>/dev/null | wc -l)
printf 'merge 核验              merge 树 %s  main=develop %s  净改动 %s  inject PASS %s\n' \
  "$MERGE_TREE" "$MAIN_DEV" "$REL_FILES" "$INJ_PASS"

echo "=== 期望值对照（§1 的汇总数）==="
exp() { [ "$2" = "$3" ] && echo "  ok   $1 = $2" || { echo "  MISMATCH $1 实测 $2 / §1 写 $3"; rc=1; }; }
exp "§2 成立"        "$(c "$T2" 成立)"  5
exp "§2 行数"        "$(n "$T2")"       5
exp "§3 合理"        "$(c "$T3" 合理)"  3
exp "§3 行数"        "$(n "$T3")"       3
exp "§4 门禁行数"    "$T4"              12
exp "§5 抽查行数"    "$((T5 - 1))"      8
exp "§6 行数"        "$(n "$T6")"       3
exp "E1 all"         "$E1_ALL"          47
exp "E1 col0"        "$E1_COL0"         28
exp "E1 ind4"        "$E1_IND4"         19
exp "E1 单数"        "$E1_SING"         0
exp "中文段名"       "$ZH"              0
exp "TAB"            "$TAB"             0
exp "doctest --list" "$LIST"            19
exp "gates 非 0 行"  "$GATE_BAD"        0
exp "merge 树 diff"  "$MERGE_TREE"      0
exp "main=develop"   "$MAIN_DEV"        0
exp "净改动文件数"   "$REL_FILES"       9
exp "inject PASS"    "$INJ_PASS"        3
exp "unsafe 61 匹配" "$UNSAFE"          1
exit $rc
