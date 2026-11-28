# 首轮交付清单（milestone 冻结 · `murus/` @ 758a311）

> 生成时间：2026-11-28 04:05（主会话，`date` 实测）。
>
> 来源：本目录三份 findings 的「结论表 P1 行」＋「移交项」小节，**未新增任何未经取证的判断**。原始证据一律以 findings 为准，本清单只做去重合并与动作化表述。
>
> 交付方式：本工作区对 `murus/` 全程只读（收工复测 `git status --porcelain -uall` = 0 行、`git diff HEAD` = 0 行、HEAD 仍 758a311），因此**下面所有条目都由人取走本文件后在开发机执行**；agent 不写代码、不改 CI、不碰 git。

## 0. 交付物配对

| 项 | 值 |
| --- | --- |
| 被审仓库 / commit | 工作区 `murus/`，main @ 758a311（单 commit） |
| 判据基线 | `murus/doc/`（与被审代码同 commit）：`prompt-phase0.md`、`requirements.md`、`aou-assumptions.md`、`architecture-decisions.md`、`NOTES.md` |
| 工具版本 | rustc / cargo 1.99.1（Ferrocene）、QEMU 10.2.2、gdb-multiarch、llvm-objdump |
| 前置门 | §2.1 记录：build / units / doctest / fp-audit 全绿，test-run 首次超时后 4/4 复跑 rc=0，clippy 7 条 lint，geiger 与许可合规＝未安装 → 无法判定 |
| 三份原始报告 | [findings/20261128-milestone-requirement.md](findings/20261128-milestone-requirement.md)（189 行）、[findings/20261128-milestone-consistency.md](findings/20261128-milestone-consistency.md)（111 行）、[findings/20261128-milestone-regression-concurrency.md](findings/20261128-milestone-regression-concurrency.md)（152 行，含归档时的交叉核对 7 条与格式修正声明） |
| 摘要与统计 | [log.md](log.md) §3（逐轮摘要）、§5（统计：合计 102 条，P0 0 / P1 21 / P2 31 / FP 3 / 无法判定 14） |
| ARM 条文 | 本机 `/home/nikos/Home/Documents/ARM/DDI0487_M_a_a_a-profile_architecture_reference_manual.pdf`（M.a.a），提取件在 `Hypervisor/.firecrawl/rc/` |
| 裁决状态 | D-1／D-2／D-3／D-4 **四项全部已裁决并落盘**（2026-11-28 11:11–11:34）。本清单无待裁决阻塞项；仍不可本机闭合的只有 §5 列出的真板实测类 |

## 1. 必修项（21 条 findings 行 → 合并为 18 个动作，另有 §1.6 的 4 项门禁动作）

> **2026-11-28 11:11 人工裁决已生效**：① 1.1 的 A1＋A2 合并为缺陷族 **H-1 并升 P0**（隔离属性静默失效，须同批修复代码与固化错误编码的单测）；② rules.md §4 迁入 **R-001／R-002** 两条白名单规则（R-FP-03 驳回）；③ U-1／U-2 由本机补装工具单独实测。见下方 §2 各行状态。

### 1.1 隔离语义正确性 —— **P0（H-1，2026-11-28 11:11 人工裁决升级）**，直接影响免干扰论证

