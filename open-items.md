# 跨轮开放项台账

> 建立：2026-12-01 13:50（`date` 实测）。起因见 §2：第四轮 13 条新发现中 11 条是前轮已出现模式的复发，且 E1 在轮次交接中丢失跟踪。
>
> 用法：**每轮开轮第一步逐行过 §1**；关闭一行必须给「可机判证据」（测试名／CI 步骤／findings 行号），只写「已修」不算；不排期项必须写「缺什么」（沿 handoff §4 写法），否则视为假闭合。
>
> 定位：本文件只做跨轮索引，不复制判定正文。与 `findings/` 冲突时以 findings 为准并修正本文件。

## 0. 编号索引（查任何编号先看这节）

### 0.1 体系总览

| 前缀 | 含义 | 定义位置 | 参与派活？ |
| --- | --- | --- | --- |
| `N-` | 各轮新发现**缺陷**，跨轮连续编号（N-1～N-42，不复用） | 各轮 findings §4 | 是（handoff 按 N 派活） |
| 字母＋数字（A1～F4） | 首轮**交付动作**编号（22 个），不是缺陷编号 | `handoff-20261128-milestone.md` §1 | 是（第二、三轮按动作派活） |
| `HA-`／`ND-`／`RC-`／`SUS-` | reviewer **取证条目**：每核假设／非确定性／竞态／疑似 | `findings/20261128-milestone-*.md` | 否（仅证据） |
| `U-` | 首轮**无法判定项**（需求层 U 表 6 条＋一致性层 U-1～U-7；首轮合计 14 的口径见 log §5） | 首轮 findings 的 U 表 | 否（闭合后转动作或 N） |
| `H-1` | 首轮唯一 **P0**（RC-05 ＋需求层第 18 行合并升级，2026-11-28 11:11 人工裁决） | `handoff-20261128-milestone.md` §1.1 | 是（已闭合） |
| `CAL-` | 主会话**自查更正**（01～22） | 各轮 findings §7 | 否（方法记录） |

### 0.2 首轮动作编号（22 个：A1～F4）

| 编号 | 动作／问题 | 第二轮判定 | 后续 |
| --- | --- | --- | --- |
| A1 | stage-2 Block 描述符 XN 位改到 bit[54] | 已修 | — |
| A2 | 定稿 stage-2 内存属性语义并修 RAM 属性 | 未修（修法前提错误） | 第三轮步 2 判已修 |
| A3 | hypercall 补齐 ADR-008 四要素，失败不整机退出 | 部分 | 缺口转 N-6／N-7／N-8；第四轮主体已修，N-23 第五轮已修 |
| A4 | CNTV 虚拟定时器上下文恢复顺序 | 已修 | — |
| B1 | panic／fatal 路径产生真实退出码 | 已修 | — |
| B2 | 向量表未实现项不得 `b .` | 已修 | — |
| B3 | 非 EL2 自检报错路径自身会崩 | 已修 | — |
| B4 | panic 安全态改为 `wfi` | 已修 | — |
| B5 | `make run` 与 `make test-run` 终止条件分离 | 已修 | 「切换次数 = 12」验收阈值的出处；N-8 记载曾漂移为 13 |
| C1 | 1 ms 时间片实测不成立 | 已修 | — |
| C2 | 内存布局单源化＋启动期校验 | 部分 | 第三轮判未修（N-9）→ 第四轮步 3 已修 → 第五轮 N-18 闭合，动作整行关闭 |
| D1 | `ci.yml` 加 pipefail | 已修 | — |
| D2 | CI 断言改为「计数器严格递增」 | 已修 | 其阈值后被 N-19 指出形同虚设 |
| D3 | 修既有单测中被固化的错误断言（RC-28） | 已修 | — |
| E1 | doc-comment「示例」要素覆盖补齐 | 未修 | 第三轮判未修 → 第四轮丢跟踪 → 第四轮补 42 段主体 → 第五轮部分闭合 → **整行关闭（第六轮）**：N-25～N-28 全部关闭（47／28／19、doctest 19、§6.1 逐项相等） |
| E2 | 补 `CNTPCT_EL0` 指示性数字钩子 | 已修 | — |
| E3 | 补 doc-comment「Panic」要素（P1） | 部分 | 第三轮判已修（`# Panics` 4→5） |
| E4 | 补两个私有 `unsafe fn` 调用契约＋复核 `missing_safety_doc` | 已修 | — |
| F1 | 新增 `deny.toml` 并接 `cargo deny` 进 CI | 部分（配置无效） | 第三轮步 3 判已修（G9a rc=0） |
| F2 | geiger 调用形态显式指定目标与逐 crate 清单 | 已修 | — |
| F3 | SPDX 头＋`LICENSES/`＋REUSE 进 CI | 已修 | — |
| F4 | 给 ADR-005 的「unsafe 密度」定口径 | 未修 | 第三轮 §4.1 定案「落点清单相等制」→ 第四轮修 3/4 → 第五轮判四项全已修（N-13／N-14／N-15／N-21／N-23 闭合；残 N-28）→ **N-28 第六轮关闭，整行关闭** |

