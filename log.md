# Review 日志（追加式，不删除历史）
> 字段语义与证据链出口见 [../doc/code-review-strategy.md](../doc/code-review-strategy.md) §9；白名单规则见 [rules.md](./rules.md)。
>
> 当前状态：**代码已同步**（`murus/`，main @ 758a311，只读副本），首轮 review 待跑。§2.1 记本机门禁可跑性，§3 含 7 条预检与若干裁决行，§4 为首轮 10 项计划。
>
> 本文件只追加，不修订历史行。结论被后续轮次推翻时，新增一行并在处置列写「覆盖 <时间戳> 的结论」，原行保留。

## 1. 取值约定
| 字段 | 取值 |
| --- | --- |
| 状态 | 待查 / 正在查 / 已出结论 |
| 结论 | 满足 / 不满足 / 部分满足 / 无法判定（缺证据） |
| 严重度 | P0 阻塞 / P1 必修 / P2 可跟进 / FP 疑似误报（须经人确认后才进 rules.md） |
| 轮次 | 分支内 / 合并后 / 里程碑冻结（Phase 验收、LTS 切点、跨 crate 接口变动） |
| 处置 | 修复 / 白名单（附 RULE-ID）/ 升级人工 / 转 AoU / 转 FMEA / 挂起（说明缺什么证据） |

**禁止项**：结论列出现"看起来符合""应该没问题"；「无法判定」写成「满足」；证据列只给文件名不给行号；**时间列用估算值或未来时间**——必须取 `date '+%Y-%m-%d %H:%M'` 的实测值（2026-11-27 曾把 22:48–22:52 写的裁决行标成 23:30，校正时又因先用脚本改、后用旧快照做替换而被覆盖回 23:30，2026-11-28 00:46 二次校正为 22:50。**同一次编辑只允许一种写入方式**：改动文件后不得再基于改动前的内容做替换）。适用范围：**结论内容一律只追加；时间戳、对象路径这类元数据写错可以直接改**，但要在当次回复里声明。

**三条由首轮新增的硬约束**（03:52 定前两条，04:01 补第三条）：
1. **findings 原文必须由 reviewer 自己增量写盘**，不得只在会话里返回全文——主会话的上下文会被压缩，摘要不等于原文（2026-11-28 首轮第 2、3 份报告因此丢失原文，只能重新独立执行一次）；
2. **写中文后必须扫字**：编辑工具在长段中文里会替换个别字（实测 `掩`→`篖`、`骨`→`骶`）。凡本轮新增段落，收尾时用脚本扫描生僻字并核对表格列数（`.firecrawl/check_review_artifacts.py`），不能只信 diff 回显。
3. **markdown 表格单元格内的竖线一律转义**：凡在表格单元格的 code span 里写 `|`（位运算、`grep` 模式、寄存器名枚举等），必须写成 `\|`，否则渲染时列数错位、该行会吞掉后续列（2026-11-28 首轮并发层报告 7 行实测）；同时「本轮对检查规则本身的反馈」表**必须带 `#` 列**（CAL-0N 编号），否则与要求 reviewer 自报编号的 packet 口径不一致。

## 2. 前置门执行记录
门禁未全绿时不进入三层 review；跑不动的项必须在末列写明原因，并让相应检查项判「无法判定」。方法依据见 [../doc/code-review-strategy.md](../doc/code-review-strategy.md) §4。

| 日期 | 仓库 / commit | cargo test | make test-run | fp-audit | clippy + missing_docs + doctest | cargo geiger | cargo deny / REUSE | 未执行项及原因 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2026-11-28 00:46 | `murus/` @ 758a311 | PASS | PASS（首次 timeout 124 且零输出 → 4/4 复跑 rc=0 含 `TEST PASS`） | PASS | clippy **FAIL**（交叉 4 条 + host 另 3 条 lint，见 §2.1）；doctest PASS | 无法判定（未安装） | 无法判定（未安装且仓库无配置） | rustc 1.99.1、cargo 1.99.1、QEMU 10.2.2；原始日志 [gates/20261128-758a311.log](gates/20261128-758a311.log) |
| 2026-11-28 11:19 | `murus/` @ 758a311（工具补装后单跑 G8/G9，G1–G7 见 00:46 行） | 复测未做（本行只补 G8/G9） | 未重跑 | 未重跑 | 未重跑 | **G8 已实测**：hv-core `15/15` 函数、`290/290` 表达式 ☢️；platform-qemu-virt `7/7`、`120/120`（依赖树含 hv-core 全量）；guest-stub `0/0` 且 ❓（缺 `#![forbid(unsafe_code)]`）。**原 `run-gates.sh` 的跑法（不带 `CARGO_BUILD_TARGET`、在 virtual 根跑）会得到 `0/15`、`0/290` 假绿**，已重写 | **G9 已实测**：`cargo deny check` rc=4 → advisories/bans/sources ok、**licenses FAILED**（仓库无 `deny.toml`，连自家 Apache-2.0 都算未显式允许；`Cargo.lock` 仅 3 个 package 且全是本项目 crate，零第三方依赖）；`reuse lint`（6.3.0）rc=1 → **copyright 信息 6/77、license 信息 1/77**，缺 `LICENSES/Apache-2.0.txt`，且 `doc/` 下 CC BY-NC-SA 整理版与其英文原版 PDF 均在「无许可信息」清单内 | U-1／U-2 **已闭合**（原「无法判定」）。原始输出：`.firecrawl/rc/geiger-aarch/*.md`、`geiger.out`（host 对照组）、`deny.out`、`reuse-lint.out`；`Cargo.lock` md5 前后一致 `9a67e814…`、`git status` 仍 0 行 |

