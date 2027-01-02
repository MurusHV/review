# Murus AI review 交付包（首轮 `murus/` @ `758a311` · 第二轮核实 @ `1ce91da` · 第三轮核实 @ `2214a47` · 第四轮核实 @ `6836414` · 第五轮核实 @ `a1efb21` · 第六轮核实 @ `6bc9193` · 第七轮核实 @ `0628e91` · 第八轮核实（main release 合并后）@ `e11b08b` · 第九轮核实（main v0.2.1 发布后）@ `b5078e1` · 第十轮核实（develop Phase 1.5 / ADR-019 四 VM 独立镜像）@ `1cafb61` · 第十一轮核实（develop Phase 1 / M1–M5 首次功能核实）@ `1cafb61`）

> 本目录是**独立 git 仓库**，用于把 review 结论与取证产物从分析工作区有序传递到开发机。
> 它**不是** Murus 源码仓库的一部分，也不含任何对 Murus 代码的改动——各轮期间 `murus/` 均保持只读（首轮：`git status` 0 行、`Cargo.lock` md5 未变；第二轮同样 0 行，仅新增构建产物目录 `target/`，已被其 `.gitignore` 覆盖；第三轮实测 `git status --porcelain -uall` 与 `git diff HEAD` 均 **0 行**，跟踪文件 58 个；第四轮 @ 6836414 同样 **0 行**，且 `tools/__pycache__` 已排除；第五轮 @ a1efb21、第六轮 @ 6bc9193、第七轮 @ 0628e91、第八轮 @ e11b08b（main，含 release 合并）、第九轮 @ b5078e1（main，含 v0.2.1 release 合并；切 main 跑门禁后已切回 develop）同样 **0 行**，变异全部在 `.firecrawl/rc/mut6`／`mut6src` 隔离副本与 `/tmp/mut7`进行）。第十轮 @ 1cafb61（develop，Phase 1.5／ADR-019 四 VM 独立镜像）中 `murus/`、`guests/`、`service-vm/`、`docs/` 四仓库同样 **0 行**（`git status --porcelain -uall` 与 `git diff HEAD` 均 0），反向注入与诊断脚本全部在 `review/gates/tmp-1cafb61/`（可删临时件）内运行）。第十一轮 @ 1cafb61（develop，Phase 1／M1–M5 首次功能核实）中四仓库同样 **0 行**（本轮只做只读静态取证、配置矩阵推演与 19 场景复跑，未做反向注入或代码变异）。

## 1. 三分钟读法

