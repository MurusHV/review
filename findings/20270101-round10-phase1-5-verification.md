# 第十轮·Phase 1.5（ADR-019 / M6–M9 四 VM 独立镜像）核实

- 对象：`murus/` develop @ **1cafb61**（`docs: update README status for Phase 1.5 closure`）；`guests/` develop @ **d0df691**；`service-vm/` develop @ **4cfbe15**；判据 `docs/` develop @ **50306cb**（ADR-019 正文 `murus-archive/design/architecture-decisions.md:413`）
- 基线：第九轮 `murus/` main @ `b5078e1`（v0.2.1）；本轮 `b5078e1..1cafb61` 净变更 **74 提交／144 文件／＋27,895 −4,636**（Phase 1 收尾＋Phase 1.5 M6–M9）
- 范围：首轮 Phase 1.5 **功能核实**（非修复核实）。三层维度——需求层（ADR-019 决定 1–9 与 M6–M9 收口声明逐项）、一致性层（N-33／N-34／N-35）、回归并发层（N-31／N-32）
- 结论：**新增 N 5 条（P1 2、P2 2、P3 1）**；M6–M9 主体成立，ADR-019「四条装载路径共用校验」在 **shim-owner（service）分支存在缺口（N-32）**；门禁本体全绿，但 **QEMU 场景测试存在 console 连接竞态（N-31）**，G13 逐行 19 条中 16 PASS ＋ 3 条超时，迟到连接对照 3/3 PASS 证明属 harness 缺陷
- 门禁日志：`gates/20270101-1cafb61.log` ＋ `.log.rc`（21:53 起，run-gates v3）；首跑执行器缺陷版 `gates/20270101-1cafb61-run1-executor-defect.log`（v2 旧门禁定义与 Phase 1.5 新 ci.yml 不同源，G5/G7a/G6/G10/G11a 假红或 76，作废保留自证）；CAL-21 修复后 `run-gates.sh`（367 行）四处补 `bash -eo pipefail`

## 1. 需求层：ADR-019 决定与 M6–M9 逐项核实

