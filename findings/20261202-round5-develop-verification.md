# 第五轮 · develop 修复核实（round-4 六步施工 ＋ §6 E1）

> 本文件是对 [../handoff-20261201-round4.md](../handoff-20261201-round4.md) §2 六个施工步骤与 §6「附：E1」的**修复核实**。判定口径沿用四档（已修／部分／未修〔修法缺陷〕／判据失效），并执行三条硬纪律：① 先看「改法依据的条文说了什么」，再看「改动是否存在」；② 闭合判据按反向注入验——改掉另一侧必有一处失败、恢复后必全绿；③ 凡致命路径改动必须做运行时注入＋对照组。本轮执行横切五条（见 §5.3），且所有变异先验证「变异体确实存在」再跑（CAL-14）。

## 元信息
| 项 | 值 |
| --- | --- |
| 检查维度 | 三层合并（判据与需求正确性＝第 1 层；调度／stage-2／unsafe 清单语义＝第 2 层；门禁、故障注入与环境可复现＝第 3 层） |
| 轮次 | milestone（第五轮 · 修复核实） |
| 被审仓库与范围 | `murus/` @ **a1efb21**（分支 `develop`，与 `origin/develop` 同步，`git status --porcelain -uall` 命中 **0**）；对比基线 **6836414**（第四轮被审 commit），间隔 **2 提交／24 文件／＋756 −92 行**；提交 `0515d75`（主修复）＋`a1efb21`（E1 对账命令补充） |
| 需求基线版本 | `murus/doc/`（与代码同 commit）。本轮被改动的判据行：`doc/aou-assumptions.md:61-66`（AOU-005）、`doc/architecture-decisions.md:64`（ADR-005 第 4 条）、`doc/requirements.md:92-130`（新增 §6 E1 覆盖表）——均按「改法依据」复核 |
| 前置门状态 | G1–G5、G5b、G6（两向）、G7a／G7b、G8、G9b 全绿，原始日志 [../gates/20261202-a1efb21.log](../gates/20261202-a1efb21.log)；G9a 的 advisories 段因网络不可达判「无法判定」，licenses 段离线口径绿（§6）。工具版本 rustc／cargo 1.99.1、QEMU 10.2.2、cargo-geiger 0.14.0、gdb-multiarch 12.1、cargo-deny、reuse |
| agent 独立性 | **同会话（独立性降级）**：与制定 round-4 清单同一会话。缓解措施：本轮所有结论对 a1efb21 重新实测；开发机自报未跑 geiger／gdb（无环境），两项均由本机实跑补齐（§1 末条） |
| 检查起止时间 | 2026-12-02 09:15–09:35（起＝首次 `git log` 读数，止＝本行撰写时刻；均本机 `date` 口径） |

## 1. 结论速览
- **汇总数复算**（[../evidence/r5_tally.sh](../evidence/r5_tally.sh) 从本文件三张明细表机判，实测输出）：
  ```
  §2 round-4 六步施工    已修 6  部分 0  未修 0  行数 6
  §2.1 E1 覆盖           已修 0  部分 1  未修 0  行数 1
  §4 本轮新增发现        P2 2    P3 2   行数 4
  §6 无法判定            行数 3
  期望值对照：12 项全 ok（脚本 rc=0）
  ```