1. 先读 [handoff-20261128-milestone.md](handoff-20261128-milestone.md) —— 交付主体：22 条必修动作（§1.1–1.5 的 18 项 ＋ §1.6 的 4 项门禁动作）、AoU 候选、FMEA 候选。
2. **若你已按上轮清单改过代码，直接读最新一轮的 handoff**：
   - 第十一轮（**当前**）→ [handoff-20270102-round11.md](handoff-20270102-round11.md)：针对 **develop @ 1cafb61** 的 Phase 1（M1–M5）首次功能核实（补齐 v0.2.1 之后的 Phase 1 核实缺口）——**7 步施工**（N-36→N-37→N-38→N-39→N-40→N-41→N-42），其中 N-36／N-37／N-38 涉 FP 与 vGIC，须人批后入库；判定依据与逐项证据在 [findings/20270102-round11-phase1-m1-m5-verification.md](findings/20270102-round11-phase1-m1-m5-verification.md)（§1 需求层 11 行、§2／§3 新增 N 7 条、§4 门禁 15 行、§5 观察 3 条、§6 无法判定 5 条）。结论：11 条硬验收成立 8／部分成立 3（#4 phase2-preflight 自留项、#7 N-36／N-37／N-41、#11 N-40／N-37）；新增 **N-36～N-42（P1 1、P2 4、P3 2）**——N-36 `fp::enabled = !has_smmu` 使 3/12 配置（full／smmu-pcie／smmu-audit-reject）的 guest2 2-vCPU@TDM 走直通 FP（跨 vCPU 不保存状态）、N-37 FP 上下文无功能测试且 AOU-029 证据指向不存在的 `tools/test-m5.py`／`make test-m5`；本轮 19/19 场景复跑 PASS；CAL-22（配置矩阵 × 代码开关机判化）见 round11 findings §7。
   - 第十轮 → [handoff-20270101-round10.md](handoff-20270101-round10.md)：针对 **develop @ 1cafb61** 的 Phase 1.5 / ADR-019 首次功能核实——**5 步施工**（N-32→N-31→N-33→N-35→N-34），判定依据与逐项证据在 [findings/20270101-round10-phase1-5-verification.md](findings/20270101-round10-phase1-5-verification.md)（§1 需求层 11 行、§2／§3 新增 N 5 条、§4 门禁 14 行、§5 观察 4 条）。结论：ADR-019 与 M6–M9 主体成立、门禁本体全绿；新增 **N-31～N-35（P1 2、P2 2、P3 1）**——N-32 shim-owner 重启只校验 shim 镜像（破坏 service 镜像后误报 `restart-completed` 并触发整机复位）、N-31 console TCP 连接竞态随机超时；CAL-21（`run-gates.sh` v3 提取步骤统一 `bash -eo pipefail`）与执行器首跑缺陷见 round10 findings §7、`log.md` §3。
   - 第九轮 → 本轮为方法加固＋发布核实，**无独立 handoff**；唯一可派活项是方法 finding §7 的 T-1～T-4（均不阻塞）。针对 **main @ b5078e1（tag v0.2.1）** 的发布后核实见 [findings/20261217-round9-main-v0.2.1-verification.md](findings/20261217-round9-main-v0.2.1-verification.md)：合并结构 4 项成立、净变更 5 文件、两处 CI 修复未弱化判据、门禁 G0–G11 全绿（G12 为 CI 不存在的本机补充项）、新增 N 0 条、观察 O-1～O-4 不派活；方法问题（步骤子集／工具版本不同源／工作树状态三处异构）与 `run-gates.sh` v2 加固见 [findings/20261217-round9-gate-fidelity-ci-vs-local.md](findings/20261217-round9-gate-fidelity-ci-vs-local.md)（CAL-20）。
   - 第八轮 → [handoff-20261203-round8.md](handoff-20261203-round8.md)：针对 **main @ e11b08b（tag v0.2.0）** 的**合并后核实收口声明（无施工项）**——release 三提交（588d9e6 文档对齐、8db2131 注入脚本竞态修复、19baa86 版本 0.2.0）全部判合理，合并结构 5 项全部成立；判定依据在 [findings/20261203-round8-main-release-verification.md](findings/20261203-round8-main-release-verification.md)（§2 合并结构 5 行、§3 三提交 3 行、§4 门禁 12 行、§5 抽查 8 行；新增 N 0 条）。结论：门禁全绿（reuse 62/62）、E1 三口径 47／28／19 不变、N-1～N-30 关键断言在 main 树抽样保持。
   - 第七轮 → [handoff-20261203-round7.md](handoff-20261203-round7.md)：针对 develop @ 0628e91 的**收口声明（无施工项）**——round-6 三步全部闭合；判定依据与逐项证据在 [findings/20261203-round7-develop-verification.md](findings/20261203-round7-develop-verification.md)（三步：已修 3／部分 0／未修 0；新增 N 0 条）。结论：**N-29／N-30 关闭、§1 开放项归零**；E1 三口径与 doctest 不变（47／28／19、19）；范围外同族清扫（el2 段）判「合理（自报）」；门禁 G9a advisories 本轮翻绿（在线四段 ok）。
   - 第六轮 → [handoff-20261203-round6.md](handoff-20261203-round6.md)：针对 develop @ 6bc9193 的 3 步施工（§6.3 首句措辞→trap 覆盖声明→交付证据补齐 ），全为文案／流程项、无代码语义改动；判定依据与逐项证据在 [findings/20261203-round6-develop-verification.md](findings/20261203-round6-develop-verification.md) （round-5 五步：已修 4／部分 1／未修 0；新增 N-29／N-30 均 P3）。结论：N-25～N-28 全部关闭 ⇒ **E1 与 F4 整行关闭**（47 段＝28＋19、doctest 19、§6.1 逐项相等）；handoff 外两个提交（`f3e1b3d` gdb 查找扩展、`6bc9193` geiger ASCII 记录型）判「 合理、未弱化门禁」。
   - 第五轮 → [handoff-20261202-round5.md](handoff-20261202-round5.md)：针对 develop @ a1efb21 的 5 步施工顺序（补 4 个 handler 降级段→统一 §6 对账等式→模板段名→CI 注释→流程证据）；判定依据与逐项证据在 [findings/20261202-round5-develop-verification.md](findings/20261202-round5-develop-verification.md)（六步：已修 6／部分 0／未修 0；E1：部分闭合；新增 N-25～N-28，P2 2、P3 2）。结论：第四轮 N-12～N-24 全部判已修；E1 主体验收（42 段＝19 doctest＋23 降级），但对账口径有三处错（N-26）且漏 4 个 handler（N-25）。
   - 第四轮 → [handoff-20261201-round4.md](handoff-20261201-round4.md)：针对 develop @ 6836414 的 6 步施工顺序（恒红门→注入接门禁→脚本可移植→证据链→运行时语义→文本对齐）；判定依据与逐项证据在 [findings/20261201-round4-develop-verification.md](findings/20261201-round4-develop-verification.md)（六步：已修 4／部分 2／未修 0；F4 四项：已修 3／部分 1；新增 N-12～N-24，含两条 P1）。结论：round-3 的 N-6／N-7／C2／N-11 主体已闭合；两条 P1 分别是 CI 的 F4 硬门 1 恒失败（N-13）与 AOU-005 仍有两处不实（N-12）。
   - 第三轮 → [handoff-20261130-round3.md](handoff-20261130-round3.md)：针对 develop @ 2214a47 的 6 步新施工顺序；闭合判据已改成**反向注入形式**（「改掉另一侧时必有一处失败，且不改时全绿」）；判定依据与逐项证据在 [findings/20261130-round3-develop-verification.md](findings/20261130-round3-develop-verification.md)（六步：已修 4／部分 1／未修 1；16 个开口项：已修 12／部分 1／未修 3；新增 N-6～N-11，含两条 P1）。结论：首轮 P0 族 H-1 **已闭合**；本轮两条 P1 都出在修复本身引入的新路径（致命事件对 CI 隐形、故障切换不重载定时器）。
   - 第二轮 → [handoff-20261128-round2.md](handoff-20261128-round2.md)：6 步串行（判据→A2→deny→CI→A3→C2）；证据在 [findings/20261128-round2-develop-verification.md](findings/20261128-round2-develop-verification.md)（已修 15／部分 4／未修 3，合计 22）＋ 5 条新发现（含判据污染 N-1）。