### 0.3 N 编号（42 条）

**第二轮（N-1～N-5，定义见 `findings/20261128-round2-develop-verification.md` §4）**

| 编号 | 问题 | 等级 | 现状 |
| --- | --- | --- | --- |
| N-1 | 错误架构规则被写进判据文件 | P0 | 第三轮判已修 |
| N-2 | `deny.toml` 非法取值致 `cargo deny` 配置解析失败 | P1 | 已修 |
| N-3 | clippy 在 `-D warnings` 下 13 条错误；CI 无 clippy | P1 | 已修 |
| N-4 | `arch/mem.rs` 汇编缺 `.type`／`.size` | P2 | 已修 |
| N-5 | workspace lints 不生效（clippy 靠 CI 命令行拼装） | P2 | 已修 |

**第三轮（N-6～N-11，定义见 `findings/20261130-round3-develop-verification.md` §4）**

| 编号 | 问题 | 等级 | 现状 |
| --- | --- | --- | --- |
| N-6 | VM 被终止后仍 `TEST PASS`＋`exit(0)`；CI 失败关键字命中 0 | P1 | 第四轮判已修；残 N-23 |
| N-7 | 故障驱动切换不重载 CNTHP，后继 VM 首量子零增长 | P1 | 已修；残 N-19／N-20 |
| N-8 | 跳过 halted VM 仍累加 `switches`；「两个 VM」硬编码 | P2 | 已修（主体）；残 N-17 |
| N-9 | C2 的「编译期检查」是同文件自等断言，`Makefile` 注释不实 | P2 | 已关闭（随 C2，12-01 复核） |
| N-10 | AOU-005 称「有主机侧单测覆盖」，实际是编译期断言 | P2 | 已修（半句）；残 N-12／N-16 |
| N-11 | `ci.yml` 注释声称的 `missing_docs`／`deny(warnings)` 不成立 | P2 | 第四轮判已修 |

**第四轮（N-12～N-24，均开放，定义见 `findings/20261201-round4-develop-verification.md` §4）**

| 编号 | 问题 | 等级 |
| --- | --- | --- |
| N-12 | AOU-005 两处不实（无 image 字段、`validate()` 不查镜像重叠、`-m` 启动即失败被证伪） | P1 |
| N-13 | CI F4 硬门 1 恒红（相对 `--manifest-path` ＋ grep 带空格模式） | P1 |
| N-14 | 14 行 unsafe 清单 evidence 指向不存在的 `# Safety` 段 | P2 |
| N-15 | 3 行 category=`extern-asm-decl` 实为普通调用 | P2 |
| N-16 | 闭合判据自指（`grep "主机侧单测"` 命中更正说明自身） | P2 |
| N-17 | `switches` 计自切换；`TEST FAIL` 不打印 switches | P2 |
| N-18 | 注入脚本 `-m 2048` 硬编码（C2 的第二真值） | P2 |
| N-19 | counter 阈值 100 tick vs 实测最小 350,654（恒绿） | P2 |
| N-20 | `timer_reload()` 返回 `(before, after)` 被丢弃 | P2 |
| N-21 | ADR-005 第 4 条两处与实现不符 | P2 |
| N-22 | `hbreak *0x5000000c` 绑死 `entry.s` 偏移 | P2 |
| N-23 | 注入用例未接入 CI／Makefile | P2 |
| N-24 | 错误注释致脚本放弃 rc 断言（`exit(4)⇒qemu_rc=4` 已证伪） | P2 |

**第五轮（N-25～N-28，定义见 `findings/20261202-round5-develop-verification.md` §4）**

| 编号 | 问题 | 等级 | 现状 |
| --- | --- | --- | --- |
| N-25 | E1 覆盖表漏 4 个 pub 处理入口（无 doctest／无降级） | P2 | 已关闭（第六轮）：4 段齐、doctest 仍 19；删段反向 46／27（findings round6 §2 步 1） |
| N-26 | §6.3 对账等式与真实分类不符（单数标题、24／18 构成、19 vs 18） | P2 | 已关闭（第六轮）：47／28／19、§6.1 逐项相等、M-a／M-b／M-c 三向（findings round6 §2 步 2） |
| N-27 | 模板 `# 示例` vs 实现 `# Examples` 段名不一致 | P3 | 已关闭（第六轮）：`# 示例`＝0、单数＝0（findings round6 §2 步 3） |
| N-28 | ci.yml 硬门 2 注释未提 `ALLOWED_CRATES` | P3 | 已关闭（第六轮）：注释点名、`unsafe_check.py:45` 可解析（findings round6 §2 步 4） |

**第六轮（N-29～N-30，定义见 `findings/20261203-round6-develop-verification.md` §4）**

| 编号 | 问题 | 等级 | 现状 |
| --- | --- | --- | --- |
| N-29 | 步 5 交付证据仍缺 3 项（TAB／JSON 硬门／逐条命令＋rc；反向注入无命令与 rc） | P3 | 已关闭（第七轮）：提交 `0628e91` 三项证据齐（TAB 三形态 rc 2／1／0、JSON 两向 rc 0／1／1、反向三向命令＋rc）（findings round7 §2 步 3） |
| N-30 | §6 文本两处精度：§6.3「三条命令」vs 四条；trap 类覆盖声明过宽（el2／lower unexpected 无触发路径） | P3 | 已关闭（第七轮）：`三条 grep 命令`＝1／旧句 0、`防御路径`＝1、全仓 `Exercised by`＝0；M-p／M-q／M-r 三杀（findings round7 §2 步 1-2、§3） |

