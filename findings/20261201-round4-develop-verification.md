# 第四轮 · develop 修复核实（round-3 六步施工 ＋ §4.1 F4 四步）

> 本文件是对 [../handoff-20261130-round3.md](../handoff-20261130-round3.md) §2 六个施工步骤与 §4.1 F4 四项施工的**修复核实**。判定口径沿用四档（已修／部分／未修〔修法缺陷〕／判据失效），并执行既有的三条硬纪律：① 先看「改法依据的条文说了什么」，再看「改动是否存在」；② 闭合判据按反向注入验——改掉另一侧必有一处失败、恢复后必全绿；③ 凡致命路径改动必须做运行时注入＋对照组。第四轮新增一条：**证据指针必须可解析，非空不等于可解析**（见 §7 CAL-09）。

## 元信息
| 项 | 值 |
| --- | --- |
| 检查维度 | 三层合并（判据与需求正确性＝第 1 层；sysregs/stage2 语义与跨 crate 一致性＝第 2 层；门禁、故障注入与调度扰动＝第 3 层） |
| 轮次 | milestone（第四轮 · 修复核实） |
| 被审仓库与范围 | `murus/` @ **6836414**（分支 `develop`，与 `origin/develop` 同步，`git status --porcelain -uall` 命中 **0**）；对比基线 **2214a47**（第三轮被审 commit），间隔 **22 文件／＋851 −109 行**；`git rev-list --count HEAD..origin/develop` = 0 |
| 需求基线版本 | `murus/doc/`（与代码同 commit）。本轮被改动的判据行：`doc/aou-assumptions.md:63`（AOU-005）、`doc/architecture-decisions.md:64`（ADR-005 第 4 条）——两者均按「改法依据」复核，不只看是否改过 |
| 前置门状态 | G1–G5、G5b×3、G7a／G7b、G9b 全 rc=0，原始日志 [../gates/20261201-6836414.log](../gates/20261201-6836414.log)；G9a 因取 advisory DB 时网络握手失败，判「无法判定」（§6）。工具版本 rustc／cargo 1.99.1、QEMU 10.2.2、cargo-geiger 0.14.0、cargo-deny 0.22.2、reuse 6.3.0 |
| agent 独立性 | **同会话（独立性降级）**：与制定 round-3 清单同一会话。缓解措施：本轮所有数字对 6836414 重新实测（含在 2214a47 的只读解包上复跑同一探针，见 §2.1 步 1）；前轮口径错误在本轮更正（§7 CAL-09 的探针自限） |
| 检查起止时间 | 2026-12-01 10:51–11:20（起＝门禁日志首行时刻 10:51:24，止＝本行撰写时刻；均本机 `date` 口径。静态核对早于首份取证落盘，无独立时刻记录，不臆造） |

## 1. 结论速览
- **汇总数复算（CAL-06 落成物）**：下列数字由 [../evidence/r4_tally.sh](../evidence/r4_tally.sh) 从本文件三张明细表机判得出。实测输出（2026-12-01 11:20）：
  ```
  §2 round-3 六步施工    已修 4  部分 2  未修 0  行数 6
  §2.1 F4 四项施工       已修 3  部分 1  未修 0  行数 4
  §4 本轮新增发现        P1 2    P2 11   行数 13
  §6 无法判定            行数 3
  期望值对照：10 项全 ok（脚本 rc=0）
  ```
  复跑：`bash ../evidence/r4_tally.sh`（首参可指定报告路径）。