| 动作 | 现状与证据 | 合并自 | 备注 |
| --- | --- | --- | --- |
| A1 stage-2 Block 描述符的 XN 位改到 bit[54] | `crates/hv-core/src/stage2.rs:28`（注释写死 `[53] = XN`）、`:174-177`（`desc \|= 1 << 53`）；单测把错误编码固化：`:231-232`、`:280-289`（断言 `(desc >> 53) & 1`） | RC-05、RC-28 | 官方依据：DDI 0487 M.a.a Table D8-53（PDF 页 D8-7634）FEAT_XNX 未实现时 `[54]=XN`、`[53]=RES0`；本机实测 cortex-a72 `ID_AA64MMFR1_EL1 = 0x0`（findings 附录 E-4）→ 当前写法落 RES0，**执行禁止静默失效** |
| A2 定稿 stage-2 内存属性语义并修 RAM 的属性 | `crates/hv-core/src/boot.rs:72,79`（分区 `memattr: 0`）、`crates/hv-core/src/stage2.rs:163`（注释「4-bit MAIR 索引」）、`crates/hv-core/src/arch/sysregs.rs` 的 `MAIR_EL2.attr0 = 0xFF` | 需求层第 18 行、一致性层 U-4（主会话取证补强） | 官方依据：Table D8-96（页 D8-7687）`MemAttr[3:0] = 0000` 即 Device-nGnRnE；`VTCR_EL2.DS=0`（bit[32]=0）时是直接编码而非 MAIR 索引 → **RAM 现被映射为 Device-nGnRnE**，`MAIR_EL2` 为死配置；判据 `murus/doc/prompt-phase0.md:40` 自身口径也需改写 |
| A3 hypercall 补齐 ADR-008 四要素，且失败不得整机退出 | `crates/hv-core/src/boot.rs:157-203`（`hvc #0` YIELD／`hvc #1` LOG 只解码 `ESR_EL2.imm16`，无 capability／调用者校验）、`:177`（`platform.exit(2)`）、`:202`（`platform.exit(1)`） | 一致性层第 17、18 行 | ADR-008：新增 hypercall 必须带 capability／调用者／失败语义／证据 ID；现状是 **guest 一条 `hvc #1` 即可让整机退出**，违反 ADR-001 故障隔离 |
| A4 CNTV 虚拟定时器上下文的恢复顺序 | `crates/hv-core/src/arch/context.rs:64-66`（恢复为 `CNTV_CTL_EL0` → `CNTV_CVAL_EL0` → `CNTV_TVAL_EL0`） | RC-20 | 保存侧不读 TVAL，恢复侧最后写 TVAL 会覆盖 CVAL 的绝对到期语义；建议去掉 TVAL 写入 |

### 1.2 致命路径与可观测性（决定 CI 结论可信度）

| 动作 | 现状与证据 | 合并自 | 备注 |
| --- | --- | --- | --- |
| B1 panic／fatal 路径产生真实退出码 | `crates/platform-qemu-virt/src/main.rs:38-45`（`murus_early_abort` 打印后 `loop { spin_loop() }`）、`:56-69`（`#[panic_handler]` 同形） | RC-13 | 失败退化为 timeout 124；semihosting 退出码需改 **x1**（`self` 为 ZST 占 x0，见附录 E-8） |
| B2 向量表未实现项不得 `b .` | `crates/hv-core/src/arch/vectors.rs:54-70`（16 项中仅第 9、10 项实现，其余 `ventry .`） | RC-14 | EL2 自身同步／IRQ／FIQ／SError 与 lower-EL FIQ／SError 全部静默死循环 |
| B3 非 EL2 自检的报错路径自身会崩 | `crates/hv-core/src/arch/boot.rs:19-24`（`b.ne not_el2` 分叉早于 `:26-29` 的 `msr spsel`／`mov sp, __stack_top`） | 需求层第 17 行、RC-15 | 实测（附录 E-10）：不带 `virtualization=on` 启动 → rc=124、串口零字节；**`murus/NOTES.md:32` 的「已验证」需更正** |
| B4 panic 安全态改为 `wfi`（或改判据） | `crates/platform-qemu-virt/src/main.rs:56-70`、`crates/guest-stub/src/main.rs:43-48`；全仓 `grep -rn wfi crates/` 零命中 | 需求层第 32 行 | 判据 `prompt-phase0.md:15` 明写「记录状态 + 进入安全态（`wfi` 死循环）」；同时 `aou-assumptions.md:93-99`（AOU-009）需按「实为忙等」修正 |
| B5 `make run` 与 `make test-run` 的终止条件分离 | `crates/hv-core/src/boot.rs:244-250`（`should_exit()` 用全局 `switches` 决定是否打 `TEST PASS` 并 exit）、`Makefile:40-41`、`crates/hv-core/src/scheduler.rs:9,48-50` | 需求层第 1、2 行 | 验收标准 1 要求 `run` 可 Ctrl-C 终止且无「TEST PASS」语义；现状 `run` 无终止路径且会在非预期时机打 `TEST PASS`（假阳性） |

