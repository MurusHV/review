# 移交：第十一轮施工顺序（N-36～N-42，Phase 1 / M1–M5 首次功能核实）

> 日期：2027-01-02。性质：功能核实轮（非修复核实）的施工移交（review 轮次，派 N 编号）。
> 依据工作区快照：`murus` develop `1cafb61`（`docs: update README status for Phase 1.5 closure`）、`guests` develop `d0df691`、`service-vm` develop `4cfbe15`、`docs` develop `50306cb`（四者 `git status --porcelain -uall` 与 `git diff HEAD` 均 0 行）。
> 判定依据与逐项证据：[findings/20270102-round11-phase1-m1-m5-verification.md](findings/20270102-round11-phase1-m1-m5-verification.md)；门禁日志沿用同 commit 的 `gates/20270101-1cafb61.log` ＋ `.log.rc`（第十轮 21:53 实跑，本轮未重跑 `run-gates.sh`）；场景复跑 `evidence/r11_scenarios.log`；证据副本 `evidence/r11_*`（7 件，含复算脚本 `r11_tally.sh`）。
> 本文件只读引用 `murus`/`guests`/`service-vm`/`docs`，不修改它们；所有改动由开发机侧执行。

## 0. 施工总则与排序原则

1. **排序**：先 P1 后 P2/P3；P1 只有 N-36（隔离语义）。P2 内先「FP 功能测试＋证据链」N-37，再「潜在中断风暴」N-38，最后口径/契约项 N-39、N-40；P3 收尾 N-41、N-42。
2. **FP 人批红线**：N-36／N-37／N-38 涉及 FP helper 开关、FP 状态测试与 vGIC 维护路径，任何 FP 相关代码改动与注入实验**只允许由人批准后入库**；开发机交付时须在证据中写明人批记录（批准人与日期）。未获批准前只允许提交不触碰 FP 指令/开关的文案修正（N-39～N-42 不受此限）。
3. **闭合判据全为反向注入式**：每条都要给出「注入前绿 ⇒ 注入后红／注入后改写 ⇒ 恢复绿」两向实测（命令原文＋rc＋关键输出行），不接受只写「已改」。变异/注入一律在隔离副本或 `target/` 可删临时件内进行，不留脏文件。
4. **横切要求（模式清扫，勿只修点名处）**：交付时按模式全仓清扫并报命中数与作用域：① FP helper 开关的全部调用点与注释（`fp.rs`／`boot.rs`／AOU-029／`architecture-freeze.md:42`）；② 「文档/注释称已修正、实现仍为旧行为」的同族（`guest_id_aa64pfr0_el1`／`HCR_EL2_INIT`／`CPTR_EL2_INIT`／`emulate_id_read`）；③ header/配置第二真值的其余实例；④ 归档文档中旧命令/配置名的其余实例（用 `evidence/r11_stale-doc-refs.sh` 作命中基线）。
5. **不改判据强度**：不得删除或放宽既有断言、白名单、门禁步骤；新增检查只做加法。代码行为变化同步 `doc/requirements.md`（若涉新需求）、`CHANGELOG.md`、AOU 与 `architecture-freeze.md` 对应行。
6. **本仓只读**：改完把 `murus`/`guests`/`service-vm`/`docs` 的 `git status --porcelain -uall` 与 `git diff HEAD` 留 0 行（构建产物在 `.gitignore` 覆盖范围内），由 review 侧复跑门禁与实际场景。

## 1. 有序步骤

