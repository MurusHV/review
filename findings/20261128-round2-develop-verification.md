# 第二轮 · develop 修复核实（22 个必修动作逐项对账）

> 本文件不是第四份层报告，而是对 [../handoff-20261128-milestone.md](../handoff-20261128-milestone.md) §1／§1.6 全部 22 个动作的**修复核实**：开发机已按首轮清单改动并提交到 `develop`。判定口径沿用 [../../doc/code-review-strategy.md](../../doc/code-review-strategy.md) §8：只有「代码／配置里确实存在对应改动，且有可复现证据」才记**已修**；改法本身不成立记**未修（修法缺陷）**；只落一半记**部分**。

## 元信息
| 项 | 值 |
| --- | --- |
| 检查维度 | 三层合并（隔离语义＝需求正确性；致命路径／时序布局＝系统一致性；门禁与文档＝回归并发） |
| 轮次 | milestone（第二轮 · 修复核实） |
| 被审仓库与范围 | `murus/` @ **1ce91da**（分支 `develop`，与 `origin/develop` 同步，`git status` 0 改动，跟踪文件 58 个）；对比基线 758a311（首轮被审 commit），两提交间隔 80 文件 / ＋1457 −9623 行 |
| 需求基线版本 | `murus/doc/`（与被审代码同 commit）；本轮判据本身成为被审对象，见 §4 N-1 |
| 前置门状态 | 全绿可判定部分见 §5；原始日志 [../gates/20261128-1ce91da.log](../gates/20261128-1ce91da.log)（同名的 `-run1-executor-defect.log` 是执行器缺陷版，三条 rc 已作废，见 §7 CAL-01） |
| agent 独立性 | **同会话（独立性降级）**：本轮由制定首轮清单的同一会话执行，只投喂 `git diff 758a311..1ce91da` 与实际文件内容，不沿用首轮的记忆性判断——凡首轮结论被本轮引用，均重新实测过 |
| 检查起止时间 | 2026-11-28 14:07–14:32（起＝`git -C murus rev-parse` 同步确认时刻，止＝本行改写时刻，均 `date` 实测；§3 的 log.md 门禁行为 14:27，其后 14:29–14:32 另做三项交付包自纠，见 §7 CAL-03） |

## 1. 结论速览
- 22 个动作：**已修 15**、**部分 4**（A3／C2／E3／F1）、**未修 3**（A2／E1／F4），15＋4＋3＝22；另有 **判据失效 1**（新发现 N-1，不在 22 动作之内，见 §3.1＋§4）。
- **首轮唯一的 P0 缺陷族 H-1 未闭合**，且不是「没改」而是「改错」：A2 引入的 `VTCR_EL2.DS = 1` 在 Cortex-A72 上是 RES0 位，写下去无效，RAM 分区仍按 `MemAttr = 0b0000` ＝ **Device-nGnRnE** 解码。更严重的是同一条错误规则被写进了判据文件 `murus/doc/prompt-phase0.md:42`（详见 §3.1／§4 N-1）。
- 门禁侧新增两条可机判缺陷：`deny.toml` **配置本身解析失败**（F1 形似已接、实为恒红），以及 clippy 13 条 `-D warnings` 错误在 CI 里**没有任何步骤执行 clippy**（新增 N-2／N-3）。
- 本轮没有新增误报（无 FP），但新增一条对 review 执行器自身的缺陷（CAL-01）。

