# 第三轮施工顺序（`murus/` develop @ 2214a47 修复核实后）

> 生成时间：2026-11-30 10:20（主会话，`date` 实测；同批登记于 [log.md](log.md) §3 与 §6 第 8 条）。
>
> 来源：[findings/20261130-round3-develop-verification.md](findings/20261130-round3-develop-verification.md) 的未闭合判定（步 5 A3 的三条缺口、步 6 C2）与 §4 新发现 N-6～N-11，**未新增任何未经取证的判断**；每条给「落点＋依据指针＋闭合判据」。
>
> **本轮判据写法有一处变化**（findings §7 CAL-07）：闭合判据一律写成**反向注入形式**——不写「存在一处检查」，而写「**把另一侧改掉时必有一处失败，且不改时全绿**」。第二轮的 C2 正是因为判据只验「存在一个断言」才被写成同文件自等、改 `-m 1G` 也不会红。
>
> 交付方式不变：本工作区对 `murus/` 全程只读（本轮实测 `git status --porcelain -uall` 与 `git diff HEAD` 均 **0 行**），所有条目由开发机侧执行。

## 0. 交付物配对

| 项 | 值 |
| --- | --- |
| 被审仓库 / commit | 工作区 `murus/`，**develop @ 2214a47**（第二轮基线 1ce91da，首轮 758a311） |
| 判据基线 | `murus/doc/`（同 commit）：本轮 `prompt-phase0.md:42` 已重写、`aou-assumptions.md` 新增 AOU-012，两者均已复核与 DDI 0487 一致 |
| 工具版本 | rustc／cargo 1.99.1、QEMU **10.2.2**（开发机 CI 为 11.1.3 ⇒ 集成类结论不可两台互认）、cargo-deny 0.22.2、cargo-geiger 0.14.0、REUSE 6.3.0、gdb-multiarch（注入用） |
| 第三轮门禁 | [gates/20261130-2214a47.log](gates/20261130-2214a47.log)（**首次全绿**：G1–G5、G7a／G7b、G9a、G9b 全 rc=0）＋ 注入产物 `evidence/r3_inj_*` ＋ CI 断言抽取件 `evidence/r3_ci_assert_*.sh` |
| ARM 条文指针 | [evidence/ARM-SPEC-POINTERS.md](evidence/ARM-SPEC-POINTERS.md) S-13（`ESR_EL2.EC` 取值表，PDF p13583）、S-14（`DFSC` 翻译故障级别表，PDF p8561）；第二轮 S-11／S-12；首轮 S-2（Table D8-96，p7687） |
| 待人工批准 | ① F4 的 unsafe 密度分母口径（ADR-005）；② findings §7 CAL-06 建议入库的「汇总＝明细」机判校验（`method/check_review_artifacts.py`，agent 不自行改 `method/`）；③ CAL-02／CAL-07 建议并入策略快照 §8 的「反向注入式判据」写法 |

## 1. 排序原则（为什么必须串行）

1. **先让门禁能看见致命事件**：N-6 不修，后面每一步的「CI 绿」都可能是假的——VM 被终止仍打印 `TEST PASS` 且半主机 `exit(0)`。这是判定基础设施，优先级高于任何功能项。
2. **再修修复本身引入的跨 VM 时序耦合**：N-7 是 A3 新路径的副作用（故障驱动的切换不重载 CNTHP），它把「一个分区的故障不扩散」这条 ADR-001 主张破坏了；且必须在补注入回归用例（步 1）之后才可用机器复现。
3. **仍未闭合的 P1 跨源校验放第三步**：C2 需要的是**单源化**（Makefile 与 `memory.rs` 共享一个真值），与前两步无依赖，但它会改动构建入口，放在门禁可见之后做才不会「改坏而无人知」。
4. **P2 清扫与判据文本同步批处理**：N-8～N-11 四条都是「注释／文档与实现不一致」同族，机械可修，集中一批可让第四轮一次核完。
5. **需要定义而非改代码的项不排期**：F4 密度分母、真板类项——硬排期会产生假闭合（第二轮已犯过一次）。

## 2. 施工顺序