| 序 | 项 | 等级 | 动作摘要 | 主要落点 | 闭合判据（两向） |
| --- | --- | --- | --- | --- | --- |
| 1 | N-36 | P1 | `fp::enabled` 的判据由「无 SMMU」改为「本配置存在同核 vCPU 复用（vcpus>1 / TDM）」或统一启用 EL1 helper；同步两处调用点注释、`fp.rs` 模块注释、AOU-029 与 `architecture-freeze.md:42` 的声明；SMMU 窗口若保持直通须写明假设与验证 | `murus/crates/hv-core/src/arch/fp.rs:8–9,45–47`；`murus/crates/hv-core/src/boot.rs:1352–1356,1701–1703`；`murus/crates/hv-core/src/config.rs:1264–1269`（多 vCPU 必 TDM 规则保持不变）；文档 `docs/murus-archive/design/aou-assumptions.md:319–323`、`architecture-freeze.md:42`；见 §1.1 | 矩阵两向：`python3 review/evidence/r11_config-fp-matrix.py` 复算 **冲突 3/12 → 0**；在隔离副本把 `fp::enabled` 改回 `!has_smmu` ⇒ 冲突回到 3（脚本 rc≠0）；`qemu-4vm-full`／`qemu-4vm-smmu-pcie`／`qemu-4vm-smmu-audit-reject`／`qemu-4vm-tdm-smp` 四场景 PASS；`fp-audit` 仍 0 命中；N-37 的状态测试在四场景之一能区分「有/无 helper」；已修 @ murus aa8828e（2027-01-02，证据见 §5） |
| 2 | N-37 | P2 | 新增最小 FP 状态功能测试：guest2 vCPU0/vCPU1 各写不同的 `q0–q31`／`FPCR`／`FPSR` 模式 → 切换回读比对（或 Linux 侧程序各自计算校验）；并入 `qemu-4vm-tdm-smp` 或新场景；修正 AOU-029 的证据 ID/命令（现引不存在的 `tools/test-m5.py`、`make test-m5`） | 测试脚本 `murus/tools/test-tdm.py`（或新 `tools/test-*.py`＋`scenarios.json`＋`Makefile` 目标）；guest 侧 `guests/tests/` 或 Linux 程序；文档 `docs/murus-archive/design/aou-assumptions.md:319–323` | 两向：在隔离副本令 helper 保存/恢复失效（N-36 批准的注入或临时改 `fp.rs`）⇒ 新测试红且能指出具体寄存器/字段；恢复 ⇒ 绿；`make test SCENARIO=<新场景或 tdm-smp>` rc=0；`grep -rnE 'fpcr\|fpsr\|q[0-9]+' guests/ murus/tools/` 命中 >0；AOU-029 所引命令/脚本实际存在（grep 命中）；已修 @ murus aa8828e、guests 9e31020（2027-01-02，证据见 §5） |
| 3 | N-38 | P2 | 按 IHI0069H 的真实位义修正 `ICH_HCR_EL2` 配置与注释：若不需要「Group 1 禁用」维护则 `hcr` 只置 `En`（EOI 维护仍由 EISR+En 触发）；或保留 `VGrp1DIE` 并在 `vgic_handle_maintenance` 增加 `MISR.VGrp1D` 分支/清除策略；补 guest 禁用 Group 1 的回归用例 | `murus/crates/hv-core/src/arch/sysregs.rs:368–392`（`configure_vgic` 381 行）、`530–563`（`vgic_handle_maintenance`）；`murus/crates/hv-core/src/vm.rs:181–185`（`VGIC_DEFAULT_VMCR`）；场景 `qemu-4vm-irq`（或新用例） | 两向：注入 guest 写 `ICC_IGRPEN1_EL1` 清位（VENG1→0）⇒ 修复前观测到维护 PPI 持续断言/风暴（或计数>阈值），修复后该用例 PASS 且维护处理有明确清除策略；恢复默认行为 ⇒ `qemu-4vm-irq` 与 `qemu-4vm-full` PASS；`grep -n 'VGrp1DIE\|deactivation' crates/hv-core/src/arch/sysregs.rs` 注释与位段一致；已修 @ murus aa8828e、guests 9e31020（2027-01-02，证据见 §5） |
| 4 | N-39 | P2 | 消歧 image header 的 `load_offset`/`entry_offset` 第二真值，二选一：① `validate_*` 比对 header 偏移与配置一致（或 `wrap_image` 写真实偏移）；② 把 header 偏移定义删除/标 RES0，改写 `offsets()` 文档并删除或标注未用，配置为唯一真值 | `murus/crates/hv-core/src/image.rs:10–19,301–324,343`（`offsets()` 307）；`murus/crates/platform-qemu-virt/build.rs:85–101`（`wrap_image`）；`murus/crates/hv-core/src/boot.rs:899/913/925/939/950/960/972/979`（validate/load 四个入口） | 两向（按所选方案）：① 注入 header 偏移与配置不符（如 `0xdead`）⇒ `validate_vm_image`/`validate_shim_image` 拒绝且 `qemu-4vm-image-reject` 覆盖该缺陷；恢复 ⇒ 绿；② `grep -rn '\.offsets()' crates --include='*.rs'` 由 0 改为「已删除或仅文档标注未用」且无「read by the boot loader」不实句；`qemu-4vm-image-reject` 与 `qemu-4vm-smmu-pcie` PASS；已修 @ murus aa8828e（2027-01-02，证据见 §5） |
| 5 | N-40 | P2 | 给归档 Phase 1 审计/证据文档的陈旧命令与配置名补「历史命令（现行命令见 X）」注记（沿用 AOU-025 批次 2 格式），或把 archive 陈旧命令检查加入 `check-docs-commands.py`（白名单＋要求带历史注记） | `docs/murus-archive/audits/phase1-audit.md`（8 行）、`design/aou-assumptions.md`（13 行）、`design/architecture-decisions.md`（6 行）、`design/m5-tdm-report.md`（6 行）、`design/phase2-preflight.md:72`（1 行）；`murus/tools/check-docs-commands.py:28–34`（扫描范围）；命中基线 `review/evidence/r11_stale-doc-refs.log` | 两向：若加检查，注入一条无注记的 `make test-m5` ⇒ `make check` rc≠0 且指向文件:行；恢复 ⇒ rc=0。若只补注记：`bash review/evidence/r11_stale-doc-refs.sh` 的 §3 命中行全部带「历史记录/历史命令」注记（逐行核），`make check` rc=0；`prompts/` 下 3 行判据文本不改；已修 @ docs fe0617d（2027-01-02，证据见 §5） |
| 6 | N-41 | P3 | 统一 ID 寄存器文档口径为「TID3=0 直读真值＋EL1 helper/直通，ID 诚实可见」；修正 `emulate_id_read` 的 ESR 位段（与 `emulate_gic_sgi` 一致：op0>>20、op1>>14、crn>>10、crm>>1、op2>>17、rt>>5）或连同 `boot.rs:3070` 分支删除并注明不可达；改写 `CPTR_EL2_INIT` 过期注释 | `murus/crates/hv-core/src/arch/sysregs.rs:63–65,68–73,260–274`；`murus/crates/hv-core/src/boot.rs:1885–1903,3065–3070` | 机判：`grep -n 'deny-and-report-absent\|sanitized to hide FP' crates/hv-core/src` = 0（旧口径清零）；若保留 `emulate_id_read`，其 `op1/crn/crm/op2/rt` 位移与 `emulate_gic_sgi` 逐项一致（diff/grep 两向）；若删除分支，`grep -n 'emulate_id_read' crates/hv-core/src` 仅余删除决策注释；`cargo test` 75 passed、clippy 三向 rc=0；已修 @ murus aa8828e（2027-01-02，证据见 §5） |
| 7 | N-42 | P3 | 杂项清零：`gic.rs:126–130` 注释 SGI 0→`FIQ_FIXTURE_SGI`(15)；`el2_phys_eoi`（`sysregs.rs:514`）接线或删除并注明；`Cargo.toml:11–12` 过期 `include_bytes!` 注释；`boot_group`（仅配置/校验/生成层）在配置文档注明「运行时未消费/待 Phase 2」；`should_exit` 用 `rounds` 而打印 `switches` 的标签/语义统一（任选改字段或改标签，并同步 `scenarios.json` 断言）；fixtures README 补 6 个 `staging_overlap_*` | `murus/crates/platform-qemu-virt/src/gic.rs:36,126–130`；`murus/crates/hv-core/src/arch/sysregs.rs:514`；`murus/crates/hv-core/Cargo.toml:11–12`、`crates/config-tool/Cargo.toml`；`murus/crates/hv-core/src/scheduler.rs:162–169,283–285`、`boot.rs:3648–3650`；`murus/crates/config-tool/tests/fixtures/README.md` | 机判：`grep -n 'SGI 0 is' crates/platform-qemu-virt/src/gic.rs` = 0；`grep -rn 'el2_phys_eoi' crates` 为 0（已删）或 ≥2（已接线）；`grep -n 'staging_overlap' crates/config-tool/tests/fixtures/README.md` = 6；`grep -rn 'include_bytes!' crates --include='*.rs'` 仅 `fp.rs:32` 且 Cargo.toml 注释与该事实一致；`make check` rc=0、`qemu-4vm` 与 `qemu-4vm-tdm-deterministic` PASS（标签改动若涉及断言须同步 `scenarios.json`）；已修 @ murus aa8828e（2027-01-02，证据见 §5） |