## 2. 22 动作逐项核对表
| 动作 | 判定 | 实测证据（文件:行 ＋ 门禁） | 缺口 |
| --- | --- | --- | --- |
| A1 XN 位改到 bit[54] | **已修** | `crates/hv-core/src/stage2.rs:36-37`（注释改为 `[53] RES0`／`[54] XN`）、`:209-211`（`desc \|= 1 << 54`）、单测 `:272` 附近与 `non_executable_partition_sets_xn` 断言 bit[54] | — |
| A2 stage-2 内存属性语义 | **未修（修法前提错误）** | `crates/hv-core/src/arch/sysregs.rs:84-86,91-98`（新增 `VTCR_EL2_DS = 1 << 32` 并注释「MemAttr 是 MAIR_EL2 索引」）、`:101-108`（`MAIR_EL2_INIT`）、`crates/hv-core/src/boot.rs:93,100`（`memattr` 仍为 0） | 见 §3.1；RAM 仍是 Device-nGnRnE |
| A3 hypercall 四要素＋失败不整机退出 | **部分** | `boot.rs:212-230`（unknown hypercall 改为 `(*ctx).x[0] = u64::MAX` ＋ eret 回同一 guest）；但 `:192-205` 非 `EC=0x16` 的同步异常仍 `platform.exit(2)` | guest 侧一次数据异常即可让整机退出，ADR-001 故障隔离仍未闭合；capability／调用者校验亦无 |
| A4 CNTV 恢复顺序 | **已修** | `arch/context.rs:73-77`（恢复只写 CVAL→CTL，且注释说明「不得写 TVAL」） | 残留 P2：`:44` 保存侧仍无条件 `mrs cntv_tval_el0`，与自身注释「ENABLE=0 时读 TVAL 为 UNKNOWN」矛盾 |
| B1 panic／fatal 真实退出码 | **已修** | `crates/platform-qemu-virt/src/main.rs:47`（early abort → `semihosting_exit(2)`）、`:72`（panic → `semihosting_exit(1)`） | — |
| B2 向量表未实现项不得 `b .` | **已修** | `arch/vectors.rs:64-82`：16 个 `ventry` 全部指向 `el2_unexpected`／`sync_lower_el`／`irq_lower_el`／`lower_unexpected`，无静默死循环 | — |
| B3 非 EL2 自检报错路径 | **已修** | `arch/boot.rs:25-29`：`msr spsel`／`mov sp, __stack_top` 移到 `b.ne not_el2` 之前，注释写明原委 | — |
| B4 安全态改 `wfi` | **已修** | `hv-core/src/boot.rs:292-299`、`guest-stub/src/main.rs:56-60` 全仓 `wfi` 命中 6 处 | `aou-assumptions.md` 的 AOU-009 文本仍需开发机侧核对是否同步 |
| B5 `run` 与 `test-run` 终止条件分离 | **已修** | `boot.rs:331-338` 的 `TEST PASS` 出口已包在 `#[cfg(feature = "test-run")]` 内 | — |
| C1 1 ms 时间片 | **已修** | `crates/platform-qemu-virt/src/timer.rs:25-40`：改用绝对到期 `CNTHP_CVAL_EL2 = CNTPCT_EL0 + CNTFRQ/1000`；G5 输出 `[switch 10]／[switch 11]` 且 counter 递增 | 残留 P2：`timer.rs:6` 模块 doc 仍写「Each expiry reloads `CNTHP_TVAL_EL2`」，与实现不一致 |
| C2 布局单源＋启动期校验 | **部分** | `partition.rs` 已并入偏移族（`GUEST_CODE/COUNTER/IPC/STACK_OFFSET`）并新增 `layout_regions_do_not_overlap` 单测（AOU-005） | **缺 `RAM_BASE + RAM_SIZE` 与 `-m 2G` 的一致性校验**：`platform-qemu-virt/src/memory.rs:12,14` 是常量、`Makefile:33` 是命令行字面量，二者全仓无任何交叉断言（`grep -rn "2G\|ram_size"` 仅命中常量定义与 `platform.rs:35` 的 `checked_add`） |
| D1 CI 加 pipefail | **已修** | `.github/workflows/ci.yml:54-56`（`set -o pipefail` ＋ `timeout 30s make test-run \| tee`） | — |
| D2 计数器严格递增断言 | **已修** | `ci.yml:61-99`：awk 逐行解析 `vm=`／`counter=`，`counter <= last[vm]` 即 exit 1，并在 END 检查两个 VM 均出现 | — |
| D3 修被固化的错误断言 | **已修** | 单测 18 → **23 项**（G2 `23 passed`），含 `rejects_crosses_1gib_boundary`、`non_executable_partition_sets_xn`（bit[54]） | 但新增的 MemAttr 单测又固化了错误编码，见 §4 N-1 |
| E1 doc-comment「示例」覆盖面 | **未修** | 全仓 `^/// ``` ` 命中 **2**（与首轮同）；G3 `2 passed` | 首轮已判 P2 且写了升级触发条件，本轮按原判据仍为 P2；hv-core `pub fn`／`pub unsafe fn` 实测 16 个 |
| E2 `CNTPCT_EL0` 指示性数字钩子 | **已修** | `timer.rs:36` 已在 `reload()` 内读 `cntpct_el0`；`doc/aou-assumptions.md:71` 记录 62.5 MHz 与 tick 换算 | — |
| E3 doc-comment「Panic」要素 | **部分** | `# Panics` 命中 4 处（首轮为 0）：`boot.rs`／`ipc.rs`／`stage2.rs`／`arch/sysregs.rs` 各 1 | 致命路径四项中 `vm.rs` 上下文切换仍无声明；`requirements.md:31-57` 的「或声明不 panic」需逐个函数核 |
| E4 私有 `unsafe fn` 契约＋复核 allow | **已修** | 全仓 `# Safety` 命中 23 处；`crates/hv-core/src/lib.rs` 的 `#![allow(clippy::missing_safety_doc)]` 已删除 | — |
| F1 `deny.toml` ＋ `cargo deny` 进 CI | **部分（配置无效）** | `deny.toml` 已新增（24 行，allow 含 Apache-2.0／MIT、`copyleft = "deny"`），`ci.yml:103-106` 已接 `cargo-deny-action` | **`cargo deny check` rc=1：`deny.toml:12` 的 `unmaintained = "warn"` 取值非法**（期望 `all`／`workspace`／`transitive`／`none`）→ 整个配置反序列化失败，deny 一步都没跑成 |
| F2 geiger 调用形态 | **已修** | `ci.yml:113-119`：显式 `CARGO_BUILD_TARGET: aarch64-unknown-none` ＋ 逐 crate `--manifest-path`；判据取表格 x/y | — |
| F3 SPDX 头＋`LICENSES/`＋REUSE 进 CI | **已修** | G9b `reuse lint` **rc=0**：`Files with license information: 55 / 55`、`Used licenses: Apache-2.0`；`LICENSE -> LICENSES/Apache-2.0.txt`；`REUSE.toml` 存在；`ci.yml:123-124` 已接 fsfe/reuse-action | 首轮 P0（CC BY-NC-SA 整理版与其英文 PDF 入库）已随 `doc/翻译-Git分支管理的典范.pdf` 等文件移出仓库（−706 行）而闭合 |
| F4 unsafe 密度口径 | **未修** | ADR-005 只补了 SPDX 头（`git diff --stat` 显示 `doc/architecture-decisions.md` ＋2 行），无阈值、无口径；`ci.yml:112-119` 只跑不设限 | 本轮首次拿到可引用的实测数（§5 G8），但「密度」仍需先定义分母，见 §6 |