| # | 判据（来源） | 实测 | 结论 |
| --- | --- | --- | --- |
| 1 | 决定 1/7（M7）：4 角色独立镜像产物、`SHA256SUMS`、四镜像互异 | `tarball/artifacts/` 22 项 `sha256sum -c` 全成功 rc=0；4 角色镜像 SHA-256 互异（primacy 3,141 B／service 9,631,816 B／guest1 9,697,352 B／guest2 9,697,352 B）；`r10_m8-config-map.txt` | 成立 |
| 2 | 决定 2/3（M6）：ELF 不再内嵌镜像，stub/shim/Linux 统一 staging 源；镜像格式+kind+上限校验 | `config.rs` 常量与错误码在位（`HYPERVISOR_ELF_BASE=0x40080000`、`STAGING_SLOT_SIZE=0x02000000`、`KindMismatch=0x10B`、`BeyondStaging=0x10C`、`Staging=0x02D`、`StagingOverlap=0x02E`）；`qemu-4vm-image-reject` PASS（8 类负例）；ELF 290,704 B（与文档 290,328 B 差异见 O-1） | 成立（规模数字 O-1） |
| 3 | 决定 4（M6）：staging 为 EL2 私有、不映射进任何 guest stage-2；配置拒绝重叠 | `qemu-4vm-staging-hidden` PASS（G13 逐行 2 s，rc=0）；`check-rename` 与 config 负向单测通过；AOU-040 | 成立 |
| 4 | 决定 5（AOU-041）：冷启动/PSCI CPU_ON/`reset_vm`/SMMU 锁定后装载四条路径共用「校验+拷贝」；`reset_vm` 先校验再清状态/重载，失败 `rebuild-failed` 不完成 | helper 家族 `boot.rs:820–984` 统一；`qemu-4vm-image-reload-reject` PASS（guest1 破坏 CRC → `rebuild-failed`）；`qemu-4vm-vm-restart` PASS；**但 `reset_vm` 的 shim-owner 分支只校验 shim 不校验 service Linux 镜像**，反向注入实测「报告 completed/running 后 LOCK FAILED + platform exit 2 → 整机复位」 | **部分成立（N-32）** |
| 5 | 决定 6：SMMU program-then-lock 两阶段次序不变；service Linux 镜像仅在审计/锁定/锁定后写探测完成后装载；`load_vm_image` 失败稳定退出（文档写 QEMU `exit(2)`） | `boot.rs:2835–2877`：锁定后探测完成 → `load_vm_image` 失败 → `[smmu] LOCK FAILED: invalid service Linux image` + `p.exit(2)`；次序成立。`platform_exit(2)` 在普通构建走 PSCI `SYSTEM_RESET`（整机复位），仅 `test-run` feature 得进程退出码（O-2） | 成立（口径 O-2） |
| 6 | 决定 7（M6）：`config-tool` 不再读取镜像内容，只发射 staging 布局 | `Loaded.inputs` 实为 `vec![config_path]`（`lib.rs:462`）；`generate` 只写 `murus_config.rs`；stub/shim 包装在 `build.rs:wrap_image`；**头注释仍写 image wrapper／每 VM `*.mimg`，`inputs` 注释仍写 (config, stub, images)** | 成立（注释漂移 N-34） |
| 7 | 决定 7（M8）：含 Linux VM 的 QEMU 场景配置统一指向角色镜像，不长期并存两套口径 | 11 份含 Linux VM 配置：10 份 `primacy=primacy-stub.img`，`qemu-4vm-irq` 例外（primacy=guest1-linux.img，文档化）；`check-rename` PASS；legacy `guest-linux.img`/`Image` 仅兼容产物（O-4）；**staging 元数据第二真值无校验（N-33）** | 成立（N-33） |
| 8 | 决定 7 命名：实现代码/脚本/测试/配置不以里程碑编号（M3…M9）命名 | `tools/test-image-reload.py:4` 与 `scenarios.json:696` 仍含 `M6 reverse injection`；其余 M7/M8 字样仅出现在文档（guests/README.md:30–31、service-vm/README.md:29） | **未完全成立（N-34）** |
| 9 | 决定 9：不新增 guest hypercall、不改调度/TDM/stage-2/SMMU 五步；`Platform` trait 保持冻结版本 | `platform-trait-freeze.md` 2026-12-31 收口确认未改方法、保持 `platform-trait-1.3.0`；`check-platform-boundary` PASS；G2 单测 75 passed | 成立（声明级） |
| 10 | M9 收口：真板引导器契约/内存预算固化到 `phase2-preflight.md`，真板项不提前宣称 | `phase2-preflight.md` 18–58 行：未勾选清单＋「真板引导器/分区加载契约（QEMU 形态已固化）」，行 30 状态行明示「真板地址/加载/可信链保持真板待验」；`06-report.md:143` 声明参考值 | 成立 |
| 11 | 验收复跑：`make check` 全绿、22 个 QEMU 场景全 PASS（含 3 新增） | G6 `make check` rc=0（fmt/cross+host+config clippy/单测 75＋26/check-rename/traceability `95 requirements, 26 doctests, 69 waivers, 0 uncovered`/fp-audit 68 文件/unsafe 390 站点相等/deny 四段 ok/geiger/reuse 136/136）；G5 五个无产物场景 rc=0；**G13 逐行 19 条：16 PASS、3 超时（full／console 0x1d／single-uart 0x02），迟到连接对照 3/3 PASS** | 部分成立（N-31） |

## 2. 一致性层

### N-34（P3）注释与实现漂移 + 里程碑命名残留