### 1.3 时序与布局单源

| 动作 | 现状与证据 | 合并自 | 备注 |
| --- | --- | --- | --- |
| C1 1 ms 时间片实测不成立 | 运行取证 `.firecrawl/rc/test-run.log` 第 7 行 `[switch 1] vm=0 counter=0`（VM0 首个量子 0 次递增）、第 8 行 `[switch 2] vm=1 counter=29212` | 一致性层第 15 行 | 把 `timer::reload()` 移到 EL2 本轮工作（打印、换表）之后，或改用 `CNTHP_CVAL_EL2 = CNTPCT + period` 绝对到期 |
| C2 内存布局单源化 + 启动期校验 | `crates/platform-qemu-virt/linker.ld:14`（`. = 0x40080000`）、`crates/platform-qemu-virt/src/memory.rs:15`（`HYPERVISOR_BASE`）、`crates/hv-core/src/boot.rs:17`（`GUEST_STACK_OFFSET`）、`crates/hv-core/src/partition.rs:104-141`（只有对齐常量测试） | 一致性层第 7 行、需求层第 28 行 | 四处各写一遍且无断言；`GUEST_STACK_OFFSET` 应并入 `partition.rs` 偏移族并加「栈顶 > IPC 区尾」断言；补 `RAM_BASE + RAM_SIZE` 与 `-m` 的一致性校验单测（AOU-005 目前无机器校验） |

### 1.4 CI 与测试

| 动作 | 现状与证据 | 合并自 | 备注 |
| --- | --- | --- | --- |
| D1 `ci.yml` 加 pipefail | `.github/workflows/ci.yml:48-49`（`timeout 30s make test-run 2>&1 \| tee /tmp/test-run.log`；Actions 默认 `bash -e {0}` 无 pipefail） | 需求层第 30 行 | 现状 make 失败会被 `tee` 掩盖 → 判不出失败 |
| D2 CI 断言改为「计数器严格递增」 | `.github/workflows/ci.yml:51-59`（只有 `grep -q "vm=0 counter="`、`"vm=1 counter="` 存在性断言） | 需求层第 29 行、一致性层第 16 行 | 需求 `prompt-phase0.md:76` 要求「两个 VM 计数器均增长」；存在性断言对 counter 恒为 0 的实现也会通过 |
| D3 修既有单测中被固化的错误断言 | `crates/hv-core/src/stage2.rs:231-232`、`:280-289` | RC-28 | 与 A1 同批；另补跨 1 GiB 分区的错误变体覆盖。实测覆盖面：host 单测 18 项 ＋ doctest 2 项，均无一条断言 bit[54] |

### 1.5 文档与需求可追溯性

