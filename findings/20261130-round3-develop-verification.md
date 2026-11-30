# 第三轮 · develop 修复核实（round-2 六步施工 ＋ 开口项逐项对账）

> 本文件是对 [../handoff-20261128-round2.md](../handoff-20261128-round2.md) §2 六个施工步骤与 [20261128-round2-develop-verification.md](20261128-round2-develop-verification.md) 全部开口项的**修复核实**。判定口径沿用首轮／第二轮的四档（已修／未修（修法缺陷）／部分／判据失效），并按第二轮 CAL-02 补上的原则执行：**先看「改法依据的条文说了什么」，再看「改动是否存在」**。本轮额外增加一项第二轮没有的动作——对 A3 的新代码路径做**运行时故障注入**（含对照组），因为它无法靠静态阅读判定。

## 元信息
| 项 | 值 |
| --- | --- |
| 检查维度 | 三层合并（判据与需求正确性＝第 1 层；sysregs/stage2 语义与跨 crate 一致性＝第 2 层；门禁、故障注入与调度扰动＝第 3 层） |
| 轮次 | milestone（第三轮 · 修复核实） |
| 被审仓库与范围 | `murus/` @ **2214a47**（分支 `develop`，与 `origin/develop` 同步，`git status --porcelain -uall` 命中 **0**，跟踪文件 **58** 个）；对比基线 **1ce91da**（第二轮被审 commit），间隔 **18 文件／＋178 −84 行** |
| 需求基线版本 | `murus/doc/`（与代码同 commit）。本轮判据文件本身被改动（`doc/prompt-phase0.md:42` 重写、`doc/aou-assumptions.md` 新增 AOU-012），已按 S-11／S-12 复核新文案与 DDI 0487 一致，见 §2 步 1 |
| 前置门状态 | 全绿，原始日志 [../gates/20261130-2214a47.log](../gates/20261130-2214a47.log)（rc 明细见 §5）；工具版本 rustc／cargo 1.99.1、QEMU 10.2.2、cargo-deny 0.22.2、cargo-geiger 0.14.0、reuse 6.3.0 |
| agent 独立性 | **同会话（独立性降级）**：与制定 round-2 清单同一会话。缓解措施：本轮所有数字均对 2214a47 重新实测（含对 1ce91da／758a311 的回归对测），凡引用前轮结论处都重新取数；前轮自身写错的量已在本轮更正（§7 CAL-04、CAL-05） |
| 检查起止时间 | 2026-11-30 09:54–10:10（起＝门禁日志环境段首行时刻，止＝本行改写时刻，均 `date` 实测） |

## 1. 结论速览
- **汇总数复算（CAL-06 已落成可跑脚本）**：下列所有汇总数字不靠手写，而是由 [../evidence/r3_tally.sh](../evidence/r3_tally.sh) 从本文件三张明细表的判定列统计得出。作用域已写进脚本（CAL-05 纪律）：每条命令先用 `sed` 截取小节，再在段内 `awk` 取列。实测输出（本轮，2026-11-30 10:14）：
  ```
  §2 round-2 六步施工    已修 4  部分 1  未修 1  行数 6
  §2.1 十六个开口项      已修 12 部分 1  未修 3  行数 16
  §4 本轮新增发现        P1 2    P2 4    行数 6
  §6 无法判定            行数 4
  期望值对照：8 项全 ok（脚本 rc=0，2026-11-30 10:14 实跑）
  ```
  复跑：`bash ../evidence/r3_tally.sh` （首参可指定报告路径，默认为本文件）。
- round-2 的 6 个施工步骤：**已修 4**（步 1 判据、步 2 A2、步 3 deny、步 4 CI clippy＋workspace lints）、**部分 1**（步 5 A3）、**未修 1**（步 6 C2，修法无效）→ 4＋1＋1＝6。
- 第二轮遗留的 **16 个开口项**（7 个「未修／部分」动作 ＋ 4 条残留 ＋ N-1～N-5）：**已修 12**、**部分 1**（A3，缺口转 N-6～N-8）、**未修 3**（C2／E1／F4）→ 12＋1＋3＝16，逐项见 §2.1。
- **首轮 P0 族 H-1 至此闭合**：`MemAttr` 改回 Table D8-96 直接编码（`0b1111`），`VTCR_EL2.DS` 与 `msr mair_el2` 全删，判据文件同步纠正，并新增 AOU-012 记录该假设。真机内存类型效果仍属 Phase 1（§6）。
- 本轮**新增 6 条发现**（N-6～N-11）：**P1 2 条**、**P2 4 条**（§4 表判定列 `grep -c` 实测）。两条 P1 都出自被修复的 A3 新路径：① 致命事件对 CI **不可见**（`TEST PASS` ＋ `QEMU_RC=0`，且 `guest fault` 不再命中 CI 的失败关键字）；② 故障驱动的切换**不重载 EL2 物理定时器**，实测使下一个 VM 损失一整个时间片。**对照组实验排除了调试器干扰**（§3.2）。
- 本轮结束时**仍开放**：**P0 0**、**P1 3**（N-6、N-7、C2）、**P2 6**（N-8、N-9、N-10、N-11、E1、F4），另有 **4 项无法判定**（§6）。计入口径：一条缺陷只计一次，A3 自身的 P1 通过其三条缺口表达，不重复计入。
- 门禁本身首次全绿：G1–G5、G7a／G7b（clippy 首次进入 CI 且本机复跑 rc=0）、G9a（deny 首次 rc=0）、G9b 全 rc=0。代价是 **G2 单测 23 → 21**：两条布局单测被删除，但其断言整体上移为 `const _` 编译期断言（`partition.rs:118-129`），**覆盖面未丢**（§3.4）。