- **config-tool 头注释**（`crates/config-tool/src/lib.rs:3–14`）：仍称「image wrapper」「wraps raw guest artifacts」「`generate` additionally writes one `*.mimg` per VM」。实测 `generate` 只写 `murus_config.rs`（同文件 879–897）；全仓剩余 `mimg` 字样仅在 12 行注释与 1178/1196/1214/1232 行单测 TOML 的 `image = "guest-stub.mimg"`。
- **`Loaded.inputs` 注释**（同文件 155–163）：写「(config, stub, images)」，实际 462 行只 push `config_path`；`build.rs:34–35` 注释已按新语义说明「Guest images are no longer embedded…only generated inputs」，两处口径相反。
- **`build.rs` 任务数**（`platform-qemu-virt/build.rs:5–14`）：写「Three jobs:」但列出 4 条（Ferrocene probe／linker／guest-stub／smmu-shim）。
- **`write_header` 调用者**（`hv-core/src/image.rs:311–313`）：注释写「Used by the host build tool (`murus-config`) to wrap guest payloads」；实测唯一非测试调用者是 `platform-qemu-virt/build.rs:88`（`wrap_image`），`murus-config` 不再调用。
- **里程碑命名残留**：`tools/test-image-reload.py:4` 与 `scenarios.json:696` 的 `description` 仍以「M6 reverse injection」开头，违反 ADR-019 决定 7 第 5 条（测试/配置不以里程碑编号命名）。
- 证据：`evidence/r10_static-evidence.log`（A–L 段）。纯文案/命名，不影响运行与判据，定 **P3**。

### N-35（P2）`build-primacy-stub.sh` 依赖调用时 cwd（rust-toolchain）

- 文档指引：`murus/README.md:82,100` 与 `guests/README.md:100` 均要求在**工作区根**执行 `guests/scripts/build-all.sh`。
- 实测：`build-all.sh:104` 末段直接调用 `build-primacy-stub.sh`，后者 `cargo build --manifest-path "$MURUS_DIR/crates/guest-stub/Cargo.toml" --target aarch64-unknown-none` 但不切换 cwd、不显式指定 toolchain。工作区根 rustup active = `stable`（仅 x86_64），`murus/rust-toolchain.toml`（1.99.1，含 `aarch64-unknown-none`）未生效 ⇒ **`error[E0463]: can't find crate for 'core'` rc=101**；`cd murus/` 后同一脚本 rc=0（3077 bytes < 4096 限）。
- 影响：按文档从工作区根一键执行时，前 7 步产物已写出但脚本最终以 101 退出；同一 commit 在不同 cwd 下成败不同（本机复现均在工作区根得到 101、在 `murus/` 得到 0）。
- 修复方向：脚本内 `(cd "$MURUS_DIR" && cargo build …)` 或 `RUSTUP_TOOLCHAIN` 显式化；文档与脚本对齐。
- 证据：`evidence/r10_build-cwd-probe.log`。定 **P2**。

## 3. 回归并发层

### N-31（P1）console TCP 测试连接竞态导致场景随机超时

- **现象**（G13 逐行 19 条，2 步）：16 条 rc=0；3 条 rc=2：
  - `qemu-4vm-full`：301 s 超时，missing 列表含全部 UART1 角色/guest 标记，tail 仅有 UART0（`hv-uart.log`：4 VM 运行、切到 `[smmu] shim->linux switch vm1 entry=0x58000000 dtb=0x67ffe000` 后无 UART1 字节）；
  - `CONSOLE_ESCAPE=0x1d qemu-4vm-console`：18 s 超时 `timeout waiting for focus=primacy b'focus=primacy prefix=Ctrl-] (0x1d)'; tail=b''`；
  - `CONSOLE_ESCAPE=0x02 qemu-4vm-single-uart`：91 s 超时，`missing=['vms=4', …]` 且 `tail=''`（此变体 2/2 失败；default 0x01 在 G13 通过 23 s、在 22:18 复跑曾失败 1 次，见 `r10_rerun-failures.log`）。