- round-3 的 6 个施工步骤：**已修 4**（步 1 致命事件可见、步 2 量子重装、步 3 `-m` 单源、步 6 CI 注释＋workspace lints）、**部分 2**（步 4 选择／计数解耦、步 5 AOU-005 措辞）→ 4＋2＋0＝6。
- §4.1 的 F4 四项：**已修 3**（探针入仓、清单、集合相等门）、**部分 1**（两条布尔硬门：`forbid` 成立，但 CI 门 1 恒红、门 2 不存在）→ 3＋1。
- **本轮新增 13 条发现**：**P1 2 条**、**P2 11 条**。两条 P1：① **CI 的 F4 硬门 1 从未成功过**（相对 `--manifest-path` 直接报错；即便改绝对路径，grep 的 `"forbids_unsafe": true` 带空格而 JSON 是紧凑 `"forbids_unsafe":true`，两缺陷叠加 ⇒ 该步骤恒失败，N-13）；② **AOU-005 仍有两处不实**（`validate()` 不查与 hypervisor 镜像重叠；「`-m` 改变则启动失败」被 `-m 1024` 实测证伪，N-12）。
- 仍开放：**P0 0**、**P1 2**（N-12、N-13）、**P2 11**（N-14～N-24）。第三轮的 N-6／N-7／C2／N-11 四条主体已闭合，残留项转为本轮 P2。
- 门禁首次在**修正执行器**后全绿：run-gates.sh 的 G5 在 pty stdin 下会因 QEMU `mon:stdio` 的 `tcsetattr` 触发 SIGTTOU 挂起（4/4 复现 timeout 124 且零输出），加 `</dev/null` 后 8/8 通过；G5b 的 `grep -c 'TEST PASS'` 会把 G6 自己打印的「未命中: TEST PASS」算进去，造成假信号，已改为行首锚定。二者均为**执行器缺陷**，不是被测代码缺陷（§5.2）。
- `murus/` 全程只读：所有注入都在 `.firecrawl/rc/mut` 隔离副本中进行；交付前复测 `git status --porcelain -uall` 仍为 **0 行**，且 `tools/__pycache__` 不存在（本轮探针一律带 `PYTHONDONTWRITEBYTECODE=1`）。

