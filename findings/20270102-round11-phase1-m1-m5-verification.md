# 第十一轮·Phase 1（M1–M5 里程碑）首次功能核实

- 对象：`murus/` develop @ **1cafb61**（`docs: update README status for Phase 1.5 closure`）；`guests/` develop @ **d0df691**；`service-vm/` develop @ **4cfbe15**；判据 `docs/` develop @ **50306cb**
- 基线：第九轮 `murus/` main @ `b5078e1`（v0.2.1）只审过 Phase 0/v0.2.1；第十轮只审 Phase 1.5（M6–M9）⇒ **Phase 1（M1–M5）自 v0.2.1 后未做过功能核实**，本轮补齐
- 范围：首轮 Phase 1 **功能核实**（非修复核实）。判据 `docs/murus-archive/prompts/prompt-phase1.md` 里程碑 89–93 行＋硬验收 241–252 行；`audits/phase1-audit.md`；`design/aou-assumptions.md`、`architecture-freeze.md`、`platform-trait-freeze.md`、`m5-tdm-report.md`、`phase2-preflight.md`、ADR-003/004/008/010/017/018。重构批次 1–7（ADR-017/018、IPC/console/故障遏制）留第十二轮
- 结论：**新增 N 7 条（P1 1、P2 4、P3 2）**；验收 11 条 **成立 8／部分成立 3**（行 4 的 phase2-preflight 自留项、行 7 的 N-36/N-37/N-41、行 11 的 N-40）；本轮复跑 19/19 场景 RC=0 PASS；同 commit 门禁沿用第十轮实跑（G10/G13 缺产物判 75）。最重 **N-36（P1）**：`fp::enabled = !has_smmu` 使 3 份含 SMMU 的 4-VM 配置对 guest2 的 2 vCPU@TDM 走**直通 FP 路径**（不保存/恢复 FP/SIMD），与 `config.rs`「多 vCPU 必须全 TDM」及 AOU-029/architecture-freeze 的声明结构性矛盾
- 门禁日志：`gates/20270101-1cafb61.log` ＋ `.log.rc`（同 commit 1cafb61，第十轮 21:53 实跑，run-gates v3；本轮未重跑门禁本体）；场景复跑 `evidence/r11_scenarios.log`（2027-01-02 09:18，QEMU 11.1.3）

## 1. 需求层：M1–M5 里程碑与 11 条硬验收逐项核实