**第十轮（N-31～N-35，定义见 `findings/20270101-round10-phase1-5-verification.md` §3／§2）**

| 编号 | 问题 | 等级 | 现状 |
| --- | --- | --- | --- |
| N-31 | console TCP 测试连接竞态：`console_check` 遇对端关闭静默 break，场景随机超时（full 301 s／console 0x1d／single-uart 0x02） | P1 | 开放（第十轮） |
| N-32 | shim-owner（service）`reset_vm` 只校验 shim 不校验 service Linux 镜像；重启报 completed／running 后 LOCK FAILED 整机复位 | P1 | 开放（第十轮） |
| N-33 | `scenarios.json` 顶层 `staging` 的 base／max_len／kind 无机器校验（第二真值） | P2 | 开放（第十轮） |
| N-34 | 注释与实现漂移 + 「M6」里程碑命名残留 | P3 | 开放（第十轮） |
| N-35 | `build-primacy-stub.sh` 依赖调用时 cwd（工作区根 E0463 rc=101／murus 下 rc=0） | P2 | 开放（第十轮） |

**第十一轮（N-36～N-42，定义见 `findings/20270102-round11-phase1-m1-m5-verification.md` §3／§2）**

| 编号 | 问题 | 等级 | 现状 |
| --- | --- | --- | --- |
| N-36 | SMMU 配置禁用 FP helper × 多 vCPU 必 TDM：guest2 2-vCPU@pcpu3 走直通 FP，FP/SIMD 状态跨 vCPU 不保存（3/12 配置冲突） | P1 | 开放（第十一轮） |
| N-37 | FP 上下文保存/恢复无功能测试；AOU-029 证据声明指向不存在的 `tools/test-m5.py`／`make test-m5` | P2 | 开放（第十一轮） |
| N-38 | `ICH_HCR_EL2` bit7=VGrp1DIE 误注为 EOI 维护使能；guest 禁用 Group 1 时维护 PPI 电平不被清除（潜在风暴） | P2 | 开放（第十一轮） |
| N-39 | image header `load_offset`/`entry_offset` 第二真值：写入恒 0、`offsets()` 全仓 0 调用、boot 只读配置 | P2 | 开放（第十一轮） |
| N-40 | docs/murus-archive Phase 1 审计/证据文档陈旧命令与配置名；`check-docs-commands.py` 不扫 archive | P2 | 开放（第十一轮） |
| N-41 | ID 寄存器文档↔实现漂移＋`emulate_id_read` ESR 位段错且不可达＋CPTR 注释过期 | P3 | 开放（第十一轮） |
| N-42 | 杂项：gic.rs 注释 SGI 0 vs 常量 15、`el2_phys_eoi` 0 调用、Cargo.toml 注释、`boot_group` 运行时 0 消费者、switches/rounds 标签、fixtures README | P3 | 开放（第十一轮） |

### 0.4 使用提示

- 看到「C2 判未修」：查 §0.2 的 C2 行——它指「内存布局单源化」这个动作，其缺陷化身是 N-9。
- 看到「F4 修 3/4」：F4 是动作编号，四项施工在第三轮 handoff §4.1；第四轮修 3/4，第五轮判四项全已修（残 N-28 为 CI 注释同步）。
- 看到「B5 阈值 12」：B5 是「终止条件分离」动作，12 是其验收数（见 N-8）。

## 1. 当前开放项

