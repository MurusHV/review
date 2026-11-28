# Review 原始结论（requirement · milestone）

## 元信息

| 项 | 值 |
| --- | --- |
| 检查维度 | requirement（需求正确性）——本轮不查系统一致性、不查回归/并发 |
| 轮次 | milestone（仓库单 commit，无分支可查） |
| 被审仓库与范围 | `/home/nikos/Home/Documents/Hypervisor/murus` @ **758a311**（完整哈希 `758a31147b9ecba33286154b50718c6504ee81b6`），**全量工作树**（非 diff）：hv-core 1758 行、platform-qemu-virt 589 行、guest-stub 109 行 + 链接脚本/build.rs ≈357 行。实测 `git status --porcelain -uall` = 0 行、`git diff HEAD` = 0 行（本轮零写入、零 git 写操作） |
| 使用的提示词 | `review/round1/packet-1-requirement.md`（= code-review-strategy.md §8.1 模板 + 四条基线约束）；未对模板表述做修订 |
| agent 独立性 | **独立子代理新上下文**，与编写 758a311 的会话无关；不接受作者意图解释；未读 `review/log.md` §3/§4 |
| 需求基线版本 | **`murus/doc/`（与被审代码同 commit 758a311）**：`prompt-phase0.md`（131 行）、`requirements.md`（90 行）、`aou-assumptions.md`（107 行）、`architecture-decisions.md`（ADR-008）。工作区 `../doc/` 未作为判据引用 |
| 前置门状态 | **部分未执行**（见 `../log.md` §2、§2.1）：cargo test / doctest / fp-audit PASS；test-run PASS 但有一次 timeout(124) 零输出样本；clippy FAIL 已入账（4+3 条，本轮不重复报告）；**cargo geiger、cargo deny/REUSE 未安装 → 相关条目一律「无法判定」** |
| 工具版本（本机） | rustc/cargo **1.99.1 (58cf8f9c3)**、**QEMU 10.2.2**、gdb-multiarch 12.1、llvm-objdump（toolchain 内）。开发机 QEMU 11.1.3，**运行类结论两台不可互认** |
| 检查起止时间 | 2026-11-28 00:49 → 01:16（`date` 实测） |

---

## 结论表