### 2.1 本机门禁可跑性（2026-11-27 实测，仓库 `murus/` @ 758a311）
| 门禁 | 本机状态 | 实测证据 |
| --- | --- | --- |
| 工具链 1.99.1 | **已装齐（2026-11-28 00:40）** | `rustc 1.99.1 (58cf8f9c3)`、`cargo 1.99.1 (5f94df478)`；targets = `aarch64-unknown-none` / `-softfloat` / `x86_64-unknown-linux-gnu`；components 9 件含 llvm-tools（`llvm-objdump` 可用）。过程代价：在同一 toolchain 上并发跑两个 rustup 写操作、并 kill 掉其中一个，导致另一次安装回滚且缓存件被删，重装多花约 55 分钟（实测网速 ~35 KiB/s） |
| `cargo test`（host） | **PASS** | `cargo test -p murus-hv-core` exit=0（原始日志 G2） |
| `make test-run` | **PASS，但首次执行为 timeout(124) 且零输出** | 同一命令随后 4/4 复跑 rc=0、每次 ≤1 s、输出含 `TEST PASS (switches = 12)`；加 `-d int,unimp,guest_errors` 的调试跑显示 QEMU 侧 **700+ 条 `PL011 data written to disabled UART`**（UART 使能前已有写入被主机丢弃）。首次超时未复现，记为一次性异常；UART 早写事实交首轮判定。`qemu-system-aarch64` = **10.2.2**；开发机为 11.1.3（见 ./doc/核查报告-2026-11-24.md §1.1）——**版本不同，集成结论不可两台互认** |
| `tools/fp-audit.sh` | **PASS** | exit=0（原始日志 G4）。fp-audit 是硬门禁，本轮无违规；脚本用 toolchain 内的 llvm-objdump |
| clippy / `missing_docs` / doctest | **可跑；doctest PASS，clippy FAIL** | 必须拆两条：`cargo clippy --release --target aarch64-unknown-none --workspace --lib --bins -- -D warnings` → 4 条 `manual implementation of .is_multiple_of()`（partition.rs:80 两处、stage2.rs:109、stage2.rs:112）；`cargo clippy -p murus-hv-core --all-targets -- -D warnings`（host）→ 另加 3 条 `this assertion has a constant value`（partition.rs:105–107）。**禁令**：交叉目标上不得用 `--all-targets`——它把 `#[test]` 一起编进 no_std 构建，产生 100+ 条 `cannot find crate for std/test` 伪报（2026-11-28 踩过） |
| `cargo geiger` | **本机未安装** | `~/.cargo/bin` 无该二进制 → unsafe 密度类条目只能判「无法判定」 |
| `cargo deny` / REUSE | **本机未安装且仓库无配置** | 无 `deny.toml`、无 `REUSE.toml`、无 `.reuse/` → 许可证合规无门禁可跑 |
| CI 定义本身 | 缺 geiger / deny 步骤 | `.github/workflows/ci.yml` 实际步骤：build → `cargo test -p murus-hv-core` → doctest → fp-audit → `timeout 30s make test-run` → 输出断言；无 clippy 独立步骤、无 geiger、无 deny |

## 3. review 记录
> 下述 7 行是**策略制定会话的预检（独立性降级）**：它们来自制定 review 策略时的仓库巡检，不是独立 reviewer 的输出。首轮三层 review 必须独立复核这些项，不得直接引用为结论；复核后在本表新增行并写「覆盖 2026-11-27 预检第 N 条」。