| 步 | 动作 | 落点 | 依据指针 | 闭合判据（反向注入形式） |
| --- | --- | --- | --- | --- |
| 1 | **让致命事件对门禁可见**：① 故障分支置标志（如 `hv.some_vm_halted`／VM 位图）；② `should_exit()` 出口按标志分叉——有 VM 终止则打印 `TEST FAIL (vm halted = <bitmap>)` 并 `platform.exit(4)`，不得再打 `TEST PASS`；③「全部 VM 均已终止」分支由 `halt()`（`wfi` 死循环、无退出码）改 `platform.exit(5)`；④ `ci.yml` 失败关键字集合补 `guest fault\|all VMs halted`；⑤ 把本轮的注入手段固化成**仓库内回归用例**（建议 `tools/inject-stage2-fault.sh`，脚本见 `evidence/r3_inj_late.gdb`） | `crates/hv-core/src/boot.rs:195-218`（故障分支）、`:341-360`（跳过与出口）、`:304-311`（`halt()`，现由 `:283` 与 `:348` 两处调用）；`.github/workflows/ci.yml:78`；`tools/` | findings §3.1、§4 N-6；`evidence/r3_inj_late_{1,2,3}.out`（三例都是 `TEST PASS (switches = 13)` ＋ `QEMU_RC=0`）；`evidence/r3_ci_assert_local.sh` 实测关键字命中 **0** | **两向都成立**：(a) 跑仓库内注入用例 ⇒ `make test-run` 的 rc ≠ 0 **且** CI 断言段命中失败关键字 ⇒ 作业红；(b) 不注入的正常 `make test-run` ⇒ rc=0 且仍打 `TEST PASS (switches = 12)`。只满足 (b) 不算闭合（本轮就是这个状态） |
| 2 | **每次切换必重载量子**：把「重装 `CNTHP_CVAL_EL2`」从 IRQ 路径上移到 `switch_next()` 本身（或在故障分支调用 `switch_next()` 之前显式重装，经 `Platform` trait 暴露一个 `timer_reload()`），并在切换日志里带上重装前后的 `CNTPCT_EL0` | `crates/hv-core/src/boot.rs:322-378`（`switch_next()`）、`:217`（故障分支）；`crates/platform-qemu-virt/src/lib.rs:77-97`（`reload()` 现仅在 `on_el2_timer_irq` 调用）；`crates/platform-qemu-virt/src/timer.rs:25-40` | findings §3.2、§4 N-7；三例注入里故障后紧邻的 `vm=1 counter` 增量 **0**（393644／371489／473639 前后相同），对照组 `evidence/r3_inj_control.out` 每量子 +29 万左右 | ① 新增一条 CI 断言：逐对切换行检查同一 VM 相邻两次 counter 差值 ≥ 阈值（一个量子下限）；② **反向注入**：把步 2 的重装代码删回原状 ⇒ 该断言必红（用步 1 的注入用例触发）；③ 恢复 ⇒ 全绿且注入用例的 counter 不再出现零增量 |
| 3 | **`-m` 容量与 `RAM_BASE`/`RAM_SIZE` 单源化**：让 `Makefile` 从唯一真值取 `-m`（从 `memory.rs` 常量导出，或引入一份 `platform.toml` 由两边共同读取）；顺带修正 `Makefile:30-32` 那条「pins the relationship」的不实注释，或让它为真 | `crates/platform-qemu-virt/src/memory.rs:20-23`；`Makefile:30-32,36`；可选加一条 `include_str!("../Makefile")` 解析 `-m` 的单测 | findings §2 步 6、§4 N-9；ADR-001 静态分区前提；`doc/aou-assumptions.md` AOU-005 | **改 `-m 2G` → `-m 1G` 而不改常量 ⇒ 构建／单测／CI 必有一处失败**（当前三者全绿，这就是本轮判未修的依据）；改回 ⇒ 全绿。可选加强：同时把 `RAM_SIZE` 改小 ⇒ 同一处必须失败 |
| 4 | **选择与计数解耦**：`switch_next()` 的跳过逻辑改 `while` 循环＋`live_vms == 0` 判定，不再「多 `advance()` 一次」；`advance()` 不再无条件 `switches += 1`（改为 `pick_next_live()` 只选不计数，真正切换后才计数），并删掉「With exactly two VMs」这一硬编码前提 | `crates/hv-core/src/boot.rs:341-350`；`crates/hv-core/src/scheduler.rs:44-49` | findings §3.3、§4 N-8；注入日志 `TEST PASS (switches = 13)` 对对照组 12 | ① 注入一例故障后仍打 `switches = 12`（计数只反映真实切换）；② **反向注入**：把任一 VM 设为 `halted = true` 且 VM 数改成 3 的编译期实验里，不得出现「连续两个 halted VM 被重新进入」；③ `ci.yml:74` 的 `\[switch 1[01]\]` 断言在有无故障两种运行下都成立 |
| 5 | **判据文本与实现对齐（AOU-005）**：把「并有主机侧单测覆盖」改为「由 `partition.rs` 的编译期常量断言（`const _: () = { assert!(…) }`）＋启动期 `MemoryLayout::validate()` 双重保证」，并按该文件既有约定保留历史（不删原句、加更正记录） | `doc/aou-assumptions.md:63`；对照 `crates/hv-core/src/partition.rs:118-129` | findings §3.4、§4 N-10；G2 单测 23 → 21 的原因（断言上移，覆盖未丢） | `grep -c "主机侧单测" doc/aou-assumptions.md` = **0**；且 `partition.rs` 的 const 块存在（`grep -c "const _: ()" crates/hv-core/src/partition.rs` ≥ 1）。AoU 是 SEooC 证据件，措辞与实现必须可对审 |
| 6 | **CI 注释按事实改写**：`ci.yml:31-32` 现称「cross 构建对每个 crate 强制 `#![deny(missing_docs)]`，Ferrocene 不可用时另有普通 `deny(warnings)`」——实测两条都不成立（`guest-stub` 无 `missing_docs`；`deny(warnings)` 只包在 `cfg_attr(ferrocene, …)` 内，Ferrocene 缺席时不生效） | `.github/workflows/ci.yml:31-32`；`crates/guest-stub/src/main.rs:24-29`；三 crate `Cargo.toml` 的 `cfg_attr(ferrocene, …)` | findings §2 步 4 残留、§4 N-11 | 注释里每一个「强制／deny」都要能在 CI 或 workspace lints 里找到对应执行点，否则改成条件式表述；若确要强制 `missing_docs`，把它收进 `[workspace.lints.rust]`（此时**去掉 Ferrocene 条件**跑一次 clippy，必须变红 ⇒ 证明生效） |