| # | 需求基线条目 | 结论 | 严重度 | 证据（文件:行） | 说明 | 证实所需手段 | 命中白名单 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `prompt-phase0.md:107` 验收标准 1 前半：`make run` 交互式运行「banner → 周期性调度行 → 可 Ctrl-C 终止」 | **不满足** | P1 必修 | `crates/hv-core/src/boot.rs:244-250`；`Makefile:40-41`；`crates/hv-core/src/scheduler.rs:9,48-50`；实测 EXP2b（QEMU 10.2.2）rc=124 | 退出阈值 `should_exit()` 写在 `switch_next()` 的公共路径上，**不区分 run/test-run**：`make run` 在第 12 次切换（≈12 ms）后打印 `TEST PASS` 并调 `Platform::exit(0)`；`make run` 未加 `-semihosting-config`（`Makefile:40-41`），此时 `hlt #0xf000` 只 halt 不退出（`NOTES.md:14` 自述「否则只 halt 不退出」）。实测输出末行为 `[Murus] TEST PASS (switches = 12)`，此后进程挂死 12 s 由外部 timeout 杀死。即 `make run` 既非「周期性」（12 次即停）、又非「可终止」（无退出路径）、还输出 `TEST PASS` 形成假阳性 | 静态审计 + 本机 QEMU 10.2.2 实测（已做） | 空 |
| 2 | `prompt-phase0.md:107` 验收标准 1 后半：`make test-run` 确定性退出（semihosting + `TEST PASS`） | **部分满足** | P1 必修 | `Makefile:52-56`；`crates/platform-qemu-virt/src/lib.rs:99-113`；实测 EXP1/EXP5 rc=0；反例：`review/gates/20261128-758a311.log:81-94`（G5 rc=124、零输出、G6 五条断言全部「未命中」）；`../log.md` §2 | 命令、退出机制、字符串三项均在（本轮 2 次复跑 rc=0，含 `TEST PASS (switches = 12)`）。但「确定性」只有 3/4~4/5 命中率：归档原始日志的首次执行是**超时且零输出**，§2 记录的 PASS 依赖未归档的复跑；本轮无法复现该异常，也无法证明其成因已排除 | 已在 10.2.2 复跑；需 20 次连跑统计 + 超时那次的 QEMU `-d` 日志才能定级 | 空 |
| 3 | `prompt-phase0.md:108` 验收标准 2：`cargo test` 全绿 | 满足 | — | `review/gates/20261128-758a311.log:46`（`18 passed; 0 failed`）；`../log.md` §2.1 | 主机侧 18 条单测全绿，命令为 `cargo test -p murus-hv-core`（`Makefile:44-45`、`ci.yml:36`） | 不适用（门禁已归档） | 空 |
| 4 | `prompt-phase0.md:109` 验收标准 3：`make debug` 可挂 GDB 断点在 `kernel_main` | **满足** | — | `Makefile:48-49`；本轮 EXP6：`qemu-system-aarch64 10.2.2 -s -S` + `gdb-multiarch 12.1` → `Hardware assisted breakpoint 1 at 0x400825f8` / `Breakpoint 1, 0x400825f8 in kernel_main ()` | 本轮实跑通过（`hbreak kernel_main` 命中，段表可读：`.text.boot 0x40080000`、`.vectors 0x40080800`、`.bss …-0x400893a0`，`__stack_top=0x40180000` 不重叠）。限定：本轮用**硬件断点**；软件 `break` 未单独验证；验收文本以 Linux CI 为准，本轮结论仅代表本机 10.2.2 + gdb 12.1 | 已做（本机） | 空 |
| 5 | `prompt-phase0.md:110` 验收标准 4：代码中不存在 `#![allow(unsafe_op_in_unsafe_fn)]` **之类的豁免** | **部分满足** | P2 可跟进 | `crates/hv-core/src/lib.rs:21`（deny 存在）、`lib.rs:25`（`#![allow(clippy::missing_safety_doc)]`）；`crates/hv-core/src/arch/boot.rs:9`（`#[allow(dead_code)]`） | 字面对象不存在：全仓 `allow(` 仅 2 处，均非 `unsafe_op_in_unsafe_fn` 族。但 `lib.rs:25` 关掉的正是「unsafe fn 必须有安全说明」的**机器校验**，而 `doc/requirements.md:56` 把「安全说明」列为 doc-comment 四要素之一（`prompt-phase0.md:91`）→ 属「之类的豁免」的读法有依据。实际影响面小：代码手工写了 19 处 `/// # Safety`（`grep` 计数），15 个 `pub unsafe fn` 全覆盖。判定为可跟进而非必修 | 静态审计（已做） | 空 |
| 6 | `prompt-phase0.md:111` 验收标准 5：README 含架构图 / 构建运行 / 目录结构 / 范围声明 | 满足 | — | `README.md:9-27`（图）、`31-42`（命令表）、`69-86`（目录）、`88-103`（已实现 + 不做清单） | 四要素齐备。注：`README.md:38` 写 `make run` 用「Ctrl-A 后按 x 退出」，与验收标准 1 的「Ctrl-C」文本不一致（已并入第 1 行问题） | 静态审计 | 空 |
| 7 | `prompt-phase0.md:112` 验收标准 6 + `prompt-phase0.md:91` 文档计划 1：doc-comment **四要素**（行为/示例/安全/Panic） | **部分满足** | P1 必修 | `doc/requirements.md:31-57`（模板）、`ci.yml:31-40`、`review/gates/20261128-758a311.log:63-75`（doctest 仅 2 条；`platform_qemu_virt` doctest **0 条**）；`crates/guest-stub/src/main.rs:14-18`（无 `#![deny(missing_docs)]`） | 交付物文件齐，`missing_docs`+doctest 也进了 CI。但**模板本身基本未落地**：公开项约 69 个，含 `# 示例`（doctest）仅 2 处（`partition.rs:46-62`、`stage2.rs:83-100`），`# Panic`/`# Panics` **0 处**，`# 行为` 0 处（`# Safety` 19 处）。`missing_docs` 只强制「有注释」，强制不了四要素 → 项目自述的证据链骨架（`requirements.md:3`）目前是纸面规则 | 静态审计（已做）+ 需人裁决「四要素是否属硬性验收」 | 空 |
| 8 | `prompt-phase0.md:113` 验收标准 7：fp-audit 0 条 FP/SIMD 且退出码 0；串口含 `TEST PASS` | 满足 | — | `review/gates/20261128-758a311.log:77-79`（`共扫描 6 个文件，未发现浮点/SIMD/SVE 指令`）；`tools/fp-audit.sh:131-134`；EXP1 输出末行 `TEST PASS` | 两项均达成，脚本已按要求收敛为 TEXT 段（`.text/.text.boot/.vectors`） | 门禁已归档 + 本机实测 | 空 |
| 9 | `prompt-phase0.md:23` 目标三元组 `aarch64-unknown-none`（**hard-float**）、不设 `-C target-cpu` | 满足 | — | `Makefile:22`、`Makefile:37`、`.cargo/config.toml:13-16`（仅 `relocation-model=static`） | hard-float 变体（非 `-softfloat`），全仓无 `target-cpu`/`target_feature` | 静态审计 | 空 |
| 10 | `prompt-phase0.md:24,95` 工具链锁定 rustc 1.99.1 | 满足 | — | `rust-toolchain.toml:6`（`channel = "1.99.1"`）；本机 `rustc --version` = `1.99.1 (58cf8f9c3 2026-10-13)` | 无静默降级；`ci.yml:20` 亦写 `toolchain: 1.99.1` | 静态审计 + 本机实测 | 空 |
| 11 | `prompt-phase0.md:32` pl011 基址 `0x09000000` + 最小轮询驱动 | **部分满足** | P2 可跟进 | `crates/platform-qemu-virt/src/memory.rs:27`、`src/uart.rs:9-24`；EXP5（`-d guest_errors,unimp`，QEMU 10.2.2）计数 **601 条** `PL011 data written to disabled UART` | 基址、轮询 `UARTFR.TXFF` 均在。但驱动**从不写 `UARTCR`**（`uart.rs` 全文只碰 `UARTDR/UARTFR`），QEMU 复位值 `UARTEN=0`，每一次字节写入都被模型记一次 guest-error（本轮实测 601 次/运行）。数据仍送达（见「疑似问题」第 1 行），故不构成验收失败；但在任何遵守 PL011 规范的宿主/真板上该驱动无输出 | 本机 QEMU 10.2.2 实测（已做）；真板不可判（非目标） | 空 |
| 12 | `prompt-phase0.md:33` RAM 基址 `0x40000000`、镜像置于 RAM 内 | 满足 | — | `crates/platform-qemu-virt/src/memory.rs:10-15`；`linker.ld:17`（`. = 0x40080000`）；EXP6 段表打印 | 0x40080000 ∈ [0x40000000, 0xC0000000)，`__stack_top=0x40180000` 与 `.bss` 末尾 0x400893a0 无重叠（实测段表） | 静态审计 + gdb 段表（已做） | 空 |
| 13 | `prompt-phase0.md:43` 时间片 **1 ms**（`CNTHP` 周期中断驱动轮转） | **部分满足** | P2 可跟进 | `crates/platform-qemu-virt/src/timer.rs:7,25-29`（`TVAL = CNTFRQ/1000`，62.5 MHz→62500 tick）；`crates/hv-core/src/boot.rs:93`（定时器在 guest 加载/首次 ERET 之前 init）；`boot.rs:133-145` | 重装值正确。但实测 **4/4 次**首个时间片 `[switch 1] vm=0 counter=0`，即 VM0 一次自增都没执行就被抢占；机理最可能是首个 1 ms 预算在 ERET 之前已被 EL2 侧串口打印消耗完，中断在 ERET 时已 pending。后果：首个「1 ms 片」实际为 ≈0 ms，且「1 ms」本身**无任何测量证据**（见第 33 行） | 本机实测（已做）；需 `CNTPCT_EL0` 钩子或 `-d int` 时间戳才能定量 | 空 |
| 14 | `prompt-phase0.md:75` 切换次数 **N ≥ 10** | 满足 | — | `crates/hv-core/src/scheduler.rs:9`（`TEST_SWITCHES = 12`）、`scheduler.rs:48-50`；EXP1 打印至 `[switch 12]` | 12 ≥ 10，无降级 | 静态审计 + 实测 | 空 |
| 15 | `prompt-phase0.md:75` semihosting `SYS_EXIT` 退出 | 满足 | — | `crates/platform-qemu-virt/src/lib.rs:99-113`（`mov x0,#0x18` + ADP 块 `[0x20026, status]` + `hlt #0xf000`）；EXP1 rc=0；EXP2b 证明未开 `-semihosting-config` 时只 halt | 操作号 0x18 + ADP `0x20026` 是 Arm 半主机的 ReportException 形式，QEMU 10.2.2 以 guest 退出码结束进程（rc=0）。结论仅对本机 QEMU 有效 | 本机实测（已做） | 空 |
| 16 | `prompt-phase0.md:75,113` 退出前串口输出 `TEST PASS` | 满足 | — | `crates/hv-core/src/boot.rs:246-249`；EXP1/EXP2b 末行 `[Murus] TEST PASS (switches = 12)` | 字符串存在且被 CI grep（`ci.yml:59`）。副作用见第 1 行：`make run` 也会打印它 | 实测 | 空 |
| 17 | `prompt-phase0.md:30` EL2 启动要求 2：入口自检 `CurrentEL`，**非 EL2 则打印错误并停机**（文本明写「这是明确的健壮性要求」） | **不满足** | P1 必修 | `crates/hv-core/src/arch/boot.rs:19-24`（分支先于 `msr spsel`/`ldr x0,=__stack_top; mov sp,x0`，即 `boot.rs:27-29`）、`boot.rs:43-46`（`not_el2: mov x0,x1; bl murus_early_abort`）；`crates/platform-qemu-virt/src/main.rs:38-45`；EXP3b（`-M virt,gic-version=3`，无 `virtualization=on`，`-d int`，QEMU 10.2.2）：`Data Abort ... FAR 0xffffffffffffffe0, ELR 0x4008124c → to EL1 PC 0x200`，随后 `Undefined Instruction @0x200` 无限循环；EXP3 同配置**串口零输出** | 自检**判定**正确（确实分叉到 `not_el2`），但**错误路径自身崩溃**：`bl` 以 SP=复位值 0 做入栈（FAR=0xffffffffffffffe0=SP−32），此时 `VBAR_EL2`/栈/SPSel 均未初始化，异常落到未定义向量 → 需求要求的「打印错误 + 停机」退化为「静默崩溃 + 死循环」，`murus_early_abort` 的字符串从未到达 UART。同时推翻 `NOTES.md:32` 的记录「非 EL2 分支已验证」 | 本机故障注入（已做，2 组） | 空 |
| 18 | `prompt-phase0.md:40` stage-2 内存属性 **RAM 用 Normal WB**（经 `MAIR_EL2`） | **无法判定** | P1 必修（条件性） | `crates/hv-core/src/arch/sysregs.rs:79-80`（`VTCR_EL2_INIT = 32\|1<<6\|1<<8\|1<<10\|3<<12\|0<<14\|0<<16 = 0x3560`，**bit32 DS = 0**）、`sysregs.rs:84-89`（attr0=0xFF WB，attr1=0x00）；`stage2.rs:21`（「MemAttr：4-bit 索引，指向 MAIR_EL2」）、`stage2.rs:163-164`；`partition.rs:73`；`boot.rs:72,79`（两分区 `memattr: 0`） | 判定卡在一条 ARM 架构语义：**`VTCR_EL2.DS=0` 时 stage-2 描述符 `MemAttr[5:2]` 是直接编码（0b0000 非「MAIR 索引 0 = WB」），只有 `DS=1` 时才作 MAIR_EL2 索引**。若该条文成立，则当前 RAM 分区实际为 Device 类属性、`MAIR_EL2` 为死配置，与需求相反；`stage2.rs:21`/`partition.rs:73` 的无条件断言也失实。本轮以 `VTCR_EL2=0x3560`（`NOTES.md:51` 亦记为该值）核实 DS=0，但**未取得 Arm 官方 ARM ARM 条文**（外网检索到的均为二手/博客，不作定级依据），且 QEMU 不建模缓存，运行侧无法区分 → 依规则写「无法判定」 | 需 ARM ARM（DDI 0487）VTCR_EL2.DS 与「Memory region attributes for stage 2 translations」条文；或真板 unaligned-access/Device 语义差分实验 | 空 |
| 19 | `prompt-phase0.md:40` stage-2 内存属性 **MMIO 用 Device-nGnRnE** | **部分满足** | P2 可跟进 | `sysregs.rs:86-89`（attr1=Device 已写入 `MAIR_EL2`）；`boot.rs:67-80`（全部 `memattr: 0`）；`stage2.rs:101-146`（只映射分区，无任何 MMIO 区间） | `MAIR_EL2` 两个索引都配了，但 Device 索引 **从未被使用**：无 memattr=1 的分区，stage-2 中也没有任何 MMIO 映射（guest MMIO 直通在 `NOTES.md:59` 列为 Phase 1，但未写进 `README.md:101-103` 的「明确不做」清单）→ 该半句需求在 Phase 0 无实现、也无范围声明 | 静态审计 | 空 |
| 20 | `prompt-phase0.md:42` GICv3 物理侧要求补 **EOImode 配置** | **不满足** | P2 可跟进 | `crates/platform-qemu-virt/src/gic.rs:35-78`（写了 `ICC_SRE_EL2/PMR/IGRPEN1/GICD_CTLR/GICR_WAKER/IGROUPR0/IPRIORITYR6/ISENABLER0`，**无任何 `ICC_CTLR`/EOImode 写入**）；`ack/eoi` 见 `gic.rs:84-100` | 需求把 EOImode 列入寄存器清单，代码既不配置也不说明为何不配（`NOTES.md:34-49` 的六点要点里也没有）。默认 EOImode=0 在本用法下可用，所以是**文档/需求落地缺口**而非功能故障；不得按「能跑」判为满足 | 静态审计；如需定级需加 `ICC_CTLR_EL1` 读回验证 | 空 |
| 21 | `prompt-phase0.md:41` TLB 失效：stage-2 修改后 `TLBI VMALLS12E1` + `DSB ISH` + `ISB` | 满足 | — | `crates/hv-core/src/arch/sysregs.rs:117-129`（`msr vttbr; isb; tlbi vmalls12e1is; dsb ish; isb`） | 四项齐备（指令用 `…is` 内共享域变体，符合 ISH 语义）；顺序/重入问题属并发层，本轮不评 | 静态审计 | 空 |
| 22 | `prompt-phase0.md:38` `VTTBR_EL2`：BADDR 对齐要求 + VMID 分配策略 | 满足 | — | `sysregs.rs:118`（`& 0x0000_FFFF_FFFF_FFFE` + `vmid<<48`）；`vm.rs`（VMID 1/2）；`boot.rs:33-37`（`#[repr(align(4096))] Stage2Table`） | 两张根表实测 4KB 对齐（0x40085000/0x40087000），VMID 非零且策略有文档 | 静态审计 + ELF/gdb | 空 |
| 23 | `prompt-phase0.md:44-48` 上下文保存/恢复寄存器清单 | 满足 | — | `arch/context.rs:19-40`（save）、`49-71`（restore）、`arch/vectors.rs:22-48`（GPR x0–x30）、`vm.rs:55`、`aou-assumptions.md:73-79`（AOU-007 FP 不保存） | 清单逐项可见：SP_EL0/1、ELR/SPSR_EL1、SCTLR/TCR/TTBR0/1/MAIR/VBAR/CPACR/MDSCR_EL1、TPIDR_EL0/EL1/TPIDRRO_EL0、CNTV_CTL/CVAL/TVAL_EL0、CNTKCTL_EL1 全覆盖；FP 不保存的前提在代码与 AoU 双向可见 | 静态审计 | 空 |
| 24 | `prompt-phase0.md:53` 两个 bare-metal EL1 guest、独立分区、各自计数器、guest 不访问串口 | 满足 | — | `crates/guest-stub/src/main.rs:22-39`；`boot.rs:96-100,106-120`；EXP1 中 `[switch N] vm=… counter=` 递增 | stub 只 `hvc #1` + 自增分区内计数器，无任何 MMIO 写；两份拷贝分别落 0x50000000/0x60000000 | 静态审计 + 实测 | 空 |
| 25 | `prompt-phase0.md:54` 共享内存 IPC 桩（环形缓冲 + 读写索引常量布局，不实现协议） | 满足 | — | `ipc.rs:7-15`；`ipc.rs:22-34`（两条布局单测）；`partition.rs:11` | 常量布局落位、无协议实现，无越界 | 单测（gates `:46` 18 passed 含 `ipc::tests`） | 空 |
| 26 | `prompt-phase0.md:55` 每次切换在串口打印「当前 VM 编号 + 该 VM 计数器值」 | 满足 | — | `boot.rs:229-239`；EXP1 12 行 `[switch N] vm=X counter=Y` | 格式与需求一致（序号、VM 号、计数器值） | 实测 | 空 |
| 27 | `prompt-phase0.md:52` `ERET` 进入 guest + `hvc` 主动陷入，**1–2 个 hypercall 桩** | 满足 | — | `context.rs:73-101`；`boot.rs:180-204`（`hvc #0` YIELD、`hvc #1` LOG，其余停机） | 恰好 2 个桩，未越界扩展（无 vGIC/PSCI 转发实现） | 静态审计 | 空 |
| 28 | `prompt-phase0.md:72` 主机侧单测须覆盖「**内存分区布局校验**」；`aou-assumptions.md:53-59`（AOU-005） | **不满足** | P1 必修 | `partition.rs:104-141`（只有对齐/偏移常量测试）；`platform.rs:13-15` 与 `platform-qemu-virt/src/memory.rs:36-37`：`ram_base/ram_size` **只被赋值、全仓无任何读取点** | 需求要的布局校验（分区落在 RAM 内、VM0/VM1 不重叠、不与镜像 `0x40080000` 重叠）既无实现也无测试；AOU-005 的断言完全靠人肉排布链接脚本与常量，无机器支撑。platform crate 单测/doctest 为 0（gates `:69-73`） | 静态审计（已做）；需新增布局断言测试才能闭环 | 空 |
| 29 | `prompt-phase0.md:76` CI 断言须含「**两个 VM 计数器均增长**」 | **不满足** | P1 必修 | `.github/workflows/ci.yml:51-59`（只有 `grep -q "vm=0 counter="` / `"vm=1 counter="`） | CI 断言的是「行**出现过**」，不是「值增长」。当前实现下若某 VM 计数器恒为 0（例如第 13 行的首片现象扩展到全部片），CI 仍判绿 → 门禁弱于需求文本 | 静态审计（已做） | 空 |
| 30 | `prompt-phase0.md:73-76` CI 确定性退出（`timeout 30s make test-run` 的结果必须可判失败） | **部分满足** | P1 必修 | `ci.yml:48-49`（`timeout 30s make test-run 2>&1 \| tee /tmp/test-run.log`）；GitHub Actions 默认 shell 为 `bash -e {0}`，**无 `pipefail`**；反例：gates 日志 G5 exit=124 | 无 pipefail 时管道退出码取 `tee` 的 0：QEMU 挂死被 timeout 杀（124）或 guest 以非 0 退出码结束时，该步骤仍「成功」。兜底只剩下一步 grep；若挂死前已打印全部行，CI 无法区分「正常退出」与「超时被杀」→ 需求设计的「确定性」在 CI 中未真正生效 | 静态审计 + 门禁原始 rc 证据（`gates/*.rc`：`G5-test-run\|124`） | 空 |
| 31 | `prompt-phase0.md:77` fp-audit：收敛为只扫可执行段，**保留「全 ELF 扫描」作为补充** | **部分满足** | P2 可跟进 | `tools/fp-audit.sh:131-134`（按 TEXT 段选择）、`fp-audit.sh:27-42`（选项只有 `-v/-h`） | 前半已做；后半「保留全 ELF 扫描作为补充」**没有实现入口**（无 `--all`/`--sections` 选项，也无第二条 CI 步骤）→ 该半句需求无实现 | 静态审计 | 空 |
| 32 | `prompt-phase0.md:15` 既定决策 3：**panic handler = 记录状态 + 进入安全态（`wfi` 死循环）**；`aou-assumptions.md:93-99`（AOU-009） | **不满足** | P1 必修 | `main.rs:56-70`（panic：打印后 `loop { core::hint::spin_loop(); }`）、`main.rs:42-44`；`guest-stub/src/main.rs:43-48`；全仓 `grep -i wfi` 在 `crates/` 命中 **0**（归档时复测：0） | 需求点名 `wfi`，代码用 `yield` 忙等，属**静默降级**。更关键的是 AoU-009 把「wfi 死循环」当作对环境的安全承诺写入证据链，文档断言与代码不符。记录状态部分（打印 PANIC + 文件:行）满足 | 静态审计（已做） | 空 |
| 33 | `prompt-phase0.md:116` 非目标段落内嵌的正向要求：**留下手工 `CNTPCT_EL0` exit/注入延迟测量钩子，输出指示性数字** | **不满足** | P2 可跟进 | 全仓 `grep -i cntpct` 命中 **0**（归档时复测：0）；`boot.rs:229-249` 无任何时间戳输出；`timer.rs` 只读 `CNTFRQ_EL0` | 该条以「不做基准套件」开头、但明确要求留下测量钩子与指示性数字。当前既无钩子也无任何延迟数字，连带使第 13 行的「1 ms」无法用数据证明。属「文档有要求、代码无实现」缺口 | 静态审计（已做） | 空 |
| 34 | `prompt-phase0.md:124-129` 完成后交付物 5 项 | 满足 | — | `README.md`、`doc/requirements.md`、`doc/aou-assumptions.md`、`NOTES.md`（四节齐全）、`rust-toolchain.toml` | 5 项齐备且内容对应 | 静态审计 | 空 |
| 35 | `prompt-phase0.md:93` 文档计划 2：AoU 每条**预留证据 ID 字段** | 满足 | — | `aou-assumptions.md:15,29,39,49,59,69,79,89,99`（`EVID-EL2-ENTRY` 等九条），均标「Phase 1 回填」 | 要求即「预留占位」，占位在，ID 格式与规则一致。注：AOU-001 与 AOU-005 的「为什么成立」引用了本轮被推翻/无支撑的记录（见第 17、28 行），需随修复更新 | 静态审计 | 空 |
| 36 | `prompt-phase0.md:116` 非目标清单 + ADR-008 不做清单 → **越界实现扫描** | 满足（无越界） | — | 关键词扫描（virtio/smmu/iommu/vgic/ich_/gicv4/psci/smp/linux/声明式配置/追踪矩阵）在 `crates/**/*.rs` 仅 4 处命中：`platform-qemu-virt/build.rs:34,56,58`（Cargo.toml 路径）与 `hv-core/src/vm.rs:55`（说明 ICH_* 属 Phase 1） | 「明确不做」清单逐项无实现：vGIC/vTimer 只在 `NOTES.md` 声明为 Phase 1、代码未抢跑；alloc/动态配置/追踪矩阵工具均未实现。故无「越界即不满足需求」情形 | 静态审计 | 空 |
| 37 | `../log.md` §2.1 记入的前置门结论：「700+ 条 `PL011 data written to disabled UART` 说明**使能前已有写入被主机丢弃**」 | **FP 疑似误报**（判定不成立） | P2 可跟进 | 本轮 EXP5（QEMU 10.2.2，`-d guest_errors,unimp`）：告警 **601 条**，但同一次运行的串口输出**完整**（stderr 丢弃后 stdout 仍为 18 行含 banner 与 `TEST PASS`，rc=0）；EXP1/EXP2b 未加 `-d` 时亦首行即 banner | 在 10.2.2 上该告警不伴随丢弃，「输出被主机丢弃」的因果推断未被复现；G5 首次「超时零输出」因此**不能**归因于此。按规则（白名单为空）不自行豁免，仅标 **FP 疑似误报**并附实测理由，待人工裁决后才能入白名单 | 本机实测（已做，QEMU 10.2.2）；11.1.3 结论需开发机自行验证 | 空（§4 空表，不可豁免） |
| 38 | `prompt-phase0.md:16` unsafe 圈禁于 arch/platform 模块；`ci.yml` 交叉编译强制 `missing_docs` | 满足 | — | `hv-core/src/lib.rs:21,34-38`、`platform/lib.rs:14-15`、`main.rs:10-11`；`ci.yml:29-32` | 「unsafe 代码全部位于明确标注的模块」达成；`boot.rs` 属标注的「unsafe 圈禁区」 | 静态审计 | 空 |