3. 需知结论怎么来的、误报在哪、规则如何校准 → [log.md](log.md)（§1 独立性声明、§3 全部裁决与取证更正规、§5 每轮统计）。
4. 逐条证据与原文摘录 → [findings/](findings/) 十四份报告（需求 198 行 / 一致性 113 行 / 回归-并发 152 行，共 102 条结论行；第二轮核实 116 行；第三轮核实 220 行 ；第四轮核实 164 行；第五轮核实 137 行；第六轮核实 105 行；第七轮核实 95 行；第八轮合并后核实 99 行；第九轮方法 110 行；第九轮 main 发布后核实 89 行；第十轮 Phase 1.5 核实 135 行；第十一轮 Phase 1 核实 144 行）。
5. 复核门禁是否真的跑过 → [gates/20261128-758a311.log](gates/20261128-758a311.log)（首轮）＋ [gates/20261128-1ce91da.log](gates/20261128-1ce91da.log)（第二轮）＋ [gates/20261130-2214a47.log](gates/20261130-2214a47.log)（第三轮，首次全绿）＋ [gates/20261201-6836414.log](gates/20261201-6836414.log)（第四轮）＋ [gates/20261202-a1efb21.log](gates/20261202-a1efb21.log)（第五轮）＋ [gates/20261203-6bc9193.log](gates/20261203-6bc9193.log)（第六轮）＋ [gates/20261203-0628e91.log](gates/20261203-0628e91.log)（第七轮）＋ [gates/20261203-e11b08b.log](gates/20261203-e11b08b.log)（第八轮，main／v0.2.0）＋ [gates/20261217-b5078e1.log](gates/20261217-b5078e1.log)（第九轮，main／v0.2.1；v2 同源门禁，G0–G11 全绿、G12 补充项=1）＋ [gates/20261217-ci-syntax-reverse.log](gates/20261217-ci-syntax-reverse.log)（撇号缺陷反向自证：v0.2.0 块 rc=2／main rc=0）＋ [gates/20270101-1cafb61.log](gates/20270101-1cafb61.log)（第十轮，develop／Phase 1.5；v3 门禁，G0–G9b／G11／G12 全绿、G10／G13 缺产物判 75）＋ [gates/20270101-1cafb61-run1-executor-defect.log](gates/20270101-1cafb61-run1-executor-defect.log)（执行器首跑缺陷版，作废自证）＋ [evidence/](evidence/)。第九轮未新增 `evidence/` 件（方法轮；交付件为 `run-gates.sh` v2 与 `gates/ci-extract.py`）。第三轮另有运行时故障注入产物 `evidence/r3_inj_*`（含对照组）；第四轮另有 `evidence/r4_*`（26 件，含 5 个可复跑脚本）与汇总复算脚本 `evidence/r4_tally.sh`；第五轮另有 `evidence/r5_*`（10 件，含 12 项机判复算脚本 `evidence/r5_tally.sh`）；第六轮另有 `evidence/r6_*`（6 件，含 17 项机判复算脚本 `evidence/r6_tally.sh`）；第七轮另有 `evidence/r7_*`（2 件，含 15 项机判复算脚本 `evidence/r7_tally.sh`）；第八轮另有 `evidence/r8_*`（5 件：merge 核验 18 条命令输出、test-inject 三连跑日志，含 20 项机判复算脚本 `evidence/r8_tally.sh`）。第十轮另有 `evidence/r10_*`（21 件，含 25 项机判复算脚本 `evidence/r10_tally.sh`）；第十一轮另有 `evidence/r11_*`（8 件：配置×FP 矩阵脚本与日志、A–G 静态证据脚本与日志、陈旧引用清查脚本与日志、19 场景复跑日志、`r11_tally.sh` 30 项机判复算脚本）。
6. 方法本身（三层维度、提示词模板、取证纪律）→ [method/code-review-strategy.md](method/code-review-strategy.md)。