- round-4 的 6 个施工步骤：**已修 6**。13 条 N（N-12～N-24）全部给出可机判闭合证据（下表逐条）。
- §6 E1：**部分闭合**。主体落地（42 个示例／降级段、19 个 doctest 全绿），但覆盖表漏 4 个 pub 处理入口（N-25），且 §6.3 的「机器对账」等式与真实分类不符（N-26）。
- **本轮新增 4 条发现**：P2 2（N-25、N-26）、P3 2（N-27、N-28）。无 P0／P1。
- 开发机自报「没有 cargo-geiger 和 gdb-multiarch 环境，可能只是按说的内容处理」——两项由本机实跑补齐：geiger 0.14.0 的硬门 1 原文命令两向通过（`r5_geiger_guest.json`：`forbids_unsafe:true` 1 处；flip 后 `[False]` rc=1；字段缺失 `[]` rc=1）；`make test-inject` 实测 PASS（`guest fault` ＋`TEST FAIL (vm halted = 0x1, switches = 5)`，QEMU rc=4 断言过，耗时约 1.5 s，CI `timeout 60s` 裕度充足）。
- `murus/` 全程只读：所有变异在 `.firecrawl/rc/mut5` 隔离副本进行；交付前复测 `git status --porcelain -uall` 仍为 **0 行**。

## 2. round-4 六步施工逐项核对表
| 步 | 动作 | 判定 | 实测证据（文件:行 ＋ 运行） | 缺口 |
| --- | --- | --- | --- | --- |
| 1 | F4 硬门 1 修绿（N-13） | **已修** | `ci.yml:173` pin `--version 0.14.0`；`:180-183` 三处 geiger 用 `"$PWD/crates/…"` 绝对路径；`:188-205` 硬门 1 改为 python 递归 walk（收集**全部** `forbids_unsafe` 并要求 `all(is True)`）。原文照抄实跑：正向 `HARDGATE1_POS: all 1 forbids_unsafe == True` rc=0；**反向**：flip 成 false ⇒ `AssertionError: [False]` rc=1；空对象 ⇒ `AssertionError: []` rc=1（`r5_geiger_guest.json`） | 无 |
| 2 | 注入用例的 rc 断言＋CI 接入（N-24+N-23） | **已修** | `tools/inject-stage2-fault.sh:117-133` `set +e; wait; QEMU_RC=$?` 后断言 `-ne 4` 即 `exit 1`；旧不实注释已删（现文「QEMU maps onto its own process exit status」）。`Makefile:83-84` `test-inject` 目标；`ci.yml:155-161` Fault-injection step（`timeout 60s make test-inject 2>&1 \\| tee`）。实测 `r5_inject.out`：`injecting at guest_loop = 0x5000000c`、`guest fault`、`TEST FAIL (vm halted = 0x1, switches = 5)`、`PASS`，make rc=0，耗时 **1.5 s**。**M6**：副本内 `exit(4)`→`exit(0)`（TEST FAIL 但退出 0）⇒ 脚本 `FAIL: expected QEMU exit 4 … got 0` rc=1（`r5_m6_exit0.out`）；恢复 ⇒ 绿 | 无 |
| 3 | `-m` 与断点地址单源化（N-18+N-22） | **已修** | 新增 `tools/ram_mib.sh`（单源派生＋空值 exit 1）；`Makefile:38` 从 `$(shell tools/ram_mib.sh)` 取 `RAM_MIB`；`inject-stage2-fault.sh:68` 同用该脚本。断点改 `nm` 解析 `guest_loop` 符号（`:70-84`），符号缺失硬报错（`:78-80`）。**M1**：`RAM_SIZE_MIB` 2048→1024 ⇒ `tools/ram_mib.sh` 输出 1024、`make -n test-run` 出现 `-m 1024`；恢复回 2048。**M2**：符号改名 `guest_loop_x` ⇒ `error: guest_loop symbol not found …` rc=1，无回落（`r5_m2b_symbol_renamed.out`）。附注：删 `.global` 后脚本仍 PASS（nm 默认列出局部符号）——符号解析成立，`.global` 非必要条件（`r5_m2_global_removed.out`），不判缺陷 | 无 |
| 4 | 清单 evidence 可解析＋category 语义＋crate 白名单（N-14+N-15+N-21 代码侧） | **已修** | `tools/unsafe_check.py:45` `ALLOWED_CRATES={hv-core,platform-qemu-virt}`；`:163-231` `validate_entry` 五检（白名单／类别合法／evidence 非空／macro-template 仅限 UNATTRIBUTED／`self # Safety` 与 `self // SAFETY` 可解析；`extern-asm-decl` 与 `call` 语义）。清单再无 `enclosing fn/impl`（grep 0）；`kernel_main`＋`main.rs` 2 行重分类 `call`＋`self // SAFETY`。基线 `OK: 61 unsafe sites match the inventory exactly` rc=0。**四向注入**：白名单剔除 hv-core ⇒ `CRATE 'hv-core' not in ALLOWED_CRATES` rc=1；删 `read_mmio32` 的 `/// # Safety` ⇒ `evidence 'self # Safety' but 'read_mmio32' lacks …` rc=1；`kernel_main` 回退 `extern-asm-decl` ⇒ `category … lacks extern/asm` rc=1；删清单一行 ⇒ `61 code sites vs 60 inventory rows` rc=1；每步恢复均回绿（`r5_m5_category.out`、`r5_m5b_setdiff.out` 等） | 无（ci.yml 注释小残留另记 N-28） |
| 5 | 自切换不计／阈值／reload 观测（N-17+N-19+N-20） | **已修** | `scheduler.rs:107-112` `if to != self.current` 才自增；`:176-185` 单测 `self_switch_does_not_count`；`boot.rs:395-410` 自切换（`to == from`）且位图非零时确定性 `TEST FAIL` 并打印 `switches`；`:432-437` `timer_reload()` 返回值存入 `last_reload`，`:365,374-379` 下一 switch 行打印 `reload=0x..0x..`。实测：`r5_normal.out` 12 条 switch 行（首行 `reload=0x0..0x0`，其后 after>before）；注入运行 `switches = 5`（自切换未计数）。**CI awk 两向**（原文照抄 `ci.yml:71-153`）：正向 rc=0；counter 增量 50000 ⇒ `counter delta below one quantum` rc=1；reload 倒置 ⇒ `invalid reload window` rc=1 | 无 |
| 6 | AOU-005／ADR-005／自引用清理（N-12+N-16+N-21 文本侧） | **已修** | `aou-assumptions.md:61-66`：删「与 hypervisor 镜像不重叠」的 validate 声称，改为边界说明（不校验镜像重叠＝按构造成立；`-m` 绕过 Makefile 时不感知、越界以 stage-2 fault 被 N-6 路径捕获）；「启动即失败」不实表述已删。`architecture-decisions.md:64`：`ALLOWED_CRATES` 白名单＋geiger `0/0` 改为「对无 Rust unsafe 的 guest-stub 是正确值」。判据 `grep -rn '主机侧单测' crates doc tools Makefile` = **0**（`gates/20261202-a1efb21.log` §清扫） | 无 |