| # | 判据（来源） | 实测 | 结论 |
| --- | --- | --- | --- |
| 1 | 验收#1（M1/M5）：验证器拒全部非法配置样例（负向进 CI）；合法 3-VM/4-VM 配置通过；配置哈希打印于启动日志 | G2b config-tool 10 passed＋`negative_fixtures.rs` 3 项（INVALID 20 条×2：含 6 条 `staging_overlap_*`；断言 `generate` 不产出目录；正例 `valid_three_vm`／`valid_four_vm`，`vms.len()` 断言 3／4）；fixtures 22 个 TOML；`qemu-4vm-image-reject` PASS（8 类镜像缺陷）；启动日志 `config name="smmu-audit" hash=0x8c1ac6cc2ec89226 vms=4`（`r11_scenarios.log:46`，`boot.rs:1039–1040`）；G6 `check-rename`／`traceability` PASS | 成立 |
| 2 | 验收#2（M5）：QEMU `-smp 4` 下 4-VM 参考配置按绑定运行，每核有调度活动，确定性 `TEST PASS`（CI） | `qemu-4vm`／`qemu-4vm-smoke` PASS（`TEST PASS (switches = 12)`，断言 `vms=4`＋四 VM 名）；`qemu-4vm-tdm`（test-run）／`qemu-4vm-tdm-deterministic` PASS；`qemu-4vm-tdm-smp` PASS（guest2 2 vCPU SMP）；G5 五个无产物场景 rc=0；G2 75 passed | 成立 |
| 3 | 验收#3（M2）：vGIC/vTimer 稳定；维护中断路径故障注入通过；无栈重入 | `qemu-4vm-irq` PASS（vGIC 优先级/抢占/EOI、SPI 48/49 路由、HVC #6 负例、guest2 双 vCPU 双向 SGI）；`qemu-4vm-nested-el2-fault` PASS（gdb 断点 `vgic_handle_maintenance` 注入 → nested EL2 exception，exit 5）；`qemu-4vm-stage2-fault` PASS；**维护中断使能位语义误注与潜在风暴（N-38）** | 成立（N-38 关联风险） |
| 4 | 验收#4（M3/M4）：virtio 转发链（blk/net/vsock）＋ M4 宿主 PCIe 端到端（NIC/blk/vsock，经 SMMU）＋ SA-004-1/2/3 | `qemu-4vm-virtio` PASS（generic guest labels；net/vsock PASS；forbidden 无 panic/fault）；`qemu-4vm-smmu-pcie` PASS（`test-smmu.py` 断言 host virtio_blk `[vda]`/virtio-net/virtio-serial、guest1 net/vsock PASS、forbid smmuv3/arm-smmu）；**`phase2-preflight.md:66` 仍自留未勾选「M4 QEMU PCIe 宿主设备（NIC/blk/vsock）完整端到端与宿主通信的复核」**；QEMU 11.1.3 无 vhost-vsock-pci，vsock 宿主桥用 `virtio-serial-pci` 等价方案（文档化偏差） | 部分成立（QEMU 级场景通过；端到端复核项仍挂 phase2-preflight，见 O-1） |
| 5 | 验收#5（M4）：SMMU 五步（映射→配置→全量审计→枚举验证→锁定）；枚举 N/A 标注；窗口仅无中断 EL1 shim；锁后才加载 Linux/映射 ECAM；SA-003-1/2/3 | `test-smmu.py` 330 行：require／exactly_once／order（`audit ok`→`lock ok`→`lock probe fault`→`shim->linux switch`→`[service] linux booted`）、`entries=64`/`registers=21`、`enumerate channels: mmio=checked alias=N/A qemu-single-window`、`far=`/`state_unchanged`；`qemu-4vm-smmu-pcie` 与 `qemu-4vm-smmu-audit-reject`（forbid 全部成功标记）PASS | 成立 |
| 6 | 验收#6（M5）：边缘超配测量报告（TDM 预算符合性＋Linux 抖动分布标注占位 guest＋exit/注入延迟指示性数字） | `qemu-4vm-tdm-budget` PASS（`collected PCPU-timed budget samples vcpu0=475 vcpu1=43`）；`test-tdm.py` 断言 boot `[guest2] smp: Brought up 1 node, 2 CPUs`、每 vCPU ≥20 样本（`budget_us=1000`）；`m5-tdm-report.md` 在位（2460 样本、标注 TCG/占位 guest）；**报告与配置名陈旧（N-40）** | 成立（指示性数据；N-40） |
| 7 | 验收#7（M1/M3/M4）：Linux guest 稳定；guest FP 策略定稿且不谎报 ID；`fp-audit` 仍 0 命中 | G4 fp-audit rc=0（68 文件 0 命中）；19 场景 Linux guest 引导稳定；**但：(a) 3 份 SMMU 配置禁 helper × guest2 2-vCPU TDM（N-36）；(b) FP 上下文无任何功能测试，AOU-029 证据 `make test-m5`/`tools/test-m5.py` 不存在（N-37）；(c) ID 寄存器文档称清 FP/SIMD/SVE 而实现直读实值、`emulate_id_read` 位段错且不可达（N-41）** | **部分成立（N-36／N-37／N-41）** |
| 8 | 验收#8：Phase 0 门禁保持（missing_docs/clippy/doctest/deny/REUSE/unsafe 清单），E1 覆盖对账 | 同 commit 门禁 `gates/20270101-1cafb61.log.rc`：G0/G1/G2(75)/G2b(10＋3)/G3(26 doctests)/G4/G5/G6/G7a/b/c/G9a/G9b(136/136)/G11a/b(390 sites)/G12 全 0；G6 `traceability: 95 requirements, 26 doctests, 69 waivers, 0 uncovered`；G10/G13 缺产物记 75（G13 本轮 19 场景复跑 19/19 PASS） | 成立 |
| 9 | 验收#9：需求追踪矩阵工具可运行，全部需求有测试或显式豁免，CI 报警生效 | `tools/traceability.py --check` 输出 `0 uncovered`；G6 `make check` 含该步骤 rc=0 | 成立 |
| 10 | 验收#10：platform trait 冻结文档（契约清单＋版本＋反向依赖检查 CI 化） | `platform-trait-freeze.md` 冻结版本 `platform-trait-1.3.0`（1.0.0～1.3.0 变更史在位）；G6 `check-platform-boundary.py` PASS | 成立 |
| 11 | 验收#11：文档增量齐备（AoU retired/新增、ADR 增量、NOTES 实测、架构定型声明） | `architecture-freeze.md`（2026-12-30/31 追加、FP 已知偏差行 42）、`platform-trait-freeze.md`、ADR 增量、`NOTES.md`、AOU-004/007/013 retired（49–51/83–85/95–97）在位；**归档文档仍引用不存在的命令/配置名（N-40：phase1-audit 8 行、aou-assumptions 13 行、architecture-decisions 6 行、m5-tdm-report 6 行、phase2-preflight 1 行、prompts 2 文件 3 行）**；AOU-029 证据声明不实（N-37） | 部分成立（N-40；N-37） |