### 1.1 N-36／N-37 补充：FP 验证的前置与人批说明

- **前提**：本轮 19/19 场景 PASS **不构成 N-36 的反证**——stub/Linux guest 均未校验 FP 状态（`evidence/r11_static-evidence.log` B 段，FP 关键词 0 命中）。因此 N-36 闭合必须同时满足「配置矩阵冲突 0」与「N-37 的 FP 状态测试能区分 helper 有无」两项，缺一不可。
- **人批**：`fp::enabled` 改动、FP 状态测试（guest 侧汇编/内联写寄存器）与任何 FP 寄存器级反向注入均属 FP 变更，须按 `review/rules.md` §4 口径由人批准后入库；批准记录请写入交付说明（谁、何时、批准范围），review 侧不代批。
- **最小测试建议**：stub 侧可直接用 `msr fpcr, xN` / `fmov dK, xN` 写模式到 vCPU0/vCPU1，切换后回读比对并打印差异到串口，由测试脚本断言；Linux 侧可用各自进程计算带 FP 的校验和。测试只断言「同一 vCPU 切回后状态不变、不同 vCPU 状态互不污染」，不要求保存物理寄存器内容细节。
- **矩阵脚本用法**：`review/evidence/r11_config-fp-matrix.py` 直接读取 `murus/crates/platform-qemu-virt/config/*.toml`，无写操作；交付时贴出其修复后输出的「合计冲突配置数: 0」行以及隔离副本注入后的「合计冲突配置数: 3」行（两向）。