## 2. 目录结构

| 路径 | 内容 | 谁写的 |
| --- | --- | --- |
| `handoff-20261128-milestone.md` | 首轮交付清单（22 个动作的来源） | 主会话 |
| `handoff-20261128-round2.md` | 第二轮施工顺序：6 步串行（判据→A2→deny→CI→A3→C2）＋不排期项＋每步闭合判据与复验命令 | 主会话 |
| `handoff-20261130-round3.md` | **第三轮施工顺序**：6 步串行（门禁可见性→量子重装→`-m` 单源→选择与计数解耦→AoU 措辞→CI 注释）；本轮起**闭合判据一律写成反向注入形式** | 主会话 |
| `handoff-20261201-round4.md` | **第四轮施工顺序**：6 步串行（恒红门→注入接门禁→脚本可移植→证据链→运行时语义→文本对齐）；针对 N-12～N-24（P1 2、P2 11）＋**§6 附 E1**（示例要素，跨轮遗留，12-01 15:57 并入）；**顶部 §0 为横切要求**（模式清扫／门禁两向自证／文档整段复核／全拷贝单源／本轮改动本轮验证） | 主会话 |
| `handoff-20261202-round5.md` | **第五轮施工顺序**：5 步串行（补 4 个 handler 降级段→统一 §6 对账等式→模板段名→CI 注释→流程证据）；针对 E1 残项 N-25～N-27 与 N-28（P2 2、P3 2）；§0.1 先对账基线与目标（47／28／19），§6 附文案与目标写法模板 | 主会话 |
| `handoff-20261203-round6.md` | **第六轮施工顺序**：3 步串行（§6.3 首句措辞→trap 覆盖声明与 boot.rs lower 段→交付证据补齐）；针对 N-29／N-30（均 P3），全为文案／流程项；§0 横切要求（改文案不得改变 E1 计数 47／28／19），§0.1 基线与目标表，§3 复验命令含 N-30 正向断言 | 主会话 |
| `handoff-20261203-round7.md` | **第七轮收口声明（无施工项）**：round-6 三步全部已修、N-29／N-30 关闭、§1 开放项归零；列收口状态、残留不排期项（CI runner／真 板／开发机侧 geiger）与后续入口条件 | 主会话 |
| `handoff-20261203-round8.md` | **第八轮 release 合并后核实收口声明（无施工项）**：合并结构 5 项成立、release 三提交（文档对齐／注入脚本竞态修复／版本 0.2.0）全合理、门禁全绿；列不排期观察（CI runner／真板／开发机侧 geiger／CJK 空格观察）与后续入口条件 | 主会话 |
| `handoff-20261229-four-vm-distinct-images.md` | **目标级移交（非 review 轮次）：4-VM 各自独立系统镜像**——附 ADR-019 草案（工作区起草区），排里程碑 M6–M9（镜像外置 → 按角色构建 → QEMU 累积形态承载 → 真板契约与证据收口），含逐批文件落点、闭合判据与 2026-12-28 文档迁移后的最终路径 | 主会话 |
| `handoff-20270101-round10.md` | **第十轮施工顺序**：5 步串行（N-32 shim-owner 重启双校验→N-31 console 连接竞态→N-33 staging 数值机判→N-35 build-all 的 cwd／toolchain 依赖→N-34 注释与里程碑命名）；针对 **develop @ 1cafb61** 的 Phase 1.5／ADR-019 首次功能核实；§1.1 为 N-32 负例场景落点、§1.2 为复验命令段 | 主会话 |
| `handoff-20270102-round11.md` | **第十一轮施工顺序**：7 步串行（N-36 SMMU×多 vCPU TDM 禁止 FP helper→N-37 FP 状态功能测试与 AOU-029 证据→N-38 `ICH_HCR_EL2` bit7 误注与维护风暴→N-39 image header 偏移第二真值→N-40 archive 陈旧命令注记／检查→N-41 ID 寄存器口径与 `emulate_id_read`→N-42 杂项清零）；针对 **develop @ 1cafb61** 的 Phase 1（M1–M5）首次功能核实；§0 含 FP 人批红线与横切模式清扫，§1.1／§1.2 为 FP 前置说明与复验命令段 | 主会话 |
| `open-items.md` | **跨轮开放项台账**：§0 编号索引（N-1～N-42 与首轮 22 动作 A1～F4 的全量定义、HA／ND／RC／SUS／U／H／CAL 01～22 体系说明）＋当前开放项 **12 条**（N-31～N-35，第十轮新增；N-36～N-42，第十一轮新增 7 条；N-1～N-30 全部关闭；E1／F4 已于第六轮整行关闭，N-29／N-30 于第七轮关闭）＋「模式复发分析」（§2.5 第五轮、§2.6 第六轮、§2.7 第七轮、§2.8 第八轮、§2.9 第九轮、§2.10 第十轮、§2.11 第十一轮血缘）＋不排期/无法判定索引；每轮开轮先过、收轮更新 | 主会话 |
| `log.md` | 轮次日志：门禁可跑性、取证更正、人工裁决、每轮统计 | 主会话 |
| `rules.md` | 检查规则：§3 判据分类、§4 FP 白名单（现 2 条：R-001／R-002） | 人批＋主会话 |
| `findings/` | 三层 reviewer 报告原文＋主会话交叉核对与更正；另含第二轮核实 `20261128-round2-develop-verification.md`、第三轮核实 `20261130-round3-develop-verification.md`、第四轮核实 `20261201-round4-develop-verification.md`、第五轮核实 `20261202-round5-develop-verification.md`、第六轮核实 `20261203-round6-develop-verification.md` 、第七轮核实 `20261203-round7-develop-verification.md`、第八轮合并后核实 `20261203-round8-main-release-verification.md`、第九轮方法 `20261217-round9-gate-fidelity-ci-vs-local.md` 、main 发布后核实 `20261217-round9-main-v0.2.1-verification.md`、第十轮 Phase 1.5 核实 `20270101-round10-phase1-5-verification.md` 与第十一轮 Phase 1 核实 `20270102-round11-phase1-m1-m5-verification.md`（`_template.md` 是模板） | reviewer＋主会话 |
| `round1/` | 派给三个 reviewer 的任务包（含判据引用与约束），用于复现 review | 主会话 |
| `gates/` | 前置门（G1–G9）原始日志与退出码：`20261128-758a311.log`（首轮）、`20261128-1ce91da.log`（第二轮）、`20261130-2214a47.log`（第三轮，首次全绿）、`20261201-6836414.log`（第四轮）、`20261202-a1efb21.log`（第五轮，含 `CARGO_BUILD_TARGET` 残留假红两向复跑段）、`20261203-6bc9193.log`（第六轮，7 行 rc 全 0；含 G8 表值判据与 G5b 三次复跑）、`20261203-0628e91.log`（第七轮，7 行 rc 全 0；G9a 在线四段全 ok）、`20261203-e11b08b.log`（第八轮／main，7 行 rc 全 0；reuse 62/62）、`20261128-1ce91da-run1-executor-defect.log`（执行器缺陷版，G5b／G8／G9a 三条 rc 作废，保留以自证，见 `log.md` §3 的 14:27 行）。**注**：第三轮的 G10 故障注入不在 `run-gates.sh` 里（本轮只在本工作区手动跑）→ 其产物存 `evidence/r3_inj_*` 而非本目录；第四轮修正了 `run-gates.sh` 的 G5／G5b 执行器缺陷（见 findings §5.2）；第九轮新增 `20261217-b5078e1.log`（main v0.2.1，G0–G11 全绿、G12=1）、其执行器缺陷首跑版 `20261217-b5078e1-run1-executor-defect.log`（G9b 假红作废）、反向自证 `20261217-ci-syntax-reverse.log`，以及 `ci-steps-b5078e1/`（18 步骤索引＋15 个提取块）与 `ci-extract.py`（提取器）；第十轮新增 `20270101-1cafb61.log`（develop／Phase 1.5，v3 门禁 19 行 rc：G0–G9b／G11／G12 全 0、G10／G13 判 75 缺产物）、`20270101-1cafb61-run1-executor-defect.log`（执行器首跑缺陷版，作废自证）、`ci-steps-1cafb61/`（18 步骤索引＋14 个提取块＋`index.tsv`，共 15 件，含 G13 两段场景步骤）；`tmp-b5078e1/`、`tmp-1cafb61/` 为可删临时件（`gates/tmp-*/` 已入 `.gitignore`） | `run-gates.sh`（G10 除外） |
| `evidence/` | 141 项＝**137 件取证产物副本**（含第三轮 17 件 `r3_*`、第四轮 27 件 `r4_*`／`mimic_*`、第五轮 10 件 `r5_*`、第六轮 6 件 `r6_*`、第七轮 2 件 `r7_*`、第八轮 5 件 `r8_*`、第十轮 21 件 `r10_*`、第十一轮 8 件 `r11_*`）＋ `README.md`／`ARM-SPEC-POINTERS.md` 两份说明；磁盘上另加 `MANIFEST.sha256` 共 140 个文件；** 不含任何第三方逐字文本** | 见该目录 README |
| `method/` | review 策略文档快照 ＋ 格式自检脚本 | 快照，非正本 |
| `run-gates.sh` | 门禁复跑脚本 **v3**（367 行，2027-01-01 重写）：以 ci.yml 为单一真源，机读提取 18 步骤并原样执行（G0 全 `bash -n`／G5 无产物场景／G6 `make check`／G11a／G11b），提取步骤统一 `bash -eo pipefail`（CAL-21）、工具版本同源判定（G9b，不一致记 77）、仓库外 `git archive` 干净树（CAL-20）、G10 本机补充 `image-reload-reject`、新增 G13 有 guest 产物时原样执行 qemu-guest-scenarios 的两段场景清单（缺产物记 75）；配套提取器 `gates/ci-extract.py`（61 行） | 主会话 |