## 2. round-3 六步施工逐项核对表
| 步 | 动作 | 判定 | 实测证据（文件:行 ＋ 运行） | 缺口 |
| --- | --- | --- | --- | --- |
| 1 | 让致命事件对门禁可见 | **已修** | `boot.rs:197-218` 非 HVC 分支打印 `guest fault` → `:216` 置 `halted` → `switch_next()`；`:316-325` 位图；`:363` `pick_next_live` 跳过 halted；`:378-385` 位图非零 → `TEST FAIL (vm halted = …)` ＋ `exit(4)`；`:366-369` 全 halted → `exit(5)`；`ci.yml:78-127` 失败关键字含 `guest fault\|all VMs halted`；`tools/inject-stage2-fault.sh` 入仓。运行：注入用例 `r4_inject.out` 得 `guest fault` ＋ `TEST FAIL (vm halted = 0x1)`、无 `TEST PASS`、script rc=0；正常路径 `r4_normal.out` rc=0、`switches = 12`。**反向注入 M2**：把条件改成 `bitmap == 0xFFFF…` 后，注入用例 rc=1 并出现 `TEST PASS`（复现原缺陷形态）；恢复后全绿。**M6**：TEST PASS 分支改 `exit(4)` ⇒ `qemu_rc=4`，改回 `exit(0)` ⇒ `qemu_rc=0`，证明半主机退出码可传回 | N-23（注入用例未接入 CI／Makefile，回归保护仍靠手工）、N-24（脚本注释称 QEMU 恒返回 0，被 M6 证伪）、N-17（`TEST FAIL` 行不打印 switch 数） |
| 2 | 每次切换必重载量子 | **已修** | `boot.rs:402` `let _ = hv.platform.timer_reload()` 位于 ERET 前最后一步；IRQ 路径 `platform-qemu-virt/src/lib.rs:77` 只 ack＋eoi；`platform.rs:85,94,98` 新增 `timer_reload`／`read_cntpct`；`timer.rs:36-44` 返回 `(before, after)`。**M1**：删掉 `switch_next()` 里的 `timer_reload()` 后，vm1 counter 恒 0、vm0 恒 254526；把 `ci.yml` 的 awk 抽取件 `r4_ci_awk.awk` 套到该日志 ⇒ rc=1（`counter not strictly increasing for vm=0`）；恢复后同一 awk rc=0（`r4_m1_awk.log`）。注入跑故障后 vm1 每量子仍增长 ~25–30 万 | N-19（CI 阈值 100 tick 与「一个量子」相差约 3500 倍）、N-20（`(before, after)` 被丢弃，未入日志） |
| 3 | `-m` 与 `RAM_SIZE` 单源化 | **已修** | `Makefile:35-44` 用 sed 从 `memory.rs` 的 `RAM_SIZE_MIB` 派生 `RAM_MIB`，空值 `ifeq` 直接 `$(error)`；`memory.rs:19-22` 常量私有、`RAM_SIZE` 派生；旧的自等断言已删。**M5**：常量 2048→1024 ⇒ `make -n` 输出 `-m 1024`；常量改名 `RAM_MIB_TYPO` ⇒ `Makefile:38: *** failed to derive RAM_MIB …`（rc=2）；恢复 ⇒ `-m 2048`（`r4_c2.log`） | N-18（`tools/inject-stage2-fault.sh:76` 硬编码 `-m 2048`，成为仓库内第二个真值源） |
| 4 | 选择与计数解耦 | **部分** | `scheduler.rs:51` `pick_next_live()` 纯选择（循环 `VmId::COUNT` 次）、`:64` `record_switch()`；`vm.rs:24,27` `COUNT`／`ALL`；`boot.rs:352` 打印 `switches()+1`、`:363` 跳过 halted。4 个单测覆盖跳过与阈值。**缺口在语义**：`record_switch(to)` 在 `to == current` 时仍自增，注入跑故障后连续 7～9 次 `vm=1` 行都是 vm1→vm1 自切换，`switches` 并非「只反映真实切换」；`TEST FAIL` 行不打印 switch 数，步骤判据①（「注入后仍打 switches = 12」）字面未达成；判据②（3 VM 编译期实验）未执行 | N-17 |
| 5 | AOU-005 措辞与实现对齐 | **部分** | `aou-assumptions.md:63` 已改为「`MemoryLayout::validate()` ＋ `partition.rs` 编译期断言双重保证」。但：① `platform.rs:16-29` 的 `MemoryLayout` **没有 image 字段**，`:34-48` 的 `validate()` 只查 vm0／vm1 在 RAM 内且互不重叠，**不查与 hypervisor 镜像重叠**；② `partition.rs:118-129` 的 `const _` 只断言 guest 内部偏移有序且 < 2 MiB；③ 「若 `-m` 改变则启动即失败」被 `-m 1024` 实测证伪（`r4_1g.log`：`qemu_rc=0`、`TEST PASS`）。判据 `grep -c "主机侧单测" = 0` 实测 **1**（更正说明引用了原短语，自引用陷阱） | N-12、N-16 |
| 6 | CI 注释按事实改写 ＋ workspace lints | **已修** | `ci.yml:34-38` 现写「`missing_docs` 由 `[workspace.lints.rust]` 对每个成员生效；`deny(warnings)` 只在 Ferrocene 下生效」；`Cargo.toml:39-49` `missing_docs = "deny"`；三 crate `Cargo.toml:13-14` 均 `[lints] workspace = true`。**M4**：加一个无文档 `pub fn` ⇒ clippy `error: missing documentation for a function`（rc=101）；删回 ⇒ rc=0（`r4_n11.log`） | 无 |