| 动作 | 现状与证据 | 合并自 | 备注 |
| --- | --- | --- | --- |
| E1 doc-comment「**示例**」要素的覆盖面补齐 | 全仓 doctest 仅 **2** 块（`crates/hv-core/src/partition.rs:48,62` 与 `stage2.rs:85,100`，每块含开闭两行）；`cargo test --doc --workspace` 在 CI 中存在且绿（`.github/workflows/ci.yml:39-40` Doctests 步骤）；`crates/guest-stub` 无 `#![deny(missing_docs)]` | 需求层第 7 行、一致性层第 27 行 | **P2（2026-11-28 11:34 人工裁决 D-4）**。理由：门禁形式已成立且在跑，缺的只是覆盖面，不产生不安全行为。**升级触发条件（写死，防静默延续）**：Phase 1 每新增一个 `pub` API，该要素转 P1；Phase 1 末仍未覆盖的新 API 数量 ≥ 5 个则整体转 P0（依据 `murus/doc/prompt-phase0.md:116` 已把 vGIC/vTimer 移到 Phase 1） |
| E2 补 `CNTPCT_EL0` 指示性数字钩子 | `murus/doc/prompt-phase0.md:116` 非目标段内含「留下手工 `CNTPCT_EL0` 钩子」子句 | 需求层（非目标内含必做子句） | 本轮已把该类子句单独立行判定，见策略文档 §8.1 校准 |
| E3 补 doc-comment 的「**Panic**」要素（**P1，不可随 Phase 0 降级**） | 实测 `# Panic`／`# Panics` 段 = **0** 处（全 15 个源文件），而 `murus/doc/requirements.md:31-57` §2 明确要求「`# Panic` 段声明 panic 条件，**或声明「不 panic」**」 | 需求层第 7 行、一致性层第 27 行（由 D-4 裁决拆分自原 E1） | 此项不是文档礼仪而是安全论证输入：EL2 内任何 panic 等价于全平台停机，「哪个函数可能 panic」直接是 ADR-001 故障隔离论证与 Phase 1 FMEA 的输入。先只补致命路径（`stage2.rs` 构建器、`boot.rs`、`vm.rs` 上下文切换、`ipc.rs` 边界检查）的「不 panic」声明，成本远低于全量补示例 |
| E4 补两个私有 `unsafe fn` 的调用契约，并复核 `#![allow(clippy::missing_safety_doc)]` | 17 个 unsafe 项中 **15** 个紧邻上方有 `# Safety` 段（达标），缺的是 `crates/hv-core/src/boot.rs:45 unsafe fn hv()`（返回 `&'static mut`，别名唯一性契约未写）与 `boot.rs:225 unsafe fn switch_next()`（致命路径）；另 `crates/hv-core/src/lib.rs:25` 有 `#![allow(clippy::missing_safety_doc)]`，注释理由是「`deny(missing_docs)` 已覆盖公开项」 | 需求层第 7 行（由 D-4 裁决新增，ADR-005 侧） | **P1（不可豁免）**。`missing_docs` 只管 `pub`，私有 `unsafe fn` 的契约无任何机判兜底，而该 `allow` 又把 clippy 的兜底关掉 → 缺一段文字将永久无人发现。附一条**判据缺陷**（同批修）：`requirements.md` 模板段名写中文「# 安全性」，而 rustdoc/clippy 只识别英文 `# Safety`（代码实际用的正是英文 19 处）——照模板写中文段名会让 clippy 判为缺失，属 `rules.md` §3 第 5 类，修法是把模板段名改为英文或注明双语 |

## 1.6 门禁工具实测后新增（2026-11-28 11:19，U-1／U-2 已闭合）