## 2. 一致性层

### N-39（P2）image header 的 `load_offset`/`entry_offset` 是第二真值：写入恒 0、`offsets()` 全仓 0 调用、boot 只读配置

- **判据**：`image.rs:10–19` 头格式表定义 `| 32 | 8 | load_offset |`、`| 40 | 8 | entry_offset |`；`image.rs:301–308` `offsets()` 文档称「Returns `(load_offset, entry_offset)` from a validated image header」「offsets are read by the boot loader after `validate`」；M1「guest 镜像格式定稿（magic/对齐/大小上限/校验）」。
- **实测**：`.offsets()` 全仓调用 **0 次**（`grep -rn '\.offsets()' crates --include='*.rs'` = 0）；`platform-qemu-virt/build.rs:85–101 wrap_image` 对 stub 与 shim 一律 `write_header(kind=BAREMETAL, payload_len, 0, 0, crc32)`（两个偏移写 0）；而 `qemu-4vm-smmu-pcie.toml:181–182` 配置 `[shim] entry_offset = 0x08000000`、`load_offset = 0x08000000`；`boot.rs:899/925/950/972` 的 validate/load 全部用配置值（`vm_cfg.load_offset` 913/939、`shim.load_offset` 960/979），`validate_vm_image`/`validate_shim_image` 不比对 header 偏移与配置。
- **结论/定级**：header 偏移字段与配置是两份真值且互不校验；`offsets()` 文档所称「boot loader 读取」不成立（死 API）。若后续改为按 header 装载/校验，现有 .mimg（0/0）与配置（0x08000000）立即冲突。口径/契约问题，定 **P2**。
- **修复方向**：二选一并消歧：① `validate_*` 校验 header 的 load/entry 与配置一致（或 header 写真实偏移）；② 把 header 偏移定义删除/标 RES0，改写 `offsets()` 文档并删除或标注未用，配置为唯一真值。
- **证据**：`r11_static-evidence.log` E 段。

### N-40（P2）归档的 Phase 1 审计/证据文档仍引用不存在的命令与配置名；`check-docs-commands.py` 不扫 archive

- **判据**：`docs/murus-archive/README.md`（迁入保语义；Phase 1 审计/设计是验收证据链一环）；现行仓库入口由 `tools/check-docs-commands.py` 约束。
- **实测**（`r11_stale-doc-refs.log`）：旧 token（`m5.toml`、`m5-measure.toml`、`tools/test-m5.py`、`make test-m5`、`tools/test-m3.py`、`make test-m3`、`test-m3-sa004`、`tools/test-m4.py`、`make test-m4`、`make console` 等）在现行 murus **全部不存在**（`tools/test-m*.py` 0 个、`config/m5*.toml` 0 个、Makefile `test-m*` 目标 0 个）。`docs/murus-archive`（排除 `refactor-2026-12-22` 历史交接包 3 文件 58 行）命中：`audits/phase1-audit.md` **8 行**（M1–M5 主表 12–18 行仍以 `make test-m3`/`test-m3-sa004`/`make test-m4`/`make test-m5` 为「主要证据」）、`design/aou-assumptions.md` **13 行**（AOU-019/025/029 等证据行）、`design/architecture-decisions.md` **6 行**、`design/m5-tdm-report.md` **6 行**（`m5.toml`/`m5-measure.toml`/`tools/test-m5.py`）、`design/phase2-preflight.md` **1 行**（行 72 把 `m5.toml` 与 `qemu-4vm-*` 混写）、`prompts/` 2 文件 3 行（判据文本，不要求改）。批次 2–7 行已带「历史记录」注记，但主表与原 AOU 证据行没有。`check-docs-commands.py:28–34` 只扫 7 个产品文档（README.md、CONTRIBUTING.md、doc/README.md、doc/user/{quickstart,scenarios,console,troubleshooting}.md），不覆盖 archive。
- **结论/定级**：按现行仓库无法照 Phase 1 审计与测量文档复现证据（证据链口径缺口）。定 **P2**（若口径把归档文档一律视历史文本可降 P3）。
- **修复方向**：沿用 AOU-025 批次 2 的注记格式，在 phase1-audit 主表与 AOU-019/029/m5-tdm-report/phase2-preflight:72 加「历史命令（Phase 1 时点；现行命令见 X）」；或把 archive 的陈旧命令清单检查加入 `check-docs-commands.py`（白名单＋要求带历史注记）。
- **证据**：`r11_stale-doc-refs.log`。