### 2.1 §4.1 F4 四项施工逐项对账
| # | 动作 | 判定 | 本轮实测证据 |
| --- | --- | --- | --- |
| 1 | 探针入仓 | **已修** | `tools/unsafe_sites.py`（186 行，`--sites`／`--density`／`UNATTRIBUTED`）与第三轮 `evidence/r3_unsafe_density.py` 在同 commit 上**键集合完全一致**（(crate,file,fn,kind) 去重后各 53 项，无单侧差集）。落点 **61**（unsafe-block 38／unsafe-decl 23；UNATTRIBUTED 2）。**数字基线更正**：r3 的 56 行种子是 2214a47 的实测；本轮在同一探针下于 2214a47 只读解包复跑仍得 **56**，6836414 得 **61**——增量 5 处来自本轮新增的 `timer_reload()`／`read_cntpct()` API，不是探针改口径。反向注入：`lib.rs` 追加一个含 `unsafe` 的函数 ⇒ 62 且集合门必红，删除 ⇒ 回 61（`r4_f4_inject.log`） |
| 2 | 落点清单 | **已修（形式）** | `tools/unsafe-inventory.tsv` 61 行数据（＋2 SPDX＋1 表头），Tab 分隔；key＝crate＋file＋fn＋kind＋seq，无行号；category 分布 asm 32／raw-ptr 14／mmio 10／extern-asm-decl 3／macro-template 2；expansion 24／20 经全仓计数复核为真（`mrs!` 25 含 1 处文档引用、`msr!` 20）。**证据质量缺口**：N-14、N-15 |
| 3 | 集合相等门 ＋ evidence 非空 | **已修** | `tools/unsafe_check.py:96-124`；四态注入：加代码不加行 ⇒ red（62 vs 61）；补行 ⇒ green（62 vs 62）；只删代码留行 ⇒ red（61 vs 62）；同删 ⇒ green（61 vs 61）。把首行 evidence 置空 ⇒ `EMPTY evidence for …` rc=1；恢复 ⇒ rc=0（`r4_f4_evidence_empty.log`） |
| 4 | 两条布尔硬门 | **部分** | guest-stub `main.rs:27` `#![forbid(unsafe_code)]`，`entry.s` 承接汇编，geiger JSON 实测 `"forbids_unsafe":true`、0/0。**但**：CI 门 1（`ci.yml:151-156`）两缺陷叠加 **恒失败**（N-13）；门 2「CI 断言 unsafe 只出现在 hv-core／platform」**未实现**——`unsafe_check.py` 只做集合相等，不校验 crate 白名单，新增 crate 的落点只要登记就能过（N-21） |

## 3. 未闭合重点

### 3.1 N-13（P1）：F4 硬门 1 从诞生起就是红的
`ci.yml:151-156` 原文：
```yaml
cargo geiger --manifest-path crates/guest-stub/Cargo.toml --output-format Json \
  | grep -q '"forbids_unsafe": true'
```
在仓库根原样复跑（`r4_ci_hardgate1.log`，cargo-geiger 0.14.0）：
1. 相对路径直接失败：`error: manifest_path:"crates/guest-stub/Cargo.toml" is not an absolute path`，`step_rc=1`；
2. 改成绝对路径后 geiger 正常输出，但 JSON 是紧凑格式 `"forbids_unsafe":true`（无空格），grep 模式要求 `'"forbids_unsafe": true'`（有空格）⇒ 仍 `step_rc=1`；
3. 同一 JSON 用 `tr ',' '\n' | grep forbids_unsafe` 读得 `"forbids_unsafe":true}}]`，**值是对的**——红的是判据，不是事实。
影响：该步骤在每次 push／PR 上都失败，F4 的「guest-stub 禁 unsafe」这条**布尔硬门实际不存在**；且 CI 装 geiger 未固定版本（`cargo install cargo-geiger --locked`），即使未来版本接受相对路径，带空格的 grep 仍是脆弱判据。闭合方向见 handoff 步 1。

### 3.2 N-12（P1）：AOU-005 仍有两处不实
`aou-assumptions.md:63` 声称布局由 `MemoryLayout::validate()` 断言「vm0/vm1 落在 RAM 内、互不重叠、**且与 hypervisor 镜像不重叠**」。源码事实：
- `MemoryLayout` 字段只有 `ram_base/ram_size/vm0_base/vm0_size/vm1_base/vm1_size`（`platform.rs:16-29`），**无 image 字段**；
- `validate()`（`platform.rs:34-48`）只做三项检查：两端地址 `checked_add` 成功、两个分区在 `[ram_base, ram_end]` 内、两分区不重叠；
- `partition.rs:118-129` 的 `const _` 只断言 GUEST_CODE／COUNTER／IPC／STACK 四个偏移有序且 < 2 MiB。
另：「若布局假设被 QEMU 参数（如 `-m`）改变，启动即失败」不成立——`-m 1024`（常量仍 2048）实测 `qemu_rc=0` ＋ `TEST PASS`（`r4_1g.log`）。`validate()` 的输入来自常量，看不见 QEMU 实际给了多少 RAM；`-m` 小到 VM1 越界时，`validate()` 仍会通过，失败发生在 guest 首次访问时，不是「启动即失败」。AoU 是 SEooC 证据件，这类表述必须与代码可对审。