## 3. 未闭合重点

### 3.1 A2：`VTCR_EL2.DS` 不是「让 MemAttr 变成 MAIR 索引」的开关
开发机的改动依据是 `sysregs.rs:84-86` 的三行注释：**「DS = 1: the stage-2 MemAttr[3:0] field is a `MAIR_EL2` index (not a direct encoding). Without this, MemAttr=0 would decode to Device-nGnRnE」**。逐条对照本机 DDI 0487 M.a.a（页码为 PDF 物理页，指针已登记进 [../evidence/ARM-SPEC-POINTERS.md](../evidence/ARM-SPEC-POINTERS.md) 的 S-11／S-12）：

1. **VTCR_EL2 的 `DS, bit [32]` 只在 FEAT_LPA2 实现时存在**，否则「Reserved, RES0」（PDF p9988）。其描述的三项影响全部与内存属性无关：能否用 52-bit 输出地址、`T0SZ` 最小值、Block／Page 描述符 **shareability** 的编码位置。
2. **同页往下的 DS 取值表（PDF p9989）逐条列出 `0b0`／`0b1` 的行为差异**：`0b0` 是「Bits[9:8] 编码 SH[1:0]、T0SZ 最小 16、OA[51:48]=0」，`0b1` 是「Bits[49:48] 放 OA、Bits[9:8] 放 OA[51:50]、cacheable 的 shareability 由 `VTCR_EL2.SH0` 决定、T0SZ 最小 12」。**两种取值下都没有「MemAttr 改当 MAIR 索引解释」这一条。**
3. **MAIR_EL2 的 Purpose 明文限定为 stage 1**（D24.2 的「MAIR_EL2, Memory Attribute Indirection Register (EL2)」小节，**PDF p9336 ＝ 内部页码 D24-9336**）：「Provides the memory attribute encodings corresponding to the possible AttrIndx values in a Long-descriptor format translation table entry **for stage 1 translations at EL2**」。而本项目 `HCR_EL2.E2H = 0`（`doc/prompt-phase0.md:41` 明写 Type-1 典型），EL2 根本没有 stage 1 翻译 ⇒ `sysregs.rs:101-108` 新增的 `MAIR_EL2_INIT` 与 `:132` 的 `msr mair_el2` 是**新一轮死配置**——首轮 U-4 判的「`MAIR_EL2.attr0 = 0xFF` 为死配置」换姿势复现。（该寄存器在 FEAT_AA64 下存在，所以 `MSR` 本身不会 UNDEFINED，不会在 QEMU 里暴露——这正好解释了为何门禁全绿。）
4. **共现检索（行级）**：本机 `pdftotext` 全文导出共 1,704,039 行（30,784,687 B），其中含 `MemAttr` 的行 **272** 条，这 272 条里再出现 `MAIR`（不分大小写）的命中数 = **0**。该行级检索不足以单独定论（表格跨行会拆开），列在此处只为给出可复现的旁证；决定性依据是第 1、2、3 点的原文位置。
5. **硬件前提不成立**：首轮实测 [../evidence/id2.gdb.out](../evidence/id2.gdb.out) 显示 `-cpu cortex-a72` 下 `ID_AA64MMFR1_EL1 = 0x0`（无 VHE、无 LPA2、无 S2FWB），`ID_AA64MMFR0_EL1 = 0x1124`，`ID_AA64PFR0_EL1 = 0x22`。DS 属 FEAT_LPA2 ⇒ 在 A72 上该位是 RES0，写入被忽略。