## 2. round-2 六步施工逐项核对表
| 步 | 动作 | 判定 | 实测证据（文件:行 ＋ 门禁） | 缺口 |
| --- | --- | --- | --- | --- |
| 1 | 改判据 `doc/prompt-phase0.md:42` | **已修** | 该行重写为「`MAIR_EL2` 本阶段不配置……`MemAttr[3:0]` 是 **Table D8-96 直接编码**，**不是 MAIR 索引**」；闭合判据达成：`grep -rn "MAIR 索引\|DS=1\|DS = 1" doc/` 命中 3 行，逐条读后确认全为**否定式或历史记述**（`aou-assumptions.md:28` 是 `GICD_CTLR.DS`，与本条无关）；新增 **AOU-012**（`doc/aou-assumptions.md:129-135`，证据 ID `EVID-MEMATTR-DIRECT`） | 无。判据与代码首次同向 |
| 2 | A2 实质修复 | **已修** | `crates/hv-core/src/boot.rs:95,102`（两处 `memattr: 0b1111`）；`arch/sysregs.rs` 全删 `VTCR_EL2_DS`／`MAIR_EL2_INIT`／`msr mair_el2`（`grep -rni mair crates/ --include='*.rs'` 命中 14 行，**全部是注释或 `mair_el1` 上下文项**，无 EL2 写操作）；`:181-184` 注释「DS 属 FEAT_LPA2、A72 上 RES0」与 S-11 一致；`stage2.rs:24-31,200,274-275`（注释＋单测改断言 `0b1111`）、`partition.rs:82-87`（字段文档＝直接编码）；`VTCR_EL2_INIT` 按常量实算＝`0x3560`，与 `:86` 注释一致，`bit32=0` | 真机效果仍无法在本工作区判定（QEMU 不建模内存类型），见 §6 |
| 3 | `deny.toml` 取值 | **已修** | `deny.toml:9-19`：`unmaintained = "workspace"`（合法取值）、`yanked = "deny"`、删除非法的 `copyleft` 键；G9a **rc=0** 且四段均有执行记录：`advisories ok, bans ok, licenses ok, sources ok`（cargo-deny 0.22.2） | 仅剩 `[licenses] allow` 里的 `"MIT"` 为未使用许可（deny 报 unmatched allowance，非错误）。Phase 0 若永不引 MIT 依赖，可删以让门禁更紧 |
| 4 | CI 补 clippy ＋ 让 workspace lints 生效 | **已修** | `ci.yml:40-44` 新增两步（交叉 `--workspace --lib --bins`、host `-p murus-hv-core --all-targets`，均 `-D warnings`）；`Cargo.toml:44-49` 新增 `[workspace.lints.clippy]` 三条；`crates/{hv-core,platform-qemu-virt,guest-stub}/Cargo.toml` 各加 `[lints] workspace = true`（3/3 命中）；本机按 **CI 原样命令**复跑：cross **rc=0**、host **rc=0**；`is_multiple_of` 是真改（`stage2.rs:137,140`）而非 `#[allow]` 压制 | 残留 P2：`ci.yml:31-32` 注释仍称「cross 构建对**每个** crate 强制 `#![deny(missing_docs)]`，Ferrocene 不可用时另有普通 `deny(warnings)`」——实测 `guest-stub/src/main.rs:24-29` 无任何 `missing_docs`，且 `deny(warnings)` 只包在 `cfg_attr(ferrocene, ...)` 里，**Ferrocene 缺席时并不生效**（N-3 的注释半没清，见 §4 N-11） |
| 5 | A3 非 HVC 分支改「终止该 VM」 | **部分** | `boot.rs:195-218`：非 `EC=0x16` 时打印 `guest fault vm<N> ec/esr/elr/far/hpfar` → `hv.vms[i].halted = true` → `switch_next()`；`vm.rs:181-186` 新增 `pub halted: bool`；`boot.rs:341-350` 跳过已终止 VM；**运行时实测成立**（§3.1／§3.2 三次注入＋对照组）：整机不退出，VM1 counter 继续增长，QEMU 以 rc=0 结束 | 三条缺口：致命事件对门禁不可见（N-6）、切换不重载定时器（N-7）、跳过逻辑污染 B5 阈值且把「两个 VM」写死（N-8）；且**仓库内无故障注入回归用例**（`tools/` 仅 `fp-audit.sh`／`ferrocene-check.sh`，无 inject 项）——守卫只存在于本工作区的一次性脚本 |
| 6 | C2 `-m 2G` 与 `RAM_SIZE` 同源 | **未修（修法无效）** | `platform-qemu-virt/src/memory.rs:20-23` 新增 `const _: () = assert!(RAM_SIZE == 2 * 1024 * 1024 * 1024);` | **该断言两侧都是编译期常量**（一侧是同文件 `RAM_SIZE`、一侧是字面量），把 `Makefile:36` 的 `-m 2G` 改成 `-m 1G` **不会触发任何失败**——构建、单测、CI 全绿。闭合判据（「改 `-m` 而不改常量时必有一处失败」）**未达成**。`MemoryLayout::validate()` 只校验分区落在 `ram_base+ram_size` 内（`platform.rs:34-45`），其输入本身来自常量，同样看不见 Makefile。另 `Makefile:30-32` 的注释明写「a compile-time check there pins the relationship」——该宣称与实现不符（N-9） |

