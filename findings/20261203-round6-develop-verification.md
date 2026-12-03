# 第六轮 · develop 修复核实（round-5 五步施工 ＋ 两个 handoff 外提交）

> 本文件是对 [../handoff-20261202-round5.md](../handoff-20261202-round5.md) §2 五步施工的**修复核实**，
> 并追加核实开发机在 handoff 之外自主提交的两处工具/CI 改动（`f3e1b3d`、`6bc9193`）。
> 判定口径沿用四档（已修／部分／未修〔修法缺陷〕／判据失效）；闭合判据按反向注入验（改掉另一侧必有一处失败、恢复后必全绿）；
> 所有变异先确认「变异体确实生效」再取数（CAL-14）。

## 元信息
| 项 | 值 |
| --- | --- |
| 检查维度 | 三层合并（判据正确性＝第 1 层；E1 覆盖表与 doc 段语义＝第 2 层；门禁、注入与工具链＝第 3 层） |
| 轮次 | milestone（第六轮 · 修复核实） |
| 被审仓库与范围 | `murus/` @ **6bc9193**（分支 `develop`，与 `origin/develop` 同步，`git status --porcelain -uall` 命中 **0**）；对比基线 **a1efb21**（第五轮被审），间隔 **3 提交／5 文件／＋86 −30 行**；提交 `2cc6c39`（N-25～N-28 主修复）、`f3e1b3d`（注入脚本 gdb 查找扩展）、`6bc9193`（geiger ASCII 审计步骤改为记录型） |
| 需求基线版本 | `murus/doc/`（与代码同 commit）。本轮被改动的判据行：`doc/requirements.md:35-56`（模板段名）、`:95-137`（§6 E1 覆盖表与对账口径）——均按「改法依据」复核 |
| 前置门状态 | G1–G7b 全 0、G5b 3/3、G6 五模式全命中且失败关键字 0、G8 三 crate 表值取数（rc=1 属 benign，判据取表）、G9b reuse 0；G9a advisories 段网络不可达判「无法判定」，licenses 段离线 rc=0。原始日志 [../gates/20261203-6bc9193.log](../gates/20261203-6bc9193.log)；工具版本 rustc／cargo 1.99.1、QEMU 10.2.2、cargo-geiger 0.14.0、gdb-multiarch 12.1、cargo-deny、reuse |
| agent 独立性 | **同会话（独立性降级）**：与制定 round-5 清单同一会话。缓解：全部结论对 6bc9193 重新实测；开发机自报的 grep／doctest／geiger 结果一律本机重跑复验，不引用其结论 |
| 检查起止时间 | 2026-12-03 15:39–15:45（起＝门禁日志首个时间戳（静态核对在其前开始，无独立时钟记录）；止＝本行撰写时 `date` 实测） |

## 1. 结论速览
- **汇总数复算**（[../evidence/r6_tally.sh](../evidence/r6_tally.sh) 从本文件明细表机判，实测输出）：
  ```
  §2 round-5 五步施工    已修 4  部分 1  未修 0  行数 5
  §2.1 handoff 外提交    合理 2  行数 2
  §4 本轮新增发现        P2 0    P3 2   行数 2
  §6 无法判定            行数 3
  现场复算：E1 47／28／19；gates rc 7 行全 0
  期望值对照：17 项全 ok（脚本 rc=0）
  ```
- round-5 五步：**已修 4、部分 1**（步 5 流程证据缺 3 项，N-29）。
- **N-25～N-28 全部关闭** ⇒ open-items 中 **E1 整行关闭、F4 整行关闭**。
- **本轮新增 2 条 P3**：N-29（步 5 交付证据缺 TAB／JSON 硬门／逐条 rc）、N-30（§6 文本精度：三条命令 vs 四条、两条防御性 handler 的覆盖声明过宽）。无 P0／P1／P2 新增。
- 两个 handoff 外提交判定：**合理、未弱化门禁**（§2.1）——`f3e1b3d` 只扩展 gdb 候选并增加可执行性检查（CI 路径不变、`GDB=/nonexistent` 实测 rc=1、下游 QEMU_RC 断言仍在）；`6bc9193` 把 ASCII geiger 审计改为记录型，其上级强制门（JSON `forbids_unsafe`＋集合相等）原文未动，本机复现「ASCII rc=1／JSON 判定绿」成立。
- `murus/` 全程只读：变异全部在 `.firecrawl/rc/mut6`（grep 级）与 `.firecrawl/rc/mut6src`（cargo 级，`CARGO_TARGET_DIR` 复用 `murus/target`）进行；交付前复测 `git status --porcelain -uall` 仍为 **0 行**。