| 动作 | 实测证据 | 严重度 | 备注 |
| --- | --- | --- | --- |
| F1 仓库内新增 `deny.toml` 并把 `cargo deny check` 接进 CI | `cargo deny check` **rc=4**：advisories／bans／sources ok，**licenses FAILED**——「license is not explicitly allowed」指向自家 `murus-hv-core`／`murus-platform-qemu-virt` 的 `Apache-2.0`（原始输出 `.firecrawl/rc/deny.out`） | P1 | 没有 `deny.toml` 时 G9 永远红，等于没有门禁；allow 列表至少含 `Apache-2.0`、`MIT`，并按 ADR-011 显式拒绝 NC/SA 类。附：`Cargo.lock` 只有 3 个 package 且全是本项目 crate → **零第三方 crates.io 依赖**，advisory 面当前为空集 |
| F2 CI／脚本里 `cargo geiger` 的调用形态必须显式指定目标与逐 crate 清单 | 同一仓库两种跑法结果相反：**不带 `CARGO_BUILD_TARGET`** → `murus-hv-core 0/15 函数、0/290 表达式 ❓`（host 构建把 `#[cfg(target_arch = "aarch64")]` 的 `boot`／`arch` 整层 cfg 掉，是**假绿**）；**带 `aarch64-unknown-none`** → `15/15`、`290/290` ☢️（`.firecrawl/rc/geiger.out` vs `geiger-aarch/*.md`） | P1 | 另有两条口径：根清单是 virtual manifest，geiger 拒绝，必须逐 crate 传绝对 `--manifest-path`；geiger 报告正常时也可能 rc=1（`WARNING: Dependency file was never scanned` → `error: Found 1 warnings`）→ **判据取表格 x/y，不取退出码**。本机 `review/run-gates.sh` 的 G8／G9 段已按此重写，可作为 CI 的参照实现 |
| F3 补 SPDX 文件头与 `LICENSES/`，把 `reuse lint` 接进 CI | `reuse lint`（6.3.0）**rc=1**：`Files with copyright information: 6 / 77`、`Files with license information: 1 / 77`、Missing licenses: `Apache-2.0`（无 `LICENSES/Apache-2.0.txt`）；「无版权与许可信息」清单里包含 `doc/automotive-virtual-platform-specification-zh.md`（CC BY-NC-SA 整理版）与其英文原版 PDF、`doc/翻译-Git分支管理的典范.pdf`、`doc/prompt.md` 以及全部 `crates/**/*.rs`（`.firecrawl/rc/reuse-lint.out`） | P0（沿需求层预检的许可边界项，本轮由文本推断升级为工具实测） | 与 §3 的 AoU 无冲突，属仓库内文件搬迁／加头；`cargo deny` 覆盖不到非 Rust 资料，REUSE 才是 ADR-011 唯一可机判的门禁 |
| F4 给 ADR-005 的「unsafe 密度」定出口径 | geiger 给的是「**被构建使用的 unsafe / crate 内存在的 unsafe**」比值，不是密度：实测 hv-core 15 函数／290 表达式、platform 7／120，合计 **22／410**；而 `crates/hv-core/src`（1700 行）＋ `crates/platform-qemu-virt/src`（429 行）≈ 2.1 kLoC → 约 **193 处 unsafe 表达式／kLoC** | P2 | ADR-005 只写「unsafe 密度监控」而无阈值与口径时，该门禁不可判定。建议：以「按模块的 unsafe 表达式计数 ＋ 变化量」做趋势门（geiger 的 x/y 直接可用），密度值仅作参考基线；同时给 `murus-guest-stub` 补 `#![forbid(unsafe_code)]`（现为 ❓） |

## 2. 需人工裁决（agent 未自行生效）

| # | 事项 | 现状 | 建议 |
| --- | --- | --- | --- |
| D-1 | [rules.md](rules.md) §4.1 三条 FP 候选是否入 §4 白名单 | **已裁决（2026-11-28 11:11）** | R-FP-01 → **R-001 已批准**（只豁免「以 TCR_EL1 布局类推 VTCR_EL2」这一种错误论证，不豁免位段检查本身）；R-FP-02 → **R-002 已批准并收窄**（Phase 1 开始即失效，且不豁免清单版本不一致／谎称已保存／Phase 1 引入 FP 三种情形）；R-FP-03 → **驳回**，转为策略文档 §8 取证纪律 |
| D-2 | A1（XN 写 RES0）＋ A2（RAM 实为 Device-nGnRnE）是否合并升 P0 | **已裁决：合并为 H-1 并升 P0** | 开发机侧按 P0 排期：A1、A2 与 D3（单测断言）必须同批提交，避免「代码改对但单测仍断言 bit[53]」的中间态；回归证据建议按 §1.1 备注的 Table D8-53／D8-96 编号写进 commit message |
| D-3 | 补装 `cargo-geiger` / `cargo-deny` / `reuse` | **已裁决并已执行（2026-11-28 11:19）** | 三项工具本机装毕并跑完：U-1／U-2 从「无法判定」转为实测值（见 §1.6 的 F1／F2／F3），并新产生 2 条 P1 门禁动作（F1、F2）＋ 1 条 P0 延续（F3）＋ 1 条 P2（F4）。`Cargo.lock` md5 前后一致、`git status` 仍 0 行——工具运行只写 `murus/target/`（gitignore 内） |
| D-4 | `doc-comment` 四要素是否为硬性验收 | **已裁决（2026-11-28 11:34）：构成硬性验收项，但按要素分级，不整体定级** | **先更正本行原前提**：`prompt-phase0.md:91` 那条不在「刻意推迟」小节，它在「### 本阶段必须建立（稳定层，后续不会重写）」之下；而 `prompt-phase0.md:106`「## 验收标准（硬性）」第 6 条（`:112`）明文要求「**CI 中 `missing_docs` lint 与 doctest 强制通过**」，CI 也确实有该步骤 → **不存在「必须 vs 计划」的判据冲突，冲突只在我的读取层级**。裁决结果：示例（doctest）= P2 随 Phase 1 升级；Panic 段 = P1；`unsafe` 契约（含撤销无兜底的 `allow`）= P1。动作拆分为 §1.5 的 E1／E3／E4，§1 动作数 16 → 18 |