| ID | 首报 | 主题 | 状态 | 关闭条件（可机判） |
| --- | --- | --- | --- | --- |
| E1 | 第一轮 20261128（三份报告均含） | pub 项「示例」要素覆盖不足：25 个 pub 项（hv-core 16／platform-qemu-virt 9／guest-stub 0），示例仅 2 个（`partition.rs`、`stage2.rs` 各一；第三轮同口径三点回测围栏行 4/4/4）。`# Panics` 5 处属 E3 要素、不属本行；**第五轮口径更正：pub fn 46＋1 struct，旧 25 作废**（findings round5 §9） | **已关闭（第六轮）**：47 段＝28（列 0）＋19（缩进 4）、doctest 19、§6.1 逐项相等；N-25～N-28 全关闭 | — |
| C2 | 第二轮 20261128 | `-m` 与 `RAM_SIZE` 交叉校验（单源化） | **已关闭（第五轮）**：N-18 已修（`tools/ram_mib.sh` 单源，Makefile 与注入脚本同用；`-m 2048` 硬编码 0 残留） | — |
| N-9 | 第三轮 20261130 | C2 的不实注释（「pins the relationship」） | **已关闭（2026-12-01 复核）**：`Makefile:30-34` 已按事实改写（derived from `RAM_SIZE_MIB`…`ifeq` guard fails the build loudly），自等断言已删；第四轮步 3 判「已修」时未点名，本行补记 | — |
| F4 | 第二轮起（第三轮 §4.1 定案） | unsafe 落点门禁（清单相等制） | **已关闭（第六轮）**：N-13／N-14／N-15／N-21／N-23／N-28 全部关闭；硬门 1 JSON 两向、硬门 2 集合相等与白名单均绿 | — |
| N-25 | 第五轮 | E1 覆盖表漏 4 个 pub 处理入口（无 doctest／无降级） | **已关闭（第六轮）**：4 段齐（`boot.rs:194/270/297/312`）且无可执行围栏、doctest 仍 19；删段反向 46／27 | — |
| N-26 | 第五轮 | §6.3 对账等式与真实分类不符（单数标题、24／18 构成、19 vs 18） | **已关闭（第六轮）**：三 grep 47／28／19、§6.1 表 19 项与 `--list` 逐项相等、构成 28＋19 含两处混装；M-a／M-b／M-c 三向 | — |
| N-27 | 第五轮 | 模板 `# 示例` vs 实现 `# Examples` 段名不一致 | **已关闭（第六轮）**：模板四英文段名；`# 示例`＝0、单数＝0、TAB＝0 | — |
| N-28 | 第五轮 | ci.yml 硬门 2 注释未提 `ALLOWED_CRATES` | **已关闭（第六轮）**：`ci.yml:213-220` 点名、`tools/unsafe_check.py:45` 定义可解析、门禁 OK 61 sites | — |
| N-29 | 第六轮 | 步 5 交付证据缺 3 项（TAB／JSON 硬门／逐条命令＋rc） | **已关闭（第七轮）**：`0628e91` 提交信息三项均含「命令原文＋rc＋关键输出行」（TAB rc 2／1／0、JSON 两向 rc 0／1／1、反向三向各 rc=0，变异先验证生效） | — |
| N-30 | 第六轮 | §6.3「三条命令」vs 四条；trap 类覆盖声明过宽（el2／lower unexpected 无触发路径） | **已关闭（第七轮）**：`三条 grep 命令`＝1、旧句 0、`防御路径`＝1、全仓 `Exercised by`＝0；M-p／M-q／M-r 全部被杀且恢复绿 | — |

| N-31 | 第十轮 | console TCP 测试连接竞态致场景随机超时（full／console 0x1d／single-uart 0x02） | **开放（第十轮）** | 三场景连跑 3/3 PASS 且去掉 0.6 s 延迟补丁；EOF 即时失败信息含 `peer closed`（findings round10 §3 N-31、handoff §1 步 2） |
| N-32 | 第十轮 | shim-owner `reset_vm` 只校验 shim，service Linux 镜像破坏时重启误报完成后整机复位 | **开放（第十轮）** | 注入 service staging CRC 破坏 ⇒ `rebuild-failed` 且无 reboot；恢复后 `restart-completed` → `running`（findings round10 §3 N-32、handoff §1 步 1） |
| N-33 | 第十轮 | `scenarios.json` 顶层 staging 数值字段无机器校验 | **开放（第十轮）** | 注入 `r10_inject-staging-meta.log` 同款改动 ⇒ `make check-rename` rc≠0；恢复 rc=0（findings round10 §3 N-33、handoff §1 步 3） |
| N-34 | 第十轮 | config-tool／build.rs／image.rs 注释漂移 + 「M6」命名残留 | **开放（第十轮）** | `grep -rn 'M6' crates tools scenarios.json` = 0；注释与 `generate`／`wrap_image` 实情一致（findings round10 §2 N-34、handoff §1 步 5） |
| N-35 | 第十轮 | `build-primacy-stub.sh` 依赖 cwd | **开放（第十轮）** | 工作区根与 `murus/` 两 cwd 执行 `build-all.sh` 均 rc=0 且产物字节一致（findings round10 §2 N-35、handoff §1 步 4） |
| N-36 | 第十一轮 | SMMU 配置禁 FP helper × 多 vCPU TDM（3/12 配置走直通 FP，跨 vCPU 不保存状态） | **开放（第十一轮）** | `r11_config-fp-matrix.py` 冲突 3/12 → 0；`qemu-4vm-full`／`smmu-pcie`／`smmu-audit-reject`／`tdm-smp` PASS 且 FP 状态测试能区分 helper 有无（findings round11 §3 N-36、handoff §1 步 1） |
| N-37 | 第十一轮 | FP 上下文无功能测试；AOU-029 证据声明不实 | **开放（第十一轮）** | 新 FP 状态测试两向（注入失效红／恢复绿）；AOU-029 所引命令/脚本存在（findings round11 §3 N-37、handoff §1 步 2） |
| N-38 | 第十一轮 | `ICH_HCR_EL2` bit7=VGrp1DIE 误注＋维护风暴 | **开放（第十一轮）** | guest 禁用 Group 1 用例：修复前观测风暴、修复后 PASS；注释与位段一致（findings round11 §3 N-38、handoff §1 步 3） |
| N-39 | 第十一轮 | image header 偏移第二真值 | **开放（第十一轮）** | 二选一：validate 比对 header/配置（注入拒绝两向），或 header 偏移 RES0＋`offsets()` 删除/改文档；`qemu-4vm-image-reject` PASS（findings round11 §2 N-39、handoff §1 步 4） |
| N-40 | 第十一轮 | archive 文档陈旧命令/配置名；`check-docs-commands.py` 不扫 archive | **开放（第十一轮）** | 注记后 `r11_stale-doc-refs.sh` 命中逐行带历史注记，或检查入 `make check` 两向（findings round11 §2 N-40、handoff §1 步 5） |
| N-41 | 第十一轮 | ID 寄存器文档↔实现漂移＋`emulate_id_read` 位段错且不可达＋CPTR 注释 | **开放（第十一轮）** | 旧口径 grep = 0；`emulate_id_read` 位移与 `emulate_gic_sgi` 一致或删分支注不可达；`cargo test` 75 passed（findings round11 §2 N-41、handoff §1 步 6） |
| N-42 | 第十一轮 | 注释漂移／死代码／无消费者配置项（6 项杂项） | **开放（第十一轮）** | `SGI 0 is`=0、`el2_phys_eoi` 0 或 ≥2、fixtures README `staging_overlap`=6、`include_bytes!` 仅 `fp.rs:32`、`make check` rc=0（findings round11 §2 N-42、handoff §1 步 7） |