### 2.1 第二轮 16 个开口项逐项对账

> 口径：本表取 [20261128-round2-develop-verification.md](20261128-round2-develop-verification.md) 的全部未闭合项——其 §2 核对表判定为「未修／部分」的 **7 个动作**（A2／A3／C2／E1／E3／F1／F4）＋ 同表「缺口」列点出的 **4 条残留**（A4／B4／C1／D3）＋ §4 的 **N-1～N-5**，合计 16。每条都是本轮对 2214a47 重新实测，不沿用第二轮的记忆性判断。

| 开口项 | 第二轮判定 | 本轮判定 | 本轮实测证据 |
| --- | --- | --- | --- |
| A2 stage-2 内存属性 | 未修（修法前提错误） | **已修** | 步 2；`boot.rs:95,102` `memattr: 0b1111` ＋ `sysregs.rs` 死配置全删 |
| A3 非 HVC 同步异常隔离 | 部分 | **部分** | 步 5；缺口转 N-6／N-7／N-8，三条均有运行时证据 |
| C2 `-m` 与 `RAM_SIZE` 同源 | 部分 | **未修（修法无效）** | 步 6；断言同文件自等；另新增 N-9（注释与实现不一致） |
| E1 doc-comment「示例」覆盖面 | 未修 | **未修** | 同口径三点回测（758a311／1ce91da／2214a47）围栏行 **4／4／4** ＝ 示例 **2 个**（`partition.rs:57,71`、`stage2.rs:113,128`）；25 个 pub 项 0 新增示例。口径更正见 §7 CAL-05 |
| E3 致命路径「Panic」要素 | 部分 | **已修** | `# Panics` 4 → **5** 处；首轮点名的四个致命项齐备：`stage2.rs:107`、`boot.rs:72`、`ipc.rs:11`、`vm.rs:140`（新增，`new_entry` 声明 "This function does not panic"），另 `arch/sysregs.rs:144` |
| F1 `deny.toml` 配置有效性 | 部分（配置无效） | **已修** | 步 3；G9a **rc=0** 且四段均有执行记录 |
| F4 unsafe 密度口径 | 未修 | **未修** | 本轮 diff（18 文件）未触及 `doc/architecture-decisions.md`，ADR-005 仍无分母定义；又拿到一组实测数（§5 G8）但门禁只跑不设限 → §6 |
| A4 残留：保存侧仍读 `CNTV_TVAL_EL0` | 残留 P2 | **已修** | `arch/context.rs:44-45` 改为「CNTV_TVAL_EL0 is deliberately **not** saved…returns an UNKNOWN value」，全文件 `grep -in tval` 仅剩该注释，无读／写指令 |
| B4 残留：AOU-009 文本是否同步 | 残留 P2 | **已修** | `doc/aou-assumptions.md:103` 已写明「停机方式已按 review 从忙等（`spin_loop`）改为 `wfi` 低功耗停机」 |
| C1 残留：`timer.rs` 模块 doc 仍写 TVAL | 残留 P2 | **已修** | `timer.rs:6` 现为「Each expiry reloads `CNTHP_CVAL_EL2` (absolute) for the next quantum」 |
| D3 残留：新单测固化错误 MemAttr | 残留（并入步 2） | **已修** | `stage2.rs:274-275` 断言改期望 `0b1111`（G2 21 passed） |
| N-1 错误架构规则写进判据文件 | P0（判据污染） | **已修** | 步 1；判据与代码首次同向 |
| N-2 `cargo deny` 配置解析失败 | P1 | **已修** | 步 3 |
| N-3 CI 无 clippy 步骤 | P1 | **已修** | 步 4；交叉／host 均 rc=0。该动作的**注释半**未清，本轮另计 N-11 |
| N-4 `arch/mem.rs` 缺 `.type`／`.size` | P2（可选改进） | **已修** | `mem.rs:22,33,36,48,51,76,79,96` 四对伪指令齐备（`.type`×4 ＋ `.size`×4） |
| N-5 workspace lints 不生效 | P2 | **已修** | `Cargo.toml:39` `[workspace.lints.rust]` ＋ `:44` `[workspace.lints.clippy]`；三 crate `Cargo.toml:14` 各 1 处 `workspace = true`（**3/3**） |

判定列统计（由 `../evidence/r3_tally.sh` 段内 awk 得出，见 §1 的复算块）：**已修 12**（A2／E3／F1／A4／B4／C1／D3／N-1／N-2／N-3／N-4／N-5）、**部分 1**（A3）、**未修 3**（C2／E1／F4）→ 12＋1＋3＝16。注意第二列是**第二轮**的判定（其中「未修」三次、「部分」四次），只作历史对照，不计入本轮汇总。本轮新增发现不在本表内（§4）。

## 3. 未闭合重点

### 3.1 A3 缺口一（N-6，P1）：VM 被终止这件事对 CI 是隐形的
实测三次注入（`evidence/r3_inj_late_1.out`、`_2.out`、`_3.out`）末段都是：

```
[Murus] guest fault vm0 ec=0x24 esr=0x93d48005 elr=0x5000000c far=0x10000000 hpfar=0x100000
...
[Murus] TEST PASS (switches = 13)
QEMU_RC=0
```