### 3.3 N-17（P2）：`switches` 把 vm→同 vm 的自切换计为一次切换
`record_switch(to)` 无条件 `switches += 1`（`scheduler.rs:64-68`）。注入跑中故障后只剩 vm1 活着，`pick_next_live` 从 vm1 出发跳过 halted 的 vm0 又回到 vm1，`record_switch(vm1)` 照计：
- 10:53 首跑：`[switch 3]`～`[switch 12]` 中 9 行是 vm1→vm1；
- 11:12 复跑：`[switch 6]`～`[switch 12]` 共 7 行是 vm1→vm1（`r4_inject.out`）。
`TEST FAIL (vm halted = 0x1)` 不打印 switch 数，注入脚本也不断言 switch 数／自切换比例，因此步骤 4 判据①的「注入后仍打 switches = 12（计数只反映真实切换）」两半都未达成：字面上没有 `switches = 12` 这行，语义上计数包含自切换。

### 3.4 N-14／N-15（P2）：清单「有 evidence」但指针指空
`unsafe_check.py:118-124` 只判 evidence 非空且不为 `-`／`?`，不判可解析。实测（`r4_evidence_audit.log`、`r4_inventory_audit.log`）：
- 61 行中 49 行 evidence 写 `self # Safety`；其中 **45 行**的函数确有 `/// # Safety`，**3 行**只有函数体内 `// SAFETY:`（`murus_early_abort`、`murus_platform_run` ×2），**1 行**两者都没有（`kernel_main`：`pub extern "C" fn kernel_main() -> ! { unsafe { murus_platform_run() } }`，无任何 SAFETY 说明）。
- 另 6 行写 `enclosing fn # Safety`、4 行写 `enclosing impl # Safety`；这 10 个宿主（`halt`、`read_mmio32`、`write_mmio32`、`semihosting_exit`、`cntfrq`、`putc`、`init_interrupts`、`on_el2_timer_irq`、`timer_reload`、`read_cntpct`）均**没有**对应 `# Safety` 段（`impl Platform for QemuVirt` 也无）。
- 合计 **14 行**（23%）指向不存在的 `# Safety` 段；其中若干行有内联 `// SAFETY:` 可替代，但 evidence 列写错了对象。
- 另有 3 行 category 写 `extern-asm-decl`，实际是普通 `unsafe { fn_call() }`（`kernel_main`、`murus_platform_run` ×2），行内既无 `extern` 也无 `asm`（`r4_inventory_audit.log` [C] 段）。category 只做枚举白名单，不做语义校验。

### 3.5 N-23（P2）：注入回归用例存在，但没有任何门禁会跑它
`grep -n inject .github/workflows/ci.yml Makefile` 无命中；`make test-run` 只跑正常路径。M2 证明：只要把 `bitmap != 0` 改错，注入脚本能拦住，但 CI 不会执行它 ⇒ N-6 的回归保护仍是手工动作。脚本的 `qemu` 调用还绑死 `-m 2048`（N-18）与 `hbreak *0x5000000c`（N-22），进一步降低可移植性。