**净效果**：`boot.rs:93,100` 的 `memattr: 0` 未改，描述符 `[5:2] = 0b0000` 按 Table D8-96（PDF p7687）解码为 **Device-nGnRnE**，两个 RAM 分区仍按 device 语义映射（不可缓存、不可重排）。**H-1 的 A2 半仍为 P0。**

**建议改法（二选一，均无需新硬件特性）**：
- 最小改动：`boot.rs` 两处 `memattr: 0` → `0b1111`（D8-96 的 Normal Outer/Inner Write-Back Cacheable），同时删掉 `sysregs.rs` 的 `VTCR_EL2_DS`、`MAIR_EL2_INIT` 与 `msr mair_el2`，并把 `partition.rs:82-84`／`stage2.rs:27-28,198` 的「MAIR 索引」措辞改成「D8-96 直接编码」；单测 `stage2.rs` 里 `assert_eq!((desc >> 2) & 0xF, 0)` 一并改成 `0b1111`，否则又是把错误编码固化（同 D3 的病根）。
- 保留 MAIR 叙述的话，唯一架构上站得住的是 **FEAT_S2FWB**（`HCR_EL2.FWB = 1` 时 stage 2 属性由 stage 1 决定），A72 不实现，Phase 0 亦已把 CPU 钉在 cortex-a72，故不可选。

### 3.2 A3 残留：guest 仍能触发整机退出
`boot.rs:192-205`：从 lower EL 进来的同步异常只要 `EC != 0x16`，打印 EC／ELR／FAR／HPFAR 后 `hv.platform.exit(2)`。stage-2 translation fault（`EC = 0x20/0x21`）、对齐 fault、未实现地址空间 fault 都是 guest 可主动制造的 ⇒ 任一 VM 可在 1 ms 量子内让整机退出，与 ADR-001「分区故障不扩散」冲突。本轮已把 unknown-hvc 分支改成「返回错误码＋eret 回同一 guest」，说明作者接受这个模式，只是没同步到非 HVC 分支。

### 3.3 C2 残留：`-m 2G` 无校验
`memory.rs:12,14` 的 `RAM_BASE = 0x4000_0000`／`RAM_SIZE = 0x8000_0000` 意味着声明到 `0xC000_0000`，`Makefile:33` 的 `-m 2G` 正好覆盖；两者一旦不同步（开发机换 `-m 1G` 或改 `RAM_SIZE`）就是 stage-2 映射到不存在的 RAM，QEMU 侧表现为随机 abort。缺的是 `platform.rs:35` 那条 `checked_add` 之外的**跨源校验**（可行形式：Makefile 从 `memory.rs` 读常量，或单测断言 `RAM_BASE + RAM_SIZE <= <QEMU RAM 上界常量>` 并把该常量同时喂给 `Makefile`）。

