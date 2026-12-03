# 第七轮 · develop 修复核实（round-6 三步施工）

> 本文件是对 [../handoff-20261203-round6.md](../handoff-20261203-round6.md) §2 三步施工（N-29、N-30 两落点）的**修复核实**。
> 判定口径沿用四档（已修／部分／未修〔修法缺陷〕／判据失效）；闭合判据按反向注入验（改回另一侧必有一处失败、恢复后必全绿）；
> 所有变异先确认「变异体确实生效」再取数（CAL-14）。

## 元信息
| 项 | 值 |
| --- | --- |
| 检查维度 | 三层合并（判据正确性＝第 1 层；§6 文本与 doc 段语义＝第 2 层；交付证据与门禁＝第 3 层） |
| 轮次 | milestone（第七轮 · 修复核实） |
| 被审仓库与范围 | `murus/` @ **0628e91**（分支 `develop`，与 `origin/develop` 同步，`git status --porcelain -uall` 命中 **0**）；对比基线 **6bc9193**（第六轮被审），间隔 **1 提交／2 文件／＋7 −7 行**；提交 `0628e91`（20:18:20 +0800，`fix: close round-6 review`） |
| 需求基线版本 | `murus/doc/`（与代码同 commit）。本轮被改动的判据行：`doc/requirements.md:120`（§6.2 trap 类行）、`:126`（§6.3 首句）；`crates/hv-core/src/boot.rs:297-301`（el2 段）、`:312-316`（lower 段） |
| 前置门状态 | G1–G7b 全 0、G5b 3/3、G6 五模式全命中且失败关键字 0、G8 三 crate 表值取数（rc=1 属 benign，判据取表）、**G9a 本轮在线四段全 ok（rc=0，advisories 首次可判）**、G9b reuse 61/61。原始日志 [../gates/20261203-0628e91.log](../gates/20261203-0628e91.log)；工具版本 rustc／cargo 1.99.1、QEMU 10.2.2、cargo-geiger 0.14.0、gdb-multiarch 12.1、cargo-deny、reuse |
| agent 独立性 | **同会话（独立性降级）**：与制定 round-6 清单同一会话。缓解：全部结论对 0628e91 重新实测；开发机自报的 grep／doctest／geiger／test-run 结果一律本机重跑复验，不引用其结论 |
| 检查起止时间 | 2026-12-03 20:19–20:30（起＝开轮只读核对开始，无独立时钟记录；门禁日志首个时间戳 20:23:37；止＝本行撰写时 `date` 实测） |

## 1. 结论速览
- **汇总数复算**（[../evidence/r7_tally.sh](../evidence/r7_tally.sh) 从本文件明细表机判，实测输出）：
  ```
  §2 round-6 三步施工    已修 3  部分 0  未修 0  行数 3
  §4 本轮新增发现         N 行数 0
  §6 无法判定            行数 3
  现场复算                E1 47／28／19  单数 0  中文段 0  TAB 0  gates 非 0 行 0
  反向注入证据            RED 3  restore-GREEN 3
  期望值对照：15 项全 ok（脚本 rc=0）
  ```
- round-6 三步：**已修 3**（步 1、步 2、步 3 全部闭合）。
- **N-29、N-30 全部关闭** ⇒ [../open-items.md](../open-items.md) §1 当前开放项**全部归零**（0 条开放 N；E1／F4 已于第六轮整行关闭）。
- **本轮无新增开放缺陷**（P0／P1／P2／P3 均 0）；新增方法记录 1 条（CAL-18，§7）。无新 handoff 施工项。
- 范围外同族清扫（`el2_unexpected_handler` 段，超出 handoff 步 2 ② 的 lower 落点）判定**合理**（§2.1）：同一 N-30 缺陷族、收紧而非放松声明、提交信息显式自报（"Same-pattern sweep, reported rather than silent"）、无其它相邻正文改动。
- `murus/` 全程只读：文案项反向注入只在 `/tmp/mut7`（`requirements.md`、`boot.rs` 两文件副本）进行；交付前复测 `git status --porcelain -uall` 仍为 **0 行**。

