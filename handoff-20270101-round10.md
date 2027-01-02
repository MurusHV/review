# 移交：第十轮核实施工顺序（N-31～N-35，Phase 1.5 / ADR-019 首次功能核实）

> 日期：2027-01-01。性质：修复核实轮的施工移交（review 轮次，派 N 编号）。
> 依据工作区快照：`murus` develop `1cafb61`（`docs: update README status for Phase 1.5 closure`）、`guests` develop `d0df691`、`service-vm` develop `4cfbe15`、`docs` develop `50306cb`（四者 `git status --porcelain -uall` 与 `git diff HEAD` 均为 0 行）。
> 判定依据与逐项证据：[findings/20270101-round10-phase1-5-verification.md](findings/20270101-round10-phase1-5-verification.md)；门禁日志 `gates/20270101-1cafb61.log` ＋ `.log.rc`（run-gates v3，CAL-21 修复后）；证据副本 `evidence/r10_*`（21 件）。
> 本文件只读引用 `murus`/`guests`/`service-vm`/`docs`，不修改它们；所有改动由开发机侧执行。

## 0. 施工总则与排序原则

1. **排序**：先 P1 后 P2/P3；同级内先「隔离／遏制语义」（N-32）再「门禁结论可信度」（N-31），再口径与脚本健壮性（N-33、N-35），最后纯文案（N-34）。
2. **闭合判据全为反向注入式**：每条都要给出「注入前绿 ⇒ 注入后红／注入后改写 ⇒ 恢复绿」两向实测（命令原文＋rc＋关键输出行），不接受只写「已改」。
3. **不改判据强度**：五步一律不得删除或放宽既有断言、白名单、门禁步骤；新增检查只做加法。
4. **本仓只读**：改完把 `murus`/`guests`/`service-vm`/`docs` 的 `git status --porcelain -uall` 与 `git diff HEAD` 留 0 行（构建产物在 `.gitignore` 覆盖范围内），由 review 侧复跑门禁与实际场景。
5. **文档同步**：代码行为变化必须同步 `doc/requirements.md`（若涉及新需求）与 `CHANGELOG.md`；不改写 ADR 历史段，只在 ADR-019「实现说明」追加。

## 1. 有序步骤