- **根因（harness 侧）**：`tools/console_check.py:31–41` 的 `Link.pump` 对 `recv()` 返回 `b''`（对端关闭）静默 `break`；`connect()`（93–106）只捕获 `OSError` 不校验对端存活；一旦连接被 QEMU 的 TCP chardev 提前关闭，后续 `wait_log/expect` 空转到 90–300 s 超时才失败。纯 QEMU chardev 探针（无内核）：`wait=off delay=0.0` 5 次中 3 次 `peer_closed=True`；`delay=0.3` 3/3 False；`wait=on delay=0.0` 1 次即 `peer_closed=True`（single-uart 用 `wait=on` 仍可复现）；内核仍在跑（`ss-4444.txt`：qemu LISTEN backlog 1＋python `CLOSE-WAIT`；`gdb-indept.txt`：4 vCPU 均在 EL1/EL2 正常执行或 halted，非崩溃）。
- **两向自证**：不改 `murus/`，仅在 `gates/tmp-*/` 复制被测脚本，在 `link = cc.connect(port, 30)` 前插入 `time.sleep(0.6)`（其余行不变，diff 见证据）→ `full`／`console 0x1d`／`single-uart 0x02` **3/3 PASS**（`r10_diag-full-late.log`、`r10_diag-console-late.log`）。
- **判据/定级**：CI 步骤 `Four-VM guest scenarios` 与 `Console scenarios` 在此缺陷下会随机飘红（22 场景中 3 条落在 timeout 分支），直接影响门禁结论可信度 → **P1**。
- **修复方向**：`connect()` 返回前做存活探测；`pump()` 遇 EOF 置 `closed` 标志并由 `wait_log/expect` 立即报错（可重连）；或在测试驱动侧等待 QEMU chardev 就绪后连接（探针显示 0.3 s 延迟已足以消除）；并给场景端补一条「连接被对端关闭」的稳定失败信息。
- **证据**：`r10_g13-summary.txt`、`r10_g13-17.log`、`r10_g13-18.log`、`r10_tcp-chardev-race.log`、`r10_ss-4444.txt`、`r10_full-hv-uart.log`、`r10_rerun-failures.log`、`r10_gdb-indept.txt`、`r10_diag-full-late.log`、`r10_diag-console-late.log`、`r10_g13_replay.sh`。

### N-32（P1）shim-owner（service）`reset_vm` 只校验 shim，不校验 service Linux 镜像；重启误报完成后整机复位

- **判据**：ADR-019 决定 5／实现说明（`architecture-decisions.md:449`）「`reset_vm` 先校验再清状态/重载，失败不完成重建（`rebuild-failed`）」；AOU-041「`reset_vm` 先重校验目标（或 shim）…」；ADR-008「其它 VM 不受影响」。
- **代码路径**：`boot.rs:2438–2446`——`shim_vm` 为真时只调 `validate_shim_image(shim, vm_cfg)`（不校验 `vm_cfg.image` 的 Linux 镜像），非 shim 分支才调 `validate_vm_image(vm_cfg)`。随后 `service_platform_command`（2296–2351）在 `reset_vm` 返回 true 后发布 `restart-completed` → `running`。真正装载发生在锁定后的 `smmu_handle_probe_fault`（2851–2853）：`load_vm_image` 失败打印 `[smmu] LOCK FAILED: invalid service Linux image` 并 `p.exit(2)`；非 `test-run` 构建下 `platform_exit(2)` 走 PSCI `SYSTEM_RESET`（`platform-qemu-virt/src/lib.rs:449–484`）。
- **反向注入复现**（`r10_reverse_service_shim_owner.py`，仿 `test-image-reload.py` 但目标改为 SMMU owner `service`，破坏 service staging CRC 后经 gdb 夹具投递外部重启）：日志序列 `external restart accepted vm=service` → `restart-completed` → `state=running` → `[smmu] audit ok/lock ok/lock probe fault` → `[smmu] LOCK FAILED: invalid service Linux image` → `[Murus] platform exit status=2` → 第二轮 `Type-1 hypervisor booting`（QEMU 进程未退出，`reboots=2`）→ **整机复位，primacy/guest1/guest2 全部被牵连**；而 guest1 路径（`qemu-4vm-image-reload-reject`）正确 `rejected reason=rebuild-failed` 且不重启。
- **结论/定级**：与「重置失败不完成、其它 VM 不受影响」相反，属复位/重建路径的隔离语义缺口；前提是 service staging 被破坏（AOU-038 假定 staging 由可信平台一次写入，故属双 fault 负例，未在既有场景覆盖），定 **P1**（若评审口径把「单 VM 重启失败导致整机复位」直接计为隔离语义则升 P0）。
- **修复方向**：`shim_vm` 分支在清状态前同时 `validate_vm_image(vm_cfg)`（即 owner 的 Linux 镜像与 shim 镜像都先校验），失败返回 false → `rebuild-failed`；补齐对应负例场景；若保留 `LOCK FAILED → exit(2)` 出口，明确区分冷启动与运行期重启。
- **证据**：`r10_reverse-service.log`、`r10_reverse-hv-uart.log`、`r10_reverse-vm-uart.log`、`r10_reverse_service_shim_owner.py`。