## 4. 本轮新增发现
| ID | 等级 | 发现 | 证据指针 |
| --- | --- | --- | --- |
| N-12 | P1 | AOU-005 仍称 `validate()` 保证「与 hypervisor 镜像不重叠」且「`-m` 改变则启动即失败」；两者均与源码／实测不符 | `aou-assumptions.md:63`；`platform.rs:16-48`；`partition.rs:118-129`；`r4_1g.log` |
| N-13 | P1 | CI 的 F4 硬门 1 恒失败：相对 `--manifest-path` 报错；改绝对路径后 grep 模式带空格 vs JSON 紧凑无空格 | `ci.yml:151-156`；`r4_ci_hardgate1.log`；`r4_geiger_guest.json` |
| N-14 | P2 | 14 行 unsafe 清单的 evidence 指向不存在的 `# Safety` 段（含 `kernel_main` 无任何 SAFETY 说明）；检查器只判非空 | `tools/unsafe-inventory.tsv`；`tools/unsafe_check.py:118-124`；`r4_evidence_audit.log` |
| N-15 | P2 | 3 行 category=`extern-asm-decl` 实为普通 unsafe 调用；category 无语义校验 | `tools/unsafe-inventory.tsv`；`r4_inventory_audit.log` |
| N-16 | P2 | 步 5 闭合判据 `grep -c "主机侧单测" = 0` 实测 1：更正说明引用了原短语，判据自身成了命中源 | `aou-assumptions.md:63`；`r4_inventory_audit.log` 前的实测命令 |
| N-17 | P2 | `switches` 把 vm→同 vm 自切换计为一次切换（故障后 7～9 次）；`TEST FAIL` 行不打印 switch 数；注入用例不断言 switch 语义 | `scheduler.rs:64-68`；`boot.rs:352,378-385`；`r4_inject.out` |
| N-18 | P2 | `inject-stage2-fault.sh:76` 硬编码 `-m 2048`，与 C2「单一真值」矛盾；常量改动后脚本会静默用旧容量 | `tools/inject-stage2-fault.sh:76`；`Makefile:35-44` |
| N-19 | P2 | CI 的「counter delta below one quantum」实际阈值是 **100 tick**；正常跑同一 VM 相邻量子增量的实测最小值为 **350,654**（`r4_normal.out`），阈值仅约 0.03% 个量子，几乎只能抓「完全为零」 | `ci.yml:108-116`；`r4_normal.out`；`r4_ci_awk.awk` |
| N-20 | P2 | `Platform::timer_reload()` 返回 `(before, after)`，但 `switch_next()` 用 `let _ =` 丢弃；round-3 handoff 要求的「日志带重装前后 CNTPCT」只实现了重装前的一次打点 | `boot.rs:402`；`platform.rs:94`；`timer.rs:36-44` |
| N-21 | P2 | ADR-005 第 4 条两处与实现不符：①「CI 断言 unsafe 只出现在 hv-core 与 platform」无对应检查（无 crate 白名单）；②「geiger 对 guest-stub 报 0/0 与源码事实不符」已过时——本轮 guest-stub 无 Rust unsafe，0/0 正确 | `architecture-decisions.md:64`；`tools/unsafe_check.py`；`r4_geiger_guest.json` |
| N-22 | P2 | 注入脚本把断点绑死 `hbreak *0x5000000c`（entry.s 循环体内偏移）；entry.s／分区布局一改，注入会静默打偏或不再命中 | `tools/inject-stage2-fault.sh:67`；`guest-stub/src/entry.s` |
| N-23 | P2 | 注入回归用例未接入 CI／Makefile；M2 证明它能拦回归，但没有任何自动门禁会跑它 | `grep -n inject .github/workflows/ci.yml Makefile` 零命中；`r4_m2.out` |
| N-24 | P2 | `inject-stage2-fault.sh:89` 注释称「QEMU itself always returns 0 for a semihosting exit」，被 M6 证伪（exit(4) ⇒ qemu_rc=4；exit(0) ⇒ 0）；该错误注释直接导致脚本放弃 rc 断言 | `tools/inject-stage2-fault.sh:89-98`；`r4_m6.log` |

## 5. 门禁与执行器
### 5.1 本轮终局 rc（[../gates/20261201-6836414.log](../gates/20261201-6836414.log)）
| 门禁 | rc | 说明 |
| --- | --- | --- |
| G1 build／G2 units／G3 doctests／G4 fp-audit | 0／0／0／0 | G2 单测 25 passed（新增 scheduler 用例） |
| G5 test-run／G5b ×3 | 0／0／0／0 | 正常路径 `TEST PASS (switches = 12)`；G5b 三次复跑均通过 |
| G7a clippy-cross／G7b clippy-host | 0／0 | 与 CI 同命令 |
| G9b REUSE lint | 0 | 许可边界 |
| G9a cargo-deny | 1 | `failed to fetch advisory database … gnutls_handshake() failed`，网络不可达 ⇒ 判「无法判定」，不写成缺陷 |