### 1.2 复验命令段（开发机交付时在证据里贴命令原文＋rc＋关键输出行）

```sh
# 步骤 1（N-36 矩阵两向；矩阵脚本在 review/evidence/，只读）
python3 review/evidence/r11_config-fp-matrix.py
for s in qemu-4vm-full qemu-4vm-smmu-pcie qemu-4vm-smmu-audit-reject qemu-4vm-tdm-smp; do
  make test SCENARIO=$s
done
# 步骤 2（N-37 FP 状态测试：注入/恢复）
make test SCENARIO=<新场景或 qemu-4vm-tdm-smp>
grep -rnE 'fpcr|fpsr|q[0-9]+' guests/ murus/tools/ | wc -l
# 步骤 3（N-38 禁用 Group 1 用例）
make test SCENARIO=qemu-4vm-irq
# 步骤 4（N-39 镜像偏移消歧）
make test SCENARIO=qemu-4vm-image-reject && make test SCENARIO=qemu-4vm-smmu-pcie
grep -rn '\.offsets()' crates --include='*.rs'
# 步骤 5（N-40 陈旧引用基线复跑）
bash review/evidence/r11_stale-doc-refs.sh
# 步骤 6（N-41 ID 寄存器口径）
grep -rn 'deny-and-report-absent\|sanitized to hide FP' crates/hv-core/src | wc -l
# 步骤 7（N-42 杂项 grep 清零）
grep -n 'SGI 0 is' crates/platform-qemu-virt/src/gic.rs
grep -rn 'el2_phys_eoi' crates
grep -n 'staging_overlap' crates/config-tool/tests/fixtures/README.md | wc -l
grep -rn 'include_bytes!' crates --include='*.rs'
# 收口
make check && bash review/run-gates.sh
```

## 2. 不排期（明确不做，保持诚实标注）

| 项 | 为什么 | 缺什么 |
| --- | --- | --- |
| FP 上下文寄存器级注入测试（若人批不通过） | 属 FP 变更，须人批准入库；本轮未执行 | 人批（批准人与范围）；若批准则并入步 2 两向自证 |
| 真板项（引导器加载契约／保留内存／安全启动链／CNTHP PPI／PL011 与 SCTLR_EL2 复位值／SMP 注入／SMMU 别名与 EL3/power 通道） | QEMU 不建模；ADR-003／019 与 ACC 已标真板待验 | 真板／硅片 Rev（`phase2-preflight.md` 前置清单） |
| GitHub Actions 真实 runner 实跑 | 本机无 `gh` 与认证；CI 固定 QEMU 10.2.1，本机 11.1.3 | CI 日志（两个 job） |
| `guests` 全链从零重建（内核／BusyBox／rootfs） | 复用 `tarball/artifacts/`（22 项 SHA-256 核验通过） | 构建机时间预算 |
| 第十轮 N-31 三场景（`qemu-4vm-full`／`console`／`single-uart`）复跑 | 属第十轮 handoff 步 2（N-31），本工作区未打补丁 | 按第十轮 handoff 交付后随场景回归 |

## 3. 已闭合不再排期