1. **退出码语义反了**：一个 VM 已被终止，`boot.rs:354-360` 仍走 `TEST PASS` ＋ `platform.exit(0)`。`make test-run` 的 0 在 CI 里等价于「里程碑达成」。
2. **失败关键字断言失效**：`ci.yml:78` 判的是 `panic|unexpected sync trap|abort`，第二轮的输出串是 `[Murus] unexpected sync trap EC=`（命中），本轮改成 `guest fault` 后**命中 0**（实测：`grep -E "panic|unexpected sync trap|abort" evidence/r3_inj_late_1.out` → `0`）。改名本身是对的（不再谎称 unexpected），但没有同步给断言加新关键字 ⇒ 门禁的失败探针被顺手拆掉，且**没有任何 diff 提示**。
3. 本轮这三例恰好被 `ci.yml:82-108` 的「counter 严格递增」awk **意外**拦下（拦的是 §3.2 的时间片损失，不是 VM 终止）。这是巧合而非设计：若故障 VM 的计数在终止前已严格递增过、且它不再被打印，`seen[]` 与严格递增两条断言都会通过。要证伪很容易，但要证实「一定被拦」则不行。
4. 另外 `boot.rs:344-349` 的「所有 VM 均已终止」分支调 `halt()`（`wfi` 死循环，无半主机退出），测试模式下表现为 **`timeout 30s` 的 rc=124**，与首轮 B1 判掉的「致命路径没有真实退出码」同族。

**建议改法**（不替开发机落笔）：故障分支记录 `hv.some_vm_halted = true`；`should_exit()` 出口处若该标志为真则打印 `TEST FAIL (vm halted = <bitmap>)` 并 `exit(4)`；`ci.yml:78` 的关键字集合加 `guest fault|all VMs halted`；「全部终止」分支改 `platform.exit(5)` 而非 `halt()`。

### 3.2 A3 缺口二（N-7，P1）：故障驱动的切换不重载定时器，下一个 VM 赔掉一个时间片
`switch_next()` 从两条路径进入：定时器 IRQ（`boot.rs:305-310` → `hv_irq_handler` → `platform.on_el2_timer_irq()`）与**同步异常**（`boot.rs:217` 的故障分支）。而 `timer::reload()` 只在**前者**被调用（`crates/platform-qemu-virt/src/lib.rs:86`，唯一命中）。故障路径不重装 `CNTHP_CVAL_EL2`，eret 进下一个 VM 时到期条件已满足 ⇒ 立刻再次进 IRQ 切换。

实测（三次注入全部复现，数值取自同一 VM 的相邻两行）：

| 实验 | 故障前 `vm=1 counter` | 故障后紧邻一行 `vm=1 counter` | 增量 |
| --- | --- | --- | --- |
| `r3_inj_late_1.out` | 393644（switch 6） | 393644（switch 8） | **0** |
| `r3_inj_late_2.out` | 371489（switch 6） | 371489（switch 8） | **0** |
| `r3_inj_late_3.out` | 473639（switch 6） | 473639（switch 8） | **0** |
| `r3_inj_control.out`（**对照组**：同样 13 次断点命中，但不改 `x19`） | 514206 → 808345 → 1096552 → 1323471 | 同一序列 | 每次 +29 万左右 |

对照组排除「gdb 断点停住虚拟机」这一解释：同样的 13 次命中、同样的 `delete`＋`continue`，只要不注入故障，每个 VM 的量子都正常增长。⇒ **零增量由故障路径造成**。

这条为什么算 P1 而不是 P2：ADR-001 的静态分区主张是「一个分区的故障不扩散到另一个分区」，而现在的实现让 VM0 的一次故障直接吃掉 VM1 的一个完整调度量子（车载仪表 VM 的启动时序预算对毫秒敏感）。修复本身引入了新的跨 VM 时序耦合，属于「修复面」缺陷，不是残留。

**建议改法**：把「重装量子」放进 `switch_next()` 本身（或在故障分支调用 `switch_next()` 之前显式 `platform.timer_reload()`，经 `Platform` trait 暴露），并在日志里带上重装前后的 `CNTPCT_EL0` 以便复核。

### 3.3 A3 缺口三（N-8，P2）：`advance()` 被跳过逻辑复用，B5 的 12 次阈值漂移成 13
`boot.rs:341-350` 的跳过实现是「再 `advance()` 一次」，而 `Scheduler::advance()`（`scheduler.rs:44-49`）无条件 `switches += 1`。于是**没有发生切换的槽位也被计入切换数**：实测 `TEST PASS (switches = 13)`（对照组是 12）。影响面：
- B5 的「12 次切换后确定性退出」判据在有故障时不再精确，`ci.yml:74` 的 `grep -q "\[switch 1[01]\]"` 侥幸仍能命中，但若故障发生得更晚就会出现 `[switch 12]` 之后无 `[switch 10|11]` 的组合，断言脆弱性上升。
- `:341-343` 注释自陈「With exactly two VMs, at most one extra advance is needed」——**把 VM 数＝2 写死在推理里**。Phase 1 的 4-VM 配置下，一次 extra advance 不足以跳过连续两个 halted VM。建议改成 `while` 循环＋`live_vms == 0` 判定，并让 `advance()` 与「计数」解耦（例如 `pick_next_live()` 不递增，只在真正切换后 `switches += 1`）。

