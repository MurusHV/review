# 第八轮 · release 合并后核实（`murus/` main @ `e11b08b`，tag `v0.2.0`）

> 被审：`murus/` **main @ e11b08b**（`Merge branch 'release/0.2.0'`，2026-12-03 20:48:16 +0800；第一父 `758a311`＝`v0.1.0`，第二父 `19baa86`＝release 顶）。
> 基线：`0628e91`（第七轮核实点，现为 `e11b08b` 的祖先）；release 净改动 **9 文件／＋201 −44**。
> 判据：`murus/doc/` 与仓库内文档；`murus/` 全程只读（`git status --porcelain -uall` 0 行、`git diff HEAD` 0 行）。
> 轮次性质：**合并后核实**（策略 §2 第 6 条「合并后/里程碑再跑」），非新施工核实；round-7 收口后开发机执行 release 动作。

## 1. 结论速览

本轮无新增 N（P0–P3 均 0），release 三提交全部判合理，前七轮结论在 main 树上保持。汇总块与 `evidence/r8_tally.sh` 输出逐字一致：

```
§2 合并结构            成立 5  行数 5
§3 release 三提交      合理 3  行数 3
§4 门禁表              行数 12
§5 抽查表              行数 8
§6 无法判定            行数 3
现场复算                E1 47／28／19  单数 0  中文 0  TAB 0  --list 19  unsafe 1  gates 非 0 行 0
merge 核验              merge 树 0  main=develop 0  净改动 9  inject PASS 3
期望值对照：20 项全 ok（evidence/r8_tally.sh，脚本 rc=0）
```

## 2. 合并结构核验

| # | 核验项 | 命令（要点） | 实测 | 判定 |
| --- | --- | --- | --- | --- |
| 1 | merge 未引入冲突解决改动 | `git diff 19baa86 e11b08b` | 0 行（merge 树＝release 顶树） | **成立** |
| 2 | main 与 develop 同树 | `git diff 714b670 e11b08b` | 0 行（回合并后两分支树一致） | **成立** |
| 3 | 已核内容未被改写 | `git merge-base --is-ancestor 0628e91 e11b08b` | yes；`0628e91` 为 `e11b08b` 祖先 | **成立** |
| 4 | tag 指向与类型 | `git cat-file -t v0.2.0`；`git rev-parse v0.2.0^{}` | `tag`（annotated）；`e11b08b`；`v0.1.0` 仍在 `758a311` | **成立** |
| 5 | release 未触碰门禁面 | `git diff 0628e91 e11b08b -- .github crates tools doc/requirements.md` | 仅 `tools/inject-stage2-fault.sh`（见 §3 第 2 行）；**ci.yml／crates／白名单／§6 判据 0 行改动** | **成立** |

## 3. release 三提交审查（0628e91..e11b08b）

| 提交 | 性质 | 判定 | 依据 |
| --- | --- | --- | --- |
| `588d9e6` docs: align README/CONTRIBUTING/NOTES | 发布前文档对齐（5 文件） | **合理** | README 的质量门禁表与 `ci.yml` 步骤逐项对应（build／unit／doctest／clippy×2／fp-audit／test-run／test-inject／deny／unsafe_check／geiger 硬门／reuse），文中「24 项」「19 项」「61 处」与本轮现场复算一致；CONTRIBUTING 的 git-flow（release 自 develop 分出、`--no-ff` 到 main、annotated tag、`--no-ff` 回 develop）与实际提交历史一致；NOTES 的 `-m $(RAM_MIB)` 与 `tools/ram_mib.sh` 一致；`doc/toolchain-setup.md` 以「更新记录」追加而非改写历史审计文本 |
| `8db2131` fix: stop the fault-injection regression from racing the 12-switch budget | 测试脚本竞态修复（1 文件） | **合理、未弱化门禁** | 仅 `ignore 1 12` → `ignore 1 2`；下游断言原文未动：`QEMU_RC -ne 4` 判红、`guest fault` 必现、`TEST FAIL` 必现、尾部 PASS 消息。本机连跑 **3/3 PASS**，`TEST FAIL (vm halted = 0x1, switches = 3)` 落在 12-switch 预算内且每次 gdb stop ≈1 ms quantum 的注释与实际一致；2 次命中仍证明 guest 循环真实执行 |
| `19baa86` chore(release): bump version to 0.2.0 | 版本／CHANGELOG（5 文件） | **合理** | `Cargo.toml [workspace.package] version = "0.2.0"`；`Cargo.lock` 三 crate 均 0.2.0；CHANGELOG 新增 `[0.2.0] - 2026-12-03` 并留 `[Unreleased]`；README 目录与文档索引接入 CHANGELOG；`0.1.0` 残留仅为 `[0.1.0]` 历史条目与 CONTRIBUTING 历史说明（非遗漏） |