## 4. 本轮新增发现（不在 22 动作内）
| # | 现象 | 严重度 | 证据 | 建议 |
| --- | --- | --- | --- | --- |
| N-1 | **错误架构规则被写进判据文件**：`murus/doc/prompt-phase0.md:42` 现明文要求「stage-2 描述符的 `MemAttr[3:0]` 是 **MAIR 索引**……本阶段固定 `DS=1` 走 MAIR」，与 DDI 0487 相反；同一措辞扩散到 `partition.rs:82-84`、`sysregs.rs:84-90,107`、`stage2.rs:27-28,198` 与新增单测 | **P0（判据污染）** | 该文件在 `git diff 758a311..1ce91da -- doc/` 内 ＋4 −2；§3.1 的 1–5 点 | 与 A2 同批改回直接编码；判据文件修复优先级高于代码，因为后续每轮 review 都以 `murus/doc/` 为真值 |
| N-2 | `deny.toml:12 unmaintained = "warn"` 非法取值 → `cargo deny check` 在配置解析阶段即 rc=1，advisories／bans／licenses **均未执行** | P1 | G9a 原始输出：`error[unexpected-value]: expected '["all", "workspace", "transitive", "none"]'` ＋ `failed to deserialize config from .../murus/deny.toml`（见 ../gates/20261128-1ce91da.log 的 G9a 段） | `[advisories]` 段改用官方取值（如 `unmaintained = "workspace"`），或删掉该行用默认；本地必须跑到 rc=0 再宣称 F1 闭合 |
| N-3 | clippy 在 `-D warnings` 下 **13 条错误**（交叉 6 条、host 另 7 条），而 CI 无 clippy 步骤 | P1 | G7a/G7b rc=101；`ci.yml:24` 装了 clippy 组件、`:31-32` 注释称构建会 deny(warnings)，但全文 `grep -n clippy` 只有这两处，**无执行步骤** | 加 `cargo clippy --release --target aarch64-unknown-none --workspace --lib --bins -- -D warnings` ＋ host 一条（不得用 `--all-targets` 跑交叉目标，见 ../log.md §2.1 的禁令）；lint 本身是 `manual_is_multiple_of`／`doc list item overindented`／`assertions_on_constants` 三类，机械可修 |
| N-4 | 新增 `crates/hv-core/src/arch/mem.rs`（91 行标量汇编覆写 `memset/memcpy/memmove/memcmp`）**功能正确性已复核通过** | P2（仅记录，不阻塞） | `nm --defined-only target/aarch64-unknown-none/release/murus` 显示四符号均为 `T`（0x40080f88/0fa0/0fbc/0ffc）；`llvm-objdump -d --disassemble=memset` 得纯标量 `strb/subs/b.ne`；全 `.text` 反汇编中 `q/v/d` 寄存器与 `fmov/fcvt` 命中 **0**；G4 fp-audit rc=0 | `memmove` 的前向／后向分支边界（`cmp x0,x1 / b.hi`）与 `memcmp` 返回值（`sub w0,w3,w4`）逐条核对无误；可选改进：补 `.type %function`／`.size` 伪指令以利 backtrace 分类，并在 `NOTES.md` 记录「覆写依赖 rlib 与目标文件的链接优先级」这一非稳定保证 |
| N-5（2026-11-28 14:48 事实更正，见 log §3 取证更正 9） | clippy 配置靠 CI 命令行拼装，workspace 侧不生效：`murus/Cargo.toml:32` **确有** `[workspace.lints.rust]`（只含 `unexpected_cfgs`），但**无** `[workspace.lints.clippy]`，且 `crates/*/Cargo.toml` 无一处 `lints.workspace = true` ⇒ 该段对任何成员都不生效 | P2 | 结合 N-3：本地 `make build` 不含 clippy，开发者只有手动跑才知道有 13 条 | 把 `-D warnings` 与常用 lint 收进 `[workspace.lints.clippy]`，CI 只留 `cargo clippy -- -D warnings` |