| 序 | 项 | 等级 | 动作摘要 | 主要落点 | 闭合判据（两向） |
| --- | --- | --- | --- | --- | --- |
| 1 | N-32 | P1 | `reset_vm` 的 `shim_vm` 分支在清状态前**同时**校验 owner 的 Linux 镜像（与 shim 镜像），失败返回 false → 上层发 `rebuild-failed`、不发 `restart-completed`、不触发 SMMU 装载失败路径 | `murus/crates/hv-core/src/boot.rs:2428–2455`（`reset_vm`）、`2296–2351`（`service_platform_command`）、`2851–2853`（`load_vm_image` 失败出口）；新场景或夹具见 §1.1 | 注入：破坏 service staging 镜像 CRC（沿用 `evidence/r10_reverse_service_shim_owner.py` 的 gdb 夹具与外部重启投递）→ 期望日志 `rejected reason=rebuild-failed`、**无** `restart-completed`、**无** `[smmu] LOCK FAILED`、**无**第二轮 `Type-1 hypervisor booting`、QEMU 不退不复位；恢复镜像 → 同一路径 `restart-completed` → `running` 且场景 PASS；已修 @ murus 3ab1025（2027-01-02，证据见 §5） |
| 2 | N-31 | P1 | `console_check` 区分「对端正常结束」与「对端提前关闭」：`pump()` 遇 `recv()` 返回 `b''` 置 `closed` 标志；`connect()` 返回前做存活探测；`wait_log/expect` 遇 `closed` 立即失败并给出稳定信息（可重连一次）；不改任何场景断言语义 | `murus/tools/console_check.py:31–41`（`Link.pump`）、`93–106`（`connect`）；调用方 `murus/tools/test-console.py`、`test-single-uart.py`、`test-full.py`（`link = cc.connect(port, 30)` 附近） | 注入：在 tmp 副本把 `pump()` 的 EOF 分支改回静默 `break`（或让 `connect` 后立刻 shutdown 对端）→ 场景在数秒内以明确错误（含 `peer closed`）失败而非 90–300 s 超时；恢复 → `qemu-4vm-full`、`CONSOLE_ESCAPE=0x1d qemu-4vm-console`、`CONSOLE_ESCAPE=0x02 qemu-4vm-single-uart` 三例连跑 3/3 PASS（无 0.6 s 延迟补丁）；已修 @ murus 3ab1025（2027-01-02，证据见 §5） |
| 3 | N-33 | P2 | 给 `scenarios.json` 顶层 `staging` 的数值字段（`base`/`max_len`/`kind`）加机判：`check-rename.py` 用 `cfg_parse` 读每 VM 的 `staging_base/staging_max_len/kind` 与 JSON 逐项比对（数值归一化）；`scenario.py` 加对齐／上限／`kind` 合法值断言 | `murus/tools/check-rename.py:369`（现只比 `image`/`vm` 名）、`murus/tools/scenario.py:21`（现只查键存在）、`murus/scenarios.json` 顶层 `staging` | 注入：按 `evidence/r10_inject-staging-meta.log` 的改法（11 份配置 service entry `base 0x46000000→0x47000000`、`max_len 0x2000000→0x4000000`、`kind 3→2`）→ `make check-rename` 必须 **rc≠0** 且指向字段名；恢复 → rc=0；已修 @ murus 3ab1025（2027-01-02，证据见 §5） |
| 4 | N-35 | P2 | `build-primacy-stub.sh` 消除 cwd／toolchain 隐含依赖：在脚本内 `(cd "$MURUS_DIR" && cargo build …)` 或显式 `RUSTUP_TOOLCHAIN`；文档口径与脚本对齐 | `guests/scripts/build-primacy-stub.sh`、`guests/scripts/build-all.sh:104`、`murus/README.md:82,100`、`guests/README.md:100` | 两向：在**工作区根**执行 `bash guests/scripts/build-all.sh` → 末段 rc=0（不再 `error[E0463]: can't find crate for 'core'` rc=101）；在 `murus/` 下执行同一脚本 → 同样 rc=0；两 cwd 产物字节数一致且 `guests/scripts/verify-artifacts.py` PASS；已修 @ murus 3ab1025、guests 848eae9（2027-01-02，证据见 §5） |
| 5 | N-34 | P3 | 注释与实现对齐 + 里程碑命名清零：`config-tool` 头注释与 `inputs` 注释改按现状（不读镜像、只发射 `murus_config.rs`）；`build.rs` 任务数改「Four jobs:」；`image.rs:311–313` 的 `write_header` 调用者改指 `platform-qemu-virt/build.rs`；`test-image-reload.py:4` 与 `scenarios.json:696` 去掉「M6」字样 | `murus/crates/config-tool/src/lib.rs:3–14,155–163,462,879–897,1178/1196/1214/1232`；`murus/crates/platform-qemu-virt/build.rs:5–14,88`；`murus/crates/hv-core/src/image.rs:311–313`；`murus/tools/test-image-reload.py:4`；`murus/scenarios.json:696` | 机判 grep：`mimg` 字样仅余注释／单测 TOML 的合法语境（以 `grep -rn '\.mimg' crates tools scenarios.json` 列出的行逐条判定）；`grep -rn 'M6' crates tools scenarios.json` = **0**（文档 `doc/` 与 `CHANGELOG.md` 不在此判据内）；改后 G6 `make check` 全绿、G13 三场景 PASS 不变；已修 @ murus 3ab1025（2027-01-02，证据见 §5） |

### 1.1 N-32 补充：负例场景落点