**观察（不记 N，不派活）**：CHANGELOG 与 README 新增段落存在少量中文间空格（如「门禁， 并修正」「（物理侧 ）」），属发布文档排版，不触任何门禁；README 门禁表写 `cargo deny check`，CI 以 `cargo-deny-action@v2` 执行（命令等价），本机离线／在线差异见 §6。

## 4. 门禁 @ `e11b08b`（原始日志 [gates/20261203-e11b08b.log](../gates/20261203-e11b08b.log)，rc 7 行全 0）

| 门禁 | 结果 | 说明 |
| --- | --- | --- |
| G1 build | rc=0 | 0 warnings |
| G2 units | rc=0 | **24 passed** |
| G3 doctest | rc=0 | **19 passed**（platform 0） |
| G4 fp-audit | rc=0 | 0 FP/SIMD/SVE |
| G5 test-run | rc=0 | `TEST PASS (switches = 12)`；G5b 稳定性复跑 **3/3** |
| G6 CI 输出断言 | 5/5 命中 | `running at EL2`、`[switch 1[01]]`、`vm=0 counter=`、`vm=1 counter=`、`TEST PASS`；失败关键字 **0** |
| G7a/G7b clippy | 均 rc=0 | 交叉＋host 两向 |
| G8 geiger 表值 | 17/17 390/390 ☢️；9/9 140/140（合计 26/26 530/530）☢️；0/0 🔒 | 与第七轮完全相同（crate 版本串已 0.2.0） |
| G9a deny | rc=0 | advisories／bans／licenses／sources **四段全 ok**（在线） |
| G9b reuse | rc=0 | **62/62**（62＝61＋新增 `CHANGELOG.md`，与文件清单一致） |
| test-inject（补跑） | 3/3 rc=0 | 见 [evidence/r8_inject_1.log](../evidence/r8_inject_1.log) 等三份 |
| unsafe_check.py | OK | 61 sites 与 inventory 集合相等 |

E1 复算：all=**47**、col0=**28**、ind4=**19**、单数 0、`# 示例` 0、TAB 0；`cargo test --doc --workspace -- --list` = **19**；§6.1 表 8 行 19 项与 `--list` 19 条逐项相等（1+3+1+1+5+6+1+1）。

## 5. 合并后一致性抽查（N-1～N-30 关键断言在 main 树）

