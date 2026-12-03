# 第八轮（release 合并后核实）· 收口声明（无施工项）

> 对应 findings：[findings/20261203-round8-main-release-verification.md](findings/20261203-round8-main-release-verification.md)。
> 本轮**无移交项**：`murus/` main @ `e11b08b`（tag `v0.2.0`）的合并结构与 release 三提交全部判合理，
> [open-items.md](open-items.md) §1 开放项保持 **0 条**。本文件不派施工，只声明收口状态与后续入口条件。

## 0. 收口状态
- 合并结构：5 项全部成立（merge 树＝release 顶、main 树＝develop、`0628e91` 为祖先、`v0.2.0` annotated 指向 `e11b08b`、release 未触碰门禁面）。
- release 三提交：**合理 3／弱化 0／需返工 0**（`588d9e6` 文档对齐、`8db2131` 注入脚本竞态修复、`19baa86` 版本 0.2.0）；`ignore 12→2` 判「修 flake、断言原文未动」，本机 `make test-inject` 3/3 PASS。
- 门禁 @ `e11b08b`：G1–G7b rc 全 0、G5b 3/3、G6 五命中／失败 0、G8 表值不变、G9a 在线四段 ok、G9b **62/62**（62＝61＋`CHANGELOG.md`）；E1 三口径 **47／28／19**、`--list` 19、§6.1 逐项相等。
- 无新增 N（P0–P3 均 0）；方法记录 1 条：**CAL-19**（合并／发布轮先核树等价三项，再看净 diff 是否触门禁面，最后逐提交审「是否弱化判据」）。

## 1. 已闭合不再排期
- **N-1～N-30 全部关闭**；E1、F4 两个汇总行已于第六轮整行关闭，第七轮关闭 N-29／N-30。
- 本链条（第五轮 handoff 起）已随 `v0.2.0` 发布收口；前七轮结论在 main 树经抽样复核保持（findings §5）。

## 2. 不排期（保持诚实标注，不写成已修）
1. **GitHub Actions runner 实跑**：本工作区不能触发远端 CI；以 `ci.yml` 命令原文本机等价复现（本轮 G1–G9b 全绿）。
2. **真板类**（内存类型效果、CNTHP PPI 路由、PL011／SCTLR_EL2 复位值）：QEMU 不建模，留 Phase 1 硅片核对。
3. **开发机侧 geiger 复跑**：release 提交信息未单列 geiger JSON 硬门结果；由 review 侧 G8 表值＋CI JSON 硬门承担。
4. 3 VM 编译期实验、counter 阈值严格推导、geiger 版本升级策略：同 [open-items.md](open-items.md) §3，均为工程决策项。
5. **观察（不派活）**：`CHANGELOG.md`／`README.md` 新增段落有少量中文间空格（如「门禁， 并修正」「（物理侧 ）」），属发布文档排版，不触门禁。

## 3. 下一轮入口条件（若后续仍有改动）
- 分支流程：`main` 只接收 `release/*`／`hotfix/*` 合并，每次合并打 annotated `v<semver>`；发版后按 CONTRIBUTING 的 git-flow 回合并 `develop`；
- E1 三口径 **47／28／19** 与 `--list` **19** 不变；§6.1 表与 `--list` 逐项相等；
- 门禁 G1–G7b 全 0、G5b 3/3、G6 五模式全命中、G8 三 crate 表值、G9a 四段、G9b 计数与文件清单一致；
- 交付说明中每条证据给「命令原文＋期望 rc 语义＋关键输出行」，命令须为 POSIX 通用式（CAL-18）；
- `murus/` 工作区干净（`git status --porcelain -uall` 0 行）。

## 4. 非派活提醒
- review 仓库自身的公开托管前置项（[README.md](README.md) §6.1：绝对路径泄露口径、LICENSE、ARM-SPEC-POINTERS 序言转述）属发布路径事项，与本轮 murus release 无关。