> 说明：第 4/11/13/20/22/36 等行中涉及并发时序、页表修改重入、SMP 隐式假设的评判属另两个 agent 的范围，本轮未评。

---

## 双向追踪缺口

**A. 文档有需求、代码无实现**

| 需求条目 | 缺口 | 上表行号 |
| --- | --- | --- |
| `prompt-phase0.md:15`（wfi 安全态） | 全仓 0 处 `wfi`，用 `spin_loop` 忙等 | 32 |
| `prompt-phase0.md:116`（手工 `CNTPCT_EL0` 钩子 + 指示性数字） | 0 处 `cntpct`，无任何延迟数字 | 33 |
| `prompt-phase0.md:42`（EOImode 配置） | 无 `ICC_CTLR` 写入、无「不配」说明 | 20 |
| `prompt-phase0.md:40`（MMIO Device 属性用于 stage-2） | Device 索引从未被任何分区使用；stage-2 无 MMIO 映射 | 19 |
| `prompt-phase0.md:72`（内存分区布局校验单测） | `ram_base/ram_size` 无读取点，无重叠/包含校验 | 28 |
| `prompt-phase0.md:76`（CI 断言计数器增长） | 只断言出现 | 29 |
| `prompt-phase0.md:77`（保留全 ELF 扫描作为补充） | 脚本无该入口 | 31 |
| `prompt-phase0.md:91` + `requirements.md:31-57`（doc-comment 四要素） | 示例 2/≈69、Panic 0、行为段 0 | 7 |
| `prompt-phase0.md:30`（非 EL2 打印错误并停机） | 路径存在但运行时崩溃，无输出 | 17 |
| `aou-assumptions.md:53-59`（AOU-005 布局断言） | 无代码/测试支撑 | 28 |