| 时间 | 轮次 | 维度 | 对象 | 状态 | 结论 | 严重度 | 关联需求/ADR | 处置 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2026-11-27 22:40 | milestone（预检） | 系统一致性 | `git ls-files` 命中的 `doc/automotive-virtual-platform-specification-zh.md` 与同名英文原版 PDF | 已出结论 | CC BY-NC-SA 4.0 衍生作品**及其英文原版 PDF** 作为 git 跟踪文件位于 Apache-2.0 仓库内；该文件第 12 行自己写着"不得并入 Apache-2.0 代码仓库，应独立存放（如 murus-docs）" | P0 | ADR-011 许可边界 | 升级人工（移出至 murus-docs） |
| 2026-11-27 22:40 | milestone（预检） | 系统一致性 | `sources/`（9 个外部论文/演讲 html/txt/pdf）、`doc/翻译-Git分支管理的典范.pdf`、`doc/prompt.md`、`NOTICE` | 已出结论 | 均为 git 跟踪文件（仓库共 78 个跟踪项）；来源与许可未登记，NOTICE 的第三方清单只列 Ferrocene 且声明不重分发，与实际入库内容不符 | P1 | ADR-011 | 修复（登记来源或移出） |
| 2026-11-27 22:40 | milestone（预检） | 系统一致性 | `crates/` + `lab/` 全部 26 个 `.rs` 文件 | 已出结论 | 含 SPDX 头的文件数 = **0**；仓库无 `.reuse/`、无 `deny.toml` | P1 | ADR-011（每源文件 SPDX + REUSE/cargo-deny） | 修复 |
| 2026-11-27 22:40 | milestone（预检） | 需求正确性 | `.github/workflows/ci.yml` | 已出结论 | CI 无 `cargo geiger` 步骤（unsafe 密度监控未落地）；无许可证合规步骤 | P1 | ADR-005 第 4 条；ADR-011 | 修复 |
| 2026-11-27 22:40 | milestone（预检） | 系统一致性 | 工作区 `doc/` vs `murus/doc/` | 已出结论 | 判据基线双树漂移：6 份文档不一致（toolchain-setup 75 行、AVP zh 28 行、ferrocene 子集 13 行、prompt-phase0 3 行含句内硬换行、ADR 2 行、project-vision 4 行） | P1 | code-review-strategy.md §8 基线约束 | 升级人工（裁决唯一化方向） |
| 2026-11-27 22:40 | milestone（预检） | 需求正确性 | `murus` git 历史（单 commit 758a311） | 已出结论 | 分支内 review 在 Phase 0 不可执行；CONTRIBUTING.md 宣称 git-flow 分支模型与实际不符 | P2 | code-review-strategy.md §5.1 | 挂起（Phase 1 起恢复两轮） |
| 2026-11-27 22:40 | milestone（预检） | 回归/并发 | 本机 vs 开发机环境 | 已出结论 | QEMU 10.2.2 vs 11.1.3，集成类结论不可互认 | P2 | code-review-strategy.md §8 基线约束第 4 条 | 记入环境差异（已入 §2.1） |
| 2026-11-27 22:50 | milestone（裁决） | 系统一致性 | 预检第 5 条（判据基线双树漂移） | 已出结论 | **已裁决**：判据基线 = `murus/doc/`；工作区根 `doc/` 降为起草区，其中的修改只有回流到仓库才生效 | — | code-review-strategy.md §11 裁决 1 | 覆盖预检第 5 条 |
| 2026-11-27 22:50 | milestone（裁决） | 系统一致性 | `murus/.git/info/exclude`、`git status --short`、`git diff HEAD` | 已出结论 | **已裁决并执行**：`review/` 与 `doc/code-review-strategy.md` 迁入仓库目录树，经 `.git/info/exclude`（该文件自身不被跟踪）本地排除；实测 status 与 diff 均为空，未改动任何被跟踪文件 | — | ADR-011、§11 裁决 2 | 覆盖预检第 5 条的工件位置部分 |
| 2026-11-27 22:50 | milestone（裁决） | 系统一致性 | 预检第 1 条（许可边界 P0） | 正在查 | 处置方向定为“移出至 `murus-docs`”，但**不在本工作区执行**（不修改被跟踪文件），转为移交项由开发机侧完成 | P0 | ADR-011 | 移交开发机 |
| 2026-11-27 22:50 | milestone（裁决） | 需求正确性 | 本日志与 `review/findings/` 的存在形式 | 已出结论 | 不进版本控制 = 换机 clone 与审计者均得不到这些记录，证据链在记录环节仍是断开 | P1 | ADR-006、§11 证据链限制 | 待裁决（三种补救任选） |
| 2026-11-27 22:55 | milestone（裁决） | 系统一致性 | `review/`、`doc/code-review-strategy.md`、`murus/.git/info/exclude` | 已出结论 | **推翻 22:50 的位置裁决**：工件移回仓库之外（工作区 `./review/` 与 `./doc/`，与 `murus/` 同级），`murus/.git/info/exclude` 恢复为 git 默认 6 行；`murus/` 定为只读工作副本，可整棵删除重新 clone 而不丢 review 资产。实测恢复后 `git status --ignored` 为空 | — | §11 裁决 2 | 覆盖 2026-11-27 22:50 的位置行 |
| 2026-11-27 22:55 | milestone（裁决） | 需求正确性 | 记录持久化方式 | 已出结论 | **定案：人工交付**——`review/log.md` 与 `review/findings/*.md` 由用户取走交开发机，是否入库由开发机侧决定；agent 不写 `murus/` 内任何文件、不做 git 操作。可追溯性改由「每份报告锚定被审 commit + 工具版本」保证 | — | ADR-006、§11 裁决 3 | 覆盖 2026-11-27 22:50 的持久化行（三选项不再适用） |
| 2026-11-28 00:46 | milestone（前置门） | 系统一致性 | rustup 并发写操作（本工作区操作过程） | 已出结论 | 在同一 toolchain 上并发跑两个 rustup 写操作时 kill 掉其中一个 → 另一次安装回滚、已缓存组件被删，`bin/` 一度只剩 rustfmt，重装多花约 55 分钟。规则：**不得并发触发 rustup 安装，不得中途 kill**（属操作教训，不是代码缺陷） | — | §11 写权限边界 | 记入操作教训（已入 §2.1） |
| 2026-11-28 00:46 | milestone（前置门） | 需求正确性 | `timeout 30s make test-run` 与 QEMU 调试日志 | 正在查 | 首次执行超时且零输出，4/4 复跑通过（含 `TEST PASS (switches = 12)`）；调试日志里 700+ 条 `PL011 data written to disabled UART` 说明使能前已有写入被主机丢弃——不同主机 QEMU 版本下早启动输出可能丢失 | P2 | prompt-phase0 验收标准（输出证据类） | 交首轮需求正确性层独立判定 |
| 2026-11-28 00:46 | milestone（前置门） | 系统一致性 | `review/run-gates.sh` 的 G7 clippy 命令 | 已出结论 | 原写 `--target aarch64-unknown-none --all-targets` 在交叉目标上编译测试代码，产生 100+ 条 `cannot find crate for std/test` 伪报；若不更正，首轮会把工具链用法缺陷当成产品缺陷。已拆为 cross(lib/bins) + host(all-targets) 两条 | P2 | code-review-strategy.md §4 门禁优先 | 修复（脚本已改，禁令已入 §2.1） |
| 2026-11-28 00:46 | milestone（前置门） | 系统一致性 | `crates/hv-core/src/partition.rs`、`crates/hv-core/src/stage2.rs` | 已出结论 | clippy `-D warnings` 下 4 条 `manual implementation of .is_multiple_of()`（partition.rs:80×2、stage2.rs:109、112）+ 3 条 `this assertion has a constant value`（partition.rs:105–107）。属门禁已判定项，reviewer 不重复报告，直接进移交清单 | P2 | ADR-005 工具链纪律 | 移交开发机 |
| 2026-11-28 00:48 | milestone（首轮） | 三层全部 | `murus/` @ 758a311 全量 | 正在查 | 前置门已具备，首轮三层 review 派发执行；投喂包见 [round1/README.md](round1/README.md)，agent 形式 = 独立子代理（新上下文、不带本会话内容） | — | code-review-strategy.md §5、§8 | 进行中 |
| 2026-11-28 03:52 | milestone（首轮·需求层） | 需求正确性 | `findings/20261128-milestone-requirement.md`（被审 `murus/` @ 758a311 全量） | 已出结论 | 判定 38 条：满足 21 / 部分满足 8 / 不满足 7 / 无法判定 1 / FP 1；严重度 P0 **0**、P1 **9**、P2 **8**。三条最重：① 验收标准 1 不满足——`should_exit()` 写在 `switch_next()` 公共路径上，`make run` 也在第 12 次切换打 `TEST PASS` 后 halt 挂死（既非周期性、又不可 Ctrl-C 终止、还形成假阳性）；② 验收标准 2「非 EL2 则打印错误并停机」**不满足**——`not_el2` 分支先于 `msr spsel`/`mov sp` 分叉，`bl` 以 SP=0 入栈 → `FAR=0xffffffffffffffe0` 落到未定义向量、串口零输出，同时推翻 `NOTES.md:32`「非 EL2 分支已验证」；③ 既定决策 3（panic = 记录状态 + `wfi`）**不满足**——代码用 `spin_loop` 忙等，`grep -i wfi crates/` = 0，而 AOU-009 已把 wfi 写进证据链 | P1×9 | `prompt-phase0.md:107-116`、ADR-008、AOU-005/009 | 移交开发机（修复清单见 findings）；其第 18 行「无法判定」由本轮 03:52 的 MemAttr 行改判 |
| 2026-11-28 03:52 | milestone（首轮·系统一致性） | 系统一致性 | `findings/20261128-milestone-consistency.md`（同对象，独立 reviewer 重新执行） | 已出结论 | 结论表 32 条：满足 16 / 部分满足 9 / 不满足 7；另无法判定 7（U-1~U-7）、疑似 5（S-1~S-5）；严重度 P0 **0**、P1 **6**、P2 **10**、FP **0**。P1 六条 = 布局地址四处各写一遍且无静态断言（`HYPERVISOR_BASE` 是零引用死常量、`-m 2G` 与 `RAM_SIZE` 不绑定）；「CNTHP 1 ms 时间片」实测不成立（`[switch 1] vm=0 counter=0`、`[switch 4]` 与 `[switch 2]` counter 同值 29212）；CI 只断言 counter 行出现过而非增长；hypercall 缺 ADR-008 四要素；guest 可用未知 `hvc` 触发整机 `exit`（故障隔离缺口）；doc-comment 四要素缺 `# 行为`/`# Panic` | P1×6 | ADR-002/004/005/008/011、`prompt-phase0.md` | 移交开发机；U-1/U-2（geiger、deny）转前置门工具项 |
| 2026-11-28 03:52 | milestone（首轮·回归/并发） | 回归/并发 | `findings/20261128-milestone-regression-concurrency.md`（含实验附录 E-1~E-12） | 已出结论 | 结论表 32（RC-01~32）+ 疑似 4（SUS-01~04）+ 无法判定 6（ND-01~06）+ **每核假设 14（HA-01~14）**；严重度 P0 **0**、P1 **6**、P2 **13**、FP **2**。P1 六条：RC-05 stage-2 XN 写在 bit[53]（官方 [54]，[53] 为 RES0）→ 执行禁止静默失效且单测把错误编码固化成合同；RC-13 panic／fatal 路径不产生退出码 → 失败退化为 timeout 且与「镜像没跑起来」形态不可区分；RC-14 EL2 自身四类异常与 lower-EL FIQ／SError 全为 `b .`；RC-15 非 EL2 上报路径因 `sp=0` 自身崩溃（实测 rc=124、串口 0 字节）；RC-20 CNTV 恢复顺序把 UNKNOWN 值经 TVAL 写进 CVAL；RC-28 测试未覆盖／反向固化上述分支 | P1×6 | ADR-001/004/005/010、AOU-007/009 | 移交开发机；HA-01~14 转 Phase 1 SMP 改造点清单；SUS-01~04 转 FMEA 候选 |
| 2026-11-28 03:52 | milestone（首轮·取证更正） | 系统一致性 | `murus/crates/hv-core/src/arch/sysregs.rs:59-79` 的 `VTCR_EL2_INIT = 0x3560` | 已出结论 | 主会话先前那行「按 ARM 布局解码 SH0=0b01、TG0=0b11、SL0=0b00 落在保留编码」的三方冲突**不成立，错在主会话**：那套位段是 **TCR_EL1** 的布局，被类推到 VTCR_EL2。官方 DDI 0487 M.a.a D24.2.224 = T0SZ[5:0]、SL0[7:6]、IRGN0[9:8]、ORGN0[11:10]、SH0[13:12]、TG0[15:14]、PS[18:16]、VS[19]、DS[32]（页 D24-9976/9993/9994/9995）→ `0x3560` 解码 SL0=0b01、SH0=0b11、TG0=0b00，**逐字段合法且与注释一致，该常量无缺陷**。附带核销：`VTTBR_EL2.VMID` 为 [63:48]（D24-10000），`VS=0` 时仅 [7:0] 有效 → `vmid<<48` 与 VMID=1/2 正确 | FP 疑似误报 | ADR-004、`sysregs.rs:60-65`、`NOTES.md:51` | **覆盖 2026-11-28 00:46 前置门派发行内嵌的冲突说法**；转 rules.md §4.1 候选 R-FP-01（须人批准） |
| 2026-11-28 03:52 | milestone（首轮·取证补强） | 需求正确性 | `murus/crates/hv-core/src/stage2.rs:163-164`、`crates/hv-core/src/boot.rs:72,79`、`murus/doc/prompt-phase0.md:40` | 已出结论 | **stage-2 内存属性判定改「无法判定」为不满足**：官方 Table D8-96「Stage 2 MemAttr[3:0] encoding」（页 D8-7687）`0000` = **Device-nGnRnE**；`VTCR_EL2.DS=0`（bit32=0）时 MemAttr[3:0] 是直接编码而非 MAIR 索引 → 两个 RAM 分区 `memattr: 0` 实际把 RAM 映射成 Device，`MAIR_EL2.attr0=0xFF` 是死配置，与 `prompt-phase0.md:40`「RAM 用 Normal WB」相反。同时该判据行自身的「MAIR 索引」口径与 DDI 0487 D8.6 冲突（并发层 CAL-03 同结论），真缺口另有 `SCTLR_EL2` 全程未初始化（RC-32）。QEMU 不建模缓存，故本机 rc=0 不构成反证 | P1 必修（建议人工复判是否连 RC-05 升 P0） | `prompt-phase0.md:40`、ADR-004 | 升级人工（判据本身要出需求/ADR 变更）+ 移交开发机修复 |
| 2026-11-28 03:52 | milestone（首轮·环境事实） | 系统一致性 | `/home/nikos/Home/Documents/ARM/DDI0487_M_a_a_a-profile_architecture_reference_manual.pdf`（**版本 M.a.a**，16825 页） | 已出结论 | **本机持有 Arm 官方 ARM ARM 全文 PDF**，三份 reviewer 报告里「本机无官方条文 → 判无法判定」的前提**为假**（U-3/U-4/ND-01/ND-05 均属此类）。提取件在 `../.firecrawl/rc/`（`vtcr_el2_fields.txt`、`xn.txt`、`bbm.txt`、`ctxsync.txt`），可复现脚本 `arm_verify2.py`、`vec.py` 等 | — | code-review-strategy.md §4 门禁优先、§8 取证纪律 | 修复规则：后续轮凡 ARM 寄存器/描述符语义，先查该 PDF 再定级；相应地 U-3/U-4 已由本轮关闭 |
| 2026-11-28 03:52 | milestone（首轮·流程） | 三层全部 | reviewer 的产出落盘方式 | 已出结论 | 上一轮三层报告只在会话里返回、**未落盘**，主会话上下文压缩后第 2、3 份原文不可恢复（transcript 仅存到压缩前）→ 一致性层与并发层本轮由独立 reviewer **重新执行一次**，并改协议：**findings 由 reviewer 自己增量写盘**，主会话只做交叉核对与摘要 | — | code-review-strategy.md §5、§9 证据链 | 修复（协议已写入 [round1/README.md](round1/README.md) 与 §8 模板；本文档 §1 追加禁止项） |
| 2026-11-28 04:05 | milestone（首轮·取证更正 2） | 回归/并发 | 附录 E-11 与 RC-28 的 doctest 计数 | 已出结论 | 实为 **18 单测 ＋ 2 doctest**：`cargo test --workspace` 与随后的 `cargo test --doc --workspace` 各打一次同一批 2 条（`gates/20261128-758a311.log` 行 48/54 与 61/67，`Doc-tests platform_qemu_virt` = 0），被重复计为 4 | 不改结论（RC-28 仍 P1） | prompt-phase0.md §测试与 CI；ADR-006 证据链 | **覆盖 E-11／RC-28 的计数表述**，已写进该 findings 交叉核对第 7 条与交付清单 E1／D3；需求层「doctest 仅 2 条」为准 |
| 2026-11-28 11:11 | milestone（首轮·人工裁决 1） | 白名单 | rules.md §4.1 三条 FP 候选 | 已出结论 | **R-FP-01 批准 → R-001**（只豁免「以 TCR_EL1 布局类推 VTCR_EL2」这一种错误论证，不豁免位段检查本身）；**R-FP-02 批准并收窄 → R-002**（只豁免 Phase 0「未保存 FP/SIMD」这一事实陈述，排除清单版本不一致／谎称已保存／Phase 1 三条情形，Phase 1 开始即失效）；**R-FP-03 驳回**（白名单含义是免报，而该条正确后果是「必须补实测」，已转为 §8 取证纪律） | 生效规则 2 条 | rules.md §1 第 2 条、§3 第 5 类边界 | **首次有规则入 §4**；§4 由「空」变为 R-001／R-002，后续轮次 reviewer 可引用 |
| 2026-11-28 11:11 | milestone（首轮·人工裁决 2） | 隔离语义 | RC-05（XN 落 bit[53]＝RES0）＋ 需求层第 18 行（MemAttr=0 → Device-nGnRnE） | 已出结论 | 两条合并为同一缺陷族 **H-1（stage-2 描述符编码族）**，**升 P0**：隔离属性静默失效，且 Phase 0 验收口径直接依赖 stage-2 属性正确；要求同批修复并同批改掉固化错误编码的单测 | **P0**（覆盖 reviewer 原定的 P1） | ADR-001 故障隔离；`prompt-phase0.md:40`；DDI 0487 Table D8-53／D8-96 | **覆盖并发层 RC-05 与需求层第 18 行的严重度定级**（findings 原文不改，只在此追加裁决）；已在交付清单 §1.1 标 P0 |
| 2026-11-28 11:11 | milestone（首轮·人工裁决 3） | 前置门缺口 | U-1（unsafe 密度）／U-2（许可合规） | 正在查 | 本机补装工具后单独跑这两项，不重跑三层：`reuse 6.3.0`（pip --user）已装，`cargo-geiger`／`cargo-deny` 编译安装中 | — | ADR-005、ADR-011 | 结果另起 §2 行登记（见本表后续行）；交付清单 D-3 同步 |
| 2026-11-28 11:19 | milestone（首轮·人工裁决 3 完成） | 前置门缺口 | U-1（unsafe）／U-2（许可合规） | 已出结论 | U-1：TCB 内 unsafe **全量被构建使用**（hv-core 15/15 函数、290/290 表达式；platform 7/7、120/120；合计 22/410），guest-stub 无 unsafe 但缺 `forbid(unsafe_code)`。U-2：`cargo deny` 因无 `deny.toml` 而 licenses 必红（rc=4），依赖树为空集故 advisories/bans 天然 ok；`reuse lint` 给出 6/77 copyright、1/77 license，NC 衍生物与外部 PDF 仍在 Apache-2.0 仓库内 → **需求层的许可 P0 由文本推断升级为工具实测** | 新增 4 项 P1 动作（F1–F4） | ADR-005 unsafe 圈禁；ADR-011 许可边界；`murus/doc/prompt-phase0.md` 交付物 | **覆盖 §2 的 00:46 行内「G8/G9 无法判定」与一致性层 U-1／U-2**（原行保留）；另暴露两类门禁陷阱：geiger 不带目标会假绿、geiger 报告正常也可能 rc=1（判据取 x/y 不取 rc）→ 已写进 `run-gates.sh` 注释与交付清单 §1.6 |
| 2026-11-28 11:34 | milestone（首轮·取证更正 3，主会话自查） | 本报告自身的计数与统计 | §5「首轮·工具补装后」行的 P1 列 | 已更正 | 该行写作「**23**（19 ＋ F1／F2 两条新 P1）」，而 19 ＋ 2 = **21**，是我自己的算术错误（与被更正的并发层「4 doctest」同类：计数不做复算就会错）。同因漏记的还有定级列：F3 是 P0、F4 是 P2，当时只加 P1 未加 P0／P2 | P1 应为 **21**；P0 应为 **2**（H-1 ＋ F3）；P2 应为 **32**（31 ＋ F4） | §5 统计口径 | **覆盖 §5 的 11:19 行 c5/c4/c6 三列数值**（原行保留，正确值见 §5 新增的 D-4 裁决行）；新增纪律：**任何写进统计表的合计值必须由脚本复算，不得手算** |
| 2026-11-28 11:34 | milestone（首轮·人工裁决 4） | 文档与需求可追溯性 | D-4：`doc-comment` 四要素是否属硬性验收（E1 定级） | 已裁决 | **构成硬性验收项，但按要素分级而非整体定级**。用户意见「Phase 0 是可行性验证，doc-comment 属文档计划，定 P2，后续随进展提升定级」——对「示例（doctest）」要素采纳，对整体不采纳，因为判据原文不支持：① `prompt-phase0.md:91` 位于「### 本阶段必须建立（稳定层）」第 1 条，同节「### 刻意推迟」列的是详细设计／FMEA／FTA／测试规格／RTM 工具，不含 doc-comment；② `prompt-phase0.md:106` 标题即「验收标准（硬性）」，第 6 条（`:112`）明文「CI 中 `missing_docs` lint 与 doctest 强制通过」；③ `requirements.md:31-57` §2 自述兜底机制「缺一 `missing_docs` 之外还要靠 review 与 doctest 兜底」；④ 实测门禁形式已成立：`#![deny(missing_docs)]` × 3 处、`ci.yml:39-40` 的 Doctests 步骤在跑且绿 | 拆分结果：E1 示例覆盖面 **P2**（带 Phase 1 升级触发条件）／E3 Panic 段 **P1**（实测 0 处）／E4 `unsafe` 契约 **P1**（15/17 达标，缺 `boot.rs:45`、`:225` 两个私有项，且 `hv-core/src/lib.rs:25` 的 `allow(clippy::missing_safety_doc)` 关掉了唯一兜底） | E1／E3／E4；ADR-001 免干扰论证、ADR-005 unsafe 圈禁；`rules.md` §3 第 5 类（模板中文段名「# 安全性」vs 工具识别的「# Safety」） | **推翻 §2 决策项 D-4 的原前提**（原行保留于 handoff §2 并就地更正）；handoff §1 动作数 16 → 18；§5 数值按取证更正 3 行修正 |
| 2026-11-28 11:55 | milestone（首轮·交付包变更） | 交付物许可合规（非代码缺陷） | `review/evidence/` 内 10 个 Arm DDI 0487 逐字提取件 | 已执行 | 按方案 1 处理：10 件（`vtcr_el2_fields`、`armarm_vtcr_pages`、`p7634`、`p7656`、`bbm`、`vec`、`ctxlist`、`ctxsync`、`el2pt`、`tval`）从 `evidence/` 移除，改为 `evidence/ARM-SPEC-POINTERS.md`（S-1～S-10：章节号＋表号＋PDF 页码＋本工作区自述结论，零 Arm 原文）；`review/.gitignore` 加排除规则防后续轮次再加回；MANIFEST 重算为 45 项／560.1 KB 并 `sha256sum -c` 全通过。依据：该 PDF 第 ii 页「Non-Confidential **Proprietary** Notice」明文 「No part of this document may be reproduced in any form by any means without the express prior written permission of Arm Limited」，每页页脚重复版权行——**公开可得只表示不受 NDA 约束，不授予再分发权**；且事实与位段数值本身不受版权保护，故改造无损证据强度。② 同时更正一处取证描述：**Table D8-96（MemAttr）从未有提取件**，当时是直接在 PDF 上核对，`evidence/README.md` 早前把它算作提取件内容之一属不准确，已在 POINTERS 的「无提取件」段显式声明 | P1（仅在仓库公开/外发时成立；内部 clone 风险低） | ADR-011 许可边界；`murus/NOTICE`；DDI 0487 第 ii 页 notice；`rules.md` §3 第 5 类（文档声明与实际内容不一致）同族 | **覆盖 §6 出口第 5 条的子项**（原行保留）；因本 review 仓库从未推送远端，采用「amend 唯一提交 ＋ `gc --prune=now`」而非追加删除提交，使 10 个 blob 完全不进历史；复验：`git rev-list --objects --all` 无上述文件名、全仓 blob 内 grep 不到 `===== PAGE 9983 =====`／`PDFPAGE 7092` 等提取件标记 |