### 3.4 单测 23 → 21 的真相：断言上移，不是覆盖丢失
G2 从 `23 passed` 降到 `21 passed`，起因是 `partition.rs` 删掉 `offset_constants_are_inside_first_2m_block` 与 `layout_regions_do_not_overlap` 两条单测。逐条核对后判定**这是改进**：断言整体上移到 `partition.rs:118-129` 的 `const _: () = { assert!(...); ... }` 块（四条比较 ＋ `GUEST_CODE_OFFSET < 2 MiB`），并附带说明「Enforced here rather than in a test so a violation is a build error, not a test failure」；`ipc.rs:33,41` 仍保留两条相关单测。编译期断言比单测更强（不需要有人跑 `cargo test`）。

**但要如实记下代价与不一致**：`doc/aou-assumptions.md:63` 的 AOU-005 仍写「启动期由 `MemoryLayout::validate()` 断言……**并有主机侧单测覆盖**」——被删的两条正是那句话指的「主机侧单测」。AoU 是 SEooC 认证证据件，措辞与实现脱钩会在审计时对不上（N-10）。

## 4. 本轮新增发现（不在 round-2 步骤内）
| # | 现象 | 严重度 | 证据 | 建议 |
| --- | --- | --- | --- | --- |
| N-6 | 有 VM 被终止时仍打印 `TEST PASS` 且半主机 `exit(0)`；`ci.yml:78` 的失败关键字集合因本轮改名（`unexpected sync trap` → `guest fault`）不再命中 | **P1** | §3.1 三次注入 ＋ 对照；`evidence/r3_inj_late_*.out` | 故障置标志，出口按标志分 PASS／FAIL；关键字集合补 `guest fault\|all VMs halted` |
| N-7 | 故障驱动的 `switch_next()` 不重载 CNTHP，后继 VM 首个量子实测零增长（跨 VM 调度干扰） | **P1** | §3.2 表；`lib.rs:86` 是 `reload()` 唯一调用点；`timer.rs:33-40` | 把重装收进 `switch_next()`；加一条「每次切换 `CNTPCT` 差值 ≥ 一个量子」的断言 |
| N-8 | 跳过 halted VM 的 `advance()` 仍累加 `switches` ⇒ B5 阈值 12→13；「两个 VM」假设硬编码 | P2 | `boot.rs:341-350`、`scheduler.rs:44-49`、注入日志 `TEST PASS (switches = 13)` | 选择与计数解耦；`while` 循环支持 N 个 VM |
| N-9 | C2 的「编译期检查」是同文件自等断言，且 `Makefile:30-32` 注释声称它「pins the relationship」——注释与实现不一致 | P2 | §2 步 6；`memory.rs:20-23`、`Makefile:30-32,36` | 唯一可靠形式是**单源**：`Makefile` 从 `memory.rs`（或 `platform.toml`）取 `-m`；或加一条 `include_str!("../Makefile")` 解析 `-m` 的单测，使改 `-m` 必红 |
| N-10 | AOU-005 文本仍称布局「有主机侧单测覆盖」，实际已改编译期断言 | P2 | `doc/aou-assumptions.md:63` vs `partition.rs:118-129` | 措辞改「编译期常量断言＋启动期 `validate()`」，并保留历史（按该文件 §维护约定） |
| N-11 | `ci.yml:31-32` 注释声称 cross 构建对每个 crate 强制 `deny(missing_docs)`／Ferrocene 不可用时 `deny(warnings)`，实测两处都不成立 | P2 | `guest-stub/src/main.rs:24-29`（无 `missing_docs`）；`Cargo.toml`/三 crate 的 `deny(warnings)` 全在 `cfg_attr(ferrocene, ...)` 内 | 注释按事实改写；若确要在 CI 强制 `missing_docs`，把它收进 `[workspace.lints.rust]` 而不是靠注释宣称 |

## 5. 前置门实测（develop @ 2214a47，2026-11-30 09:54）
| 门禁 | 结果 | 与第二轮（1ce91da）对照 | 关键原始行 |
| --- | --- | --- | --- |
| G1 build | rc=0 | 持平 | `make build` 三 crate 全部 `Finished` |
| G2 units | rc=0，**21 passed** | 23 → 21（§3.4 已解释） | `test result: ok. 21 passed` |
| G3 doctests | rc=0，**2 passed** | 持平 | `stage2.rs - Stage2Builder::build (line 113)`、`partition.rs - Partition (line 57)` |
| G4 fp-audit | rc=0 | 持平 | `scanned 13 file(s), no FP/SIMD/SVE instructions found` |
| G5 test-run | rc=0 | 持平 | `[Murus] TEST PASS (switches = 12)` |
| G5b 稳定性复跑 ×3 | 3/3 rc=0 | 持平 | `G5b#1..3 exit=0` |
| G6 CI 输出断言 | 五项全命中 | 持平 | `running at EL2`、`[switch 1[01]]`、`vm=0/1 counter=`、`TEST PASS` |
| G6b 失败关键字 | 命中 **0** 行 | 持平 | 但本轮证明该探针在有 VM 终止时也不命中（N-6） |
| G7a clippy（交叉） | **rc=0** | 第二轮 rc=101／6 errors ⇒ **闭合** | `run-gates.sh:69` 与 `ci.yml:41` 命令一致（脚本多一个 `--release`） |
| G7b clippy（host） | **rc=0** | 第二轮 rc=101／13 errors ⇒ **闭合** | 另按 CI 原样命令（无 `--release`）单独复跑：cross rc=0、host rc=0 |
| G8 geiger | hv-core **17/17 函数、342/342 表达式 ☢️**；platform **8/8、136/136 ☢️**；guest-stub **0/0 且 ❓** | hv-core 表达式 314 → 342（新增故障路径的 unsafe 解引用）；guest-stub 仍缺 `#![forbid(unsafe_code)]`（F4 族的旧账） | `cargo-geiger 0.14.0`，rc=1 是 `WARNING: Dependency file was never scanned`，按 F2 口径取表格不取 rc |
| G9a cargo deny | **rc=0** | 第二轮 rc=1（配置解析失败）⇒ **闭合** | `advisories ok, bans ok, licenses ok, sources ok` |
| G9b reuse | rc=0，**55/55** | 持平 | `Used licenses: Apache-2.0`、`Congratulations! ... version 3.3` |
| G10 故障注入（本轮新增） | 目的达成但暴露 N-6／N-7 | 第二轮无此项 | `evidence/r3_inj_late_{1,2,3}.out`、`r3_inj_early.out`、`r3_inj_control.out` ＋ 四个 `.gdblog` |