- **N-1～N-30 全部关闭**（第七轮收口；第八、九、十轮保持）。
- **E1／F4 整行关闭**（第六轮）。
- **CAL-22**（本轮方法记录）：结构性矛盾类结论必须做「配置矩阵 × 代码开关」机判化（`evidence/r11_config-fp-matrix.py`）；位段核验不得因单一 PDF 库缺失（本轮 `pypdf` 缺而 `pymupdf` 可）判无法判定。
- **第十轮 N-31～N-35 仍开放**（见 [handoff-20270101-round10.md](handoff-20270101-round10.md) 与 `open-items.md` §1），不属本轮范围；两轮开放项合计 12 条（N-31～N-42）。

## 4. 下一轮入口条件

1. 上述七步全部交付且每步附「命令原文＋rc＋关键输出行」；N-36／N-37／N-38 附人批记录；`git status --porcelain -uall` 与 `git diff HEAD` 在四个仓库均为 0 行。
2. `python3 review/evidence/r11_config-fp-matrix.py` 输出「合计冲突配置数: 0」；`bash review/evidence/r11_stale-doc-refs.sh` 陈旧引用带注记或检查纳入 `make check`；`make check` 全绿、`bash review/run-gates.sh` 的 G0–G12 全 0。
3. FP 状态测试可复跑并在注入下变红（人批范围内）；`qemu-4vm-full`／`qemu-4vm-smmu-pcie`／`qemu-4vm-smmu-audit-reject`／`qemu-4vm-tdm-smp`／`qemu-4vm-irq`／`qemu-4vm-image-reject` 六场景逐条 PASS。
4. 若本轮之后进入重构批次（ADR-017/018、IPC/console/故障遏制）核实，按第十二轮入口逐项对账 `docs/murus-refactor/run/*-report.md`，不提前宣称批次闭合。

## 5. 开发机回写（2027-01-02）