## 4. 首轮 review 计划（2026-11-28 00:48 派发，03:52 三层全部出结论；需求层 00:49–01:16，一致性层 02:07–02:33，回归/并发层 02:36–03:45，时间取各 findings 元信息实测值）
范围：Phase 0 骨架全量，对象是 commit 758a311 的**全量代码而非 diff**（仓库只有一个 squash commit）；规模：hv-core 1758 行 + platform-qemu-virt 589 行 + guest-stub 109 行 + 链接脚本与 build.rs 357 行；编排：3 个 agent 各查一层（新会话、新上下文，不带开发过程对话）；主轴：`murus/doc/prompt-phase0.md` 验收标准 7 条；**轮次 = milestone**（无分支可查，见 §3 预检第 6 条）。

**本轮目的不是找 bug，是校准检查规则本身**——统计误报率，据此修 §8 模板表述，再进入常态的按分支 review。

| # | 维度 | 检查主轴 | 状态 |
| --- | --- | --- | --- |
| 1 | 需求正确性 | 验收标准 1–7 逐条映射「代码位置 + 命令/测试名 + 输出证据」；非目标越界扫描；交付物 5 项齐备性 | **已出结论**（标准 1 不满足、2 部分满足、4 部分满足；交付物 5 项齐备、无越界实现） |
| 2 | 需求正确性 | 量化项未被静默降级：三元组 hard-float、toolchain 1.99.1、pl011 0x09000000、RAM 0x40000000、时间片 1 ms、切换次数 ≥ 10、semihosting `SYS_EXIT`、`TEST PASS` | **已出结论**（hard-float/1.99.1/pl011 基址/RAM/≥10 切换/SYS_EXIT 均未降级；**1 ms 时间片实测不成立**，首片恒 0） |
| 3 | 系统一致性 | crate 边界：`hv-core` 无 MMIO 地址与寄存器细节；platform crate 不反向依赖核心内部类型（ADR-002） | **已出结论**（无反向依赖；hv-core 内平台细节以 P2 记录） |
| 4 | 系统一致性 | 上下文保存/恢复逐项比对 prompt-phase0 清单；FP/SIMD 不保存的前提在代码与文档同时可见 | **已出结论**（清单逐项齐备；FP 不保存的豁免双向可见 → 该模式入 rules.md §4.1 候选 R-FP-02） |
| 5 | 系统一致性 | 内存布局单一定义源：分区描述 / 链接脚本 / stage-2 映射 / 共享内存区（四处不得各写一遍） | **已出结论**（**不满足，P1**：四处各写一遍且无任何静态断言） |
| 6 | 系统一致性 | 语言与工具链策略：无 alloc/std/unwind；panic = 记录状态 + wfi；`cfg_attr(ferrocene)` 与 `build.rs` 探测成对；`target-cpu` 未被擅自设置 | **已出结论**（无 alloc/std/unwind、无 `target-cpu`；panic 用 `spin_loop` 非 `wfi` = 静默降级；softfloat 目标仍在 toolchain 清单） |
| 7 | 回归/并发 | barrier 序列完整性：`TLBI` → `DSB ISH` → `ISB`；stage-2 修改的 break-before-make；`VTCR`/`VTTBR`/`HCR` 配置与生效顺序；换 VMID 的失效策略 | **已出结论**（barrier 四项齐备；BBM 与 VMID 失效只可判「疑似」→ SUS-02/SUS-03；`VTCR` 位段争议已证伪） |
| 8 | 回归/并发 | 隐式单核假设清单（Phase 1 SMP 改造点，须显式写出而非留给读者猜） | **已出结论**（14 条 HA-01~HA-14，含失效模式与改造方向；HA-01/02/08 属隔离类，SMP 下即 UB） |
| 9 | 回归/并发 | 跨域事务：环形缓冲读写索引的可见性与更新序；guest 能否伪造索引越界读写核心内存；hypercall 请求/响应原子性；定时器中断与切换的重入窗口 | **已出结论**（RC-23/24 索引与越界、SUS-01 VTTBR↔`CURRENT_CONTEXT` 非原子窗口、SUS-04 相对 reload 吸收漏量子；ND-01 令 SUS-01 只能停在「疑似」） |
| 10 | 回归/并发 | 回归：EL2 自检、BSS 清零、页表构建器纯函数性、调度轮转打印格式、semihosting 退出路径是否被改坏 | **已出结论**（构建器纯函数性与 BSS 清零 OK；RC-05 描述符编码错、RC-15 非 EL2 路径崩、RC-13 致命路径无退出码 = 回归类缺陷） |