### N-33（P2）`scenarios.json` 顶层 `staging` 的 `base/max_len/kind` 是无机器校验的第二真值

- **判据**：ADR-019 决定 7 要求 scenario 元数据维护 staging 地址映射；单源原则（配置为真值）。
- **注入**（`gates/tmp-*/inject-scenarios`，改 11 份配置的 service entry：`base 0x46000000→0x47000000`、`max_len 0x2000000→0x4000000`、`kind 3→2`）：`check-rename` 仍 **PASS rc=0**；`scenario.py help/plan` rc=0；对照打印显示 TOML 真值（0x46000000/0x2000000/3）与 JSON 元数据（0x47000000/0x4000000/2）不一致而无人发现。
- **原因**：消费者只有两处——`check-rename.py:369`（只比 `image`/`vm` 名）与 `scenario.py:21`（只查键存在）；运行时实际装载地址来自 `testlib.staging_images()` 解析的 TOML。元数据中的数值字段与对齐/重叠规则无断言。
- **定级**：**P2**（口径/覆盖面；当前未被运行时消费，但会误导工具与读者，且与「staging 表与配置 lockstep」注释不符）。
- **修复方向**：`check-rename.py` 用 `cfg_parse` 读取每 VM 的 `staging_base/staging_max_len/kind` 并与 JSON 逐项比较（数值归一化）；`scenario.py validate_metadata` 加对齐/上限/kind 合法值断言。
- **证据**：`r10_inject-staging-meta.log`。

## 4. 门禁结果（`murus/` develop @ 1cafb61，2027-01-01 21:53）

| 门禁 | rc | 关键输出 |
| --- | --- | --- |
| G0 ci.yml 语法 | 0 | 18 步骤、11 个 `run:` 块全部 `bash -n` 通过 |
| G1 build / G4 fp-audit | 0 / 0 | release 构建成功；fp-audit 扫描 68 文件无 FP/SIMD/SVE |
| G2 units / G2b config | 0 / 0 | hv-core lib **75 passed**（doctest 26 passed）；config-tool 10 passed＋3 negative fixtures（1 ignored） |
| G3 doctests | 0 | **26 passed**（traceability 口径 `95 requirements, 26 doctests, 69 waivers, 0 uncovered`） |
| G5 no-artifact | 0 | 5 场景（qemu-4vm／smoke／image-reject／stage2-fault／nested-el2-fault）全 PASS（image-reject 8 类负例；stage2-fault TEST FAIL＋rc=4） |
| G6 make check | 0 | fmt／cross+host+config clippy 全绿；check-rename／docs commands（7 动作 22 场景）／traceability／platform boundary PASS；deny 四段 ok；unsafe **390 站点集合相等**；reuse 136/136 |
| G7a／G7b／G7c clippy | 0／0／0 | cross（四 crate）／host（hv-core）／host（config-tool）均 `-D warnings` 通过 |
| G8 geiger 表值 | 记录型 | hv-core **93/93、4194/4194**；platform-qemu-virt 25/25、509/509（依赖累计 118/118、4703/4703）；guest-stub 0/0 🔒；smmu-shim 同轮 0/0 |
| G9a deny / G9b REUSE | 0 / 0 | advisories/bans/licenses/sources ok；干净树 138 文件、136/136 合规、Apache-2.0 |
| G10 image-reload-reject | 75 | 门禁首跑时 artifacts 未建 → 无法判定；G13 逐行复跑 17 s PASS |
| G11a／G11b | 0 / 0 | geiger JSON `forbids_unsafe` 判绿；**390 unsafe sites match the inventory exactly** |
| G12 fmt | 0 | `cargo fmt --all -- --check` 通过（本轮 CI 已含 fmt，不再是补充项） |
| G13 guest 场景（逐行复跑） | 16/19 为 0，3 为 2 | 见 N-31：full 301 s、console 0x1d 18 s、single-uart 0x02 91 s；其余 16 条 2–23 s rc=0；迟到连接对照 3/3 PASS |
| G99 只读自检 | — | `murus/` `git status --porcelain -uall` 0 行、`git diff HEAD` 0 行（`guests/`、`service-vm/`、`docs/` 同为 0） |