## 3. 路径别名（文档里的引用怎么解析）

首轮结论写在分析工作区里，因此文中路径有三类前缀，clone 后按下表换算：

| 文中写法 | 本仓库内 | 说明 |
| --- | --- | --- |
| `../doc/code-review-strategy.md` | `method/code-review-strategy.md` | 快照，正本仍在分析工作区；两者内容以 `MANIFEST.sha256` 固定 |
| `.firecrawl/rc/<file>`、`../.firecrawl/rc/<file>` | `evidence/<file>` | 取证产物副本，逐文件映射见 `evidence/MANIFEST.sha256` 尾部「路径映射」段 |
| `murus/crates/...`、`murus/doc/...`、`NOTES.md` | **不在本仓库内** | 指 Murus 仓库工作树（首轮被审 commit `758a311`，第二轮 `1ce91da`，第三轮 `2214a47`，第四轮 `6836414`，第五轮 `a1efb21`，第六轮 `6bc9193`，第七轮 `0628e91`，均在 develop；第八轮 `e11b08b`（main，tag `v0.2.0`），第九轮 `b5078e1`（main，tag `v0.2.1`），第十轮 `1cafb61`（develop），第十一轮 `1cafb61`（develop，Phase 1））。建议把本仓库 clone 到与 `murus` 同级目录，判据与代码锚点即可按 `../murus/...` 打开 |