## 5. 每轮统计
| 轮次 | 日期 | 报告数 | P0 | P1 | P2 | FP | 白名单命中 | 无法判定 | 待补证实手段 | 规则校准动作 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| milestone 首轮 · 需求正确性 | 2026-11-28 03:52 | 38 | 0 | 9 | 8 | 1 | 0（§4 为空） | 1 + 6 条 U 表 | 20 次连跑统计、真板 UART 复位值、DDI 0487 DS 条文（已闭合） | 模板 §8.1 补「静默降级三档定级」与「量化项须给测量证据」两条；见 findings 规则反馈 |
| milestone 首轮 · 系统一致性 | 2026-11-28 03:52 | 32 | 0 | 6 | 10 | 0 | 0 | 7（U-1~U-7） | geiger/deny 工具、开发机 QEMU 11.1.3 复跑、真板 PL011 复位值、人工中断测试 | §8.2 检查动作 2 增「条件项判法」；新增「告警文本不构成因果证据」取证纪律 |
| milestone 首轮 · 回归/并发 | 2026-11-28 03:52 | 32（+4 疑似 +14 每核假设 +12 实验） | 0 | 6 | 13 | 2 | 0 | 6（ND-01~ND-06） | SMP 故障注入、handler 内清 I 位实验、`CNTPCT` 打点、SCTLR_EL2 复位值 | §8.3 增「ARM 位段两步法」「硬件自动行为须附 RULE 编号」「疑似表补证据列」；区分单核必现 vs 需竞争 |
| **首轮合计** | 2026-11-28 03:52 | **102** | **0** | **21** | **31** | **3** | **0** | **14** | — | 误报 3/102 ≈ 2.9%，全部为「基线引用错误」型（TCR_EL1 类推、Phase 0 豁免项、自我否决候选）→ 按 rules.md §6 判据属**改模板表述，不加新规则** |

