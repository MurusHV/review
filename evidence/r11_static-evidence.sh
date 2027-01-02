#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Murus contributors
# SPDX-License-Identifier: Apache-2.0
# 第十一轮：Phase 1（M1–M5）静态证据采集（只读，murus @ 1cafb61）。
set -u
W=$(cd "$(dirname "$0")/../.." && pwd)
M=$W/murus
cd "$M"

echo "# 第十一轮 Phase 1 静态证据（murus @ $(git log -1 --format=%h)）"
echo "# 时间：$(date '+%Y-%m-%d %H:%M:%S %Z')"
echo

echo "## A. FP helper 开关 × 多 vCPU TDM 的结构性交集"
echo "--- fp.rs enabled / 模块注释"
sed -n '3,9p;44,47p' crates/hv-core/src/arch/fp.rs | sed 's/^/  /'
echo "--- boot.rs 映射与进入处的门控"
sed -n '1351,1355p;1694,1703p' crates/hv-core/src/boot.rs | sed 's/^/  /'
echo "--- config.rs 多 vCPU 强制 TDM / 安全 VM 禁入 TDM"
sed -n '1236,1241p;1262,1269p;1285,1289p' crates/hv-core/src/config.rs | sed 's/^/  /'
echo "--- 12 份配置矩阵见 r11_config-fp-matrix.log（冲突 3 份：full / smmu-pcie / smmu-audit-reject）"
echo

echo "## B. FP 上下文无功能测试 + AOU-029 证据声明"
echo "--- 在 tools/ guests/ 中搜索 FP/SIMD 状态测试关键词（q0..q31 / fpcr / fpsr / v-reg / fp test）"
grep -rniE 'fpcr|fpsr|q[0-9]+ register|fp state|fpsimd|simd' tools ../guests/scripts ../guests/tests ../guests/rootfs 2>/dev/null | grep -viE 'fp-audit|fp_audit|fp_helper|murmur' | head -20 | sed 's/^/  /'
echo "(命中行数: $(grep -rniE 'fpcr|fpsr|q[0-9]+ register|fp state|fpsimd|simd' tools ../guests/scripts ../guests/tests ../guests/rootfs 2>/dev/null | grep -viE 'fp-audit|fp_audit|fp_helper|murmur' | wc -l))"
echo "--- test-tdm.py 的断言面（模式与断言）"
grep -nE 'assert|expect|must|wait_for|samples|counts|budget|TEST PASS|Brought up' tools/test-tdm.py | head -30 | sed 's/^/  /'
echo "--- AOU-029 证据声明原文"
sed -n '319,323p' "$W/docs/murus-archive/design/aou-assumptions.md" | sed 's/^/  /'
echo "--- make test-m5 / tools/test-m5.py 是否存在"
grep -qE '^test-m5:' Makefile && echo "  Makefile:test-m5 存在" || echo "  Makefile:test-m5 不存在"
[ -e tools/test-m5.py ] && echo "  tools/test-m5.py 存在" || echo "  tools/test-m5.py 不存在"
echo

echo "## C. ID 寄存器：文档↔实现漂移 + emulate_id_read 位段"
echo "--- sysregs.rs guest_id_aa64pfr0_el1 文档与实现"
sed -n '260,274p' crates/hv-core/src/arch/sysregs.rs | sed 's/^/  /'
echo "--- HCR_EL2_INIT（TID3 位 18 未置位）"
sed -n '63,66p' crates/hv-core/src/arch/sysregs.rs | sed 's/^/  /'
grep -n 'HCR_EL2_TID3\|1 << 18' crates/hv-core/src/arch/sysregs.rs | head -5 | sed 's/^/  /'
echo "--- emulate_id_read 的 ESR 解码（文档称 PFR0 sanitized）"
sed -n '1880,1906p' crates/hv-core/src/boot.rs | sed 's/^/  /'
echo "--- 对照：emulate_gic_sgi 的正确 ISS 位段"
grep -n 'fn emulate_gic_sgi' -A22 crates/hv-core/src/boot.rs | grep -nE '>>|& 0x' | head -10 | sed 's/^/  /'
echo

echo "## D. ICH_HCR_EL2 bit7 注释与配置"
sed -n '367,392p' crates/hv-core/src/arch/sysregs.rs | sed 's/^/  /'
echo "--- VGIC_DEFAULT_VMCR（VENG1 = bit1 置位）"
sed -n '183,186p' crates/hv-core/src/vm.rs | sed 's/^/  /'
echo "--- vgic_handle_maintenance 不清 VGrp1D（不写 ICH_HCR_EL2 / VENG1）"
sed -n '530,560p' crates/hv-core/src/arch/sysregs.rs | sed 's/^/  /'
echo "--- guest 写 ICC_IGRPEN1_EL1 的路径（是否被 trap/模拟）"
grep -rn 'igrpen1\|ICH_VMCR\|ven g\|VENG1' crates/hv-core/src/boot.rs crates/hv-core/src/arch/sysregs.rs | head -10 | sed 's/^/  /'
echo