## 2. round-5 五步施工逐项核对表
| 步 | 动作 | 判定 | 实测证据（文件:行 ＋ 运行） | 缺口 |
| --- | --- | --- | --- | --- |
| 1 | 4 个 handler 补书面降级（N-25） | **已修** | `boot.rs:194-198`（`hv_sync_handler`）、`:270-274`（`hv_irq_handler`）、`:297-301`（`el2_unexpected_handler`）、`:312-316`（`lower_unexpected_handler`）各加 `# Examples` 段，均插在 `# Safety` 之前、**无可执行围栏**。正向：4 段齐、`cargo test --doc -- --list` 仍 **19**（降级不产生 doctest）。**反向（M-c）**：副本删 `lower_unexpected_handler` 段 ⇒ `47→46`、列 0 `28→27`（[../evidence/r6_mut_ac.out](../evidence/r6_mut_ac.out)）；恢复 ⇒ 47／28／19 | 无（段内覆盖措辞另记 N-30） |
| 2 | 统一命名与对账等式（N-26） | **已修** | `stage2.rs:111` 单数→复数。§6.1 标题 19 项，表 8 行合计 19 项，与 `--list` 19 条**逐项相等**（Partition struct 1＋VmId 3＋GuestContext 1＋Access 1＋Partition 方法 5＋Scheduler 6＋Stage2Builder 1＋MemoryLayout 1）。§6.2 三类 20＋4＋4＝28，28 个名单逐一在源码有段且无围栏（脚本核对 28/28）。§6.3 三 grep＝47／28／19，构成式 `47 = 28（19 asm-MMIO + 4 入口 + 4 trap + 1 struct doctest）+ 19（18 fn doctest + 1 restore_and_eret 降级）`，两处混装与实际归属一致（`partition.rs:64` 围栏、`context.rs:136` 无围栏）。**反向三向**：M-a build 回单数 ⇒ `46/28/18`（[../evidence/r6_mut_ac.out](../evidence/r6_mut_ac.out)）；M-b Partition 围栏改 text ⇒ `18 tests, 0 benchmarks`（[../evidence/r6_mut_b.out](../evidence/r6_mut_b.out)）；M-c 见步 1。恢复后 47／28／19 | 无（§6.3 首句措辞另记 N-30） |
| 3 | 模板段名统一（N-27） | **已修** | `requirements.md:35-56` 模板改为 `# Behavior`／`# Examples`／`# Safety`／`# Panics` 四个英文段名，并加注「段名一律英文（rustdoc 只识别英文节名），正文可用中文；中文节名与单数形式均不合规」。全作用域 `grep '# 示例' crates doc tools Makefile .github`＝**0**；`/// # Example$`＝**0**；TAB 缩进＝**0** | 无 |
| 4 | CI 注释补白名单（N-28） | **已修** | `ci.yml:213-220` 注释点名 `ALLOWED_CRATES`（`:218`）并说明「拒绝清单中 crate 不在白名单的行，即使代码与清单同改」；`tools/unsafe_check.py:45` 定义、`:170-171` 拒绝逻辑均可在注释所指位置 grep 到。门禁运行 `OK: 61 unsafe sites` rc=0 | 无 |
| 5 | 流程项：交付清扫证据与验证日志 | **部分** | `2cc6c39` 提交信息附 13 条验证（grep 4 条＋`# 示例` 0＋doctest `--list` 19／`--workspace` 19 passed＋单测 24＋build 0 warnings＋clippy 两向 0＋unsafe_check 61＋fp-audit 0＋reuse 61/61＋test-run PASS）与反向三向结果值；`f3e1b3d` 补了 test-inject 与 GDB 缺省分支。**仍缺**：① TAB 检查（handoff §3 明列）；② JSON 硬门（guest-stub `forbids_unsafe`）复验；③ 逐条「命令原文＋rc」——多数只写结果值，反向三向无命令与 rc。判据「缺一即未闭合」⇒ 部分（N-29，P3） | 记为 N-29 |