门禁执行器记录：`run-gates.sh` 由 v2 改写为 **v3**（367 行，适配 Phase 1.5 ci.yml 的 18 步骤；G10/G13 在 artifacts 未就绪时记 75）；首跑缺陷版（21:50，旧门禁定义与 ci.yml 不同源：找不到 `Fault-injection regression`、`Unsafe hard gate (guest-stub forbids unsafe)` 步骤名，clippy 仍按旧参数）作废重跑；G13 提取步骤执行方式补 `-eo pipefail` 见 CAL-21。`gates/ci-steps-1cafb61/` 为本轮提取件（14 个 run 块＋`index.tsv`）。

## 5. 观察（不派活）

| # | 观察 | 依据 | 影响 |
| --- | --- | --- | --- |
| O-1 | ADR-019 实现说明与 06 报告写 hypervisor ELF 由 12,781,480 B 降至 **290,328 B**；本机同 commit 复建得到 **290,704 B**（22:36，`MURUS_CONFIG` 为当前场景配置）与 291,816 B（另一次构建），大小随内嵌配置变化 | `r10_static-evidence.log` Q 段、`r10_m8-config-map.txt`；06-report:143 已声明部分数字为参考值 | 结论（大幅下降）成立；建议把字节数标注为「参考值＋所用配置」 |
| O-2 | ADR-019 实现说明写「整机退出（QEMU `exit(6)`）」「失败稳定退出（…QEMU `exit(2)`）」；实际 `platform_exit(status)` 在非 `test-run` 构建走 PSCI `SYSTEM_OFF`(0)/`SYSTEM_RESET`(非0)+`wfi`，QEMU 进程不退出而是整机复位；仅 6 个 `test_features:["test-run"]` 场景（如 `qemu-4vm-image-reject`）经 semihosting 得到进程退出码 | `platform-qemu-virt/src/lib.rs:449–484`；`scenarios.json` test_features；`r10_reverse-hv-uart.log` | 负例（`test-run` 构建）结论成立；建议文档补一句「退出码以 `test-run` 构建为准；产品形态为 PSCI 复位」 |
| O-3 | `qemu-4vm-irq` 的 primacy 使用 `guest1-linux.img`（单场景例外），角色标记按镜像名推导为 `[primacy] murus-role: guest1` | `r10_m8-config-map.txt`；`check-rename.py` 的 `IRQ_PRIMACY_IMAGE`；`test-irq.py:181,216–218`；AOU-042 | 已文档化设计取舍，非缺陷 |
| O-4 | `build-all.sh` 仍生成并登记 legacy 兼容产物 `guest-linux.img`、`Image`、共享 initramfs/rootfs（22 项 SHA-256 含 legacy）；`check-rename` 只禁止场景 staging 引用它们 | `r10_static-evidence.log` M/N 段；`guests/README.md:30–31,333`；`build-all.sh:15` | 过渡兼容，文档已说明；后续清理项 |

## 6. 无法判定

- **GitHub Actions 真实 runner 实跑**：本机无 `gh` 与认证；G13 的 22 场景在 CI QEMU 10.2.1 上的稳定性无法判定，N-31 在 10.2.1 上是否复现需 CI 日志确认（本机 QEMU 11.1.3；`scenario.py` 元数据记录两版本）。
- **真板项**（与第八/九轮同，且 ADR-019 已标真板待验）：真板引导器加载契约/保留内存/安全启动链、真实镜像与实测数字、CNTHP PPI 路由、PL011／SCTLR_EL2 复位值、SMP 注入。
- **guests 全链从零重建**：本轮使用 22:02 已建好的 `tarball/artifacts/`（22 项 SHA-256 校验通过），未重新执行内核/BusyBox 构建；仅重建了 hypervisor 与 primacy stub 探针。

## 7. 方法与执行器记录（CAL-21）