**B. 代码有行为、文档无需求**

| 代码行为 | 位置 | 文档侧状态 |
| --- | --- | --- |
| 非预期 sync trap 打印 `EC/esr/elr/far/hpfar` 后 `exit(2)`；未知 hypercall `exit(1)` | `boot.rs:164-178`、`boot.rs:197-203` | `prompt-phase0.md` 未要求也未记录 fault 诊断输出与 1/2 退出码语义 |
| 每次 trap 把 EL2 栈重置到 `__stack_top` | `arch/vectors.rs:44-46` | 仅 `NOTES.md:61` 提到；`doc/` 三判据文件无对应需求条目 |
| guest 栈指针取「分区基址 + 0x8000」，与 IPC 区、计数器同处一个 2MB block | `boot.rs:17`、`boot.rs:106-120` | 需求未定义 guest 栈区域；`ipc.rs:30-34` 未校验栈与 IPC/代码区不重叠 |
| `MAIR_ATTR_DEVICE_NGNRN` 常量名与注释语义不一致 | `arch/sysregs.rs:85-89` | 无需求/文档记录该索引的语义选择（与第 18 行 DS 问题同源） |
| 半主机 ADP 魔数 `0x20026` + 操作号 `0x18` | `platform-qemu-virt/src/lib.rs:105-107` | `AOU-008` 只泛称 `SYS_EXIT`，未记录编号与块格式 |