**已整体关闭**（不逐条列）：第二轮 N-1～N-5 经第三轮核实判已修；第三轮 N-6／N-7／N-10／N-11 主体经第四轮判已修（残留见 N-17／N-19／N-20／N-12／N-16）；第三轮 A3「部分」转出的 N-6～N-8 已按步骤处置；第三轮 N-8 主体（选／计解耦）已修，残留 N-17。**第四轮 N-12～N-24 经第五轮核实全部判已修**（findings/20261202 §2 逐条：硬门 1 两向、rc 断言、ram_mib 单源、evidence／category／白名单四向、自切换／阈值／reload、AOU-005／ADR-005 文本）；C2 随 N-18 关闭。**第五轮 N-25～N-28 经第六轮核实全部判已修**（findings/20261203 §2 步 1-4 与 §3 反向三向）；E1、F4 两行随 N-25～N-28 整行关闭。**第六轮 N-29～N-30 经第七轮核实全部判已修**（findings/20261203-round7 §2 三步与 §3 文案项三杀）；**§1 当前开放项自此为 0 条**（第九轮保持）。**第十轮新增开放 5 条**（N-31～N-35，见上表与 [handoff-20270101-round10.md](handoff-20270101-round10.md)）。**第十一轮新增开放 7 条**（N-36～N-42，见上表与 [handoff-20270102-round11.md](handoff-20270102-round11.md)；两轮合计开放 12 条）。

## 2. 模式复发分析（2026-12-01 第四轮；2026-12-02 补第五轮 §2.5；2026-12-03 补第六轮 §2.6、第七轮 §2.7、第八轮 §2.8；2026-12-17 补第九轮 §2.9；2027-01-01 补第十轮 §2.10；2027-01-02 补第十一轮 §2.11）

13 条新发现中 **11 条属既有模式**，仅 2 条新类型。按主血缘归类（交叉归属只备注、不重复计数）：

### 2.1 同一处／同一条目直接延续（5）

| 本轮 | 前身 | 上轮修了什么 | 没覆盖到的地方 |
| --- | --- | --- | --- |
| N-12 | 第三轮 N-10 | 只改了「主机侧单测」半句 | 同段另两处不实（image 字段、`validate()` 重叠检查、`-m` 启动即失败） |
| N-17 | 第三轮 N-8 | 调用点不再无条件 +1 | 原语 `record_switch(to)` 在 `to == current` 时仍自增 |
| N-18 | 第三轮 C2 | Makefile ↔ 常量交叉校验 | 工具侧 `-m 2048` 是第二真值 |
| N-20 | 第三轮 N-7 | 新增 `timer_reload()` 并返回 `(before, after)` | 返回值被丢弃，只打重装前一个点 |
| N-23 | 第三轮 handoff 步 1 | 注入脚本入仓 | 未接 CI／Makefile，门禁里不存在 |

### 2.2 同一模式、换位置（6）

| 模式 | 本轮实例 | 前轮实例 |
| --- | --- | --- |
| 门禁失效（看不见／恒红／恒绿／不存在） | N-13 恒红、N-19 恒绿、N-23 不存在（主归 §2.1） | 第三轮 N-6 看不见 |
| 文档／注释与实现不符 | N-21、N-24（N-12 主归 §2.1） | 第三轮 N-9、N-10、N-11；其中 N-9／N-11 是第三轮刚修完的注释 |
| 硬编码／多真值 | N-22（与 N-18 同族） | 第三轮 C2 |
| 证据链 | N-14（N-16 见 §2.3） | 第三轮 N-10 |

### 2.3 新类型（2）

- **N-15**：category 枚举无语义校验（`extern-asm-decl` 实为普通调用）。
- **N-16**：闭合判据自指——与本仓库 CAL-05／CAL-08 同型（判据字符串出现在记录文本里，自己命中自己），在被审仓库首次出现。

