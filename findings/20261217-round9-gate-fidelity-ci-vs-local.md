# 第九轮·方法问题：本机「CI 复现」的三处异构（步骤子集／工具版本／工作树状态）

- 对象：`review/run-gates.sh` v1（G1–G9b 手抄版）与 `murus/.github/workflows/ci.yml`（main @ `b5078e1`）
- 触发：2026-12-16 首次真实 GitHub Actions 执行连续两处失败，而本机在此前 8 轮门禁中均报绿
- 结论：**不是漏跑，是复现器与被复现对象在三个维度上不同构**；其中「步骤子集」使缺陷在 12-02、12-03 两轮门禁期间持续可见却未被判定
- 定级：P1（影响 CI 结论可信度，属 `README.md` §5 定义的 P1 口径）；不涉及 Murus 代码语义
- 处置：本机侧已加固（`run-gates.sh` v2，2026-12-17）；Murus 侧 4 项移交见 §7

## 1. 现象与时间线

| 时间（2026） | 事件 | 证据 |
| --- | --- | --- |
| 12-01 | `0515d75` 在 ci.yml 的 `Assert integration output` 步骤加入 awk 断言，注释里写入 `previous switch's timer` | `git log -S"switch's" -- .github/workflows/ci.yml` |
| 12-02 09:39 | 本机门禁 @ `a1efb21` 报绿；`log.md` 记录「G6 照抄 `ci.yml` 5 条断言全命中」 | `log.md` §2 该行 |
| 12-03 21:00 | 本机门禁 @ `e11b08b`（main/v0.2.0）报绿，同样只跑 5 条 grep | `log.md` §2 该行 |
| 12-16 22:20 | GitHub Actions 在 `Assert integration output` 失败；`3be370d` 改掉注释撇号 | 修复提交 diff 仅 1 行 |
| 12-16 23:03 | 下一次运行在 `REUSE lint` 失败；`3e5be39` 升 `reuse-action@v6` 并在 lint 前 `git clean -fdx` | 修复提交 diff 12 行 |
| 12-16 23:28 | `587d882` 版本 0.2.1 ＋ 合并到 main，tag `v0.2.1` | 见第九轮核实报告 |

## 2. 根因：三处异构

### 2.1 步骤子集（导致 awk 缺陷不可见）

`run-gates.sh` v1 的 G6 只复现了 CI 断言步骤里的 5 条 `grep`，**没有复现同一 `run:` 块里的 awk 程序**。脚本头部第 2 行却写着「在本机复现 ci.yml 的步骤」，`log.md` 则准确写为「照抄 ci.yml 的 grep 项」——两处措辞范围不同，实际实现取窄的。

失败机制：GitHub 的 `run:` 块由 shell 解析，awk 程序用单引号包裹；注释中的撇号提前闭合了单引号，剩余文本被当作命令词，末行闭合引号反而开启一个未终止的串。整段 step 在解析期失败（`bash -n` 即可复现），与断言内容无关。**这类缺陷只存在于「整段脚本被真正执行」的路径上，子集复现天然看不见。**

### 2.2 工具版本不同源（导致 REUSE 缺陷不可见）

`fsfe/reuse-action` 官方 README 明写：**action 的主版本号跟随 REUSE 工具的主版本号**。据此：

| 侧 | 版本 | 对 `REUSE.toml`（含 `Cargo.lock` 的 aggregate annotation） |
| --- | --- | --- |
| ci.yml（修复前） | `reuse-action@v2` ⇒ reuse 2.x | 不支持，`Cargo.lock` 视为无许可信息 |
| 本机 | reuse 6.3.0 | 支持，同一棵树 rc=0（62/62） |

同一棵树、同一条 `reuse lint`，因版本不同得出相反结论。且 CI 在 build/test 之后直接全树扫描，构建残留文件也进入扫描面；`3e5be39` 因此同时补了 `git clean -fdx`。v1 的门禁日志记录了工具**路径**，没有记录「CI 侧 action 版本」这一互认前提。

### 2.3 工作树状态不同构（加剧 2.2，并影响所有全树扫描类门禁）

CI 是「全新 checkout → 跑步骤 → 扫描」，本机是「长期存在的开发工作树 → 跑命令」。前者无历史残留、后者有 `target/`、临时文件与本地忽略规则。凡「扫全树」的门禁（REUSE、fmt、集合相等）都必须显式规定扫描面，否则结论不可比。

## 3. 影响面：哪些既有结论需要降级

| 轮次 | 结论 | 降级后的准确表述 |
| --- | --- | --- |
| 第三～八轮全部 | 「本机门禁全绿」被当作 CI 可运行性的替代证据 | 只能声明「CI 的**已复现子集**全绿」；CI 自身可运行性此前从未被验证 |
| 12-02、12-03 两轮 | G6「照抄 ci.yml 5 条断言全命中」 | 字面为真，但不覆盖同一步骤内的 awk 断言；该断言当时即带缺陷 |
| 全部轮次 | `log.md`「无法判定」列长期列有「GitHub Actions 实跑」 | 该判定正确且一直有效：12-16 是这份 CI 的**首次真实执行** |

统计：8 轮 review 期间没有任何一次真实 runner 执行，因此「本机发现不了 CI 缺陷」是结构性必然，不是运气问题。

## 4. 已实施加固（`run-gates.sh` v2）