---

## 无法判定项（须列明缺什么证据）

| # | 条目 | 缺失的证据 | 获取方式 | 责任方 |
| --- | --- | --- | --- | --- |
| 1 | ADR-005：unsafe 密度门禁 | 本机无 `cargo-geiger` | 安装并跑 CI；本轮相应条目只写无法判定 | 开发机 |
| 2 | 许可证合规（SPDX/REUSE/cargo-deny，ADR-011） | 本机无 `cargo-deny`，仓库无 `deny.toml`/`REUSE.toml`/`.reuse/` | 开发机侧补工具与配置后重跑 | 开发机 |
| 3 | 第 18 行：`VTCR_EL2.DS=0` 时 stage-2 `MemAttr[5:2]` 是「直接编码」还是「MAIR_EL2 索引」 | Arm ARM（DDI 0487）条文原文；本轮外网所得均为二手材料 | 取 ARM ARM 原文；或真板 Device 语义差分实验 | 人工（L3 判据） |
| 4 | 第 2 行：`make test-run` 首次「超时 + 零输出」的成因 | 复现样本（本机 4 次复跑均 rc=0） | 连跑 20 次统计 + 失败时保留 `-d` 日志与 stderr | 开发机（跨 11.1.3） |
| 5 | 第 37 行的 FP 判定在 QEMU **11.1.3** 上是否同样成立 | 开发机 11.1.3 的 `-d guest_errors` 对照运行 | 两台结论不可互认，须开发机自行复验 | 开发机 |
| 6 | 验收标准 3 在 macOS/无 gdb-multiarch 环境的达成方式 | 需求文本要求「以 Linux CI 为准」，本机已判 | 不适用 | — |