## 3. 每步之后的复验命令（开发机侧）

```sh
bash review/run-gates.sh                          # 全套 G1–G9，脚本会先 cd 进 murus/
make build && make test-run                       # 步 1、2、4（正常路径必须仍 rc=0／switches = 12）
cargo test -p murus-hv-core                       # 步 3、4（现 21 passed）
cargo clippy --target aarch64-unknown-none --workspace --lib --bins -- -D warnings   # 步 6（勿加 --all-targets）
cargo deny check                                  # 现状 rc=0，勿破坏
reuse lint                                        # 现状 55/55 rc=0，勿破坏
```

故障注入复现（步 1、2 的正向验证；本机 QEMU 10.2.2，开发机 11.1.3 需重测数值）：

```sh
# 脚本全文见 evidence/r3_inj_late.gdb，要点：
#   hbreak *0x5000000c          硬件断点，不写内存（软件断点会改 guest 代码）
#   ignore 1 12                 前 12 次命中放过 ⇒ 让 VM0 已严格递增过一次 counter
#   set $x19 = 0x10000000       第 13 次命中把基址改到未映射 IPA ⇒ stage-2 translation fault
qemu-system-aarch64 -M virt,virtualization=on,gic-version=3 -cpu cortex-a72 -m 2G \
  -nographic -semihosting-config enable=on,target=native \
  -gdb tcp::1234 -S -kernel target/aarch64-unknown-none/release/murus &
gdb-multiarch -batch -ex 'target remote localhost:1234' -x evidence/r3_inj_late.gdb
```

## 4. 本轮不排期（诚实标注，勿写成已修）