### 2.1 handoff 外提交核对（`f3e1b3d`、`6bc9193`）
| 提交 | 判定 | 实测证据 | 风险说明 |
| --- | --- | --- | --- |
| `f3e1b3d` 注入脚本 gdb 查找扩展 | **合理** | `inject-stage2-fault.sh:45-63`：`GDB` 环境变量优先，否则按 `gdb-multiarch → aarch64-elf-gdb → aarch64-none-elf-gdb → aarch64-linux-gnu-gdb → gdb` 查找，缺则 rc=1、非可执行 rc=1、命中打印 `using gdb:`。实测：`GDB=/nonexistent/gdb` ⇒ `error: … is not executable` rc=1；`make test-inject` ⇒ `using gdb: /usr/bin/gdb-multiarch`、`guest fault vm0 ec=0x24`、`TEST FAIL (vm halted = 0x1, switches = 5)`、`PASS` rc=0（[../evidence/r6_inject.out](../evidence/r6_inject.out)） | gdb 调用失败仍 `\|\| true` 是**既有行为**（a1efb21 同文），下游 `QEMU_RC != 4 ⇒ exit 1` 与日志断言兜底；CI 首选仍 `gdb-multiarch`，未改 ci.yml |
| `6bc9193` geiger ASCII 步骤改记录型 | **合理，未弱化门禁** | `ci.yml:175-189` ASCII 三 crate 改为 `\|\| echo "note: geiger exited $? …"`；紧随其后的 F4 硬门 1（JSON `forbids_unsafe`，`:191-211`）与硬门 2（`unsafe_check.py` 集合相等，`:213-222`）**原文未动**。本机复现其声明：guest-stub ASCII `rc=1`（`error: Found 3 warnings`，三类 benign「never scanned」），JSON 判定 `forbids_unsafe all True: 1` rc=0（[../evidence/r6_geiger_ascii_json.out](../evidence/r6_geiger_ascii_json.out)）；`cmd \|\| echo "$?"` 语义实测捕获真实 rc（1／7） | 风险：geiger 缺失或编译失败也会被 ASCII 步骤吞掉——但同一 crate 的 JSON 硬门会失败（`cargo geiger` 不可用同样失败），强制门仍有效；G8 表格三 crate 密度与本轮一致（§5） |

## 3. 反向注入与两向自证（本轮实跑）
| 编号 | 变异（隔离副本） | 期望 | 实测 |
| --- | --- | --- | --- |
| M-a | `stage2.rs` build 的 `    /// # Examples` → 单数 | `46/28/18`、单数 1 | 46／28／18、单数 1（`r6_mut_ac.out`） |
| M-b | `partition.rs:64` Partition 围栏 ` ``` ` → ` ```text ` | doctest 列表 18 | `18 tests, 0 benchmarks`（`r6_mut_b.out`） |
| M-c | 删 `lower_unexpected_handler` 的 `# Examples` 段 | `46/27/19` | 46／27／19（`r6_mut_ac.out`） |
| 恢复 | 每步后 `mut6.py restore` | 47／28／19 | 47／28／19（三次） |

**变异先验证生效**（CAL-14）：首轮 heredoc 写脚本被沙箱拦截，计数未变（47），确认变异体不存在后改用脚本文件重跑，计数变化本身即「变异已生效」的证据；未把 47 当作「判据失效」。

## 4. 本轮新增发现
| ID | 等级 | 问题 | 关闭判据（可机判） |
| --- | --- | --- | --- |
| N-29 | P3 | 步 5 交付证据仍缺 3 项：TAB 检查、JSON 硬门复验、逐条「命令原文＋rc」；反向注入只给结果值（无命令、无 rc） | 交付说明出现 handoff §3 的 TAB 命令与 JSON 硬门命令原文＋rc；反向三向各附命令与 rc。作用域：`2cc6c39` 提交信息或等价交付说明 |
| N-30 | P3 | §6 文本两处精度问题：① §6.3 首句「三条命令的输出必须与……构成逐项相等」，示例实际列 4 条命令（3 grep＋`cargo test --doc -- --list`）；② §6.2 trap 类称 4 项「由 `make test-run` 与 `make test-inject` 覆盖」，其中 `el2_unexpected_handler`／`lower_unexpected_handler` 在两条测试路径均不触发（`vectors.rs:105,113` 仅向量表 `bl` 引用，无注入点），`boot.rs` 的 lower 段「Exercised by `make test-run`」亦失实 | ① 首句改为「三条 grep 命令」或把 `--list` 纳入句式；② trap 类改为「向量表接线由 test-run 覆盖；`hv_sync_handler` 另由 test-inject 覆盖；el2／lower unexpected 为防御路径、无端到端用例」，或补注入点并给出实测日志 |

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
| G8 geiger | 表值判据 | hv-core `17/17 390/390 ☢️`；platform `9/9 140/140 ☢️`；guest-stub `0/0 0/0 🔒`（rc=1 属 benign warnings，不判红；JSON 硬门另判） |
| G9a deny | licenses 离线 0；advisories 无法判定 | `licenses ok`（[../evidence/r6_deny_licenses_offline.log](../evidence/r6_deny_licenses_offline.log)）；`gnutls_handshake` 拉取 RustSec 失败 |
| G9b reuse | 0 | 61/61 |