### 2.1 §6「附：E1」对账（示例要素覆盖）
| 项 | 判定 | 实测证据 |
| --- | --- | --- |
| E1 全覆盖（每 pub 项 doctest 或书面降级） | **部分** | 主体：42 个 `/// # Examples` 段（列 0 24＝19 个 asm/MMIO 降级＋4 个入口降级＋1 个 `Partition` struct doctest；缩进 4 18＝17 个 fn doctest＋1 个降级 `restore_and_eret`），另 1 个单数 `# Example`（`stage2.rs:111`）。`cargo test --doc -- --list` 实测 **19** 个 doctest 全绿（18 个 fn＋1 个 struct）。**缺口**：pub fn 总数实为 **46**（hv-core 34／platform-qemu-virt 12／guest-stub 0），覆盖表只列 42 ⇒ 4 个 `pub unsafe extern "C"` 处理入口（`boot.rs:198,269,291,301`）既无 doctest 也无书面降级（N-25）；§6.3 的对账等式与实际分类不对应（N-26） |

## 3. 未闭合重点

### 3.1 N-25（P2）：E1 覆盖表漏 4 个 pub 处理入口
`requirements.md:92` 明言「每个 `pub` 项的二选一：doctest 或书面降级」，但以下 4 个 `pub unsafe extern "C" fn`（均为 `#[no_mangle]` trap／异常入口）**两者皆无**，也不在 §6.1／§6.2 任何点名清单：
- `crates/hv-core/src/boot.rs:198` `hv_sync_handler`
- `crates/hv-core/src/boot.rs:269` `hv_irq_handler`
- `crates/hv-core/src/boot.rs:291` `el2_unexpected_handler`
- `crates/hv-core/src/boot.rs:301` `lower_unexpected_handler`