### N-41（P3）ID 寄存器：文档↔实现漂移 + `emulate_id_read` 位段错且不可达 + CPTR 注释过期

- **判据**：prompt-phase1 验收 #7「guest FP 状态策略定稿且不谎报 ID 寄存器」（`murus-archive/prompts/prompt-phase1.md:247`）。
- **实测**：
  - `sysregs.rs:260–274 guest_id_aa64pfr0_el1` 文档称「FP (bits 16..19)、AdvSIMD (20..23)、SVE (32..35) are cleared because the guest FP/SIMD policy is deny-and-report-absent」，实现（269–273 行）直接 `read_id_aa64pfr0_el1()` 返回实值；而 `sysregs.rs:63–65 HCR_EL2_INIT` 注释写「TID3 clear so Linux guests see the architectural ID registers, including FP/SIMD, truthfully」——两处注释互相矛盾。实际策略是 TID3=0 直读实值（FP/SIMD 诚实可见、配直通/EL1 helper），文档未随策略更新。
  - `boot.rs:1885–1903 emulate_id_read` 文档称「PFR0 is sanitized to hide FP/SIMD」，ESR 解码位段错：`op1=(esr>>17)&0x7; crn=(esr>>13)&0xF; crm=(esr>>9)&0xF; op2=(esr>>5)&0x7; rt=esr&0x1F`；对照同文件 `emulate_gic_sgi`（1914–1919）的正确 ISS 位段（op0>>20、op1>>14、crn>>10、crm>>1、op2>>17、rt>>5）。因 `HCR_EL2_INIT` 未置 TID3（无位 18），ID 读取不 trap，`boot.rs:3070` 的分支不可达；即便可达，`crm==4` 判定也永不匹配（且解码的位段与 ESR 定义不符）。
  - `sysregs.rs:68–73 CPTR_EL2_INIT` 注释称「one VM per pCPU (or time-shares vCPUs of the same VM)… full save/restore remains a Phase-2 item」，与 M5 已实现的 EL1 FP helper（`fp.rs`）矛盾。
- **定级**：**P3**（注释/不可达死路径；当前运行不受影响；若将来置 TID3=1 会立即暴露错误模拟）。
- **修复方向**：统一文档口径为「pass-through + EL1 helper，ID 真值可见」；修正 `emulate_id_read` 位段或连同 `boot.rs:3070` 调用一并删除并注明不可达；改写 CPTR 注释。
- **证据**：`r11_static-evidence.log` C 段。

### N-42（P3）注释漂移、死代码与无消费者配置项（杂项）

- **`gic.rs` 注释与常量不一致**：`crates/platform-qemu-virt/src/gic.rs:36 FIQ_FIXTURE_SGI = 15`，126–130 行注释写「SGI 0 is a Group 0 interrupt (GICR_IGROUPR0 bit 0 clear)…」但代码用 `!(1 << FIQ_FIXTURE_SGI)` 清 bit15（与 `1 << FIQ_FIXTURE_SGI` 的 ISENABLER0 位一致）。
- **`el2_phys_eoi` 无调用者**：`sysregs.rs:514` 定义，全仓引用 1 处（定义自身），deferred physical SPI EOI 未接线（死代码或未完成接线，需明确）。
- **`Cargo.toml:11–12` 注释过期**：guest-stub 写「embedded via `include_bytes!`」、config-tool 写「image wrapper… embedded images」；Phase 1.5 后全仓 `include_bytes!` 仅 `fp.rs:32`（与第十轮 N-34 同族，属 Phase 1 侧遗留）。
- **`boot_group`／`boot_groups` 无运行时消费者**：仅 `config.rs:1560–1582` 校验、`config-tool` 解析/生成与 `dtb.rs:791` 测试夹具；`hv-core/src/boot.rs` 与 `platform-qemu-virt/src` 引用 **0 次**（`grep boot_group`）。ADR-010 的「启动组（并行启动分组）」目前只在配置/校验/生成层存在，运行时启动顺序未消费该字段（是否已废弃或待 Phase 2 需在配置文档注明）。
- **`should_exit` 用 `rounds`，输出标签为 `switches`**：`scheduler.rs:283–285 self.rounds >= TEST_SWITCHES`；`boot.rs:3648–3650` 打印 `TEST PASS (switches = ` + `sched.rounds()`；`record_switch_slot`（162–169）中 `switches` 仅真切换递增、`rounds` 每 tick 递增（与 N-17 同族残留：标签与语义不一致；场景断言 `switches = 12` 实际读取的是 rounds）。
- **fixtures README 与夹具集不同步**：`crates/config-tool/tests/fixtures/` 23 项（22 个 TOML＋README）；README 只列 14 条 invalid＋2 正例，`staging_overlap_*` 6 个夹具 **0 命中**（`negative_fixtures.rs` INVALID 20 条中含 6 条）。
- **定级/证据**：均 P3；`r11_static-evidence.log` F 段。