- 既有 `qemu-4vm-image-reload-reject` 只覆盖 guest1（非 shim-owner）的 `reset_vm` 失败，判据尚未覆盖 owner。建议为该场景加第二段（或在 `tools/test-image-reload.py` 增 one-shot 变体）验证「owner 的 Linux 镜像破坏 → `rebuild-failed` 且其它 3 个 VM 继续运行」。
- 若评审口径要求把「重启失败不整机复位」作为场景可跑项，则新场景的 `description` 不得使用里程碑编号（ADR-019 决定 7 第 5 条）。
- 保留 `smmu_handle_probe_fault` 的 `LOCK FAILED → p.exit(2)` 仅作**冷启动**语义；运行期重启路径不得再走到该分支（步 1 的校验前置即可保证）。

### 1.2 复验命令段（开发机交付时在证据里贴命令原文＋rc＋关键输出行）

```sh
# 步骤 1（N-32 两向：注入 / 恢复；脚本在 review/evidence/，需按其中注释改成你的路径）
python3 review/evidence/r10_reverse_service_shim_owner.py     # 注入：须观测 rebuild-failed 且无 reboot
make test SCENARIO=qemu-4vm-image-reload-reject               # 恢复后：PASS
# 步骤 2（N-31 三场景连跑，去掉任何延迟补丁）
for s in qemu-4vm-full qemu-4vm-console qemu-4vm-single-uart; do make test SCENARIO=$s; done
CONSOLE_ESCAPE=0x1d make test SCENARIO=qemu-4vm-console
CONSOLE_ESCAPE=0x02 make test SCENARIO=qemu-4vm-single-uart
# 步骤 3（N-33 注入后必须红）
python3 tools/check-rename.py && echo CHECK-RENAME-GREEN
# 步骤 4（N-35 两 cwd）
bash guests/scripts/build-all.sh && (cd murus && bash ../guests/scripts/build-all.sh)
# 步骤 5（N-34 grep 清零）
grep -rn 'M6' crates tools scenarios.json | wc -l
# 收口
make check && bash review/run-gates.sh
```

## 2. 不排期（明确不做，保持诚实标注）

| 项 | 为什么 | 缺什么 |
| --- | --- | --- |
| CI 真实 runner 上 N-31 复现确认 | 本工作区不能触发远端 CI；本机 QEMU 11.1.3，CI 为 10.2.1 | CI 日志（`Four-VM guest scenarios`／`Console scenarios` 两步） |
| 真板项（引导器加载契约／保留内存／安全启动链／CNTHP PPI／PL011 与 SCTLR_EL2 复位值／SMP 注入） | QEMU 不建模；ADR-019 已标真板待验 | 真板／硅片 Rev（Phase 2 前置清单） |
| `guests` 全链从零重建（内核／BusyBox／rootfs） | 本轮复用 `tarball/artifacts/`（22 项 SHA-256 校验全成功） | 构建机时间预算；文档已给脚本 |
| legacy 兼容产物清理（`guest-linux.img`／`Image`／共享 initramfs） | 过渡兼容，`guests/README.md:30–31,333` 已说明；`check-rename` 仅禁止场景引用 | 下轮清理批次（O-4） |
| ELF 字节数口径统一（290,328 vs 290,704） | 大小随内嵌配置变化，06 报告已标参考值 | 文档补「参考值＋所用配置」（O-1） |

## 3. 已闭合不再排期

- **N-1～N-30 全部关闭**（第七轮收口；第八、九轮保持）。
- **E1／F4 整行关闭**（第六轮）。
- **CAL-21**（本轮方法加固）：`run-gates.sh` v3 提取步骤统一 `bash -eo pipefail`，已修并两向自证（`evidence/r10_cal21-bash-e-proof.log`）。
- **第九轮 T-1～T-4**：均已由 `run-gates.sh` v3 承接（G0 全 `bash -n`、G6／G5 原样执行提取件、G9b 版本同源判定）。

## 4. 下一轮入口条件