---

## 疑似问题（不得写成已确认缺陷）

| # | 现象 | 为何只是疑似 | 证实所需手段 | 若不证实的影响 |
| --- | --- | --- | --- | --- |
| 1 | 首个时间片恒为 0（`[switch 1] vm=0 counter=0`，4/4 次） | 机理（EL2 侧打印吃掉首个 1 ms 预算、ERET 时 IRQ 已 pending）为推断，未直接观测 `CNTHP_CTL`/IRQ pending | 加 `CNTPCT_EL0` 钩子打印每次进/出 guest 的 tick，或 `-d int` 记录首次异常时刻 | 「1 ms 轮转」的第一片实为 0 ms；若与调度公平性相关，属并发层问题 |
| 2 | `make run` 打印 `TEST PASS` 但并未按需求以 semihosting 退出 | 「假阳性」的后果判定依赖人怎么读这条输出；CI 不使用 `make run` | 人工确认 `make run` 的期望终态（长跑 vs 12 次停） | 人工调试时误判「已通过」；掩盖第 1 行的退出路径缺陷 |
| 3 | stage-2 构建器对「跨 1GB 槽 / >512 个 L2 项」的分区静默产生错误映射 | 现有分区（256 MB）不触发；`stage2.rs:127-143` 只用 `base>>30` 一个 L1 槽、L2 索引无上限校验 | 需一条越界单测（`size=2GB` 或跨 1GB 分区） | Phase 1 引入更大分区或 MMIO 直通时静默错映 |
| 4 | `murus_early_abort` 的错误文本用 `\r\n`，其余路径用 `\n` | 无功能影响，仅在真实终端下可见差异 | 终端实测 | 无 |

---

## 移交项