## 6. 无法判定 / 仍需真板与人工定义
| 项 | 缺什么 | 说明 |
| --- | --- | --- |
| A2 的真机内存类型效果 | 真板 | 代码与判据已一致，但 QEMU 不建模缓存／Device 语义，门禁全绿不能证明属性正确；仍列 Phase 1 出口项 |
| CNTHP PPI 26 路由、PL011／`SCTLR_EL2` 复位值、SMP 故障注入 | 真板 | 与首轮、第二轮相同，本工作区不可闭合 |
| F4 的 unsafe 密度分母 | 人工定 ADR-005 | 本轮又拿到一组实测数（342/342），但分母口径仍未定义，门禁只跑不设限 |
| 「CI 一定能拦住 N-6」 | 需要仓库内的注入回归用例 | 本轮只能证明「这三例被 D2 意外拦住」，不能证明「任何故障注入都会被拦」；补上 §3.1 的建议后此项变可判 |

## 7. 本轮对检查规则本身的反馈
| # | 误报模式／缺陷 | 根因 | 已做改动 |
| --- | --- | --- | --- |
| CAL-04 | **本工作区第二轮报告自己写错了一个位段**：`20261128-round2-develop-verification.md` §3.2 把 stage-2 translation fault 写成「EC = 0x20/0x21」，那是 **Instruction Abort** 的编码；data abort 是 0x24（来自低异常级）／0x25（同级）。本轮实测 `EC=0x24` 时才暴露 | 该句是按「异常类别名」推测数值，未回查 ESR_EL2 的 EC 取值表；而同一份报告对 DS／MAIR 的结论都做了页码级核对，说明是**局部松懈**而非系统性缺失 | 已在 `evidence/ARM-SPEC-POINTERS.md` 新增 **S-13**（EC 表，PDF p13583）与 **S-14**（DFSC 表，PDF p8561）；本文件 §3.1 用实测值；**原报告 §3.2 不回改**（只追加纪律），由本行声明覆盖关系 |
| CAL-05 | **前轮探针口径不可比**：第二轮记 E1 为「全仓 `^/// ``` ` 命中 2」，该正则只匹配**列 0** 的围栏行，漏掉缩进在 `impl` 块内的 `stage2.rs` 两处。本轮同口径三点回测（758a311／1ce91da／2214a47）得围栏行 **4／4／4**＝示例 **2 个**，E1 的「未修」结论不变但数字含义变了 | 探针写的是「能匹配到的」而不是「要数的东西」；作用域未声明 ⇒ 跨轮次数字无法比较，掩盖了「示例一个都没新增」这一事实 | E1 判定按新口径给出（2 例／25 个 pub(unsafe) fn），并规定**此后所有 grep 类断言必须写明作用域**（列 0 还是含缩进、单文件还是全仓）＋ 报命中数；本轮已同步实测 `# Panics` 为 5 处、21/25 个 pub 项仍缺 |
| CAL-06 | **汇总数仍然靠手写**：本文件 §1 首稿把「已修」写成 8 而明细相加是 7（把 N-3 的「已修但留残留」重复计入）；落成脚本时又错一次（正文列了 12 个项名却写「已修 11」，手工相加本身出错，被脚本的期望值对照拦下） | round-2 CAL-03④ 已提过同一根因，但没有落成可跑的复算步骤 | **已落成 [../evidence/r3_tally.sh](../evidence/r3_tally.sh)**：从 §2／§2.1／§4 三张表的判定列统计，并与 §1 的 8 个期望值逐条对照（现 rc=0、全 ok）。脚本自身的第一版带一个**新误报模式**：`awk -v re='^\| …'` 会把 `\|` 的转义降级成裸 `\|`（ERE 交替）→ 匹配全部门例行，§2 一度算出「已修 16／行数 26」；改用括号形式 `[\|]` 后修正（同一坑也适用于任何用 `-v` 传正则的断言）。**建议入库**：把「汇总＝明细」的机判校验加进 `method/check_review_artifacts.py`（需人工批准，agent 不自行改 method/） |
| CAL-07 | **「改动存在即闭合」在 C2 上再次差点得手**：新增了一个 `const _` 断言、Makefile 加了注释、`validate()` 也确实存在——三者都真，合起来却不构成跨源校验 | 判据写的是「有一处一致性检查」，而有效判据应是「**改掉另一侧时必有一处失败**」（反向注入测试）。前者只验存在性，后者验的是因果 | §2 步 6 按「未修（修法无效）」判定，并在 round-3 handoff 里把闭合判据改写成反向注入形式；建议把这条并入 `../method/` 的策略快照 §8（需人工批准） |
| CAL-08 | **CAL-05 自己犯了它批评的毛病（跨轮次作用域错配）**：本文件 §2.1 的 E1 行与 §7 CAL-05 行写「pub 项已由 16 增至 **25**」，把两个不同作用域的数当成增长。复探实测（`grep -rn` 取 `pub fn` 与 `pub unsafe fn` 两类，2026-11-30 13:36）：hv-core **16**、platform-qemu-virt **9**、guest-stub **0**，三 crate 合计 **25**。即 16 是**单 crate（hv-core）**口径（与首轮基线同名），25 是**三 crate 合计**口径——**不是增长，是作用域扩大**。同因：「21/25 个 pub 项仍缺」无法复现（按 25 − 5 应为 20，而 5 处 `# Panic(s)` 中有 2 处带缩进在 `impl` 内，是否均挂在 pub 项上未逐个校） | 写数字时只记了「命中多少条」，没同时记下「在哪些目录下命中」；CAL-05 自己定的规定（每个 grep 类断言必须写明作用域）对本文件自身的行未回跑一遍 | 已改：本文件 §2.1 E1 行与 `../handoff-20261130-round3.md` §4 均改为「hv-core **16** ／ 三 crate 合计 **25**，两数口径不同、不可直接比」并指向本行；同时补上取证更正 15／16／17 三条同类自查（见 §9.1～§9.2） |
| CAL-08（续） | **更正关系（只追加，不回改原句）**：本行覆盖 §2.1 E1 行与 CAL-05 行内的「16 增至 25」与「21/25」两处计数口径 | 两个口径差混用后，「API 在膨胀」这个结论会被数字自洽地误读——而它恰好是我在 §4 E1 升级触发条件里要依以判定的事 | **E1 判「未修」不变**（示例覆盖 2 例：按三 crate 口径 2/25、按 hv-core 口径 2/16，两口径都是零新增）。新纪律：**比较两个不同时间的数，先确认同一目录集合＋同一正则**；不满足则分开报两个绝对值，不得写「增至」 |