## 3. AoU 待写入（`murus/doc/aou-assumptions.md`，开发机维护，本工作区不改）

| 待登记内容 | 来源 |
| --- | --- |
| 真板 CNTHP 的 PPI 编号（QEMU 10.2.2 实测为 26，真板须以 SoC 手册为准） | RC-16／附录 E-6 |
| PL011 复位后即可写（现从不写 `UARTCR`） | RC-29、S-1 |
| `SCTLR_EL2` 复位值前提（全仓未初始化，而官方 stage-2 控制寄存器清单含它） | RC-32 |
| VM ↔ 物理核静态绑定关系（无 SMP 调度、无主核选举） | HA-14、HA-05 |
| cortex-a72 不含 FEAT_XNX（`ID_AA64MMFR1_EL1 = 0x0`）这一实测前提 | RC-05／附录 E-4 |
| AOU-009 需按「代码实为忙等而非 `wfi`」修正或标注失效；AOU-005 追加「当前无机器校验」；AOU-001 的「非 EL2 分支已验证」证据改为「错误路径存在缺陷」 | 需求层移交项 |

## 4. FMEA 候选（Phase 1 末立项）

| 编号 | 现象 | 触发条件 |
| --- | --- | --- |
| SUS-01 | `VTTBR_EL2` 与 `CURRENT_CONTEXT` 更新非原子 | 单核即必现窗口，SMP 放大 |
| SUS-02 | 动态改页表缺 break-before-make 前段（`set_vttbr` 只有后三段） | Phase 1 页表动态改动后 |
| SUS-03 | 换 VMID 不失效旧 VMID | VM 迁移／VMID 复用 |
| SUS-04 | 相对 reload 吸收漏中断量 → 时间预算失真 | 长时间片轮转 |

## 5. 未在本清单展开的部分

- **P2 31 条**：见各 findings 结论表严重度 = P2 的行，其中并发层建议一并修的有 RC-06（跨 1 GiB 校验）、RC-09（`.bss ALIGN(8)`／链接期 `ASSERT`）、RC-17（IRQ 处理判 INTID 与 spurious）、RC-19（上下文归属标注）、RC-26、RC-30、RC-32（`SCTLR_EL2` 显式配置）；一致性层另有 `set_vttbr` 掩码改 `& 0x0000_FFFF_FFFF_F000` 加对齐断言、`rust-toolchain.toml:8` 与 `.cargo/config.toml:18-22` 的 softfloat 目标处理、`uart.rs` 显式初始化、换行约定统一。
- **无法判定 14 条**：每条在 findings 的「无法判定项」表里写明缺何种证据与获取方式；除 U-1／U-2（工具未装）外，多数已由本机 DDI 0487 取证推进或关闭。
- **本轮对检查规则本身的反馈 CAL-01…04** 已落到 [../doc/code-review-strategy.md](../doc/code-review-strategy.md) §8（11 项校准）与 [log.md](log.md) §3/§5，不需要开发机动作。

## 6. 取证产物索引（本工作区，随清单一起取走才有意义）