| 项 | 为什么不排期 | 需要什么 |
| --- | --- | --- |
| F4 unsafe 密度口径 | 无分母即无阈值，门禁只跑不设限。本轮实测 hv-core `17/17` 函数／**342/342** 表达式（第二轮 314，增量来自新故障路径的 unsafe 解引用）、platform `8/8`／`136/136`、guest-stub `0/0` 且 ❓（缺 `#![forbid(unsafe_code)]`） | ADR-005 补一条分母定义（需人工批准）＋ guest-stub 的 `forbid` 决定 |
| E1 doc-comment「示例」覆盖面 | 沿首轮 P2 与其升级触发条件（Phase 1 每新增一个 `pub` API 转 P1）。同口径实测围栏行 **4／4／4**（758a311／1ce91da／2214a47）＝示例 2 个，三个 commit 零新增；pub(unsafe) fn 实测为 hv-core **16** / 三 crate 合计 **25**（两数口径不同、不可直接比，见 findings §7 CAL-08） | 判据对「示例」是否硬性化的人工决定；若 Phase 1 开工，此项按触发条件自动转 P1 |
| A2 的真机内存类型效果、CNTHP PPI 26 路由、PL011／`SCTLR_EL2` 复位值、SMP 故障注入 | QEMU 不建模内存类型与缓存行为，本机门禁全绿**不能**证明属性正确 | 真板／硅片 Rev 核对（findings §6 无法判定项，Phase 1 出口） |
| `deny.toml` 的 `"MIT"` unmatched allowance | deny 报的是提示非错误（rc=0）；Phase 0 零第三方依赖 | 若确定永不引 MIT，可删该行让门禁更紧（属收紧，非缺陷） |

### 4.1 F4 定案：落点清单相等制（人工两轮确认，选定于 2026-11-30 14:29–14:38，区间由文件 mtime 界定；原标 14:45 未经 `date` 实测，见 [log.md](log.md) §3 取证更正 18）

**本节取代上表 F4 行的「需要什么」列**（原文保留以记录推理过程）。定案要点：**不引入任何数值阈值**，也不做棘轮。理由有两条实测支撑，见 [evidence/r3_unsafe_geiger_gap.md](evidence/r3_unsafe_geiger_gap.md)：① cargo-geiger 作者在 README 的 `Intended Use` 中明确写「not meant to advise directly whether the code ultimately is truly insecure」，它的设计用途是审计输入而非判据；② 同一份代码用三种口径数出三个「含 unsafe 的函数数」（geiger 17／探针 18／裸 grep 12），且 geiger 对 `guest-stub/src/main.rs:59` 的 `unsafe { asm!("wfi") }` 报 `0/0 ❓`。**一个会漏检、且自身口径不可对齐的数，不配当红线。**

施工 4 项（顺序 1→2→3→4，前一项是后一项的输入）：

| # | 动作 | 落点 | 闭合判据（反向注入形式） |
| --- | --- | --- | --- |
| 1 | 探针入仓（保留 `--sites`／`--density` 两个模式与 `UNATTRIBUTED` 行为） | `tools/unsafe_sites.py`（内容取本包 `evidence/r3_unsafe_density.py`） | 在 `crates/hv-core/src/lib.rs` **追加一个新函数**并在内写 `unsafe { core::arch::asm!("nop") }` → `--sites` 行数 56→57；删掉 → 回 57→56。**若不涨，说明探针有盲区，禁止进入第 3 步**（注意：`lib.rs` 本身无函数体，只能追加；该判据已由本包预跑，见 gap 件 §3.1） |
| 2 | 落点清单：种子＝gap 件 §5 的 **56 行**，每行补三列 `category`（mmio／asm／raw-ptr／macro-template／extern-asm-decl）＋ `evidence`（`# Safety` 段位置／需求 ID／故障注入用例号）＋ `expansion`（宏的展开面：`mrs!` **24**、`msr!` **20**，其余留空） | `tools/unsafe-inventory.tsv` | key 用 `crate + file + fn + kind + 序号`，**不得用行号**（代码一漂移 56 行天天重排，会变成「改清单迁就代码」）。清单可用则反证：任取一行删掉它的 `evidence` 值 → 第 3 步必红 |
| 3 | CI job 做**集合相等**比较（探针实测落点集合 ↔ 清单集合），并断言每行 `evidence` 列非空 | `.github/workflows/ci.yml`（新增 job，位置在 G8 geiger 之后） | 三例：加一处 unsafe 不改清单 → 红；删一处 unsafe 不改清单 → 红；两处同步改 → 绿。任一方向不红即门禁语义失效（沿 N-6 教训） |
| 4 | 两条布尔硬门（ADR-005「圈禁」原话，成本最低，可先行） | `crates/guest-stub/src/main.rs` 加 `#![forbid(unsafe_code)]`；CI 断言 hv-core／platform 之外无落点 | 去掉 forbid → 必红。**判据取 `cargo geiger --output-format Json` 的 `forbids_unsafe` 字段，不要判 ASCII 表的 emoji**——本轮已实测 emoji 与事实不符（§2） |