## 4. 完整性校验

```sh
sha256sum -c evidence/MANIFEST.sha256      # 141 项副本全部通过；957,809 B ≈ 935.4 KiB（第十一轮新增 8 件后重算，测于 2027-01-02 09:24）
```

口径：141 项 ＝ `evidence/` 139 项（137 件取证产物 ＋ 2 份说明文档）＋ `method/` 2 项；`MANIFEST.sha256` 自身不计入，因此 `evidence/` 磁盘上实为 140 个文件。

校验只证明「副本与分析工作区原件一致」，**不证明原件正确**：产物采集与报告撰写发生在同一会话，独立性限制见 `log.md` §1 的声明。要真正独立复核，需在开发机重跑 `run-gates.sh` 并另起一次 review。

## 5. 使用约定

- **findings 报告只追加、不删改**：被推翻的结论在其后开「更正 N」段，写明覆盖了哪一行（首轮已有 3 例，见 `log.md` §3）。
- **FP 白名单只能由人批准**：agent 认为某类告警属误报，一律先写进 `rules.md` §4.1 候选，不得自行入 §4。
- **不入库的三类内容**：① Arm DDI 0487 逐字条文（改为 `evidence/ARM-SPEC-POINTERS.md` 的表号＋页码＋自述结论，依据该 PDF 第 ii 页 Proprietary Notice；`.gitignore` 已加排除）；② Murus 源码本身（本仓库只做 review，判据与代码锚点指向 Murus 工作树）；③ 被审仓库的构建产物（可随 `run-gates.sh` 再生）。
- **定级口径**：P0＝影响隔离语义或认证前提；P1＝影响 CI 结论可信度／证据链缺口；P2＝覆盖面与口径问题。判据分级必须核到小节层级（见 `method/code-review-strategy.md` §8.3 第 9 条）。
- **回写状态**：开发机处理完某动作后，在 handoff 对应行尾追加「已修 @ commit」或「不修，理由」，不要删除原行，也不要改 `murus/` 之外的本仓库历史（后续轮次请新开 `findings/2026xxxx-*.md`）。