> **交付形态（2026-11-28 11:45 更新）**：本 `review/` 目录已自成 git 仓库，下表「采集工作区原件」列是取证时的原始位置（不在版本控制内），「仓库内副本」列是随 clone 交付的位置。逐文件 sha256 与路径映射见 [evidence/MANIFEST.sha256](evidence/MANIFEST.sha256)（45 项；10 个 Arm 逐字提取件已排除并在 MANIFEST 末尾单列），副本说明与使用限制见 [evidence/README.md](evidence/README.md)。文中其它位置出现的 `.firecrawl/rc/...` 引用一律按 `evidence/` 换算。

| 产物 | 采集工作区原件 | 仓库内副本 |
| --- | --- | --- |
| 前置门原始日志 | —（已在 review 内） | [gates/20261128-758a311.log](gates/20261128-758a311.log) |
| test-run 复跑与 stdout 字节数 | `.firecrawl/rc/run1.out` … `run5.out`、`.firecrawl/rc/test-run.log` | `evidence/run1.out` … `run5.out`、`evidence/test-run.log`、`evidence/test-run-int.log` |
| DDI 0487 条文引用点（VTCR_EL2 位段、Table D8-53／D8-96／D8-76-78、break-before-make、D1.4 异常返回、Generic Timer） | `.firecrawl/rc/` 下 10 个逐字提取件（**仅存分析工作区，不入本仓库、不入 git 历史**） | [evidence/ARM-SPEC-POINTERS.md](evidence/ARM-SPEC-POINTERS.md)——10 条引用点 S-1～S-10，每条给「章节号＋表号＋PDF 页码＋本工作区自述结论」，不含 Arm 原文。移除依据是该 PDF 第 ii 页「Non-Confidential Proprietary Notice」保留复制权：公开可得 ≠ 可再分发，且 Apache-2.0 仓库入库等于替 Arm 授予它未给出的权利（与 ADR-011 已定 P0 的 CC BY-NC-SA 入库同类）。**注意 S-3（Table D8-96）从来没有提取件**，当时是直接在 PDF 上核对的，该文件里已显式声明 |
| 运行时输出补充件 | `.firecrawl/rc/sp2.out` | `evidence/sp2.out`（`counter` 恒 0 的另一变体，**非基线**，说明见 evidence/README） |
| cortex-a72 ID 寄存器实测 | `.firecrawl/rc/id2.gdb.out`、`id2.s` | `evidence/id2.gdb.out`、`evidence/id2.s` |
| 反汇编与符号 | `.firecrawl/rc/murus.dis.txt`、`murus.text.asm` | `evidence/murus.dis.txt`、`evidence/murus.text.asm` |
| semihosting 退出码最小复现 | `.firecrawl/rc/sh.s`、`sh1.elf`、`sh42.elf` | `evidence/sh.s`、`evidence/sh1.elf`、`evidence/sh42.elf`、`evidence/sh-test/`（t_A/t_B/t_C 三变体 ＋ `test.ld`） |
| 故障注入（`hvc #2`、非 EL2 启动） | `.firecrawl/rc/inj_hvc2.gdb`、`inj_hvc2.out`、`y_1.gdb`、`y_3.gdb` | `evidence/` 同名四件 ＋ `el1inj.out`、`gdb3.out`、`gdbint.qemu.out` |
| cargo-geiger 报告（aarch64 真实值） | `.firecrawl/rc/geiger-aarch/hv-core.md`、`platform-qemu-virt.md`、`guest-stub.md`（含 `.err`） | `evidence/geiger-aarch/`（6 个文件全含） |
| cargo-geiger host 对照组（假绿证据） | `.firecrawl/rc/geiger.out` | `evidence/geiger.out` |
| cargo deny / reuse lint 原始输出 | `.firecrawl/rc/deny.out`、`.firecrawl/rc/reuse-lint.out`、`.firecrawl/rc/lock-before.txt` | `evidence/` 同名三件 |
| review 方法与格式自检脚本 | `doc/code-review-strategy.md`、`.firecrawl/check_review_artifacts.py` | `method/`（快照，正本仍在分析工作区，内容以 MANIFEST 固定） |