## 8. 移交项
| 去向 | 内容 | 已登记 |
| --- | --- | --- |
| ../log.md §2 | 本轮门禁一行（含工具版本、G7／G9a 首次闭合、G10 注入） | ☑ 已写入（2026-11-30 10:28 行，含 21 passed／342/342／deny rc=0／reuse 55/55／G10 不在 `run-gates.sh` 内的声明） |
| ../log.md §3 | N-6／N-7 两条 P1、N-8～N-11 四条 P2、CAL-04／CAL-05 两条记录更正 | ☑ 已写入（10:28 共 10 行：本轮总判定 ＋ N-6～N-11 六行 ＋ 取证更正 10／11／12 三行；本文件 §1 的汇总数已改由 [../evidence/r3_tally.sh](../evidence/r3_tally.sh) 复算） |
| ../log.md §5 | 第三轮统计行 | ☑ 已写入（P0 0／新增 P1 2／新增 P2 4／FP 0／无法判定 4，轮末仍开放 P1 3＋P2 6；规则校准列写三条） |
| ../evidence/ | 新增 **15 件**本轮产物（4 个 `.gdb` 脚本、5 个 QEMU stdout、4 个 gdb 会话记录、2 个 CI 断言抽取件 ＋ 汇总复算脚本 `r3_tally.sh`）＋ `ARM-SPEC-POINTERS.md` 的 S-13／S-14 ＋ `MANIFEST.sha256` 重算 | ☑ 已拷入并登记（`evidence/r3_*`） |
| 开发机侧修复清单 | §3.1～§3.4 与 §4 的 N-6～N-11；施工顺序与每步闭合判据见 [../handoff-20261130-round3.md](../handoff-20261130-round3.md)（本工作区 `murus/` 全程只读，实测 0 改动） | ☑ 全部落在本文件与 round-3 handoff |
| 判据文件（开发机维护） | `aou-assumptions.md:63` 的 AOU-005 措辞需与 `partition.rs:118-129` 的编译期断言同步（N-10） | ☐ 未写入（该文件由开发机维护） |
| 升级人工（L3 变更） | F4 的 unsafe 密度分母口径仍未定；CAL-04～CAL-07 建议进策略文档 §8 | ☐ 待人工（已同时记入 [../log.md](../log.md) §6 第 8 条与 [../handoff-20261130-round3.md](../handoff-20261130-round3.md) §0「待人工批准」） |
| 升级人工（本行取代上一行的 F4 部分） | F4 已于 2026-11-30 14:29–14:38 定案（选定时刻由文件 mtime 界定，见 ../log.md 取证更正 18）：**不需要分母定义、不设阈值**，改走落点清单相等制（本文件 §9.3，施工与闭合判据见 handoff §4.1）；仍待人工的是 CAL-04～CAL-07 进策略文档 §8 | ☑ 已定案待施工（`murus/` 未动，实测仍 0 改动） |

## 9. 答疑期的新增取证与定案（2026-11-30 下午，不改 §1～§8 任何判定）