| **首轮·人工裁决后** | 2026-11-28 11:11 | 102（行内结论数不变） | **1**（H-1，由 RC-05 ＋ 需求层第 18 行两条 P1 合并升级） | **19** | **31** | **3** | **可用规则 2 条（R-001／R-002）** | 14 → 12（U-1／U-2 转本机补装实测，见 §3 裁决 3） | SMP 故障注入、真板复位值、`cargo geiger`／`deny` 实测 | R-FP-01／02 入 §4，R-FP-03 驳回转纪律；§8.3 第 8 条「计数类证据必须写口径」 |
| **首轮·工具补装后（U-1/U-2 闭合）** | 2026-11-28 11:19 | 102 ＋ 新增 F1–F4 四项门禁动作 | 1（H-1） | **23**（19 ＋ F1／F2 两条新 P1） | 31 | 3 | 2（R-001／R-002） | **12**（14 − U-1 − U-2） | 真板实测（CNTHP PPI、PL011 复位值、SCTLR_EL2 复位值、SMP 故障注入） | 新增纪律：门禁类结论必须写明**调用形态**（target／manifest 粒度／退出码语义），否则「跑过」不等于「跑对」——本轮 `cargo geiger` 的假绿即由此产生 |
| **首轮·D-4 裁决后（含 §5 数值修正）** | 2026-11-28 11:34 | 102 ＋ 动作 16 → 18（E1 拆为 E1／E3／E4） | **2**（H-1 ＋ F3，11:19 行漏记已补） | **21**（19 ＋ F1／F2；修正原写 23 的算术错误） | **32**（31 ＋ F4） | 3 | 2（R-001／R-002） | 12 | 真板实测（CNTHP PPI、PL011 复位值、SCTLR_EL2 复位值、SMP 故障注入） | 新增纪律：**判据分级须核到小节层级**——把章节标题「文档计划」当成「可推迟项」误判了一次硬性验收（详见 §3 的 11:34 裁决行）；统计表合计一律脚本复算 |
「规则校准动作」列填本轮对 §8 模板或 rules.md 的实际修改，空值表示本轮没学到东西。