### 2.4 为什么反复（机制，写给下一轮）

1. **修复以条目为单位，不以模式为单位**：handoff 每步对应一个条目，施工与自证都按条目做；同模式的第二、三份拷贝不在条目字面上（N-18 之于 C2，N-17 之于 N-8）。
2. **门禁有自指盲区**：CI 脚本自身不被检查。本地手动跑过 geiger ≠ CI 里那条命令能跑（N-13）；阈值只有在实测增量之后才能发现形同虚设（N-19）。
3. **文档类没有机器可判形式**：AoU 的「保证」是自然语言、实现是代码，两者之间没有断言，修的时候自然只修被点名那句（N-12 是 N-10 半句修复的后果）。
4. **自证同源**：修复者用同一套理解施工和验证，同源错误无法自发现；反向注入必须由外部（review 侧）做，且门禁类必须两向自证。

### 2.5 第五轮补充（2026-12-02）

4 条新发现全部落在 E1 收尾这一类，按主血缘归类：

| 本轮 | 前身 | 上轮做了什么 | 没覆盖到的地方 |
| --- | --- | --- | --- |
| N-25 | E1（首轮）＋第四轮 §6 覆盖表 | 补 42 段示例／降级 | 4 个 `pub unsafe extern "C"` handler 既无 doctest 也无降级；分母 46 未重数 |
| N-26 | N-14／N-16 的「证据链口径」族 | 写「机器可判」对账命令 | 单数标题不被 grep 命中；列 0／缩进 4 的归属与 doctest 数互不对应 |
| N-27 | N-21／N-24（文档-实现不符） | 模板沿用中文段名 | 实现全部英文 `# Examples`，两种写法并存 |
| N-28 | N-21（注释不完整同步） | 白名单落地 | CI 注释仍只描述集合相等，未提行级白名单 |

**缩进专项核验（2026-12-02，用户提醒触发）**：TAB＝0（`grep -rlP '\t' crates --include='*.rs'` 0 文件）；`42 ＝ 24（列 0）＋18（缩进 4）`，与 §6.3 的缩进口径一致。但同一盲区换形态仍存在：单数 `# Example` 1 处（`stage2.rs:111`）不被复数 grep 命中；`Partition` struct 的 doctest（`partition.rs:62`，列 0）未进 §6.1；4 个 handler 无段。结论：**缩进不是唯一盲区，命名形态与「段落归属」是同类**（CAL-15）。

### 2.6 第六轮补充（2026-12-03）

2 条新发现（均 P3），血缘归类：

| 本轮 | 前身 | 上轮做了什么 | 没覆盖到的地方 |
| --- | --- | --- | --- |
| N-29 | round5 handoff 步 5 自身（首轮「过程证据」要求的延续） | 已把「命令原文＋rc＋关键行」写进判据 | 交付说明仍只报结果值（如「→ 19」）；反向三向无命令与 rc；TAB 与 JSON 硬门两项未跑 |
| N-30 | N-26（对账口径）＋N-21／N-24（文档-实现不符） | N-26 修正了公式与构成 | 文字「三条命令」与示例四条的计数不一致；trap 覆盖声明把「向量表接线」当「handler 被执行」（与 N-19「阈值恒绿」同型：声称的检查没有实际判据） |

机制注释：N-29 属「证据链」族（N-14／N-16／N-26 之后的第四例），根因仍是修复者用结果值自证、不存原命令；N-30 是「文档断言无机器可判形式」的延续——建议下一轮把 §6.2 的覆盖声明也改成可 grep 的形式（如每 handler 一行「覆盖用例或「无端到端用例」」）。

### 2.7 第七轮补充（2026-12-03）

**0 条新发现**（P0–P3 均 0）——首次出现「修复半径收敛」信号：round-6 的 3 步施工一次全闭合，且 N-29 的证据链要求（命令原文＋rc＋关键行）首次完整满足；N-30 两落点均以可 grep 断言收口（`三条 grep 命令`／`防御路径`／`Exercised by` 三断言，M-p／M-q／M-r 三杀）。唯一新增为方法记录 CAL-18（handoff 命令可移植性与 rc 语义），对象是我方交付件而非被审仓库。

机制判断：前六轮的「条目制修复→同模式复发」链条在本轮未再出现；N-30② 的同族第三处（el2 段）由开发机自查清扫并显式报告，说明「按模式清扫」的派活方式已生效。

### 2.8 第八轮补充（2026-12-03，release 合并核实）

**0 条新发现**（P0–P3 均 0）——本轮对象是「发布合并」而非施工：release 净改动 9 文件全部为文档／版本／测试脚本，`ci.yml`／`crates/`／`doc/requirements.md`／白名单 **0 行改动**；`8db2131` 的 `ignore 12→2` 判「修 flake、断言原文未动」（本机 `make test-inject` 3/3 PASS）。

机制判断：合并侧风险与内容侧风险首次被分开核（CAL-19）——树等价三项（merge 树＝release 顶、main＝develop、已核 commit 是祖先）排除「合并失真」，净 diff 文件清单＋关键断言抽查排除「内容回退」。前七轮结论在 main 树抽样复核全部保持（findings round8 §5）。

