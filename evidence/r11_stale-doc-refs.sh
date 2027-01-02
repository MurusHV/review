#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Murus contributors
# SPDX-License-Identifier: Apache-2.0
# 第十一轮：Phase 1 设计/证据文档中的旧命令与旧配置名引用清查（只读）。
# 对每个 token：先在 murus 里验证现状（文件/目标是否存在），再列 docs/murus-archive
# 中命中的文件与行号（refactor-2026-12-22 为历史交接包，单独分组计数）。
set -u
W=$(cd "$(dirname "$0")/../.." && pwd)
M=$W/murus
D=$W/docs/murus-archive
cd "$M"

echo "# 第十一轮文档陈旧引用清查（murus @ $(git log -1 --format=%h)）"
echo "# 检查时间：$(date '+%Y-%m-%d %H:%M:%S %Z')"
echo
echo "## 1. 当前真实入口（murus 仓库）"
echo "  tools/test-m*.py      : $(ls tools/test-m*.py 2>/dev/null | wc -l) 个"
echo "  tools/test-*.py 清单  : $(ls tools/test-*.py | tr '\n' ' ')"
echo "  config/m5*.toml       : $(ls crates/platform-qemu-virt/config/m5*.toml 2>/dev/null | wc -l) 个"
echo "  config/ 清单          : $(ls crates/platform-qemu-virt/config/*.toml | xargs -n1 basename | tr '\n' ' ')"
echo "  Makefile test-m* 目标 : $(grep -cE '^test-m[0-9]' Makefile) 个"
echo "  Makefile 目标清单     : $(grep -oE '^[a-zA-Z0-9_-]+:' Makefile | tr -d ':' | tr '\n' ' ')"
echo "  check-docs-commands.py 扫描范围:"
grep -nE 'README|CONTRIBUTING|doc/user|scan|glob' tools/check-docs-commands.py | head -20 | sed 's/^/    /'
echo
echo "## 2. 旧 token → 是否存在（murus）"
for t in tools/test-m5.py tools/test-m4.py tools/test-m3.py crates/platform-qemu-virt/config/m5.toml crates/platform-qemu-virt/config/m5-measure.toml crates/platform-qemu-virt/config/m4.toml crates/platform-qemu-virt/config/m3.toml tools/test-console.py; do
  if [ -e "$t" ]; then s=存在; else s=不存在; fi
  printf '  %-52s %s\n' "$t" "$s"
done
for t in test-m5 test-m4 test-m3 test-console; do
  if grep -qE "^$t:" Makefile; then s=存在; else s=不存在; fi
  printf '  %-52s %s\n' "Makefile:$t" "$s"
done
echo
echo "## 3. docs/murus-archive 命中（refactor-2026-12-22 历史交接包除外）"
PAT='m5\.toml|m5-measure\.toml|test-m5\.py|make test-m5|test-m3\.py|make test-m3|test-m3-sa004|test-m4\.py|make test-m4|m3-console|make console|make test-console'
grep -rnE "$PAT" "$D" --exclude-dir=refactor-2026-12-22 | sed "s#$D/##" | sort
echo
echo "## 3b. 命中文件计数（排除 refactor-2026-12-22）"
grep -rlE "$PAT" "$D" --exclude-dir=refactor-2026-12-22 | sed "s#$D/##" | sort | while read -r f; do
  printf '  %-44s %s 行\n' "$f" "$(grep -cE "$PAT" "$D/$f")"
done
echo
echo "## 4. refactor-2026-12-22 历史交接包命中（只计数，不逐行）"
echo "  文件数: $(grep -rlE "$PAT" "$D/refactor-2026-12-22" | wc -l)  行数: $(grep -rnE "$PAT" "$D/refactor-2026-12-22" | wc -l)"
echo
echo "## 5. 当前文档中带「历史命令」注记的行（对照）"
grep -rnE '历史命令|历史记录|已移除|仅保留' "$D/design" "$D/audits" | head -20 | sed "s#$D/##"