echo "## E. image header 偏移字段：第二真值"
echo "--- image.rs 头文档与 offsets()"
sed -n '10,24p;300,310p' crates/hv-core/src/image.rs | sed 's/^/  /'
echo "--- build.rs wrap_image 写 0/0（stub 与 shim 共用）"
sed -n '85,101p' crates/platform-qemu-virt/build.rs | sed 's/^/  /'
echo "--- 配置 [shim] load_offset/entry_offset（qemu-4vm-smmu-pcie.toml）"
grep -n '\[shim\]' -A6 crates/platform-qemu-virt/config/qemu-4vm-smmu-pcie.toml | sed 's/^/  /'
echo "--- boot.rs validate/load 只用配置 load_offset（不使用 header offsets()）"
grep -n 'offsets()' crates/hv-core/src/boot.rs | sed 's/^/  /'
echo "  (boot.rs 中 offsets() 调用数: $(grep -c 'offsets()' crates/hv-core/src/boot.rs))"
grep -n 'shim.load_offset\|vm_cfg.load_offset' crates/hv-core/src/boot.rs | head -10 | sed 's/^/  /'
echo "--- offsets() 全仓调用者（除定义）"
grep -rn '\.offsets()' crates --include='*.rs' | sed 's/^/  /'
echo "  (计数: $(grep -rn '\.offsets()' crates --include='*.rs' | wc -l))"
echo

echo "## F. 注释漂移与死代码/无消费者"
echo "--- gic.rs 注释写 SGI 0，常量与代码为 15"
sed -n '34,37p;122,131p' crates/platform-qemu-virt/src/gic.rs | sed 's/^/  /'
echo "--- el2_phys_eoi 定义与调用者"
grep -rn 'el2_phys_eoi' crates --include='*.rs' | sed 's/^/  /'
echo "  (引用数: $(grep -rn 'el2_phys_eoi' crates --include='*.rs' | wc -l))"
echo "--- Cargo.toml guest-stub/config-tool 注释"
sed -n '9,15p' Cargo.toml | sed 's/^/  /'
echo "--- include_bytes! 全仓"
grep -rn 'include_bytes' crates --include='*.rs' | sed 's/^/  /'
echo "--- boot_group 在运行时（boot.rs/platform）的消费者"
grep -rn 'boot_group' crates/hv-core/src/boot.rs crates/platform-qemu-virt/src 2>/dev/null | sed 's/^/  /'
echo "  (boot.rs+platform 引用数: $(grep -rn 'boot_group' crates/hv-core/src/boot.rs crates/platform-qemu-virt/src 2>/dev/null | wc -l))"
echo "--- should_exit 用 rounds，打印标签为 switches"
sed -n '283,285p' crates/hv-core/src/scheduler.rs | sed 's/^/  /'
sed -n '3640,3656p' crates/hv-core/src/boot.rs | sed 's/^/  /'
echo "--- fixtures README 是否列 staging_overlap_*"
grep -c 'staging_overlap' crates/config-tool/tests/fixtures/README.md | sed 's/^/  命中数: /'
echo

echo "## G. 验收映射数据（M1–M5）"
echo "--- 负向 fixtures（INVALID 表条目数 / 目录 .toml 数）"
sed -n '/const INVALID/,/^];/p' crates/config-tool/tests/negative_fixtures.rs | grep -c '("' | sed 's/^/  INVALID 条目: /'
ls crates/config-tool/tests/fixtures/*.toml | wc -l | sed 's/^/  fixtures .toml 文件: /'
ls crates/config-tool/tests/fixtures/valid_*.toml | sed 's/^/  正例: /'
echo "--- 配置哈希打印于启动日志"
grep -n 'hash=' crates/hv-core/src/boot.rs | head -3 | sed 's/^/  /'
echo "--- qemu-4vm.toml 的 3-VM/4-VM 正例在 fixtures"
grep -n 'vms.len()' crates/config-tool/tests/negative_fixtures.rs | sed 's/^/  /'
echo "--- 场景脚本断言面（行数/模式）"
for f in test-smmu.py test-virtio.py test-service-fault-isolation.py test-ipc.py test-irq.py test-tdm.py test-vm-restart.py test-image-reload.py test-staging-hidden.py test-nested-el2-fault.py test-stage2-fault.py; do
  printf '  %-34s %s 行\n' "$f" "$(wc -l < tools/$f)"
done
echo "--- test-smmu.py 五步/负例断言关键词"
grep -nE 'audit ok|lock ok|probe|shim->linux|enumerate|entries=64|registers=21|refusing to lock|smmuv3|arm-smmu' tools/test-smmu.py | head -24 | sed 's/^/  /'
echo "--- platform-trait-freeze 版本"
grep -nE 'platform-trait-[0-9]' "$W/docs/murus-archive/design/platform-trait-freeze.md" | head -5 | sed 's/^/  /'
echo "--- architecture-freeze FP 已知偏差原句"
grep -n 'AOU-019\|AOU-029' "$W/docs/murus-archive/design/architecture-freeze.md" | sed 's/^/  /'
echo "--- phase2-preflight FP 行"
sed -n '60,61p' "$W/docs/murus-archive/design/phase2-preflight.md" | sed 's/^/  /'