## 3. 回归并发层

### N-36（P1）SMMU 配置禁用 FP helper × 多 vCPU 必须 TDM：guest2 2-vCPU@pcpu3 走直通 FP，FP/SIMD 状态跨 vCPU 不保存

- **判据**：prompt-phase1 验收 #7（FP 策略定稿）；`architecture-freeze.md:42`「M5 TDM vCPU 分时由 EL1 helper 保存/恢复 `q0–q31`/`FPCR`/`FPSR`（AOU-029）」；AOU-029「启用 TDM 且同一物理核复用多个 vCPU 时…保存/恢复」；M5 里程碑（TDM 预算执行与边缘超配 5 vCPU/4 核）。
- **代码路径**：`arch/fp.rs:45–47 pub(crate) fn enabled(has_smmu: bool) -> bool { !has_smmu }`；`boot.rs:1355`（helper 三页映射）与 `boot.rs:1702`（`enter_selected` 进入 helper）都按同一开关门控；不启用时走直通 FP（`boot.rs:1700–1705` 之外的分支），切换不保存/恢复硬件 FP/SIMD 寄存器。`fp.rs:8–9` 与 `boot.rs:1353–1354` 注释写明理由「Static one-vCPU-per-pCPU SMMU configs keep the direct-FP path, where no per-vCPU multiplexing occurs」/「SMMU/static configs keep the direct-FP path because they do not multiplex vCPUs」。
- **矛盾**：`config.rs:1264–1269` 强制「任何 `vcpus > 1` 的 VM 必须全 TDM 调度」（否则 `TdmBinding`）；`config.rs:1281–1289` 要求 pcie/smmu/shim 三者同有；而 12 份配置中 `qemu-4vm-full.toml`、`qemu-4vm-smmu-pcie.toml`、`qemu-4vm-smmu-audit-reject.toml` 三份同时 `smmu.is_some()=true`（fp=false）且 guest2 `vcpus=2, pcpu=3`＋`[[tdm]] pcpu=3` 两槽（`r11_config-fp-matrix.log`：冲突 3/12）。即「SMMU 配置不多路复用 vCPU」的前提在现行配置与校验规则下不成立。
- **影响**：这三份配置下 guest2 的 vCPU0/vCPU1 在同一物理核上时间片轮转，却走直通 FP：切出时留在硬件 `q0–q31`/`FPCR`/`FPSR` 的状态会被另一个 vCPU 读取/覆盖，FP/SIMD 使用结果不确定（容器内跨 vCPU 状态泄漏/破坏）。`qemu-4vm-full` 还是产品形态累积参考配置与 CI 场景。
- **为什么现有场景全绿**：19 个场景的 stub/Linux guest 都没有对 FP 状态的读写校验（见 N-37），且 Linux 用户态/内核在该测试负载下未必触发 FP 寄存器差异，故 19/19 PASS 不构成反证。
- **定级**：**P1**（同核复用 vCPU 的 guest 状态隔离/正确性语义缺口；若评审口径限定「仅 guest 内部两 vCPU」可降 P2，但它是结构性配置矛盾且命中的是 CI 参考配置）。按纪律本轮**未做 FP 注入/改动**（FP 需人批），结论由配置矩阵机判＋源码路径静态成立。
- **修复方向**：`fp::enabled` 不看 `has_smmu` 而看「本配置是否存在同核 vCPU 复用（vcpus>1/TDM）」或统一全部启用 helper（若 SMMU 窗口的 shim 不需 helper，需在窗口内保持直通并写明假设）；同步修正 `fp.rs`/`boot.rs` 注释、AOU-029、`architecture-freeze.md:42`；补 FP 状态功能测试（N-37）；三份配置的回归场景复跑。
- **证据**：`r11_config-fp-matrix.log`（12 配置矩阵，冲突 3）、`r11_config-fp-matrix.py`、`r11_static-evidence.log` A 段。

### N-37（P2）FP 上下文保存/恢复无功能测试；AOU-029 的证据声明指向不存在的脚本与目标