| 去向 | 内容 | 已登记 |
| --- | --- | --- |
| `../log.md` §3 | 本轮 9 条 P1 摘要行：①`make run` 无终止路径且假阳性 `TEST PASS`；②test-run 确定性有反例；③doc-comment 四要素未落地；④非 EL2 自检错误路径崩溃、`NOTES.md:32` 被推翻；⑤`VTCR_EL2.DS` 语义未证；⑥AOU-005 布局断言无代码支撑；⑦CI 未断言计数器增长；⑧CI `timeout … \| tee` 无 pipefail；⑨panic 用 `spin_loop` 而非 `wfi`，AoU-009 断言失实 | ☐ |
| `../log.md` §5 | 本轮统计行（38 条判定：满足 21 / 部分满足 8 / 不满足 7 / 无法判定 1 / FP 1；P0=0、P1=9、P2=8） | ☐ |
| `../rules.md` §4 | 待人工确认后可入库的候选规则：**「QEMU `-d guest_errors` 出现 `PL011 data written to disabled UART` ≠ 数据被丢弃」**。agent 未自行入库 | ☐ |
| `murus/doc/aou-assumptions.md`（本工作区不改） | 待写入：①AOU-009 需按「代码实为忙等而非 wfi」修正或标注失效；②AOU-005 追加「当前无机器校验」限制说明；③AOU-001 的「非 EL2 分支已验证」证据改为「错误路径存在缺陷」；④新增 stage-2 属性 AoU：`VTCR_EL2.DS=0` 下的 MemAttr 解释未经 ARM ARM 证实 | ☐ |
| 开发机侧修复清单 | ①`run` 与 `test-run` 的退出阈值/停机路径分离；②修非 EL2 错误路径的初始化顺序或改用无栈输出；③按 ARM ARM 条文定稿 stage-2 属性来源并同步 `MAIR_ATTR_DEVICE_NGNRN` 命名；④`ci.yml` 补 pipefail、补「计数器增长」断言；⑤实现 `CNTPCT_EL0` 指示性数字钩子；⑥补内存分区布局校验单测；⑦补 doc-comment 示例/Panic 段，guest-stub 加 `#![deny(missing_docs)]`；⑧panic 安全态改为 `wfi`；⑨UART 驱动显式使能（`UARTCR`）；⑩补 EOImode 配置或写明不需配置的理由；⑪更正 `NOTES.md:32` | ☐ |
| FMEA 候选（Phase 1 末） | 疑似问题表第 1 行（首片 0 ms）、第 3 行（页表构建器索引回绕） | ☐ |
| 升级人工（L3 变更） | 第 18 行需 ARM ARM 条文；第 7 行需裁决「doc-comment 四要素是否属硬性验收」；第 37 行 FP 需人工确认 | ☐ |

---

## 本轮对检查规则本身的反馈

| 误报模式 | 根因（模板表述 / 基线引用错误 / 触发条件过宽） | 建议改动 |
| --- | --- | --- |
| 把「`should_exit()` 阈值 = 确定性退出的实现」直接判为满足验收标准 1 | 模板按「验收条款 ↔ 代码位置」一对一映射，未要求**按命令逐条实跑** | 检查动作 1 增列：「每条验收条款 × 每个 Makefile 目标」的笛卡尔积实测矩阵，缺一次实测即降级为「无法判定」 |
| 非目标段落里的**正向要求**被整段放行 | `prompt-phase0.md:116` 一句同时写「不做基准套件」与「留下手工 `CNTPCT_EL0` 钩子」；模板第 3 项只说「扫描非目标清单报告越界」 | 规则明确：非目标条目内含「留下/保留/输出…」子句者属**必须实现**项，须单独成行判定 |
| 「门禁已判定的问题不要重复报告」与「门禁结果 ≠ 需求文本」冲突 | `ci.yml` 缺 pipefail 既是门禁事实又是需求缺口，按现表述极易当「已入账」漏报 | 加判定口径：「门禁**结果**已入账」不覆盖「门禁**定义**与需求文本不一致」，后者属需求层仍须报 |
| 「严重度」与「无法判定」耦合不清 | 模板没规定结论=无法判定时严重度填什么 | 增加取值「P1 条件性（判据到位即升/降 P2）」，或规定该类行的严重度只表达**若不成立时的后果等级** |
| 架构语义类缺陷无法在仓库内闭环 | 规则未给「外部规范可否作为定级依据」的口径 | 明确：非官方镜像/博客不得作为定级依据，只能写「无法判定 + 需 DDI 0487 条文编号」 |
| 由「QEMU 告警文本」推断「输出被丢弃」 | 规则只禁「看起来符合」这类措辞，未禁「由告警推断行为后果」 | 加禁令：**日志/告警文本本身不构成因果证据**，凡以运行时日志作结论，必须同次运行给出 stdout/rc 配对 |
| 「量化要求逐项核对，报告任何静默降级」缺少「降级」定义 | `spin_loop` vs `wfi`、首片 0ms、断言「出现」vs「增长」三档严重度差别很大却同档描述 | 给三档：文本被替换为功能等价物（P2）/文本点名机制未实现（P1）/验收条款实测不成立（P0/P1） |

**本轮统计口径**：判定条目 38 条（满足 21、部分满足 8、不满足 7、无法判定 1、FP 疑似误报 1）；严重度 P0=0、P1=9、P2=8、FP=1，另有 6 条列入「无法判定项」表。

---

## 归档时交叉核对（由主会话追加，不改动上方 reviewer 原文）

1. 第 32/33 行的零命中取证由主会话独立复测：`grep -rin --include=*.rs wfi|cntpct crates/` = **0/0** ✓ 与 reviewer 一致。
2. 第 18 行引用的 `VTCR_EL2_INIT = 0x3560`：主会话按 `sysregs.rs:59-76` 各常量复算 = **0x3560** ✓ 一致（`NOTES.md:51` 亦记为该值）。
3. **与一致性/并发层的冲突**：并发层（`20261128-milestone-regression-concurrency.md` 表 #2）称同一常量的字段偏移「按 ARM 布局解码 SL0=0b11」；主会话复算 `0x3560` 按 ARM 布局解码为 `T0SZ=32, IRGN0=0b01, ORGN0=0b01, SH0=0b01, TG0=0b11, SL0=0b00, PS=0b000`，与并发层的逐字段结论不一致。**三方共同点**：字段整体错开一档、实际生效值与 `sysregs.rs:60-65`/`stage2.rs:5-7`/`NOTES.md:51` 三处文档声明不符。定级须由人工持 DDI 0487 条文裁决（记入 `../log.md` §3 的冲突行）。
4. 第 37 行的 FP 判定针对的是主会话上一轮写入 §2.1 的推断，该推断已被实测否证；§2.1 原文保留不改（追加式），由 §3 新增覆盖行处理。