## 6. 已知未闭合项（别在本仓库里找答案）

真板实测类无法在分析工作区闭合：CNTHP PPI 路由、PL011 复位值、SCTLR_EL2 复位值、SMP 故障注入。见 handoff §5。

### 6.1 公开托管（远端可见）前还需处理

内部 clone / 私有远端不受下列各项影响；公网推送前逐项清掉。

| 项 | 实测（2026-11-28 12:05） | 处理方式 |
| --- | --- | --- |
| Arm 逐字条文 | 已排除：10 个 DDI 0487 提取件不在工作树也不在历史（`git rev-list --objects --all` 无该 10 个文件名） | 需要原文时按 `evidence/ARM-SPEC-POINTERS.md` 的表号＋页码在本地对自有 PDF 重新提取 |
| 版权声明原文引用 | `evidence/ARM-SPEC-POINTERS.md` 序言 3 行（约 40 词，作为排除依据的出处） | 公开前建议改为转述；这是本仓库现存的唯一第三方逐字文本 |
| 绝对路径／用户标识 | **56 个入库文件含 `/home/nikos`，合计 8,797 处**（2027-01-02 09:24 复测；第十轮入库后为 55／8,796；第十一轮新增 8 件 `evidence/r11_*` 中仅 `r11_config-fp-matrix.log` 含 1 处，其余 7 件与新 findings／handoff／台账增补均 0）；第十轮新增 **2 文件／8,062 处**（`gates/20270101-1cafb61.log` 263、`-run1-executor-defect.log` 7,799），`evidence/r10_*` 21 件、两份第十轮 findings、`handoff-20270101-round10.md`、`ci-steps-1cafb61/` 均 0（`run-gates.sh` v3 仍 1 处，净增 0）；`gates/tmp-b5078e1/` 6 件临时件另有 12 处（可删，`tmp-1cafb61/` 不入库）。历史口径：第九轮 53／734、第八轮 52／728、第七轮 49／454、第六轮 48／405、第五轮 45／307、第四轮 37／310、第三轮 26／244 | `git filter-repo --replace-text`（表达式 `/home/nikos==>~`），或直接向开发机交付 bundle |
| 本仓库自身许可 | 无 `LICENSE` 文件 | 公开前需声明（评审文档常用 CC-BY-4.0；注意与 Murus 的 Apache-2.0 分开） |

历史清洗记录：提交号 `f2bb88d` → `dbb59b1`（旧号作废），标签 `review-20261128-round1` 指向 `dbb59b1`。完整过程见 `log.md` §3 同日 12:05 行。