## 2. round-6 三步施工逐项核对表
| 步 | 动作 | 判定 | 实测证据（文件:行 ＋ 运行） | 缺口 |
| --- | --- | --- | --- | --- |
| 1 | **N-30① §6.3 首句措辞**：三条命令 → 三条 grep 命令（`--list` 另行验证 19） | **已修** | `requirements.md:126` 新句「三条 grep 命令的输出必须与下面的构成逐项相等（`cargo test --doc -- --list` 另行验证 doctest 数为 19）」。正向：`grep -c '三条 grep 命令'`＝**1**、原句 `grep -c '三条命令的输出必须'`＝**0**。**反向（M-p）**：副本改回原句 ⇒ 前者 0／后者 1 ⇒ 断言红（[../evidence/r7_mut_doc.out](../evidence/r7_mut_doc.out)）；恢复 ⇒ 绿。E1 三口径与 `--list` 不变（47／28／19、19） | 无 |
| 2 | **N-30② trap 覆盖声明修正**：§6.2 trap 行分项＋`boot.rs` lower 段改写 | **已修** | `requirements.md:120` 改为「向量表接线由 `make test-run` 覆盖；`hv_sync_handler` 的 stage-2 fault 路径另由 `make test-inject` 覆盖；`el2`／`lower` unexpected 为防御路径，两条用例均不触发」；`boot.rs:312-316` 改为「wired into the lower-EL FIQ/SError vector … defensive path: no test triggers it … exercised only on hardware」。正向：`grep -c '防御路径'`＝**1**、`boot.rs` 与全仓 `Exercised by`＝**0**、旧句式 `test-run（QEMU）与`＝**0**。**反向（M-q／M-r）**：§6.2 改回旧句 ⇒ `防御路径` 0 ⇒ 红；lower 段改回旧句 ⇒ `Exercised by` 1 ⇒ 红；各自恢复 ⇒ 绿。E1 不变 | 无（el2 段范围外清扫见 §2.1） |
| 3 | **N-29 交付证据补齐**：三项命令原文＋rc | **已修** | `0628e91` 提交信息：① TAB 三形态——handoff 原式 `grep -rnP '\t'` rc=**2**（BSD grep 无 `-P`，如实记录不可执行）→ `grep -rn $'\t'` 输出 0、rc=**1**（no match 语义已注明）→ perl 独立交叉 0、rc=**0**；② JSON 硬门（`ci.yml:191-211` verbatim）`forbids_unsafe all True: 1` rc=**0**，反向 `{"forbids_unsafe": false}` ⇒ AssertionError `[False]` rc=**1**、`{}` ⇒ `[]` rc=**1**；③ 反向三向（`/tmp/mut6` 隔离副本、rsync `--exclude target`、变异先验证生效）：M-a 46／28／18／单数 1、`--list` 19；M-b 47／28／19、`--list` 18；M-c 46／27／19；恢复 47／28／19、`--list` 19，各附 rc=**0**；并引用 CAL-17（`if cmd; then r=0; else r=$?; fi`，不用 `cmd; echo $?`）。判据「三项均出现命令原文＋rc＋关键输出行」⇒ 满足 | 无 |

### 2.1 范围外同族清扫（`el2_unexpected_handler` 段）
| 落点 | 判定 | 说明 |
| --- | --- | --- |
| `boot.rs:297-301` el2 段：「Exercised by the EL2 vector-table wiring in `make test-run`」→「Defensive path: no test triggers it; the vector-table wiring itself is covered by `make test-run`」 | **合理（自报）** | ① 属 N-30② 同一缺陷族（findings round6 §4 的问题陈述点名 el2 与 lower 两个 handler；handoff 步 2 的落点只写了 lower 段）；② 方向为收紧声明（旧句把「向量表接线」当「handler 被执行」，与 N-19「阈值恒绿」同型），不放松任何门禁；③ 提交信息显式报告（"Same-pattern sweep, reported rather than silent"），非静默扩面；④ 全仓旧句式残留 0，E1 计数不变。与 handoff §0 第 4 条「不顺手改动相邻正文」的张力成立但可接受——被改的是同族缺陷句，不是无关相邻正文 |

## 3. 反向注入与两向自证（本轮实跑）
| 编号 | 变异（`/tmp/mut7` 副本） | 期望 | 实测 |
| --- | --- | --- | --- |
| M-p | §6.3 新句 → 旧句「三条命令的输出必须与……」 | `三条 grep 命令` 0／旧句 1 ⇒ 红 | RED（mutant killed）→ 恢复 GREEN |
| M-q | §6.2 trap 行 → 旧句「由 `make test-run`（QEMU）与 `make test-inject`（故障注入）覆盖」 | `防御路径` 0 ⇒ 红 | RED → 恢复 GREEN |
| M-r | `boot.rs` lower 段 → 旧句「Exercised by `make test-run`…」 | `Exercised by` 1 ⇒ 红 | RED → 恢复 GREEN |

全部输出见 [../evidence/r7_mut_doc.out](../evidence/r7_mut_doc.out)（md5 `a3fb27d3f042c51359eb183445bb0e57`）；副本文件拷贝自 0628e91，脚本先断言正向基线全绿再变异。