计数对账：pub fn 46 ＝ 42（覆盖表）＋4（无段 handler）。**闭合判据**：4 个 handler 各补 `# Examples` 书面降级段（说明「trap entry, never returns; exercised by make test-run / make test-inject」），§6.2 名单与总数同步（42→46；分类账见 handoff 步 2）。

### 3.2 N-26（P2）：§6.3「机器可判」对账等式与真实分类不符
`a1efb21` 专为「可机械对账」写了 §6.3，但其三条断言均与实测不符：
1. **单数标题漏检**：`stage2.rs:111` 用 `# Example`（单数）。`grep '/// # Examples'`（42）永远数不到它，但 §6.1 又把它算进「18 个 doctest」——表与 grep 无法逐项对上。rustdoc 仍会执行其代码块（实测 doctest 名单含 `stage2::Stage2Builder::build (line 113)`），故功能有效、口径失效。
2. **24 的构成错**：§6.3 称「24（列 0：20 个 asm/MMIO 降级＋4 个入口降级）」。实测列 0 的 24 ＝ **19** 个 asm/MMIO 降级（`restore_and_eret` 在 impl 块内、缩进 4 而非列 0）＋4 个入口＋1 个 `Partition` struct doctest（`partition.rs:62`，§6.1 未单列）。
3. **18 的构成错**：§6.3 称「18（`impl` 块内方法，即 6.1 的 18 个 doctest）」。实测缩进 4 的 18 ＝ **17** 个 doctest＋1 个降级（`restore_and_eret`）；且 §6.1 的 18 中含 build（单数、不缩进 4 的可 grep 范围外）。
4. **doctest 总数错**：表称 18，实际 **19**（多出 `Partition` struct 的 doctest，`partition.rs:64`）。

**闭合判据**：统一标题为 `# Examples`（build 改复数）；§6.1 列全部 19 个 doctest 项（18 fn＋1 struct）；§6.2 列全部降级（28＝19 列 0 asm/MMIO＋4 入口＋4 handler＋1 `restore_and_eret`）；§6.3 给出三个命令并验算 47 段＝19 doctest＋28 降级，且 `grep -rh '/// # Examples' | wc -l` 与 `cargo test --doc -- --list | grep -c ': test'` 的输出必须分别等于 47 与 19。

### 3.3 N-27（P3）：模板段名与实现段名不一致
`requirements.md:31-57` 的四要素模板写 `/// # 示例`（中文），`missing_docs`/doctest 兜底说法也以中文段名呈现；而实现全部使用英文 `# Examples`（42 处）与 `# Example`（1 处），§6.3 的对账命令只认英文。模板与实现之间没有任何一句「段名以英文为准」的说明。**闭合判据**：模板段名改为 `# Examples`（与 rustdoc 标准节一致）并注明「段名用英文，正文可用中文」，或全仓反向统一——二选一，且 `grep '# 示例'` 与 `grep '# Examples'` 的计数与文档一致。

### 3.4 N-28（P3）：CI 硬门 2 注释未提白名单
`ci.yml:206-211` 的注释称「"unsafe only in hv-core / platform" 由集合相等本身强制（a site in any other crate would be in the code set but not the inventory set）」。白名单 `ALLOWED_CRATES` 落地后，该句只覆盖「只改代码不改清单」的情形；清单与代码同时改时由白名单兜底。注释未提白名单，属「注释与实现不完整同步」。**闭合判据**：注释补一句「also enforced row-by-row by ALLOWED_CRATES in tools/unsafe_check.py」。