## 6. 每轮结束的证据链出口
三项动作在每轮收尾时执行，不留到下一轮：
1. **追踪矩阵输入**：§3 的「关联需求/ADR」列整理进 Phase 1 的自动化追踪矩阵（ADR-006）；
2. **FMEA 候选**：所有「疑似竞态 / 疑似乱序」条目连同「证实所需手段」归档，Phase 1 末并入 FMEA 详表；
3. **AoU 修订**：凡"代码正确性依赖环境或硬件前提"的条目，写入仓库内的 `doc/aou-assumptions.md`（该文件被 git 跟踪，**本工作区不直接改它**，只记录待写入项，由开发机侧提交），不要让它留在日志里当结论用。
4. **首轮交付出口（2026-11-28 04:05）**：三份 findings 的 P1 与「移交项」已去重合并为 [handoff-20261128-milestone.md](./handoff-20261128-milestone.md)——21 条 P1 → 15 个动作（A1–A4 隔离语义、B1–B5 致命路径、C1–C2 时序与布局、D1–D3 CI 与测试、E1–E2 文档），另列 4 项待人工裁决、6 项 AoU 待写入、4 条 FMEA 候选与取证产物索引。该文件同样在仓库外，由人取走交开发机；agent 不执行其中任何改动。
5. **交付载体（2026-11-28 11:45）**：`review/` 目录自成 git 仓库，取证产物副本已入库（`evidence/` 43 件产物 ＋ `method/` 2 件（MANIFEST 共 45 项、约 560 KB），含 `MANIFEST.sha256` 与 `evidence/README.md`；`method/` 收 review 策略快照与格式自检脚本），开发机 clone 即可离线核验，不再依赖分析工作区的 `.firecrawl/rc/`。路径换算规则写在 `review/README.md` §3。顺带更正第 4 条的计数：§1 动作已由 15 项增至 **18 项**（D-4 裁决把 E1 拆成 E1／E3／E4），另加 §1.6 的 4 项门禁动作 = 22 项。
   - **第三方逐字文本已排除（同日 11:55 追加执行）**：10 个 DDI 0487 提取件（含 `p7634/p7656/vtcr_el2_fields/armarm_vtcr_pages/bbm/vec/ctxlist/ctxsync/el2pt/tval`）从 `evidence/` 移除，改为 [evidence/ARM-SPEC-POINTERS.md](evidence/ARM-SPEC-POINTERS.md)（表号＋PDF 页码＋本工作区自述结论，S-1～S-10），并在 `review/.gitignore` 加排除规则防回归。依据是该 PDF 第 ii 页「Non-Confidential Proprietary Notice」明文保留复制权——「Non-Confidential」只表示不受 NDA 约束、可公开下载，**不授予再分发权**；放进了 Apache-2.0 仓库就等于替 Arm 授予它从未给出的权利，与 ADR-011 已定 P0 的 CC BY-NC-SA 整理版入库同类。因该仓库从未推送远端，采用「amend 唯一提交 ＋ `gc --prune=now`」而非追加删除提交，使 Arm blob 完全不进历史（验证方法见 §3 的 11:55 行）。同时更正一处取证描述：`Table D8-96`（MemAttr）此前被写成有提取件，实际从未落盘，是在 PDF 上直接核对的——已在 POINTERS 文件显式声明该限制。