- **判据**：AOU-029（`docs/murus-archive/design/aou-assumptions.md:319–323`）：「`fp-audit` 仍为 0，`tools/test-m5.py` 的 TDM 测试覆盖 vCPU 切换」；证据 ID `EVID-M5-FP`（`arch/fp.rs`、`fp_helper.bin`、`fp-audit` 0 命中、`make test-m5` PASS）。
- **实测**：`tools/test-m5.py` **不存在**，`Makefile` 无 `test-m5` 目标（`r11_static-evidence.log` B 段）；`tools/` 与 `guests/{scripts,tests,rootfs}` 搜索 `fpcr|fpsr|q[0-9]+ register|fp state|fpsimd|simd` **命中 0 行**；`test-tdm.py`（150 行）的断言面只有 `[guest2] smp: Brought up 1 node, 2 CPUs`、`[tdm-measure] core=\d+ vm=3 vcpu=(\d+) budget_us=1000 actual_us=(\d+)` 每 vCPU ≥20 样本、test-run 模式 `vms=4`＋`TEST PASS`；`qemu-4vm-tdm`/`tdm-smp`/`tdm-budget`/`tdm-deterministic` 四场景没有任何 FP 状态断言，guest 未读写 FP 寄存器。
- **结论/定级**：helper 的保存/恢复语义（`copy_state_to_scratch`、`ENTRY_SAVE`/`ENTRY_RESTORE`、HVC #5 回填）完全未被测试覆盖；AOU-029 的「覆盖 vCPU 切换」证据声明不实（引用不存在的脚本与 make 目标）。证据链缺口，定 **P2**。
- **修复方向**：新增最小 FP 状态测试（guest2 vCPU0/vCPU1 各写不同 q 寄存器/FPCR 模式→切换回读比对，或 Linux 侧程序各自计算校验），并入 `qemu-4vm-tdm-smp` 或新场景；更新 AOU-029 的证据 ID 与命令（同时覆盖 N-36 修复后的 SMMU 配置）。
- **证据**：`r11_static-evidence.log` B 段；`r11_stale-doc-refs.log`。

### N-38（P2）`ICH_HCR_EL2` bit7=VGrp1DIE 被误注为使能 EOI 维护；guest 禁用 Group 1 时维护 PPI 电平不被清除（潜在风暴）

- **判据**：IHI0069H（GICv3/v4 架构规格）`ICH_HCR_EL2` 位段（前段以 pymupdf 抽取核验：bit4 VGrp0EIE、bit5 VGrp0DIE、bit6 VGrp1EIE、bit7 VGrp1DIE；`ICH_MISR_EL2` bit0 EOI 等）；`sysregs.rs:368–392`。
- **实测**：`configure_vgic`（381 行）写 `let hcr: u64 = 1u64 | (1u64 << 7);` 并注释「`ICH_HCR_EL2` (`En`, and Group 1 deactivation maintenance so guest EOIs raise the maintenance PPI)」。实际 `VGrp1DIE` 是「虚拟 Group 1 被禁用」维护使能：当 `ICH_VMCR_EL2.VENG1==0` 时维护中断保持置位；**EOI 维护不靠该位**——`ICH_MISR_EL2.EOI` 在 EISR 非零（LR State=Invalid 且 EOI bit[41]=1）且 `ICH_HCR_EL2.En=1` 时自动置位。现行 `VGIC_DEFAULT_VMCR`（`vm.rs:183–185`）= `(0xFF<<24) | (1<<1)`（VENG1=1），所以常态不触发，测试全绿是「碰巧」；一旦 guest 经虚拟 CPU 接口写 `ICC_IGRPEN1_EL1` 使 Group 1 禁用（VENG1→0，例如异常/关机路径或初始化先清后置），`vgic_handle_maintenance`（`sysregs.rs:530–563`）只读 MISR/EISR 并清 `State=0 && EOI=1` 的 LR，**不改 ICH_HCR/VENG1、不清 VGrp1D 原因**，维护 PPI 电平持续断言 ⇒ 维护中断风暴/活锁（vGIC 路径）。全仓也无 `ICC_IGRPEN1` 的 EL2 模拟/观测路径（`grep igrpen` 仅 `platform gic.rs` 物理侧初始化）。
- **定级**：**P2**（潜在：当前 guest 不触发；一旦 guest 合法禁用 Group 1 即演变为中断风暴，属 vGIC 维护路径健壮性）。
- **修复方向**：注释按 `VGrp1DIE` 真实语义改写；若不需要 Group 1 禁用事件则 `hcr` 只置 `En`（EOI 维护仍成立）；或在 `vgic_handle_maintenance` 增加 `MISR.VGrp1D` 分支处理/清除策略；补 guest 禁用 Group 1 的回归用例。
- **证据**：`r11_static-evidence.log` D 段。