1. 上述五步全部交付且每步附「命令原文＋rc＋关键输出行」；`git status --porcelain -uall` 与 `git diff HEAD` 在四个仓库均为 0 行。
2. `make check` 全绿、`bash review/run-gates.sh` 的 G0–G12 全 0；G10／G13 在 `tarball/artifacts/` 在位后不再记 75，G13 22 场景逐条 PASS（若仍见超时，先确认是否为 N-31 同类）。
3. N-32 的 owner 负例有可机判场景或单测，且与 `qemu-4vm-image-reload-reject` 同口径。
4. 若本轮之后进入 Phase 2，先按 `docs/murus-archive/design/phase2-preflight.md` 与 ADR-019 真板待验项逐项对账，不提前宣称真板满足。

## 5. 开发机回写（2027-01-02）

- 提交：`murus` 3ab1025（N-31～N-35）、`guests` 848eae9（N-35 构建脚本）、`docs` cc92802（ADR-019 实现说明）。提交后四仓 `git status --porcelain -uall` 与 `git diff HEAD` 均 0 行（`service-vm` 4cfbe15 未变更）。
- 步骤 1（N-32）：`make test SCENARIO=qemu-4vm-image-reload-reject` → `RESULT: PASS`（rc=0）；场景日志 `corrupt owner reload rejected: condition met in 0.6s`、`restored owner reload accepted/completed: condition met in 2.9s`、`restored owner SMMU replay and boot: condition met in 11.9s`；坏镜像段断言无 `restart-completed`、无 `[smmu] LOCK FAILED`，`Type-1 hypervisor booting` 计数=1、QEMU 存活。
- 步骤 2（N-31）：三场景连跑 3/3 PASS（rc=0）：`RESULT: PASS (scenario=qemu-4vm-full)`、`RESULT: PASS (scenario=qemu-4vm-console)`、`RESULT: PASS (scenario=qemu-4vm-single-uart)`；peer 关闭注入 A 0.27s `console: peer closed ... after accept (attempt 2)`、B 0.22s `guest: peer closed; missing=['NEVER-THIS']; tail=''`；无 0.6 s 延迟补丁。
- 步骤 3（N-33）：注入 11 份配置的 service entry `base 0x46000000→0x47000000`、`max_len 0x2000000→0x4000000`、`kind 3→2` → `check-rename` rc=1，输出指向字段：`staging service base='0x47000000', config uses 1174405120`、`max_len='0x4000000', config uses 33554432`、`kind=2, config uses 3`；恢复 → rc=0 `check-rename: PASS ...`。
- 步骤 4（N-35）：工作区根与 `murus/` 各执行 `bash guests/scripts/build-all.sh` → 两次日志末行 `verify-artifacts: per-role ARM64 ... OK`，两份 `SHA256SUMS` 的 sha256 一致（`6f7630ed...`）。
- 步骤 5（N-34）：`grep -rnw 'M6' crates tools scenarios.json` = 0；`grep -rnE '\bM[3-9]\b' ...` = 0；裸 `grep -rn 'M6'` = 2 为既有 `ARM64` 子串假命中（`tools/fp-audit.sh:4,133`），非里程碑命名；`.mimg` 命中逐条确认为注释/单测 TOML/配置/构建脚本/场景元数据合法语境。
- 收口：`make check` rc=0 全绿（hv-core 75 tests、config 10 tests、negative fixtures 3、doctests 26；check-rename / check-docs-commands / traceability（95 需求、26 doctests、69 waivers、0 uncovered）/ platform boundary / fp-audit / unsafe 390 / cargo-deny / cargo-geiger 均 OK；REUSE 本机未安装 skip）。
- 未执行：`review/run-gates.sh` 硬编码 `WS=/home/nikos/Home/Documents/Hypervisor`，本机工作区为 `/Users/aningsk/work/Hypervisor`；按 §0.4 由 review 侧复跑 G0–G13。