| 断言 | 命令／位置 | 实测 | 判定 |
| --- | --- | --- | --- |
| E1 三口径 | §6.1 表＋`--list` | 47／28／19、19 条逐项相等 | 保持 |
| N-6 失败形态断言 | `ci.yml` Assert integration output | 5 条命中断言＋`panic\|unexpected sync trap\|abort\|guest fault\|all VMs halted` 反向检查仍在 | 保持 |
| N-13／F4 硬门 1 | `ci.yml` guest-stub 段 | `forbids_unsafe` 递归 `all(is True)` 断言在（3 处引用） | 保持 |
| F4 硬门 2 | `ci.yml`＋`tools/unsafe_check.py` | 集合相等 61/61；CI 2 处引用 | 保持 |
| N-30① §6.3 措辞 | `doc/requirements.md` | 「三条 grep 命令」= 1、旧句 0 | 保持 |
| N-30② 覆盖声明 | `boot.rs` el2／lower 段 | 「Defensive path: no test triggers it」= 1；lower 段「path: no test triggers it, so it has never run」= 1；全仓 `Exercised by` = 0 | 保持 |
| 故障注入回归 | `ci.yml`＋`Makefile` | `make test-inject` 步骤在（2 处引用），本机 3/3 | 保持 |
| 版本单一真值 | `Cargo.toml`／`Cargo.lock` | workspace 与三 crate 均 `0.2.0` | 保持 |

## 6. 无法判定（3 条，与第七轮同）

1. **GitHub Actions runner 实跑**：本工作区不能触发远端 CI；以 `ci.yml` 命令原文本机等价复现（G1–G9b 全绿）。
2. **真板类**：内存类型效果、CNTHP PPI 路由、PL011／SCTLR_EL2 复位值——QEMU 不建模，留 Phase 1 硅片核对。
3. **开发机侧 geiger 复跑**：release 提交信息未单列 geiger 的 JSON 硬门结果；该判据由 review 侧 G8 表值＋CI JSON 硬门承担，无第二来源但无缺口。

## 7. 规则校准（CAL-19）

**合并／发布轮的核实顺序**：① 先核「merge 树＝release 顶树」「main 树＝develop 树」「已核 commit 是祖先」三项（`git diff` 0 行即排除冲突解决引入的额外改动）；② 再看 release 净 diff 的文件清单——若不含 `ci.yml`／`crates/`／`doc/requirements.md`／白名单，则门禁语义可用「关键断言抽样＋全量实跑」代替逐条重述；③ 对净 diff 内的每个提交逐条审「是否弱化判据」（本轮 `ignore 12→2` 属修 flake，断言原文未动）。该顺序把「合并是否失真」与「内容是否合规」分开，避免用全量 diff 掩盖 merge 侧问题（本轮全量 diff 为 `758a311..e11b08b`，含前七轮全部修复，逐条重述既不可能也无必要）。

## 8. 取证索引

| 件 | 内容 |
| --- | --- |
| [gates/20261203-e11b08b.log](../gates/20261203-e11b08b.log)＋`.log.rc` | G1–G9b 全量门禁原始输出（rc 7 行全 0，22,842 B） |
| [evidence/r8_merge_check.out](../evidence/r8_merge_check.out) | 18 条只读命令原文＋输出：分支／祖先／树等价／净 diff／版本串／E1／CI 断言计数／措辞抽查 |
| [evidence/r8_inject_1.log](../evidence/r8_inject_1.log) ～ `r8_inject_3.log` | `make test-inject` 三连跑原始输出（每次含 `guest fault`＋`TEST FAIL (vm halted = 0x1, switches = 3)`＋PASS） |
| [evidence/r8_tally.sh](../evidence/r8_tally.sh) | 本报告汇总复算（20 项期望） |

## 9. 口径说明

- 本轮为**发布合并核实**：判定对象是「release 三提交 ＋ merge 结构」；前七轮已核内容仅在 main 树上做抽样复核（§5），不重开逐条判定。
- 门禁数字一律取 [gates/20261203-e11b08b.log](../gates/20261203-e11b08b.log) 原文；E1 与 unsafe 数字由现场命令复算（`r8_merge_check.out` §5–§6）。
- G9b 由 61/61 变为 62/62 的原因已核：新增入版 `CHANGELOG.md` 带 SPDX 头（`tools/` 侧无新增），非门禁口径变化。
- 未执行项与第七轮相同：Actions runner、真板、开发机侧 geiger（§6）。