## 4. 门禁结果（同 commit `1cafb61` 沿用第十轮实跑 `gates/20270101-1cafb61.log`；本轮只复跑场景）

| 门禁 | rc | 关键输出 |
| --- | --- | --- |
| G0 ci.yml 语法 | 0 | 18 步骤、11 个 `run:` 块全部 `bash -n` 通过 |
| G1 build / G4 fp-audit | 0 / 0 | release 构建成功；fp-audit 扫描 68 文件 0 命中 |
| G2 units / G2b config | 0 / 0 | hv-core lib **75 passed**（doctest 26）；config-tool 10 passed＋3 negative fixtures（1 ignored） |
| G3 doctests | 0 | **26 passed**（traceability `95 requirements, 26 doctests, 69 waivers, 0 uncovered`） |
| G5 no-artifact | 0 | 5 场景（qemu-4vm／smoke／image-reject／stage2-fault／nested-el2-fault）全 PASS |
| G6 make check | 0 | fmt／三向 clippy／check-rename／docs commands／traceability／platform boundary／deny 四段／unsafe **390 站点集合相等**／reuse 136/136 |
| G7a／G7b／G7c clippy | 0／0／0 | cross（四 crate）／host（hv-core）／host（config-tool）均 `-D warnings` 通过 |
| G8 geiger 表值 | 记录型 | hv-core 93/93、4194/4194；platform 25/25、509/509；guest-stub 与 smmu-shim 0/0 🔒 |
| G9a deny / G9b REUSE | 0 / 0 | advisories/bans/licenses/sources ok；干净树 138 文件、136/136 合规 |
| G10 image-reload-reject | 75 | 门禁首跑时 artifacts 未建 → 无法判定；本轮复跑 17 s PASS（`r11_scenarios.log:73–76`） |
| G11a／G11b | 0 / 0 | geiger JSON `forbids_unsafe` 判绿；**390 unsafe sites match the inventory exactly** |
| G12 fmt | 0 | `cargo fmt --all -- --check` 通过 |
| G13 guest 场景（第十轮） | 16/19 为 0，3 为 2 | full／console 0x1d／single-uart 0x02 超时属 N-31（迟到连接 3/3 PASS）；**本轮 19 场景复跑 19/19 PASS**（下表） |
| G13′ 本轮 19 场景 | 19/19 rc=0 | 逐条 `<2 s–20 s`：qemu-4vm(1s)／smoke(0s)／image-reject(3s)／stage2-fault(1s)／nested-el2-fault(1s)／ipc(11s)／virtio(8s)／irq(5s)／service-fault-isolation(11s)／smmu-pcie(8s)／smmu-audit-reject(2s)／tdm(15s)／tdm-smp(8s)／tdm-budget(4s)／tdm-deterministic(3s)／vm-fault-isolation(9s)／vm-restart(20s)／image-reload-reject(17s)／staging-hidden(2s)；3 条 console/full 场景因 N-31 未重跑（第十轮 3/3 迟到连接对照 PASS） |
| G99 只读自检 | — | `murus/`、`guests/`、`service-vm/`、`docs/` 的 `git status --porcelain -uall` 与 `git diff HEAD` 均 0 行 |

门禁执行器记录：本轮未重跑 `run-gates.sh`（被审 commit 1cafb61 与第十轮相同，门禁结论直接沿用）；场景复跑以 `make test SCENARIO=<name>` 逐条执行（180 s timeout），完整输出保留于各场景 target 日志，摘要见 `evidence/r11_scenarios.log`。

## 5. 观察（不派活）

| # | 观察 | 依据 | 影响 |
| --- | --- | --- | --- |
| O-1 | `phase2-preflight.md:66` 自留未勾选「M4 QEMU PCIe 宿主设备（NIC/blk/vsock）完整端到端与宿主通信的复核」；QEMU 级场景已覆盖 host virtio_blk `[vda]`/virtio-net/virtio-serial 与 guest1 net/vsock PASS，但仓库自身把「完整端到端与宿主通信」留作复核项 | `r11_static-evidence.log` G 段、`phase2-preflight.md:66`、`test-smmu.py:244–330` | 验收#4 记为「部分成立」的声明依据；不另派活，进入 Phase 2 前置清单对账 |
| O-2 | `m5-tdm-report.md` 测量环境为 Darwin x86_64 TCG（2460 样本、占位 guest）；CI 固定 QEMU 10.2.1 Linux、本机 11.1.3 | `m5-tdm-report.md`、`phase2-preflight.md:60` 区段 | 数值按 prompt 口径仅作指示性，不得外推真板 |
| O-3 | AOU-004／007／013 已 retired（aou-assumptions 49–51／83–85／95–97）；AOU-029 仍活动但证据声明不实（N-37）；`architecture-freeze.md:42` 的 FP/TDM 声明与 `fp::enabled` 实际行为冲突（N-36） | `r11_static-evidence.log` A/B/G 段 | AOU/架构冻结文本需随 N-36/N-37 修复同步 |