## 7. 待办（代码同步后更新）
| 项 | 状态 |
| --- | --- |
| 同步 Phase 0 仓库到本工作区 `murus/` | 已完（main @ 758a311，单 commit） |
| 判据文档 `requirements.md`、`aou-assumptions.md`、`NOTES.md` | 已完（均在 `murus/doc/` 或仓库根，非工作区 `doc/`） |
| 裁决基线唯一化方向（工作区 `doc/` 与 `murus/doc/` 双向漂移，6 份不一致） | **已完**：`murus/doc/` 为唯一判据，工作区 `doc/` 降为起草区 |
| 裁决 `review/` 工件与 `code-review-strategy.md` 的位置 | **已完（两次裁决，最终定在仓库外）**：`./review/` 与工作区 `./doc/`；`murus/.git/info/exclude` 已恢复默认，`murus/` 零改动 |
| 起草区 → 仓库的回流清单（工作区 `doc/project-vision.md` 第 68 行的 review 策略交叉引用；仓库侧 `murus/doc/project-vision.md` 尚无该行） | 待办：由开发机侧决定是否收录；`doc/code-review-strategy.md` 本身不计划入库，除非人改变主意 |
| `review/` 记录的持久化定案 | **已完**：人工交付（用户取走 log/findings 交开发机）；agent 不碰 git |
| 常驻自检：`murus/` 保持只读 = `git status --porcelain -uall` 为 0 行**且** `git diff HEAD` 为 0 行；`--ignored=matching` **允许**只出现 `!! target/`（前置门的构建产物，2026-11-28 实测 59 MiB，属 .gitignore 覆盖范围，不算仓库内容改动）。写操作只落 `./review/` 与工作区 `./doc/` | 常驻；可跑 `.firecrawl/check_review_artifacts.py`（链接可解析 + 表格列数 + 漏字扫描） |
| 工具链 1.99.1 安装 | **已完（2026-11-28 00:40）**：rustc 1.99.1 / cargo 1.99.1，两个 aarch64 none 目标 + llvm-tools 共 9 件全齐（详见 §2.1） |
| 安装 `cargo-geiger`（unsafe 密度监控，ADR-005 要求）与许可证合规工具 | **已完（2026-11-28 11:19，人工裁决 3）**：`cargo-geiger`＋`cargo-deny`（`cargo install --locked`）、`reuse 6.3.0`（pip --user）三项均已装并跑完；U-1／U-2 闭合，结果见 §2 的 11:19 行与 §3 的裁决 3 行；`run-gates.sh` 的 G8／G9 段已按实测重写（原写法会得假绿） |
| 本机 Arm 官方规范库存（2026-11-28 03:52 发现） | `/home/nikos/Home/Documents/ARM/DDI0487_M_a_a_a-profile_architecture_reference_manual.pdf`（M.a.a）+ 同目录 Cortex/CMN/AAPI 文档若干；后续轮次 ARM 语义类条目一律先查该 PDF 定级，不得再以「无条文」判无法判定 |
| 前置门首跑并归档到 §2（附 QEMU/工具版本） | **已完（2026-11-28 00:46）**：G1 build / G2 units / G3 doctest / G4 fp-audit 全绿；G5 test-run 有一次超时异常（见 §3）；G7 clippy 共 7 条 lint；G8 geiger、G9 许可合规 = 无法判定。原始日志 `gates/20261128-758a311.log` |
| 首轮三层 review（§4）+ 独立复核 §3 预检 7 条 | **已完（2026-11-28 03:52）**：三份 findings 全部由 reviewer 自行落盘（requirement 190 行 / consistency 112 行 / regression-concurrency 150 行）；合计 102 条结论、P0 0、P1 21、FP 3。预检 7 条中许可 P0 经需求层独立复述仍成立，其余见 §3 各行 |
| 首轮后按误报率修订 §8 模板表述 | **已完**：11 项校准已写入 [../doc/code-review-strategy.md](../doc/code-review-strategy.md) §8.1/§8.2/§8.3 与 §4；两条 FP 候选进 [rules.md](./rules.md) §4.1 待人工批准（agent 未自行入 §4） |
| 首轮 findings 格式自检与修正（2026-11-28 04:01） | **已完**：并发层报告 11 处列数错位已修正（7 行 code span 内裸竖线转义 ＋ 反馈表补 `#` 列），纯格式修正不动文字，已在该文件末尾附声明；`findings/_template.md` 反馈表同步补 `#` 列；自检脚本已扩到 findings 与 packets，并修正两处自身误报（转义竖线被计为列分隔符、`中-空格-中` 降级为 warning）。当前 problems 0 / warnings 5（5 条均为中文间语义空格，人工判读为正常） |