**执行器注意（CAL-17）**：`cmd; echo $?` 写在 `set -e` 脚本里会因 `cmd` 失败而中断子 shell，`$?` 输出为空——本轮 geiger `ascii-rc` 首次记录为空即此故；rc 捕获一律用 `if cmd; then r=0; else r=$?; fi` 或先 `set +e`。

## 6. 无法判定
1. **G9a advisories 段**：`cargo deny check` 需拉 RustSec advisory DB，本机网络握手失败（`gnutls_handshake`）；licenses 段已离线判定为绿。
2. **CI 端真实执行**（GitHub Actions runner）：未实跑；以 CI 命令原文在本机等价复现（含改动后的 geiger ASCII 步骤语义）。
3. **开发机侧环境**：本轮开发机已用 aarch64-elf-gdb 实跑 test-inject（见 `f3e1b3d` 提交信息），本机以 gdb-multiarch 复跑一致。

## 7. 规则校准（CAL）
- **CAL-17**：在 `set -e` 脚本里用 `cmd; echo $?` 捕获退出码，`cmd` 失败会直接终止子 shell，导致 rc 记录为空/丢失（本轮 geiger ASCII 首次记录复现）。re 捕获必须写成 `if cmd; then r=0; else r=$?; fi`，或在该段先 `set +e`；记录型步骤（允许失败）尤其易中招。

## 8. 取证产物索引
| 文件 | 内容 |
| --- | --- |
| [../evidence/r6_mut_ac.out](../evidence/r6_mut_ac.out) | M-a（单数化）与 M-c（删 handler 段）的变异／恢复计数，含期望断言 |
| [../evidence/r6_mut_b.out](../evidence/r6_mut_b.out) | M-b：Partition 围栏改 text 后 `cargo test --doc --list` = `18 tests, 0 benchmarks` |
| [../evidence/r6_inject.out](../evidence/r6_inject.out) | `make test-inject` 全输出（using gdb／guest fault ec=0x24／TEST FAIL switches=5／PASS） |
| [../evidence/r6_geiger_ascii_json.out](../evidence/r6_geiger_ascii_json.out) | guest-stub ASCII rc=1 与 JSON `forbids_unsafe` 判定绿的对照 |
| [../evidence/r6_deny_licenses_offline.log](../evidence/r6_deny_licenses_offline.log) | `cargo deny --offline check licenses` → `licenses ok` rc=0 |
| [../gates/20261203-6bc9193.log](../gates/20261203-6bc9193.log) | G1–G9b 全套原始日志（含 G8 三 crate 表格与 G5b 三次复跑） |
| [../gates/20261203-6bc9193.log.rc](../gates/20261203-6bc9193.log.rc) | 7 行门禁 rc 汇总（全 0） |

## 9. 口径差异与对账说明
- §6.1 表 8 行合计 19 项（`Partition` struct 单列 1 行、Partition 方法合 1 行），与 `cargo test --doc -- --list` 的 19 条**逐项**相等，非仅计数相等。
- §6.2 的 28 项名单经脚本逐名核对（28/28 有段且无围栏）；其中 `restore_and_eret` 位于 `extern "C"` 块内、缩进 4，是「降级在缩进 4」的唯一成员；列 0 的唯一 doctest 是 `Partition` struct（`partition.rs:64`）。
- 本轮无口径变更；第五轮 §9 的「旧 25 作废、pub fn 46」继续有效。