## 6. 无法判定

- **FP 上下文保存/恢复的功能正确性**：本轮仅以配置矩阵＋源码静态论证（N-36／N-37）；按纪律 FP 相关改动与注入需人批，未执行 FP 寄存器级注入测试。19 场景 PASS 无法反证（guest 未校验 FP 状态）。
- **真板项**（与第八/九/十轮同，且 ADR-003/019 已标真板待验）：真板引导器加载契约/保留内存/安全启动链、CNTHP PPI 路由、PL011 与 SCTLR_EL2 复位值、SMP 注入、SMMU 别名/EL3/power 通道。
- **GitHub Actions 真实 runner 实跑**：本机无 `gh` 与认证；CI 固定 QEMU 10.2.1 与开发机 11.1.3 的差异只能以 CI 日志确认。
- **N-31 三场景（qemu-4vm-full／console／single-uart）**：本轮未重跑（第十轮已证为 `console_check` 连接竞态，修复属第十轮 handoff 步 2；第十轮迟到连接对照 3/3 PASS）。
- **guests 全链从零重建**：同第十轮，复用 `tarball/artifacts/`（22 项 SHA-256 核验通过），未重跑内核/BusyBox 构建。

## 7. 方法与执行器记录（CAL-22）

- **CAL-22**：结构性矛盾类结论必须做「配置矩阵 × 代码开关」机判化。单读 `fp.rs`/`boot.rs` 注释会接受「SMMU 配置不多路复用 vCPU」的假前提；本轮用 `evidence/r11_config-fp-matrix.py` 对 12 份 TOML 同时求值 `fp::enabled(config.smmu)` 与 `config.rs:1267` 的「多 vCPU 必 TDM」交集，得到可复算的 3/12 冲突集（full／smmu-pcie／smmu-audit-reject），才把 N-36 从疑点变为可复核缺陷。同时记录工具可用性实测：本环境中 `pypdf` 不可用而 `pymupdf`（`import fitz`）可读 IHI0069H，位段核验不得因单一库缺失判无法判定。
- **本轮执行器说明（非 CAL 编号）**：门禁本体沿用同 commit 的第十轮实跑日志（未重复跑 `run-gates.sh`，理由：被审 commit 未变）；场景以 `make test SCENARIO=<name>` 逐条复跑 19 条（`r11_scenarios.log`），未重跑 3 条 console/full 场景（N-31 已有定性，避免 300 s 级超时）。`r11_static-evidence.sh` 的 A 段 `config.rs` sed 窗口只截到 safety 与 pcpu 两行（`if vm.safety` 前两行在 1240 之前），findings 行号直接引用 `config.rs:1236–1241/1264–1269/1285–1289` 为准。

## 8. 取证索引（`evidence/r11_*`）

| 文件 | 内容 | 对应 |
| --- | --- | --- |
| `r11_config-fp-matrix.py`／`r11_config-fp-matrix.log` | 12 份配置的 smmu／fp 开关／多 vCPU／TDM 矩阵与交集判定（冲突 3 份） | N-36 |
| `r11_static-evidence.sh`／`r11_static-evidence.log` | A–G 段静态证据：FP 门控、FP 测试关键词 0 命中、AOU-029 原文与 test-m5 不存在、ID 寄存器与 `emulate_id_read` 位段、ICH_HCR/VMCR/维护处理、image header 偏移、注释漂移与死代码、验收映射数据 | N-36～N-42、§1 |
| `r11_stale-doc-refs.sh`／`r11_stale-doc-refs.log` | 现行入口（`test-m*.py`=0、`m5*.toml`=0、Makefile `test-m*`=0）与 `docs/murus-archive` 旧 token 命中（7 文件 37 行；refactor 历史包 3 文件 58 行；check-docs-commands 扫描范围） | N-40、N-37 |
| `r11_scenarios.log` | 本轮 19 场景复跑（19/19 RC=0，RESULT: PASS；QEMU 11.1.3；含配置哈希行） | §1、§4 |
| `r11_tally.sh` | 本轮汇总数字机判复算脚本（矩阵冲突数、场景行数、陈旧引用计数、findings 表格行与 N 计数、四仓 HEAD/干净度等 30 项期望，2027-01-02 实测 **30/30 全 ok**） | §1／§4／§8 |