## 4. 本轮新增发现
| 编号 | 严重度 | 主题 | 证据 | 闭合判据 |
| --- | --- | --- | --- | --- |
| N-25 | P2 | E1 覆盖表漏 4 个 pub 处理入口（无 doctest／无降级） | pub fn 46 vs 表 42；4 个 handler 无 `# Examples` 段 | §3.1 |
| N-26 | P2 | §6.3 对账等式与实际分类不符（单数标题、24／18 构成、19 vs 18 doctest） | 本文件 §3.2 四组实测计数 | §3.2 |
| N-27 | P3 | 模板 `# 示例` vs 实现 `# Examples` 段名不一致 | `requirements.md:31-57` vs 全仓 42＋1 处 | §3.3 |
| N-28 | P3 | ci.yml 硬门 2 注释未提 `ALLOWED_CRATES` | `ci.yml:206-211` | §3.4 |

## 5. 门禁与执行器

### 5.1 门禁矩阵（2026-12-02，本机）
| 门 | 命令 | rc | 备注 |
| --- | --- | --- | --- |
| G1-build | `make build` | 0 | |
| G2-units | `cargo test -p murus-hv-core`（见 5.2 环境残留） | 0 | **24 passed**（含新增 `self_switch_does_not_count`） |
| G3-doctests | `cargo test --doc --workspace` | 0 | **19 passed** |
| G4-fp-audit | `bash tools/fp-audit.sh` | 0 | |
| G5-test-run | `make test-run` | 0 | `TEST PASS (switches = 12)`；12 条 switch 行均带 `reload=` |
| G5b-test-inject | `make test-inject` | 0 | 1.5 s；`guest fault`＋`TEST FAIL (switches = 5)`；QEMU rc=4 断言过 |
| G6-CI awk | `ci.yml` 原文照抄（`r4_ci_awk.awk` 同源） | 0／1 | 正向 0；counter／reload／阈值三坏输入均 1 |
| G7a-clippy-cross | `cargo clippy --release --target aarch64-unknown-none … -D warnings` | 0 | |
| G7b-clippy-host | `cargo clippy -p murus-hv-core --all-targets -- -D warnings` | 0 | |
| G8-geiger | 三 crate 交叉核对 | — | hv-core 17/17・390/390；platform 9/9・140/140；guest-stub 0/0（硬门 1 判据正确值） |
| G9a-deny | `cargo deny --offline check licenses` | 0 | licenses 段绿；advisories 段网络不可达「无法判定」（§6） |
| G9b-reuse | `reuse lint` | 0 | |

### 5.2 执行器事故（自身缺陷，非被测代码）
- 首跑 G2／G3／G7b 出现假红（101／1／101）：复用 shell 里残留 `CARGO_BUILD_TARGET=aarch64-unknown-none`（前一步 geiger 设置），导致 host 测试在无 test harness 的目标上编译（`#[panic_handler] required` 等 164 错）。`unset` 后全部转绿（`gates/20261202-a1efb21.log` 重跑段）。记 CAL-16。
- 执行器对 `cargo deny` 默认会尝试拉 advisory DB，被沙箱挡锁与网络——licenses 段改用 `--offline` 判，advisories 如实记「无法判定」。