## 4. 本轮新增发现
**无新增开放缺陷**（P0 0／P1 0／P2 0／P3 0）。方法记录见 §7（CAL-18，不产生开放项、不派活）。

## 5. 门禁与执行器
| 门 | 结果 | 关键读数 |
| --- | --- | --- |
| G1 build | 0 | 0 warnings |
| G2 units | 0 | 24 passed（含 `self_switch_does_not_count`） |
| G3 doctests | 0 | 19 passed |
| G4 fp-audit | 0 | 0 FP/SIMD |
| G5 test-run | 0 | `TEST PASS (switches = 12)` |
| G5b 复跑 ×3 | 0／0／0 | TEST_PASS 计数 2／3／4（累计行） |
| G6 输出断言 | 全命中 | 5 个模式全命中；失败关键字 0 行 |
| G7a／G7b clippy | 0／0 | `-D warnings` 两向 |
| G8 geiger | 表值判据 | hv-core `17/17 390/390 ☢️`；platform `9/9 140/140 ☢️`（合计 `26/26 530/530`）；guest-stub `0/0 0/0 🔒`（rc=1 属 benign warnings，不判红；JSON 硬门另判） |
| G9a deny | **0（在线四段全 ok）** | `advisories ok, bans ok, licenses ok, sources ok`——本轮本机在线拉取 RustSec DB 成功，第六轮的「advisories 无法判定」就此解除；开发机侧以 `--offline`（本地 DB 缓存）同判 rc=0 |
| G9b reuse | 0 | 61/61 |

**执行器注意（CAL-16 延续）**：首跑前确认 `CARGO_BUILD_TARGET` 未残留（本轮实测 `unset`）；门禁以 `env -u CARGO_BUILD_TARGET bash review/run-gates.sh` 一次跑通，rc 摘要 7 行全 0。

## 6. 无法判定
1. **CI 端真实执行**（GitHub Actions runner）：未实跑；以 CI 命令原文在本机等价复现（含 geiger ASCII 记录型步骤语义）。
2. **真板类**（内存类型效果、CNTHP PPI 路由、PL011／SCTLR_EL2 复位值）：QEMU 不建模，留 Phase 1 硅片核对。
3. **开发机侧 geiger 复跑**：其 gate sweep 未列 geiger；该判据由 review 侧 G8 表值（本节）＋CI JSON 硬门（硬门 1）承担，无缺口，但开发机侧数值本轮无第二来源。

（第六轮「G9a advisories 网络不可达」一项本轮已翻绿：见 §5，open-items §3 对应行同日移除。）

## 7. 规则校准（CAL）
- **CAL-18（handoff 复验命令的可移植性与 rc 语义）**：handoff round6 §3 的 TAB 命令使用 GNU `grep -P`，在开发机 macOS 的 BSD grep 上直接 `invalid option -- P`（rc=2）——「原文照抄」在该环境不可执行，须给 POSIX 通用式（`grep -rn $'\t'` 或 perl）或注明依赖 GNU grep。另：`grep -c` 无匹配时 rc=1 属正常语义（命中数 0），证据记录必须写明「1 = no match」而非把 rc=1 当失败；JSON 反向用例的 rc=1 才是真失败。自此我方 handoff 模板的复验命令一律给通用式并标注期望 rc 语义。

## 8. 取证产物索引
| 文件 | 内容 |
| --- | --- |
| [../evidence/r7_mut_doc.out](../evidence/r7_mut_doc.out) | M-p／M-q／M-r 文案项反向注入：正向基线绿、变异红、恢复绿（含 lower 段终态原文） |
| [../gates/20261203-0628e91.log](../gates/20261203-0628e91.log) | G1–G9b 全套原始日志（含 G8 三 crate 表格、G5b 三次复跑、G9a 在线四段 ok） |
| [../gates/20261203-0628e91.log.rc](../gates/20261203-0628e91.log.rc) | 7 行门禁 rc 汇总（全 0） |
| [../evidence/r7_tally.sh](../evidence/r7_tally.sh) | 本文件 §1 汇总数与明细表的机判绑定（10 项期望） |

## 9. 口径差异与对账说明
- E1 三口径 **47／28／19** 与 `--list` **19** 逐项复跑不变；§6.1 表 8 行 19 项（1＋3＋1＋1＋5＋6＋1＋1）与 `--list` 继续**逐项**相等。
- §6.2 的 28 项降级名单、§6.3 构成式均未改动（本轮 diff 只触及 §6.2 trap 行与 §6.3 首句的措辞）。
- 本轮无口径变更；第五轮 §9 的「旧 25 作废、pub fn 46」与第六轮 §9 的两条继续有效。