### 2.9 第九轮补充（2026-12-17，方法层：复现器异构）

**0 条新发现**（Murus 侧 P0–P3 均 0；T-1～T-4 为可选移交项、O-1～O-4 为观察）——本轮暴露的不是被审仓库的缺陷，而是**本包自身的复现器与 GitHub Actions 不同构**。按既有模式归类：

| 模式 | 本轮实例 | 前轮实例 |
| --- | --- | --- |
| 门禁失效（看不见／恒红／恒绿／不存在） | 新增第五形态：**子集复现**——`run-gates.sh` v1 的 G6 只抄 5 条 grep，未执行同一 `run:` 块里的 awk，撇号缺陷在 12-02、12-03 两轮门禁期间持续可见却未被判定（findings round9 §2.1） | 第三轮 N-6、第四轮 N-13／N-19／N-23 |
| 文档／注释与实现不符 | `run-gates.sh` v1 头注释称「在本机复现 ci.yml 的步骤」，实际取窄子集（findings round9 §2.1） | N-9／N-11／N-21／N-24（本轮对象为本包自身） |
| 证据链 | 门禁日志记录了工具**路径**，未记录与 CI 的**互认前提**（action 版本）；`reuse-action@v2` 与 reuse 6.3.0 对同一棵树给出相反结论（§2.2） | N-14／N-16／N-26／N-29（CAL-09 族的扩展：证据必须包含互认前提） |

机制判断：这是 §2.4 第 4 条「自证同源」在门禁复现维度上的实例——review 侧用自家脚本替代「CI 真跑」，而脚本从未与 ci.yml 对账；12-16 之前没有任何一次真实 runner 执行，所以「本机发现不了 CI 缺陷」是结构性必然。加固已实施（`run-gates.sh` v2：G0 全 `run:` 块 `bash -n`、G6／G10／G11 原样执行提取件、G9b 版本同源＋仓库外干净树），判据写入 **CAL-20**。

### 2.10 第十轮补充（2027-01-01，Phase 1.5 首次功能核实）

**5 条新发现（P1 2、P2 2、P3 1）**——本轮对象是 Phase 1.5 新增面（staging 镜像源、四条装载路径、四角色镜像、console 场景），按既有模式归类：

| 模式 | 本轮实例 | 前轮实例 |
| --- | --- | --- |
| 隔离语义缺口（失败未遏制） | N-32：shim-owner `reset_vm` 只校验 shim，owner Linux 镜像破坏时先报 completed／running，再在 SMMU 锁定后装载失败走 `exit(2)` ⇒ 非 `test-run` 构建整机复位（findings round10 §3） | N-6／N-7（致命事件被吞、后继 VM 受影响）、N-12（AOU 不实） |
| 测试驱动／harness 竞态（新类型：连接生命周期） | N-31：`console_check.Link.pump` 遇 EOF 静默 break，`connect` 不校验对端存活 ⇒ 3 场景随机超时；迟到 0.6 s 连接 3/3 PASS（findings round10 §3） | 新增类型（此前竞态都在被测内核侧：SUS-01、N-7） |
| 文档／注释与实现不符 | N-34：config-tool 头注释与 inputs 注释、`build.rs` 任务数、`image.rs` write_header 调用者、`M6` 命名残留（findings round10 §2） | N-9／N-11／N-21／N-24 |
| 配置第二真值（单源族） | N-33：`scenarios.json` 顶层 staging 数值字段与 TOML 可漂移且无校验（findings round10 §3） | N-9、C2／N-18（`-m` 与 RAM_SIZE 单源） |
| 脚本对调用环境隐含依赖（新类型：cwd／toolchain） | N-35：`build-primacy-stub.sh` 未切 cwd／未锁 toolchain，工作区根 rc=101、`murus/` 下 rc=0（findings round10 §2） | 新增类型 |

机制判断：Phase 1.5 的「四条装载路径共用校验」在**运行期重启**这条路径上漏了 shim-owner 分支——与 §2.4 第 2 条「新增入口未挂到既有校验」同源；而 N-31 是首次把「测试夹具自身的失败语义」列为缺陷，前提是它足以让 22 场景门禁随机飘红（P1 定级口径：影响 CI 结论可信度）。

### 2.11 第十一轮补充（2027-01-02，Phase 1 M1–M5 首次功能核实）

**7 条新发现（P1 1、P2 4、P3 2）**——本轮对象是 v0.2.1 之后首次补审的 Phase 1 面（配置校验、FP helper、vGIC/vTimer、镜像格式、M1–M5 文档与证据链），按既有模式归类：