G6／G6b：CI 的五条输出断言全部命中；失败关键字 `panic|unexpected sync trap|abort` 命中 0 行。

### 5.2 执行器缺陷（本轮修正，非被测代码）
1. **G5 在 pty stdin 下挂起**：`run-gates.sh` 内 `make test-run` 四连跑均 timeout 124 且 QEMU 零输出，而门禁外手工跑 7/7 通过；用 `.firecrawl/rc/mimic_gates.sh` 二分（脚本内必挂、`</dev/null` 或管道 stdin 必过、`tty`=/dev/pts/5）定位为 QEMU `-nographic`（mon:stdio）在 stdin 为 pty 且进程组非前台组时 `tcsetattr` 触发 SIGTTOU 被挂起。已在 `run-gates.sh` 的 G5／G5b 固定 `</dev/null` 并写日期注释。
2. **G5b 假信号**：原 `grep -c 'TEST PASS' "$LOG"` 会把 G6 自己打印的「未命中: TEST PASS」计为命中，导致零输出时仍报 `TEST_PASS=1`；已改为 `grep -c '^\[Murus\] TEST PASS'`。
3. **沙箱 /tmp 只读**：G2／G3 的 rustdoc 临时目录报 `Read-only file system`；用 `TMPDIR=<工作区内>` 后全绿。属分析机环境，非仓库问题。
4. **G9b 一次 rc=1 由我自己造成**：`tools/__pycache__/unsafe_sites.cpython-310.pyc` 无许可信息，是我用 importlib 导入探针产生的；删除后复用 `PYTHONDONTWRITEBYTECODE=1`，`murus/` 复归 0 行脏。

### 5.3 工具版本
rustc／cargo **1.99.1**、QEMU **10.2.2**（开发机 CI 为另一版本，集成类结论不可两台互认）、cargo-geiger **0.14.0**、cargo-deny **0.22.2**、REUSE **6.3.0**、gdb-multiarch（注入用）。

## 6. 无法判定
| 项 | 为什么无法判定 | 需要什么 |
| --- | --- | --- |
| `cargo deny check` 的 advisories 段 | 本轮 advisory DB 拉取失败（`gnutls_handshake`），rc=1 不含仓库侧结论 | 网络可用时重跑；或离线 DB |
| 真机内存类型／CNTHP PPI 26 路由／PL011 与 SCTLR_EL2 复位值 | QEMU 不建模内存类型与复位值 | 真板／硅片 Rev 核对（Phase 1 出口） |
| GitHub Actions 上的实际 CI 结果 | 本工作区不能触发远端 CI；N-13 是对 `ci.yml` 原文在本机复跑得出的结论 | 开发机推送后看 Actions 日志（该步骤应红） |

## 7. 规则校准（CAL）
- **CAL-09（证据可解析性）**：清单类门禁的「evidence 非空」不足以构成论证链，必须能解析到实际段落；本轮 14/61 行指空。建议后续同类门禁把「非空」升级为「可解析」（至少限定 `self # Safety` 必须能在宿主 fn 上找到 `/// # Safety`）。
- **CAL-10（判据自引用）**：以 `grep -c "<原句>" = 0` 作闭合判据时，更正说明若引用原句就会自命中（N-16）。判据应限定注释行或排除「原…表述」上下文。
- **CAL-11（执行器 stdin）**：QEMU `-nographic` 等交互式工具在门禁脚本里必须固定 stdin（`</dev/null`）；计数型断言必须锚定行首，避免把断言器自身的输出算进去。
- **CAL-12（注释里的工具行为断言）**：注释声称「工具恒返回 X」前必须实测；N-24 的错误注释直接导致脚本放弃 rc 断言，而 M6 一次实验就推翻了它。
- **CAL-13（探针自限）**：本轮 `r4_inventory_probe.py` 的 [D] 段只统计 `arch/sysregs.rs` 内的 `mrs!`／`msr!`，得出 5／0 的假差异；全仓计数为 25（含 1 处文档引用）／20，清单的 24／20 正确。凡「用自家探针质疑清单」必须先复核探针的搜索域（沿 CAL-08 的自检纪律）。

