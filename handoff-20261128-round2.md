# 第二轮施工顺序（`murus/` develop @ 1ce91da 修复核实后）

> 生成时间：2026-11-28 14:48（主会话，`date` 实测；同批登记于 [log.md](log.md) §3 与 §6 第 7 条）。
>
> 来源：[findings/20261128-round2-develop-verification.md](findings/20261128-round2-develop-verification.md) 的未闭合判定（A2／A3／C2／E3／F1／E1／F4）与 §4 新发现（N-1～N-5），**未新增任何未经取证的判断**；每条都给「落点＋依据指针＋闭合判据」，证据原文一律以 findings 为准。
>
> 本文件是首轮 [handoff-20261128-milestone.md](handoff-20261128-milestone.md) 的后续：已闭合的 15 个动作不再排期（见 §5）。交付方式不变——本工作区对 `murus/` 全程只读，所有条目由开发机侧执行。

## 0. 交付物配对

| 项 | 值 |
| --- | --- |
| 被审仓库 / commit | 工作区 `murus/`，**develop @ 1ce91da**（首轮基线 main @ 758a311） |
| 判据基线 | `murus/doc/`（同 commit）：`prompt-phase0.md`、`requirements.md`、`aou-assumptions.md`、`architecture-decisions.md`、仓库根 `NOTES.md` |
| 工具版本 | rustc / cargo 1.99.1、QEMU 10.2.2（开发机 CI 为 11.1.3 ⇒ 集成类结论不可互认）、cargo-geiger、cargo-deny、REUSE 6.3.0 |
| 第二轮门禁 | 权威日志 [gates/20261128-1ce91da.log](gates/20261128-1ce91da.log)（14:17）；同名 `-run1-executor-defect.log` 的执行器缺陷版仅保留自证，其 G5b／G8／G9a 三条 rc 作废 |
| ARM 条文指针 | [evidence/ARM-SPEC-POINTERS.md](evidence/ARM-SPEC-POINTERS.md) S-11（`VTCR_EL2.DS`，PDF p9988–9989）、S-12（`MAIR_EL2` Purpose，p9336）、首轮 S-2／S-3（Table D8-96，p7687） |
| 待人工批准 | ① N-1 属判据文件本体改动（等于修改 review 真值来源），需确认由谁落笔；② F4 的 unsafe 密度分母口径；③ findings §7 CAL-01／CAL-03 建议入库的收尾自检项 |

## 1. 排序原则（为什么必须串行）

1. **判据先于代码**：`murus/doc/` 是本 review 的唯一真值来源（2026-11-27 22:50 裁决）。N-1 把 A2 的错误规则写进了 `prompt-phase0.md:42`，判据不改，代码改对后下一轮仍会被判据拉回错误方向。
2. **P0 族必须同批落地**：A2 的代码、注释、单测三处口径同源（首轮 11:11 人工裁决的 H-1 缺陷族即要求同批），只改其中一处会留下「代码与注释互相否证」的新不一致。
3. **一行改动能解锁门禁的先做**：F1（`deny.toml` 取值）与 N-3（CI 补 clippy）修完之后，后续每一步都自带机器守卫，不必依赖人工回忆。
4. **需要定义而非改代码的项放最后**：F4（密度分母）、真板类项（A2 的缓存效果、CNTHP PPI 路由等）在本机无法闭合，硬排期会产生假闭合。

## 2. 施工顺序