**明确不做的事**（写进本表以免开发机顺手加回来）：

1. 不设密度阈值、不做棘轮基线。密度只作为一行**信息**写进门禁日志：探针 v2 实测 `hv-core 24.7%／platform-qemu-virt 62.5%／合计 34.7%（34/98）`。原因：分母里混着口径选择（`extern "C" {}` 块内的无体声明、宏模板归属、guest-stub 只有 1 个函数即 100%），且比值会因为「新写安全代码」下降、因为「把一个函数拆三个」上升——**它能被无关改动推动，不可注入验证，按 CAL-07 不配当红门**。
2. geiger 继续跑（G8 不动），但降级为交叉核对：与清单不一致时打印 diff 供人判读，不判红不判绿。今天的 `❓` 与 342/56 的量级差就是靠这个不一致发现的，留着有用。

**ADR-005 第 4 条改写建议**（属 `murus/doc/`，**由开发机侧提交**；本工作区全程只读）：

- 原文片段（`doc/architecture-decisions.md:64`）：`……开启 deny(unsafe_op_in_unsafe_fn)，用 cargo-geiger 监控 unsafe 密度；……`
- 建议改为：`……开启 deny(unsafe_op_in_unsafe_fn)；unsafe 的约束以落点清单为准——tools/unsafe-inventory.tsv 逐处登记分类与论证指针，CI 断言源码扫描所得落点集合与清单集合相等（新增／删除未登记即失败），并断言 unsafe 只出现在 hv-core 与 platform crate；cargo-geiger 仅作交叉核对与依赖侧 unsafe 面观测，不作为阈值判据（其 Functions 桶按 MIR 展开计数，且对 #[panic_handler] 内的 unsafe 报 ❓，实测见 review 第三轮 evidence/r3_unsafe_geiger_gap.md）`

## 5. 已闭合、不再排期的 12 ＋ 4 项

**12 个第二轮开口项本轮判已修**：A2、E3、F1、A4 残留、B4 残留、C1 残留、D3 残留、N-1、N-2、N-3、N-4、N-5（逐项实测证据见 findings §2.1 对账表）。
**4 个施工步骤已修**：步 1 判据、步 2 A2、步 3 `deny.toml`、步 4 CI clippy＋workspace lints。
其中 **H-1（首轮唯一 P0 族）至此闭合**：`MemAttr` 回到 Table D8-96 直接编码、`VTCR_EL2.DS` 与 `msr mair_el2` 全删、判据文件同步纠正、AOU-012 记录假设。注意步 4 只闭合了「执行」，其**注释半**未清（另计 N-11，步 6）。

## 6. 第四轮核实的入口条件

开发机把上述六步提交到 develop 并同步到本工作区 `murus/` 后，本轮同一套判定逐项复测。口径沿用上两轮并追加一条：

1. 先看「改法依据的条文说了什么」，再看「改动是否存在」（第二轮 CAL-02）；
2. 闭合判据按**反向注入**验——「改掉另一侧时必有一处失败，且不改时全绿」（本轮 CAL-07）；
3. 凡致命路径改动，必须做**运行时注入 ＋ 对照组**，不接受只有静态阅读或只有正常路径绿灯（本轮 N-6／N-7 由此才发现，对照组用来排除调试器自身干扰）；
4. 汇总数字必须由 `evidence/r3_tally.sh` 那类脚本从明细表复算，不得手写（本轮 CAL-06，脚本 rc=0／8 项期望全 ok）。