### 5.3 横切五条核验
| 条 | 结果 |
| --- | --- |
| 模式清扫（命令＋命中数＋作用域） | 开发机 commit message **未附**清扫证据；review 侧补全仓验证，`crates doc tools Makefile .github` 作用域内：`-m 2048` 0、`0x5000000c` 0、`enclosing fn/impl` 0、`let _ = …timer_reload` 0、`主机侧单测` 0——结果满足、过程证据缺（流程项记入 handoff 步 5） |
| 门禁两向自证 | 步 1（JSON flip／空）、步 4（白名单／Safety／category／集合差）、步 5（阈值／reload）均两向；E1 的「删围栏行⇒计数减少」未交付，review 以 42／24／18 的 grep 实测替代（并因此发现 N-26） |
| 文档声称必指断言 | **未过**：§6.3 自称「机器可判」但算式错（N-26）；模板段名与实现不符（N-27） |
| 单源化查全部拷贝 | ram_mib 单源成立（Makefile＋注入脚本同源）；`2048` 硬编码残留 0 |
| 本轮改动本轮验证 | 开发机无 geiger／gdb 环境、未交付验证日志；review 侧按 CI 命令原文补跑（geiger 两向、test-inject、awk 两向、doctest、门禁全套） |

## 6. 无法判定
1. **G9a advisories 段**：`cargo deny check` 需拉 RustSec advisory DB，本机网络握手失败（`gnutls_handshake`），licenses 段已离线判定为绿。
2. **CI 端真实执行**（GitHub Actions runner）：未实跑；以 CI 命令原文照抄到本机等价执行（步 1／2／5 覆盖的门禁命令全部原文复现）。
3. **开发机侧环境**：无 cargo-geiger／gdb-multiarch，开发机自报「按内容处理」——已由本机补齐实跑，结论以本机证据为准。

## 7. 规则校准（CAL）
- **CAL-14**：变异测试必须先验证「变异体确实存在」再跑——本轮三次假象：删 `.global guest_loop` 后脚本仍 PASS（局部符号仍可解析，非缺陷）；sed 多行模式未生效；`sed 's/"forbids_unsafe": true/…false/'` 因 JSON 紧凑格式未命中而「假绿」。凡变异后先 `grep` 变异点／用 python 改 JSON，再断言失败方向。
- **CAL-15**：grep 口径的缩进盲区不止「空格 vs TAB」——**单复数标题**（`# Example` vs `# Examples`）是更隐蔽的同型漏检；且「某段属于谁」的归属（fn／struct／降级）必须逐段列出后计数，不能按文件数近似。
- **CAL-16**：门禁批量脚本必须 `unset CARGO_BUILD_TARGET`（或每步独立 env）——复用 shell 的环境残留会让 host 门禁假红，污染判定。

## 8. 取证产物索引（`evidence/r5_*`）
| 文件 | 内容 |
| --- | --- |
| `r5_normal.out` | 正常路径（TEST PASS，12 switches，reload 行） |
| `r5_inject.out` | 注入路径（PASS，switches=5，QEMU rc=4 断言过） |
| `r5_geiger_guest.json` | 硬门 1 判据源（forbids_unsafe:true） |
| `r5_m2_global_removed.out` | M2a：删 `.global` 仍 PASS（局部符号可解析） |
| `r5_m2b_symbol_renamed.out` | M2b：符号改名 ⇒ rc=1 硬报错 |
| `r5_m5_category.out` | category 回退 ⇒ rc=1 |
| `r5_m5b_setdiff.out` | 清单少一行 ⇒ 61 vs 60 rc=1 |
| `r5_m6_exit0.out` | exit(4)→exit(0) ⇒ rc 断言变红 |
| `r5_deny_licenses_offline.log` | licenses 段离线绿 |

## 9. 与 round-4 的差异（只记口径变化）
- 第四轮口径「E1 落点 25 个 pub 项」→ 本轮实测 **46 个 pub fn**（34／12／0，含 `pub const fn` 与 `pub extern "C" fn` 家族，另 1 个 `Partition` struct）。旧口径只覆盖了部分形态，覆盖表分母以 46 为准（N-25）。
- 第四轮「§6 附 E1」为 16 行节；本轮开发机将其落为 `requirements.md` §6 覆盖表（39 行）＋全仓 42 段示例／降级。
- 新增编号 N-25～N-28；N-12～N-24 全闭合。