- 人批记录：用户（项目负责人）于 2027-01-02 在本会话批准 N-36／N-37／N-38 的全部 FP 相关改动（FP helper 开关、FP 状态测试与注入、vGIC 维护路径），批准范围与日期按 `review/rules.md` §4 记录。
- 提交：`murus` aa8828e（N-36～N-42）、`guests` 9e31020（FP 测试、Group 1 回归、构建/校验脚本）、`docs` fe0617d（历史命令注记）。提交后四仓 `git status --porcelain -uall` 与 `git diff HEAD` 均 0 行（`service-vm` 4cfbe15 未变更）。review 侧同步本 §5 并把 `evidence/r11_config-fp-matrix.py` 改为解析 `fp.rs` 实际 `enabled()` 判据（`evidence/r11_config-fp-matrix.log` 保持 @1cafb61 历史快照，MANIFEST/README 同步）。
- 步骤 1（N-36）：`python3 review/evidence/r11_config-fp-matrix.py` → rc=0，`# fp.rs enabled() 判据识别为：multiplex`、`合计冲突配置数: 0`（脚本仍硬编码 `!has_smmu` 时输出冲突 3）；隔离副本把 `fp::enabled` 改回 `!has_smmu` → rc=1，冲突 `qemu-4vm-full.toml`／`qemu-4vm-smmu-pcie.toml`／`qemu-4vm-smmu-audit-reject.toml`，`合计冲突配置数: 3`；四场景 `qemu-4vm-full`／`qemu-4vm-smmu-pcie`／`qemu-4vm-smmu-audit-reject`／`qemu-4vm-tdm-smp` 逐条 `RESULT: PASS`（rc=0）；`fp-audit: OK scanned 53 file(s), no FP/SIMD/SVE instructions found.`。
- 步骤 2（N-37）：`guests` 以 `SKIP_SERVICE=1 SKIP_BUSYBOX=1 ./scripts/build-all.sh` 重建测试/rootfs/initramfs/role Images，rc=0，`verify-artifacts: per-role ARM64 ... OK`；`make test SCENARIO=qemu-4vm-tdm-smp` → rc=0 `RESULT: PASS (scenario=qemu-4vm-tdm-smp)`，host 断言含 `[guest2] fp test: PASS`（四份配置以 `murus.fp_test=1` 启用）；隔离副本令 `fp::enabled` 恒 false → rc=2，日志指出 `q26..q31` 与 `fpcr/fpsr` 期望/实际不一致，`[guest2] fp test: FAIL`，`AssertionError: qemu-4vm-tdm-smp/boot: unexpected marker '[guest2] fp test: FAIL'`；`grep -rnE 'fpcr|fpsr|q[0-9]+' guests/ murus/tools/ | wc -l` = 96；AOU-029 所列 `make test SCENARIO=qemu-4vm-tdm-smp` 与 `guests/tests/murus-fp-test.c` 均存在。
- 步骤 3（N-38）：`make test SCENARIO=qemu-4vm-irq` → rc=0 `RESULT: PASS (scenario=qemu-4vm-irq)`（condition met in 23.5s；`test-irq.py` 断言 `[irq] group1 disable state=ok`）；隔离副本恢复 `let hcr: u64 = 1u64 | (1u64 << 7);` → rc=2，`testlib.TestTimeout: qemu-4vm-irq: timeout after 180s`，guest2 停在 `[irq] info version=1 vcpus=2 early_ok=1`、无 group1 完成标记；恢复修复后 `qemu-4vm-irq` 与 `qemu-4vm-full` 均 PASS；`grep -n 'VGrp1DIE\|deactivation' crates/hv-core/src/arch/sysregs.rs` 命中注释明确只置 `En`、不置 `VGrp1DIE`。
- 步骤 4（N-39）：选方案②，`grep -rn '\.offsets()' crates --include='*.rs'` = 0；`grep -rn 'read by the boot loader' crates --include='*.rs'` = 0；header 32–64 字节统一为「保留、必须为 0」，`wrap_image` 不再传偏移，`image.rs` 单测 `rejects_nonzero_reserved_offset_fields` 覆盖非零拒绝；`qemu-4vm-image-reject` 与 `qemu-4vm-smmu-pcie` PASS（rc=0）。
- 步骤 5（N-40）：`bash review/evidence/r11_stale-doc-refs.sh` → rc=0，§3 的 7 文件 36 行命中全部带「历史记录/历史命令」注记（audits 8、aou 12、architecture-decisions 6、m5 6、phase2-preflight 1、prompts 1+2），`prompts/` 3 行判据文本未改；`make check` rc=0。
- 步骤 6（N-41）：`grep -n 'deny-and-report-absent\|sanitized to hide FP' crates/hv-core/src` = 0；`grep -n 'emulate_id_read' crates/hv-core/src` 仅余 `boot.rs:3056` 的删除决策注释（不可达分支已删）；ID 文档改为 TID3=0 直读真值 + EL1 helper，CPTR 注释同步；`cargo test`（hv-core 76 tests、config 11 tests/1 ignored、negative fixtures 3、workspace doctests 26）与 clippy 三向 rc=0。
- 步骤 7（N-42）：`grep -n 'SGI 0 is' crates/platform-qemu-virt/src/gic.rs` = 0；`grep -rn 'el2_phys_eoi' crates` = 0（无调用者 helper 已删）；`grep -n 'staging_overlap' crates/config-tool/tests/fixtures/README.md` = 6；`grep -rn 'include_bytes!' crates --include='*.rs'` 仅 `fp.rs`；`TEST PASS` 由 `switches` 改为 `rounds` 并同步 `test-smoke.py`/`test-image-reject.py`/`scenarios.json`；`qemu-4vm` 与 `qemu-4vm-tdm-deterministic` PASS。
- 收口：`make check` rc=0 全绿（hv-core 76 tests、config 11 tests/1 ignored、negative fixtures 3、workspace doctests 26；check-rename / check-docs-commands / traceability（94 requirements、26 doctests、68 waivers、0 uncovered）/ platform boundary / fp-audit 53 files 0 / unsafe 386 / cargo-deny OK / cargo-geiger 0/0 均通过；REUSE 本机未安装 skip）。`qemu-4vm-full`／`qemu-4vm-smmu-pcie`／`qemu-4vm-smmu-audit-reject`／`qemu-4vm-tdm-smp`／`qemu-4vm-irq`／`qemu-4vm-image-reject` 六场景逐条 `RESULT: PASS`（rc=0），另 `qemu-4vm`／`qemu-4vm-tdm-deterministic` PASS。`guests` 未从零构建 service/busybox（`SKIP_SERVICE=1 SKIP_BUSYBOX=1`），复用既有预编译产物，符合 §2「不排期」项。
- 未执行：`review/run-gates.sh` 硬编码 `WS=/home/nikos/Home/Documents/Hypervisor`，本机工作区为 `/Users/aningsk/work/Hypervisor`；按 §0.4 由 review 侧复跑 G0–G12。