---

## 更正 1（2026-11-28 03:50，主会话追加；推翻上方「交叉核对」第 3 条）

上方第 3 条所称「三方结论冲突」**不成立，错在主会话自己**。回归/并发层 reviewer 的解码是对的，主会话先前那套「T0SZ[5:0] / IRGN0[7:6] / ORGN0[9:8] / SH0[11:10] / TG0[13:12] / SL0[15:14] / PS[23:21]」是 **TCR_EL1 的布局**，被错误类推到 VTCR_EL2。

本机独立取证（原文提取件 `../.firecrawl/rc/vtcr_el2_fields.txt`、`vtcr_el2_more.txt`；源 PDF `/home/nikos/Home/Documents/ARM/DDI0487_M_a_a_a-profile_architecture_reference_manual.pdf`，**版本 M.a.a**）：

| 字段 | 官方位段 | PDF 页 |
| --- | --- | --- |
| T0SZ | bits [5:0] | D24-9977 / D24-9997 |
| SL0 | bits [7:6] | D24-9976 / D24-9995 |
| IRGN0 | bits [9:8] | D24-9995 |
| ORGN0 | bits [11:10] | D24-9995 |
| SH0 | bits [13:12] | D24-9995 |
| TG0 | bits [15:14] | D24-9994 |
| PS | bits [18:16] | D24-9993 |
| VS | bit [19] | D24-9993 |
| DS | bit [32] | D24-9988 |

按此布局重新解码 `VTCR_EL2_INIT = 0x3560`（`murus/crates/hv-core/src/arch/sysregs.rs:59-79`）：T0SZ=32、SL0=0b01、IRGN0=0b01（Normal WB）、ORGN0=0b01（Normal WB）、SH0=0b11（Inner Shareable）、TG0=0b00（4KB）、PS=0b000（4GB IPA）、DS=0、VS=0。**逐字段均为合法编码且与 `sysregs.rs:60-65`、`NOTES.md:51` 的声明一致 → 该常量无缺陷，本行不是问题**。

附带核销：`VTTBR_EL2.VMID` 官方为 bits [63:48]（D24-10000），`VTCR_EL2.VS=0` 时仅 [7:0] 有效、[15:8] RES0 → `sysregs.rs:118` 的 `vmid<<48` 与 VMID=1/2 正确，先前流传的「VS 使 VMID 落 0」的说法作废。

## 更正 2（同时刻，主会话）：第 18 行的「无法判定」现在可判定，且应改判为不满足

第 18 行卡住的前提是「未取得 Arm 官方 ARM ARM 条文」——**该前提为假**：本机持有 DDI 0487 M.a.a 全文 PDF（路径见上）。按官方条文复核：

1. **Table D8-96「Stage 2 MemAttr[3:0] encoding」（PDF 页 D8-7687）取值 `0000` = Device-nGnRnE**，即 `VTCR_EL2.DS=0` 时 MemAttr[3:0] 是**直接编码**，不是 MAIR_EL2 索引（`desc |= (memattr & 0xF) << 2`，`stage2.rs:163-164` 的注释「4-bit MAIR 索引」失实）。
2. `VTCR_EL2_INIT` 的 bit[32] DS = 0（见上表），`crates/hv-core/src/boot.rs:72,79` 两个 RAM 分区均 `memattr: 0` → **stage-2 下 RAM 实际为 Device-nGnRnE**，`MAIR_EL2.attr0 = 0xFF`（`sysregs.rs:84-89`）为死配置。
3. 与 `prompt-phase0.md:40`「RAM 用 Normal WB」的意图**相反** → 该行结论应由「无法判定」改判 **不满足**；同时 `murus/doc/prompt-phase0.md:40` 自身用「MAIR 索引」口径描述 stage-2 属性，与官方 D8.6 冲突，属判据缺陷（另见并发层 CAL-03）。
4. 本机不可观测原因成立：QEMU 10.2.2 不建模缓存，`make test-run` rc=0 与该缺陷无关，不得据「能跑」判满足。

**定级须人工确认**（建议 P1，理由：真板上影响性能与原子/非对齐访问语义，但不破坏隔离边界；若与并发层 RC-05 的 XN 静默失效叠加，隔离面实际只剩 S2AP）。此更正只作交叉核对，不替代 reviewer 原始判定，入库与否由人裁决。

## 更正 3（2026-11-28 11:34，主会话）：本报告第 7 行的定级由 D-4 裁决拆分为三档

本报告第 7 行（doc-comment 四要素未落地）原先挂「待人工裁决是否属硬性验收」，现裁决完毕：

1. **属于硬性验收**——`murus/doc/prompt-phase0.md:106` 的章节标题就是「验收标准（硬性）」，第 6 条（`:112`）明文要求「CI 中 `missing_docs` lint 与 doctest 强制通过」；`:91` 那条位于「本阶段必须建立（稳定层）」之下而非「刻意推迟」之下。原报告把它当作「可能只是文档计划」是读取层级不够（主会话在 handoff §2 的 D-4 行也犯了同样的误读，已就地更正）。
2. **但四要素不等价**：实测 `# 示例` = 2 块（`partition.rs:48,62`、`stage2.rs:85,100`）、`# Panic`／`# Panics` = **0** 处、`unsafe` 项 17 个中 15 个带 `# Safety`（缺 `boot.rs:45`、`boot.rs:225` 两个私有项）。故拆为：示例覆盖面 **P2**（随 Phase 1 升级，触发条件已写进 handoff §1.5）／Panic 段 **P1**／`unsafe` 调用契约 **P1**。
3. **顺带一条判据缺陷**（本报告未报，主会话补）：`requirements.md:31-57` 模板把安全段写成中文「# 安全性」，而 rustdoc 与 `clippy::missing_safety_doc` 只识别英文 `# Safety`（代码实际用的正是英文，19 处）。照模板写会让门禁漏检 → 属 `rules.md` §3 第 5 类「文档与判据不一致」，建议模板改英文段名。
4. 本报告结论表行数与原始定级不改（追加式）；`murus/` 仍只读。