- **CAL-21**：`run-gates.sh` 提取步骤原以 `bash "$STEPS/$f"` 执行（无 `-e`/`pipefail`），与 GitHub Actions 默认 shell（`bash -eo pipefail`）不同构。合成两向证明：`false\ntrue` 两行脚本在 `bash` 下 rc=0、在 `bash -eo pipefail` 下 rc=1；提取的 14 个 step 脚本中仅 `15-probe-guest-toolchain.sh` 自带 `set -e`，多行 `make test ...` 步骤（17/18）无 `set -e`，中途失败继续执行会让最后一条成功命令决定 rc（假绿风险）。已在 `run-gates.sh` 67/71/308/335 四处改为 `bash -eo pipefail`（`bash -n` rc=0）；本机 `make test` 自身经 make 转出非 0，故 G13 逐行复跑的行为不变。证据 `r10_cal21-bash-e-proof.log`。
- **执行器首跑缺陷（非 CAL 编号）**：21:50 首跑沿用 v2 门禁定义（步骤名/命令均为 v0.2.1 时代）直接对 Phase 1.5 新 ci.yml 执行，出现 `G5-test-run rc=2`、`G7a-clippy-cross rc=101`、`G6/G10/G11a=76 找不到步骤` 的假红；已按新 ci.yml 重写为 v3 并复跑（即 §4 表），首跑日志保留在 `gates/20270101-1cafb61-run1-executor-defect.log`。

## 8. 取证索引（`evidence/r10_*`）

| 文件 | 内容 | 对应 |
| --- | --- | --- |
| `r10_g13-summary.txt`／`r10_g13-17.log`／`r10_g13-18.log`／`r10_g13_replay.sh` | G13 两个 CI 步骤逐行复跑（19 条 rc／耗时＋原始日志＋复跑脚本） | N-31、§4 |
| `r10_tcp-chardev-race.log` | 纯 QEMU TCP chardev 连接竞态探针（11 组条件） | N-31 根因 |
| `r10_ss-4444.txt` | 失败瞬间 4444 端口 socket 状态（qemu LISTEN＋python CLOSE-WAIT） | N-31 |
| `r10_full-hv-uart.log` | `qemu-4vm-full` 失败时 UART0 日志（启动至 SMMU 切换、无 UART1 字节） | N-31 |
| `r10_rerun-failures.log` | 三条失败的独立复跑记录（full 超时／console 0x1d 一过一败／single-uart 0x01 一败） | N-31 |
| `r10_gdb-indept.txt` | 失败时 gdb 附着（4 vCPU 状态，排除内核崩溃） | N-31 |
| `r10_diag-full-late.log` | full 场景迟到 0.6 s 连接对照 PASS | N-31 两向 |
| `r10_diag-console-late.log` | single-uart 0x02 与 console 0x1d 迟到 0.6 s 连接对照 PASS（含脚本 diff） | N-31 两向 |
| `r10_reverse-service.log`／`r10_reverse-hv-uart.log`／`r10_reverse-vm-uart.log`／`r10_reverse_service_shim_owner.py` | shim-owner 反向注入：破坏 service staging 后外部重启 → completed 后 LOCK FAILED 整机复位（含复现脚本） | N-32 |
| `r10_inject-staging-meta.log` | 改 `scenarios.json` staging 数值字段后 check-rename／scenario.py 全绿（第二真值未检出） | N-33 |
| `r10_static-evidence.log` | 注释漂移、mimg 残留、M6 残留、artifacts/SHA256SUMS 校验、ELF 大小 | N-34、O-1、O-4 |
| `r10_build-cwd-probe.log` | build-all cwd 依赖探针（工作区根 rc=101／murus 下 rc=0） | N-35 |
| `r10_m8-config-map.txt` | 11 份配置 VM→image 表、4 角色镜像与 smmu-shim/ELF SHA-256 | §1 行 1/7、O-1 |
| `r10_cal21-bash-e-proof.log` | `bash` vs `bash -eo pipefail` 两向证明、step 脚本 set -e 统计、v3 行号 | CAL-21 |
| `r10_tally.sh` | 本轮汇总数字机判复算脚本（§1 结论列、§4 门禁行、N 计数、artifacts SHA、G13 逐行，25 项期望全 ok） | §1／§4 |