## 5. 前置门实测（develop @ 1ce91da，2026-11-28 14:17）
| 门禁 | 结果 | 关键原始行 |
| --- | --- | --- |
| G1 build / G2 units / G3 doctest / G4 fp-audit / G5 test-run | **全 rc=0** | G2：`23 passed`（首轮 18）；G3：`2 passed`；G5 输出含 `[Murus] TEST PASS (switches = 12)` |
| G6 CI 断言复现 | 五项全命中 | `running at EL2`、`\[switch 1[01]\]`、`vm=0 counter=`、`vm=1 counter=`、`TEST PASS` |
| G6b 失败关键字 | `panic\|unexpected sync trap\|abort` 命中 **0 行** | — |
| G5b 稳定性复跑 | 3/3 exit=0，每次新增一条 `TEST PASS`（累计 3→4→5） | 首轮「timeout 124 且零输出」在 develop 上未复现 |
| G7a clippy（交叉） | **rc=101**，6 errors | `manual_is_multiple_of`（partition.rs:92 两处）、`doc list item overindented`（stage2.rs:28）、`assertions_on_constants` |
| G7b clippy（host） | **rc=101**，13 errors | 另含 7 条 `this assertion has a constant value`（partition.rs:105-107 等） |
| G8 geiger | hv-core **17/17 函数、314/314 表达式 ☢️**；platform **8/8、136/136**（含 hv-core 依赖树，合计 25/25、450/450）；guest-stub **0/0 且 ❓** | rc 分别 0／1／1，后两条是 `WARNING: Dependency file was never scanned`，按 F2 口径判表格不判 rc；guest-stub 的 `❓` 表示缺 `#![forbid(unsafe_code)]`，与首轮一致 |
| G9a cargo deny | **rc=1**（配置解析失败，非 license 被拒） | 见 §4 N-2 |
| G9b reuse | **rc=0** | `Files with copyright information: 55 / 55`、`Files with license information: 55 / 55`、`Bad licenses: 0` |

## 6. 无法判定 / 仍需真板与定义
| 项 | 缺什么 | 说明 |
| --- | --- | --- |
| F4 的「密度」分母 | 口径定义 | geiger 的 `x/y` 是「被构建使用的 unsafe / crate 内存在的 unsafe」，**不是密度**；本轮 hv-core 为 17/17，只说明「crate 内全部 unsafe 项都被 aarch64 构建用到」。要出密度必须先选定分母（函数总数／表达式总数／kLoC）并在 ADR-005 写死，否则门禁不可判定 |
| A2 的真机后果 | 真板实测 | QEMU 不建模内存类型与缓存行为，**门禁全绿不能证明属性正确**；真板上的性能差异（RAM 按 device 访问）与 `Device` 类型的不可重排副作用只能上板量化。列为 Phase 1 出口项 |
| 中断路由（CNTHP PPI 26）、PL011/SCTLR_EL2 复位值、SMP 故障注入 | 真板 | 与首轮相同，未在 develop 上闭合，也不可能在分析工作区闭合 |