| 步 | 动作 | 落点（文件:行） | 依据指针 | 闭合判据 |
| --- | --- | --- | --- | --- |
| 1 | **改写判据口径**：删去「`MemAttr[3:0]` 是 MAIR 索引」「本阶段固定 DS=1 走 MAIR」，改为「stage-2 `MemAttr[3:0]` 是 Table D8-96 直接编码；`MAIR_EL2` 只作用于 EL2 的 stage-1，而本项目 `HCR_EL2.E2H=0` 故不使用」 | `doc/prompt-phase0.md:42` | S-11／S-12／S-2；findings §3.1 | 该行不再出现「MAIR 索引」与 `DS=1` 的组合；同批 grep 全仓 `MAIR 索引\|MAIR_EL2 index` 命中 0 |
| 2 | **A2 实质修复**：两处 RAM 分区 `memattr` 改 `0b1111`（Normal Outer/Inner WB）；删除 `VTCR_EL2_DS`／`MAIR_EL2_INIT`／`msr mair_el2`；同步改注释与单测 | `crates/hv-core/src/boot.rs:93,100`；`crates/hv-core/src/arch/sysregs.rs:87,98,132`；`crates/hv-core/src/stage2.rs:27-28,198,272`；`crates/hv-core/src/partition.rs:82-84` | findings §3.1（四条页码级证据＋`MemAttr`×`MAIR` 行级共现 0） | `cargo test -p murus-hv-core` 绿；`stage2.rs:272` 的断言改为期望 `0b1111`；MMIO 分区仍为 Device-nGnRnE（`memattr: 0`）；`make fp-audit` 保持 0 命中 |
| 3 | **F1 修配置有效性**：`unmaintained` 取值改 `all`／`workspace`／`transitive`／`none` 之一（`yanked` 同理核对） | `deny.toml:12`（及 `:13`） | findings §4 N-2（`expected '["all","workspace","transitive","none"]'`） | 本地 `cargo deny check` **rc=0**，且日志出现 advisories／bans／licenses 三段实际执行记录（不是配置解析失败） |
| 4 | **N-3 补 CI 守卫**：加 `cargo clippy` 执行步骤（交叉目标**不要** `--all-targets`，会产出上百条 `cannot find crate for std/test` 伪报）；并让 workspace lints 真正生效 | `.github/workflows/ci.yml`（`:24` 只装了组件，全文无 clippy 步骤）；`Cargo.toml:32`（现状：只有 `[workspace.lints.rust]` 的 `unexpected_cfgs`，**无 `[workspace.lints.clippy]`**，且 `crates/*/Cargo.toml` 无一处 `lints.workspace = true` ⇒ 该段落当前对任何成员都不生效） | findings §4 N-3、§5 G7a/G7b（交叉 6 条／host 13 条，rc=101） | CI 存在 clippy 步骤且本地等价命令 rc=0；`grep -c "lints.workspace = true" crates/*/Cargo.toml` 全为 1；若仍保留注释「deny(warnings)」则必须与实际步骤一致 |
| 5 | **A3 残留**：`EC != 0x16` 的 lower-EL 同步异常按分区隔离处理（记证据＋终止该 VM＋继续调度），不得整机退出 | `crates/hv-core/src/boot.rs:192-205` | ADR-001 免干扰、ADR-008；findings §3.2 | 新增故障注入：guest 主动制造 stage-2 translation fault（EC 0x20/0x21）后，另一 VM 仍能继续获得时间片且整机 `TEST PASS` 不中断 |
| 6 | **C2 残留**：把 `-m` 容量与 `RAM_BASE`／`RAM_SIZE` 单源化，或补一条交叉一致性单测 | `crates/platform-qemu-virt/src/memory.rs:12,14` vs `Makefile:33` | AOU-005；findings §3.3 | 改 `-m` 而不改常量时，构建或单测必有一处失败（当前两者不同步也不会被任何门禁发现） |

## 3. 每步之后的复验命令（开发机侧）

```sh
cargo test -p murus-hv-core                 # 步 2、步 4
cargo clippy --target aarch64-unknown-none  # 步 4（勿加 --all-targets）
cargo deny check                            # 步 3，必须 rc=0
reuse lint                                  # 许可：首轮实测 55/55 rc=0，改动勿破坏
make build && make test-run                 # 步 2、步 5（切换与计数器断言）
bash review/run-gates.sh                    # 全套 G1–G9；脚本已修，会先 cd 进仓库
```

## 4. 本轮不排期（诚实标注，勿写成已修）

| 项 | 为什么不排期 | 需要什么 |
| --- | --- | --- |
| E1（doc-comment「示例」覆盖面，全仓 `^/// ``` ` 仍 2 处） | 沿首轮 P2 与其升级触发条件，未触发 | 判据对「示例」的硬性化决定 |
| F4（unsafe 密度口径） | 无分母定义即无阈值；本轮首次取得可引用实测（hv-core `17/17` 函数／`314/314` 表达式，platform `8/8`／`136/136`），但 geiger 自带口径 x＝被构建使用的 unsafe、y＝crate 内存在的 unsafe，**不等于密度** | ADR-005 补一条分母定义（需人工批准） |
| E3（`# Panics`） | 属补齐而非门禁项：现 4 处（`arch/sysregs.rs:151`、`stage2.rs:105`、`boot.rs:72`、`ipc.rs:11`），`vm.rs:139 new_entry` 仍缺 | 与步 2 同批顺手补，不单列 |
| A2 的真机内存类型效果、CNTHP PPI 路由、PL011／`SCTLR_EL2` 复位值、SMP 故障注入 | QEMU 不建模，本机无法判定 | 真板／硅片 Rev 核对（记为 findings §6 无法判定项） |
| 残留 P2：`timer.rs:6` 模块 doc 仍写「reloads CNTHP_TVAL_EL2」、`context.rs:44` 保存侧仍读 TVAL（与同文件 `:73-77` 的 A4 注释自相矛盾）、`arch/mem.rs` 缺 `.type %function`／`.size` | 不影响正确性但属「注释与实现不一致」同族 | 与步 5 同批清扫 |

## 5. 已闭合、不再排期的 15 个动作

A1、A4、B1、B2、B3、B4、B5、C1、D1、D2、D3、E2、E4、F2、F3（逐项实测证据见 findings §2 的 22 行核对表）。注意其中 **D3 属「修了旧的、又加了新的错误断言」**：`stage2.rs:272` 新单测把 A2 的错误编码固化，须在步 2 一并处理，不得视为 D3 已彻底闭合。

## 6. 第三轮核实的入口条件

开发机把上述步骤提交到 develop 并同步到本工作区 `murus/` 后，本轮同一套 22 动作＋N-1～N-5 将逐项复测；**判定口径沿用上轮**：先看「改法依据的条文说了什么」，再看「改动是否存在」（findings §7 CAL-02）。