起因：人工对 §6「无法判定」与 round-3 handoff §4「本轮不排期」提问，追问到 F4 该怎么落地。
过程中产生三样东西：一处**我自己的探针漏检**、一处**geiger 的真实漏检**、以及 F4 的定案方案。
全部证据落为两件新取证产物：[../evidence/r3_unsafe_geiger_gap.md](../evidence/r3_unsafe_geiger_gap.md)（对照与先例引用）与 [../evidence/r3_unsafe_density.py](../evidence/r3_unsafe_density.py)（可复算探针）。

### 9.1 两条与检查手段有关的更正

| 编号 | 事实 | 对既有结论的影响 |
| --- | --- | --- |
| 取证更正 15 | 主会话 14:05 首版的落点探针签名正则不容 `extern "C"`，漏掉 4 个 `pub unsafe extern "C" fn`（`hv-core/src/boot.rs:189/260/282/292`＝`hv_sync_handler`／`hv_irq_handler`／`el2_unexpected_handler`／`lower_unexpected_handler`）。因此「`unsafe fn` 声明 18 个」实为 **22 个**，且漏掉的正是异常／中断入口这一族致命路径 | 我在 13:36 的答复里用「geiger 17 vs 探针 13」论证过 geiger 口径可疑——**那 4 的差值是探针缺陷，geiger 在该项上是对的**。已在 gap 件 §3 更正；F4 的结论方向不变（见 9.2 的理由是另外两条） |
| 取证更正 16 | 主会话此前把 ISO/PAS 8926:2024 记成「Robust Rust 子集」。查 ISO 官网标题正名：*Road vehicles — Functional safety — Use of pre-existing software architectural elements*（SEooC），与 Rust 语言子集无关 | 只是引用纠正，不涉及任何判定；顺带确认：公开标准中查不到任何 unsafe 占比阈值 |

### 9.2 一条关于工具的新事实（不是 murus 的缺陷）

`cargo geiger` 对 `murus-guest-stub` 报 `0/0 0/0 0/0 0/0 0/0 ❓`，而该 crate 的
`src/main.rs:53-63`（`#[panic_handler] fn panic`）确有 `unsafe { core::arch::asm!("wfi") }`。
即 **`0/0` 不代表该 crate 没有 unsafe 使用点**。第三轮 §2 门禁行与 §5 引用的「guest-stub `0/0`」
按此重新解读（登记为取证更正 17，见 [../log.md](../log.md) §3）：❓＝缺 `forbid` 这一半仍成立，
`0/0` 这一半不成立。机制未逐层核到底（怀疑 panic handler 不在 geiger 的可达性图内），
故只作「计数源不可单独依赖」的证据，不作 geiger 内部实现的断言。

### 9.3 F4 定案（人工批准，2026-11-30 14:29–14:38 区间，mtime 界定）

人工在两种形态（数值阈值／棘轮 vs 落点清单）中选定**落点清单相等制**，并同意把 cargo-geiger
从判据降为交叉核对。施工细节、四条反向注入式闭合判据与 ADR-005 第 4 条的改写建议全部落在
[../handoff-20261130-round3.md](../handoff-20261130-round3.md) §4.1，此处只记结论与关键数：

| 量 | 实测值 | 口径 |
| --- | --- | --- |
| 落点合计 | **56**（`unsafe-block` 34 ＋ `unsafe-decl` 22；属性行 4 处不计；`unsafe impl` 0） | 探针 v2 `--sites`，作用域 `murus/crates/*/src`，去 `/tests/`，去注释 |
| 其中无法归属到函数 | **2**（`arch/sysregs.rs:17`／`:35`，即 `mrs!`／`msr!` 宏模板内的 `unsafe {}`） | 同上，标 `UNATTRIBUTED`，**必须进清单** |
| 宏展开面 | `mrs!` **24** ＋ `msr!` **20** ＝ 44（`arch/context.rs` 40／`arch/sysregs.rs` 4） | 裸 grep，去注释 |
| 密度（仅信息，不设阈值） | hv-core **24.7%**／platform **62.5%**／合计 **34.7%**（34/98） | 探针 v2 `--density`，分母＝函数＋方法定义数 |

**判定档位不变**：F4 在 §6 仍列「无法判定」——本轮没有实施任何清单与 CI 改动，
开发机侧做完 §4.1 四步之前不能写「已修」。变化的是性质：从**「缺一个定义」**变成
**「定义已给、缺施工」**，因此第四轮可以用反向注入直接验，不再需要等人工拍数字。

### 9.4 计数源自身的有效性验证（定案的后置条件，14:43 实测）

既然本定案把「探针 v2」升为唯一真值源、把 geiger 降为交叉核对，那探针就必须先过与它要取代的
工具同一份审查。已对一次性副本做反向注入（详表与限定见 [../evidence/r3_unsafe_geiger_gap.md](../evidence/r3_unsafe_geiger_gap.md) §3.1）：
基线 **56** → 注入 `unsafe { asm!("nop") }` → **57** → 再注入 `pub unsafe extern "C" fn`（v1 曾漏检的那一形态）
→ **58** → 删回 → **56**；`--density` 分母同步 98→99→100→98，`murus/` 全程只读（`git status --porcelain` 0 行、
`diff -r` 逐字节一致）。因此 §4.1 第 1 步的闭合判据不是新增负担，而是已在本包跑过一轮、开发机侧可直接复跑的回归。
同时本行也限定它证明不了的事：自检只覆盖「新增可检出」，不覆盖「全部可检出」，
所以第 3 步的集合相等必须双向跑。