## 7. 本轮对检查规则本身的反馈
| # | 误报模式／缺陷 | 根因 | 已做改动 |
| --- | --- | --- | --- |
| CAL-01 | `review/run-gates.sh` 里不走 `run()` helper 的裸命令（G5b 循环、G8 geiger、G9a deny）全都在 `$WS` 根执行，产出三条**假 rc**：`make: 没有规则可制作目标"test-run"`（exit 2）、`cargo-deny: the directory .../Hypervisor doesn't contain a Cargo.toml file`（rc 1）、`E0463 can't find crate for core`（rc 1，因 rustup 在仓库外解析到 default=stable，而 stable 未装 `aarch64-unknown-none`） | 脚本头注释写「脚本自己 cd 到 murus/」，实际只有子 shell cd —— **用注释代替实现**，与被审仓库 §3 第 5 类同族，只是这次出现在 review 自己的工具里 | 已在脚本内加全局 `cd "$REPO" \|\| exit 70` 与 geiger 的 `RUSTUP_TOOLCHAIN=1.99.1` 前缀，并把 G9a 的 `say` 文案从「仓库无 deny.toml → licenses 必红」（已失效的断言）改为判据描述；旧日志改名保留为 `../gates/20261128-1ce91da-run1-executor-defect.log`，其三条 rc 作废 |
| CAL-02 | 「修了 = 已闭合」的判定惯性：A2 有 diff、有新增常量、有注释、门禁全绿，若按「改动存在性」判定就会误记为已修 | 判定口径缺失：**修复核实必须验「改法的前提」，而非验「改动存在」** | 本文件把「已修／未修（修法缺陷）／部分／判据失效」四档写进元信息口径；建议同步进 `../method/` 的策略快照 §8（需人工批准，agent 不自行入库） |
| CAL-03 | **交付包自纠三则（同族于被审仓库的「声明与实测不一致」）**：① §8 移交项勾选后残留双框（`☐ ☑`）；② `log.md` 曾被收尾脚本的整体前缀拼接**全文重复一遍**（§1–§6 各出现两次，287 行）；③ `MANIFEST` 覆盖集体积在新增 S-11／S-12 后仍是旧值「573,583 B ＝ 560.1 KiB」；④ §1 速览把「部分」写成 3（漏计 E3），与本文件 §2 核对表自相矛盾 | ①②同根：脚本用「定位锚点 → 整段回写」的模式改文件，锚点取的是**整段前缀**而非单行，且改完未做「计数类断言只出现一次」的复验；③根：体积口径写在两处正文里，属手工同步而非机判；④根：速览是手写而非从 §2 表统计得出，**同一文件内的汇总数与明细数没有机判绑定** | ①已修（7 行去重框，实测 `\| ☐ ☑` 与 `\| ☐ ☐` 命中 0）；②已修（去重后 153 行，含 14:32 的「取证更正 6」行则 154 行，`^## ` 七个标题各命中 1 次）；③已修：`README.md` §4 与 `evidence/README.md` 均改为 **575,194 B ＝ 561.7 KiB（测于 2026-11-28 14:32）**，重算 `evidence/README.md` 哈希后复验 `sha256sum -c` **45/45 通过**；登记于 `log.md` §3 的 14:32 行；④已修：速览改为「部分 4（A3／C2／E3／F1）」并给出 15＋4＋3＝22 的闭合式，`README.md` §1 同步；`log.md` 的 14:27 里程碑行按「只追加」不回改，以本文件 §2 与本行及 `log.md` §3 的 14:34 行为准。**建议入库**：交付包收尾必须跑「重复行＋旧数值残留＋汇总数与明细数对账」三项自检（需人工批准，agent 不自行改 `../method/`） |

## 8. 移交项
| 去向 | 内容 | 已登记 |
| --- | --- | --- |
| ../log.md §2 | 本轮门禁一行（含工具版本、作废日志说明） | ☑ 已写入（§2 的 14:27 行） |
| ../log.md §3 | A2／N-1 两条 P0、A3／C2／F1／N-2／N-3 五条 P1、残留 P2 摘要行 | ☑ 已写入（§3 新增 10 行：里程碑 1 ＋ P0 2 ＋ P1 4 ＋ 记录更正 1 ＋ 附带复核 1 ＋ E 族 1） |
| ../log.md §5 | 第二轮统计行 | ☑ 已写入（P0 2／P1 5／P2 6／FP 0／无法判定 3） |
| ../evidence/ARM-SPEC-POINTERS.md | 新增 S-11（VTCR_EL2.DS，PDF p9988–9989）、S-12（MAIR_EL2 Purpose，D24.2）；`MANIFEST.sha256` 同步重算 | ☑ 已写入（清单 12 行；MANIFEST 45 项 `sha256sum -c` 全通过；`evidence/README.md` 的「10 处引用」已改「12 处」并重算哈希） |
| 开发机侧修复清单 | §3.1 的 A2 改法、§3.2 的 A3 残留、§3.3 的 C2、§4 N-2／N-3／N-5；本工作区只描述不执行（`murus/` 全程只读） | ☑ 全部落在本文件 §2／§3／§4，随仓库交付；`murus/` 实测 0 改动（`git status --short` 空）；**施工顺序、每步闭合判据与不排期项另见 [../handoff-20261128-round2.md](../handoff-20261128-round2.md)**（14:48 新增） |
| doc/aou-assumptions.md（开发机维护） | AOU-009 是否已随 B4 同步为 `wfi`；新增一条 AoU 候选：「stage-2 RAM 属性依赖 Table D8-96 直接编码，与 `VTCR_EL2.DS`／`MAIR_EL2` 无关」 | ☐ 未写入（该文件由开发机维护，本工作区只登记） |
| 升级人工（L3 变更） | N-1 属判据文件改动，等于修改 review 真值来源，需人确认由谁落笔 | ☐ 待人工（已在 §3 的 N-1 行标「升级人工」） |