## 8. 取证产物索引（`evidence/r4_*`）
| 文件 | 内容 | 对应结论 |
| --- | --- | --- |
| `r4_normal.out` | 6836414 正常 `make test-run`：rc=0、switches=12 | 步 1(b)、步 2 对照、N-19 的量子增量 |
| `r4_inject.out` | 仓库内注入用例：`guest fault` ＋ `TEST FAIL (vm halted = 0x1)`、无 TEST PASS、script rc=0 | 步 1、N-17 |
| `r4_m1.log`／`r4_m1_awk.log` | 删除 `timer_reload()` 后的日志 ＋ CI 同款 awk 判红／恢复判绿 | 步 2、N-19 |
| `r4_m2.out` | 位图条件改错后出现 `TEST PASS`，注入用例 rc=1 | 步 1 反向注入、N-23 |
| `r4_m6.log` | TEST PASS 分支 `exit(4)` ⇒ qemu_rc=4；控制组 `exit(0)` ⇒ 0 | N-24、步 1 退出码传递 |
| `r4_c2.log` | 常量 2048→1024 ⇒ `-m 1024`；改名 ⇒ make 报错；恢复 ⇒ 2048 | 步 3、N-18 |
| `r4_n11.log` | 无文档 pub fn ⇒ missing_docs 错误（rc=101）；恢复 rc=0 | 步 6 |
| `r4_f4_inject.log` | 加代码／补行／删代码／同删 四态 | F4 步 3 |
| `r4_f4_evidence_empty.log` | evidence 置空 ⇒ `EMPTY evidence` rc=1；恢复 rc=0 | F4 步 2/3、N-14 |
| `r4_f4_probe.log`／`r4_sites.tsv` | 61 落点、分布、`UNATTRIBUTED` 2 | F4 步 1 |
| `r4_inventory_audit.log` | 14 行无 `# Safety`、3 行 category 错配 | N-14、N-15 |
| `r4_evidence_audit.log`／`.py` | 49 行 `self # Safety` 的可解析性审计（45／3／1） | N-14 |
| `r4_ci_hardgate1.log`／`r4_geiger_guest.json` | CI 硬门 1 的两种失败 ＋ 正确 JSON 值 | N-13 |
| `r4_1g.log` | `-m 1024` 与 `-m 2048` 均 rc=0 ＋ TEST PASS | N-12 |
| `r4_r3base_sites.txt` | 同一探针在 2214a47 的只读解包上得 56 | F4 步 1 的 56→61 解释 |
| `mimic-g5.log`／`mimic-g1g5.log` | 单独跑 exit=0、串行跑 exit=124 的二分证据 | §5.2 执行器缺陷 |
| `r4_ci_awk.awk`／`r4_f4_inject.sh`／`r4_n11.sh`／`r4_c2.sh`／`r4_inventory_probe.py` | 可复跑脚本 | CAL-06／CAL-07 |

## 9. 与 round-3 的差异（只记口径变化）
1. 第三轮「unsafe 落点 56」与本轮「61」不是口径变化，而是同一探针在两个 commit 上的真实差异（2214a47=56、6836414=61，本轮新增 timer API 5 处）；`r4_r3base_sites.txt` 为复算件。
2. 第三轮把 geiger 的 guest-stub `0/0` 判为漏检；本轮 guest-stub 已无任何 Rust unsafe（汇编移入 `entry.s`），`0/0` 从「漏检」变为「正确」——ADR-005 里的旧举例应随之更新（N-21）。
3. 第三轮判 N-6／N-7 为 P1 缺陷；本轮主体修复已闭合，残留项降级为 P2（N-17、N-19、N-23、N-24）。