| 编号 | 改动 | 对应异构 |
| --- | --- | --- |
| G0 | 机读提取 ci.yml 每个 `run:` 块并逐个 `bash -n`；提取件落 `gates/ci-steps-<commit>/` | 2.1（解析期缺陷） |
| G6 | 原样执行 `Assert integration output` 块（仅替换日志路径），不再手抄 grep | 2.1 |
| G10 | 原样执行 `Fault-injection regression` 块（v1 中根本没有此步） | 步骤缺失 |
| G11a/G11b | 原样执行 geiger JSON `forbids_unsafe` 硬门与 `unsafe_check.py` 集合相等门（v1 只有人工另跑） | 步骤缺失 |
| G9b | 扫描 `git archive HEAD` 的干净树（等价 `git clean -fdx` 后状态），**且要求本机 reuse 主号 == action tag 主号**，否则记 77 `UNCHECKED` | 2.2 ＋ 2.3 |
| G9a | 记录 action tag 与本机 cargo-deny 版本，打包版本不可映射时在备注中声明 | 2.2 |
| G7a | 改为 CI 原参数（无 `--release`）；旧参数保留为 `G7a-r` 供跨轮比较 | 参数异构 |
| G12 | 新增 `cargo fmt --all -- --check`，标注「CI 无此步」 | 反向缺口（CI 缺门） |
| G99 | 只读自检（`git status` 行数、`git diff HEAD` 行数、`__pycache__` 计数） | 评审纪律 |
| 日志头 | 记录 ci.yml 的 rustc/geiger 固定值与 reuse/cargo-deny action tag，以及本机实际版本 | 2.2 |

## 5. 反向自证（新增门禁必须能拦住历史缺陷）

| 对象 | 命令 | 结果 |
| --- | --- | --- |
| v0.2.0 的 `Assert integration output` 块（含撇号） | `ci-extract.py` 提取后 `bash -n` | **rc=2**，报错定位到 awk 体内 `$0` 一行（引号已被提前闭合） |
| main @ b5078e1 的同名块 | 同上 | rc=0 |

证据：`gates/20261217-ci-syntax-reverse.log`；提取器 `gates/ci-extract.py`（与 `run-gates.sh` 内嵌解析器同规则）。

## 6. 执行器自身本轮的两次缺陷（如实记录，均已修正）

1. **干净树放在 git 仓库内**：首跑把 `tree-HEAD` 放在 `review/gates/tmp-<commit>/` 下，reuse 向上发现 `review/` 自己的 `.git`，把上层仓库当项目根扫描，报 `MISSING LICENSES` 假红（rc=1）。改 `mktemp -d /tmp/...` 后 62/62 rc=0。**CAL-20**。
2. **G8/G9a 漏记 rc**：首跑摘要缺这两行。已补 `record`；首跑日志改名 `gates/20261217-b5078e1-run1-executor-defect.log`，其 G9b 假红 rc 作废（沿第二轮先例）。

## 7. 移交项（Murus 侧，均不阻塞本轮结论）

| # | 动作 | 理由 | 闭合判据 |
| --- | --- | --- | --- |
| T-1 | 把集成输出断言抽成 `tools/assert-test-run.sh`，ci.yml 只调用该文件；geiger JSON 判据同样处理 | 消除「同一逻辑两处实现」，本机与 CI 共用同一文件后，G6/G11 可直接执行仓库内脚本而非从 YAML 提取 | 改坏脚本 ⇒ CI 与本机门禁同时红；不改 ⇒ 双绿 |
| T-2 | CI 增 `cargo fmt --all -- --check` | 当前 ci.yml 安装了 rustfmt component 却无检查步骤；main 树上该检查为红（见第九轮核实报告 O-2） | 先在 main/develop 同时格式化，再加步骤后双绿 |
| T-3 | 在 README 或 ci.yml 注释登记「本机需对齐的工具版本」表（reuse/cargo-deny/geiger/qemu） | 2.2 的互认前提目前只存在于本 review 侧 | 表存在，且本机版本核对命令可一条跑出 |
| T-4 | actions 逐步固定到 commit SHA | 供应链加固；非本项目既有标准，列为可选 | 每个 `uses:` 带 40 位 SHA 注释版本号 |

## 8. 剩余无法同源项

- GitHub Actions runner 实跑（本机无 `gh` 与认证，12-16 起才有首个真实运行样本）；
- 真板类（CNTHP PPI 路由、PL011／SCTLR_EL2 复位值、内存类型效果、SMP 注入）；
- `cargo-deny-action@v2` 打包的 cargo-deny 具体版本（离线不可映射）；
- CI 侧 `qemu-system-arm` 的 apt 版本（ubuntu-latest 浮动）。

## 9. 规则校准

**CAL-20**：跨环境复现（本机复现 CI）的判据必须满足三条——① 被测脚本由被复现文件**机读提取**，不得手抄子集；② 门禁工具的**主版本号**与被复现侧 action tag 对齐，否则判「无法判定」而非「通过」；③ 全树扫描类门禁的输入必须是仓库外临时目录中的 `git archive` 干净树。三条缺一，复现结论只能声明为「子集复现」。

## 10. 取证索引

| 文件 | 内容 |
| --- | --- |
| `gates/20261217-b5078e1.log` ＋ `.log.rc` | 加固版门禁在 main @ b5078e1 的完整输出（G0–G12、G99） |
| `gates/ci-steps-b5078e1/` | 从 ci.yml 提取的 15 个 `run:` 块（步骤总数 18）与 `index.tsv` |
| `gates/20261217-ci-syntax-reverse.log` | G0 反向自证（v0.2.0 rc=2 / main rc=0） |
| `gates/20261217-b5078e1-run1-executor-defect.log` | 首跑（干净树位置错误导致 G9b 假红；G8/G9a 未入摘要） |
| `gates/ci-extract.py` | 与 `run-gates.sh` 同规则的步骤提取器，供后续反向测试复用 |