| 模式 | 本轮实例 | 前轮实例 |
| --- | --- | --- |
| 隔离/状态语义缺口（配置前提不成立） | N-36：`fp::enabled = !has_smmu` 的注释前提「SMMU 配置不多路复用 vCPU」被 `config.rs` 多 vCPU 必 TDM 规则与 3/12 配置否定，guest2 2-vCPU@TDM 走直通 FP，跨 vCPU 状态不保存（findings round11 §3） | N-32（隔离语义缺口）、N-12（AOU 不实） |
| 证据链缺口（声明指向不存在物） | N-37：AOU-029 引 `tools/test-m5.py`／`make test-m5` 不存在；FP 状态无任何功能测试，19 场景 PASS 不构成反证（findings round11 §3） | N-14／N-16／N-26／N-29／N-10 |
| 文档/注释与实现不符 | N-41：`guest_id_aa64pfr0_el1` 文档称清 FP/SIMD 而实现直读；`emulate_id_read` 位段错且 TID3 不可达；CPTR 注释过期；N-38：`ICH_HCR_EL2` bit7 误注为 EOI 维护；N-42：gic.rs 注释 SGI 0 vs 常量 15、Cargo.toml 注释（findings round11 §2） | N-9／N-11／N-21／N-24／N-34 |
| 硬编码/多真值（第二真值） | N-39：image header `load_offset`/`entry_offset` 写入恒 0、`offsets()` 0 调用，boot 只读配置（findings round11 §2） | N-9、C2／N-18、N-33 |
| 证据/文档陈旧引用（归档不扫） | N-40：archive Phase 1 审计/AOU/report 仍引 `m5.toml`/`make test-m5` 等已不存在入口；`check-docs-commands.py` 只扫 7 产品文档（findings round11 §2） | N-34（M6 命名残留）同族 |
| 无消费者/死代码（新类型：配置项无运行时消费） | N-42：`el2_phys_eoi` 0 调用、`boot_group` 仅配置/校验/生成层、`should_exit` rounds/标签 switches 不一致（findings round11 §2） | 新增类型（第十轮 N-35 也是脚本/环境侧） |

机制判断：本轮是**首次功能核实 Phase 1**（v0.2.1 后 Phase 1 功能核实缺口），因此 7 条多为「Phase 1 当时成立、Phase 1.5 重构后未回看」的沉淀：N-36 的前提被后续 M5 多 vCPU 必 TDM 规则推翻而注释与开关未同步（与 §2.4 第 1 条「按条目修复、不按模式清扫」同源）；N-37／N-40 是证据链在归档迁移后失去可执行性；N-38／N-41 属位段与文档未随规范/策略更新。建议下轮核实以「配置矩阵 × 代码开关」与「归档命令可执行性」两类机判为固定入口。

## 3. 不排期与无法判定（不排期 ≠ 已关闭）

| 项 | 为什么 | 缺什么 | 来源 |
| --- | --- | --- | --- |
| 3 VM 编译期实验 | 需人工定义分区布局与调度期望 | Phase 1 多 VM 形态 | handoff §4 |
| 真机内存类型／CNTHP PPI 路由／PL011 与 SCTLR_EL2 复位值 | QEMU 不建模 | 真板／硅片 Rev（Phase 1 出口） | handoff §4、findings §6 |
| geiger 版本升级策略 | 工程决策 | 人工定是否由 Dependabot 管理 | handoff §4 |
| counter 阈值严格推导 | 依赖 CNTFRQ 与 CI 机器速度 | CI 先打印 `CNTFRQ_EL0` 再换算 | handoff §4 |
| ~~`cargo deny check` advisories~~ | **2026-12-03 第七轮已翻绿**：本机在线 rc=0 四段 ok（advisories/bans/licenses/sources），开发机 `--offline` 同判 rc=0 | — | findings round7 §5 |
| 开发机侧 geiger／gdb-multiarch 缺失 | 判据执行依赖两工具；开发机自报未跑 | 开发机补装，或交付说明明示由 review 侧代跑（附证据指针） | findings round5 §6 |
| GitHub Actions 实际结果 | 本工作区不能触发远端 CI；**2026-12-16 已有首个真实运行样本**——两次失败（awk 撇号解析、`reuse-action@v2` 与 `REUSE.toml` 不兼容）均已由 `3be370d`／`3e5be39` 修复，本机 v2 门禁已按同源口径复现（G0／G9b） | main／develop／tag 三个工作流在网页侧的**最终状态**仍需确认（本机无 `gh` 与认证） | findings round9 §6–§8；log.md §2 的 12-17 行 |
| QEMU 10.2.1 上 N-31 复现确认 | 本机 QEMU 11.1.3；chardev 提前关闭只在 11.1.3 实测到 | CI `Four-VM guest scenarios`／`Console scenarios` 两步日志（本机无 `gh` 与认证） | findings round10 §6；N-31 |
| FP 上下文寄存器级注入测试 | 属 FP 变更，须人批后入库；本轮仅静态矩阵＋源码论证 | 人批（批准人与范围） | findings round11 §6；N-36／N-37 |

## 4. 维护规则

1. **开轮**：先逐行过 §1，与最新 commit 对账；发现漏跟踪（如 E1）立即补登并在 `log.md` §3 记一行。
2. **收轮**：本轮新发现（含 P2）全部登入 §1；关闭项移入「已整体关闭」段并附证据指针。
3. **冲突**：与 `findings/` 不一致时以 findings 为准，修正本文件并记 log。
4. **禁止**：把「不排期」写成「已修」；把「加了检查」当成「检查会红」。
