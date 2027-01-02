# `evidence/` — 取证产物副本

这些文件原先散在分析工作区的 `.firecrawl/rc/`（不在任何 git 仓库内，会话结束即可能丢失）。本目录是它们的**交付副本**，逐文件的仓库内路径 ← 原始路径映射见 [MANIFEST.sha256](MANIFEST.sha256) 尾部。

```sh
# 在仓库根校验（141 项 ＝ evidence/ 139 项〔137 件产物 ＋ 2 份说明〕 ＋ method/ 2  项；总体积与重算时刻见 ../README.md §4；本 MANIFEST 自身不计入）
sha256sum -c evidence/MANIFEST.sha256
```

## 分组说明

| 文件 | 是什么 | 对应结论 |
| --- | --- | --- |
| `run1.out` … `run5.out`、`test-run.log`、`test-run-int.log` | `make test-run` 五次复跑的 stdout 与字节数（用于否证「输出不确定」） | 回归层致命路径项 |
| [ARM-SPEC-POINTERS.md](ARM-SPEC-POINTERS.md) | **DDI 0487 条文引用点清单**：14 处引用（S-1～S-10 为首轮，S-11／S-12 为第二轮新增，**S-13／S-14 为第三轮新增**），每条给「章节号＋表号＋PDF 页码＋本工作区自己的结论表述」。原先随产物入库的 10 个逐字提取件已于 2026-11-28 11:55 移除，不入本仓库、不入 git 历史 | **H-1**（P0，S-2＋S-3）、VTCR 位段（S-1）、S2AP（S-4）、break-before-make（S-5）、异常返回与序（S-6／S-7／S-8）、定时器（S-9／S-10）、`ESR_EL2.EC` 取值（S-13）、`DFSC` 翻译故障级别（S-14） |
| `sp2.out` | 一次 `make test-run` 的 stdout：**12 次切换全程 `counter=0`**，与 `test-run.log`／`run*.out` 中 counter 有值的输出不同，属同批实验的另一变体。文件内未标注当时的实验参数——**要复现请以 `run-gates.sh` ＋ `test-run.log` 为准，别拿本文件当基线** | 需求层第 26／29 行、一致性层 S-4、并发层 RC-10（「两个 VM 计数器均增长」判不满足那一族） |
| `id2.gdb.out`、`id2.s` | QEMU Cortex-A72 的 ID 寄存器实读（`id_aa64mmfr0/1_el1`、`id_aa64pfr0_el1`）：`.s` 是探针源码，`.out` 是 gdb 读回的值的会话记录 | 「实现定义行为不能按 TRM 默认值假定」类结论 |
| `murus.dis.txt`、`murus.text.asm` | 被审产物 `.text` 反汇编（`.text` 段 0 条 FP/SIMD 指令的原始依据） | fp-audit 门禁、R-002 相关 |
| `sh.s`、`sh1.elf`、`sh42.elf`、`sh-test/` | semihosting `SYS_EXIT_EXTENDED` 退出码最小复现（AOU-008 结论的证据） | 一致性层第 31 行 |
| `inj_hvc2.gdb`、`inj_hvc2.out`、`y_1.gdb`、`y_3.gdb`、`el1inj.out`、`gdb3.out`、`gdbint.qemu.out` | 故障注入会话（`hvc #2`、非 EL2 启动等）脚本与输出 | 异常路由与致命路径项 |
| `r3_inj_late.gdb`、`r3_inj_late_{1,2,3}.{out,gdblog}`、`r3_inj_early.{gdb,out}`、`r3_inj_control.{gdb,out,gdblog}` | **第三轮运行时故障注入（G10）**：`hbreak *0x5000000c` ＋ `ignore 1 12` ＋ `set $x19 = 0x10000000` 使 guest 首次存写落在未映射 IPA，造成 stage-2 translation fault；`.gdb`＝脚本、`.out`＝QEMU stdout、`.gdblog`＝gdb 会话记录。**对照组** `r3_inj_control.*` 同样 13 次命中但不改寄存器 | findings §3.1（**N-6**：致命事件仍 `TEST PASS` ＋ `exit(0)`）、§3.2（**N-7**：后继 VM 首量子 counter 零增长，三例复现 ＋ 对照组排除调试器干扰）、§3.3（**N-8**：`switches = 13` 而非 12） |
| `r3_ci_assert_extract.sh`、`r3_ci_assert_local.sh` | 从 `murus/.github/workflows/ci.yml:73-109` 原文抽取的 CI 输出断言（前者路径为仓库口径，后者把日志路径改成本地 `./test-run.log`），用于在**不改 `murus/` 的前提下**复跑 CI 那段脚本 | findings §3.1 第 3 点：三例注入被「counter 严格递增」**意外**拦下，而失败关键字 grep 命中 **0** ⇒ N-6 的假绿成立；同时证明拦的是 N-7 不是 VM 终止 |
| `r3_tally.sh` | 汇总数复算脚本（CAL-06 的落成物）：从 `findings/20261130-round3-develop-verification.md` 的 §2／§2.1／§4 三张表判定列统计，并与 §1 的 8 个期望值逐条对照 | 该报告 §1 的全部汇总数字；以及 §7 CAL-06 记录的两个探针坑（`awk -v` 降级 `\|`、全文匹配越界到其他小节） |
| `r4_*`（26 件）＋ `mimic-g5.log`／`mimic-g1g5.log` | **第四轮修复核实（develop @ 6836414）**：正常与注入运行输出、M1／M2／M6 反向注入、C2 与 N-11 注入、F4 四态与 evidence 置空、探针与清单审计（14 行指空、3 行 category 错配）、CI 硬门 1 复跑与 geiger JSON、`-m 1024` 对照、2214a47 基线复跑（56）、执行器二分日志。`r4_tally.sh` 为该轮汇总复算（10 项期望全 ok） | findings/20261201-round4-develop-verification.md 各节与 §7 CAL-09～CAL-13；N-12～N-24 |
| `r5_*`（10 件） | **第五轮修复核实（develop @ a1efb21）**：`r5_normal.out`／`r5_inject.out`＝G5／G5b 实跑 stdout（TEST PASS switches=12；注入 PASS＋QEMU rc=4 断言）；`r5_geiger_guest.json`＝硬门 1 正向 JSON（两向，坏样本见 `r5_geiger_guest_bad` 不入库）；`r5_m2*`／`r5_m5*`／`r5_m6_exit0.out`＝rc 断言、白名单／Safety／category／集合差、退出码三组反向注入输出；`r5_deny_licenses_offline.log`＝G9a licenses 离线绿；`r5_tally.sh`＝该轮汇总复算（12 项期望全 ok，含 §2.1 三列口径修正） | findings/20261202-round5-develop-verification.md §2／§5／§7 CAL-14～CAL-16；N-12～N-28 |
| `r6_*`（6 件） | **第六轮修复核实（develop @ 6bc9193）**：`r6_mut_ac.out`／`r6_mut_b.out`＝M-a／M-c 与 M-b 反向注入计数（46/28/18、`--list` 18、46/27/19，恢复 47/28/19；变异均在隔离副本）；`r6_inject.out`＝`make test-inject` 全输出（using gdb-multiarch／guest fault ec=0x24／TEST FAIL switches=5／PASS）；`r6_geiger_ascii_json.out`＝guest-stub ASCII rc=1 与 JSON `forbids_unsafe` 判绿对照；`r6_deny_licenses_offline.log`＝G9a licenses 离线绿；`r6_tally.sh`＝该轮汇总复算（17 项 期望全 ok） | findings/20261203-round6-develop-verification.md §2／§2.1／§3／§5 ／§7 CAL-17；N-29／N-30 |
| `r7_*`（2 件） | **第七轮修复核实（develop @ 0628e91）**：`r7_mut_doc.out`＝M-p／M-q／M-r 文案项反向注入（§6.3 首句、§6.2 trap 行、`boot.rs` lower 段各改回旧句 ⇒ 断言红，恢复 ⇒ 绿；含 lower 段终态原文）；`r7_tally.sh`＝该轮汇总复算（15 项期望全 ok） | findings/20261203-round7-develop-verification.md §2／§3／§7 CAL-18；N-29／N-30 关闭 |
| `r8_*`（5 件） | **第八轮 release 合并后核实（main @ e11b08b，tag v0.2.0）**：`r8_merge_check.out`＝18 条只读命令原文＋输出（分支／祖先／树等价／净改动面／版本串／E1／CI 断言计数／措辞抽查）；`r8_inject_1.log`～`r8_inject_3.log`＝`make test-inject` 三连跑（每次 guest fault＋TEST FAIL switches=3＋PASS）；`r8_tally.sh`＝该轮汇总复算（20 项期望全 ok） | findings/20261203-round8-main-release-verification.md §2／§3／§5／§7 CAL-19 |
| `r10_*`（21 件） | **第十轮 Phase 1.5 功能核实（develop @ 1cafb61）**：`r10_g13-summary.txt`／`r10_g13-{17,18}.log`／`r10_g13_replay.sh`＝G13 两个 CI 步骤逐行复跑（19 条，16 PASS／3 超时）；`r10_tcp-chardev-race.log`／`r10_ss-4444.txt`／`r10_full-hv-uart.log`／`r10_rerun-failures.log`／`r10_gdb-indept.txt`＝N-31 根因探针；`r10_diag-full-late.log`／`r10_diag-console-late.log`＝迟到 0.6 s 连接 3/3 PASS 两向对照；`r10_reverse-service.log`／`r10_reverse-hv-uart.log`／`r10_reverse-vm-uart.log`／`r10_reverse_service_shim_owner.py`＝N-32 反向注入；`r10_inject-staging-meta.log`＝N-33；`r10_static-evidence.log`／`r10_m8-config-map.txt`＝N-34／O-1／O-4；`r10_build-cwd-probe.log`＝N-35；`r10_cal21-bash-e-proof.log`＝CAL-21；`r10_tally.sh`＝汇总复算（25 项期望全 ok） | findings/20270101-round10-phase1-5-verification.md §1～§8；N-31～N-35；CAL-21 |
| `r11_*`（8 件） | **第十一轮 Phase 1（M1–M5）首次功能核实（develop @ 1cafb61）**：`r11_config-fp-matrix.py`／`.log`＝12 份配置 × `fp::enabled` × 多 vCPU TDM 交集（原快照 @1cafb61 冲突 3：full／smmu-pcie／smmu-audit-reject；2027-01-02 第十一轮 N-36 回写后脚本改为解析 `fp.rs` 实际 `enabled()` 判据，修后复算冲突 0，`.log` 保持原快照历史记录）；`r11_static-evidence.sh`／`.log`＝A–G 段静态证据（FP 门控与注释、FP 测试关键词 0 命中、AOU-029 原文与 test-m5 不存在、ID 寄存器与 `emulate_id_read` 位段、ICH_HCR/VMCR/维护处理、image header 偏移、注释漂移与死代码、验收映射）；`r11_stale-doc-refs.sh`／`.log`＝现行入口与 archive 旧 token 命中（7 文件 37 行；refactor 历史包 3 文件 58 行）；`r11_scenarios.log`＝19 场景复跑（19/19 RC=0 PASS，QEMU 11.1.3）；`r11_tally.sh`＝汇总复算（30 项期望全 ok） | findings/20270102-round11-phase1-m1-m5-verification.md §1～§8；N-36～N-42；CAL-22 |
| `r3_unsafe_density.py` | 答疑期新增的源码级落点／密度探针 v2（两个模式：`--density` 给函数口径密度，`--sites` 给逐处落点 TSV）。第一版漏了 4 个 `pub unsafe extern "C" fn`，已在 v2 修正并做反向注入自检（56→57→58→56） | findings §9.4；handoff §4.1 第 1 步；log §3 取证更正 15 |
| `r3_unsafe_geiger_gap.md` | **F4 定案的取证主件**：geiger JSON 分桶读法、geiger 对 `guest-stub` 的真实漏检、探针 v1 自查出的漏检、三口径对照表、**56 行落点清单种子**（含 `UNATTRIBUTED` 2 行）、宏展开面 44、业界先例 5 条 | findings §9.1／§9.2／§9.3；handoff §4.1；log §3 取证更正 15／16／17 |
| `geiger-aarch/*.md`、`geiger-aarch/*.err` | `cargo geiger` 在 `CARGO_BUILD_TARGET=aarch64-unknown-none` 下的真实报告 | **U-1** 闭合、F2／F4 |
| `geiger.out` | **host 对照组**：不带 target 时的假绿输出（`0/15`、`0/290`） | F2 的陷阱证据，别单独看它 |
| `deny.out`、`reuse-lint.out`、`lock-before.txt` | `cargo deny check`（rc=4）、`reuse lint`（rc=1）原始输出与 `Cargo.lock` 校验值 | **U-2** 闭合、F1／F3 |
| `ap.py`、`fix1.py` | 主会话当时的提取／核对脚本（可复算，不作为交付物） | 过程件 |

## 使用提示（务必读）

1. **本仓库不含第三方逐字文本**：`evidence/` 里的 10 个 Arm DDI 0487 逐字提取件已移除并改为 `ARM-SPEC-POINTERS.md`（表号＋页码＋我们的自述结论）。移除依据是该 PDF 第 ii 页的「Non-Confidential Proprietary Notice」——「公开可得」只表示不受 NDA 约束，不授予再分发权；而本仓库若要按 Apache-2.0 发布，入库即等于替 Arm 授予它从未给出的复制权，与 ADR-011 已定 P0 的 CC BY-NC-SA 整理版入库同类。`../.gitignore` 已加排除规则，防止后续轮次不小心再加回来。**若确实需要原始提取件**（例如逐字段复核），按 POINTERS 的页码本地重提取即可，或从分析工作区 `.firecrawl/rc/` 单独取，不走 git。另注：`murus.dis.txt`／`murus.text.asm` 是构建产物派生文本，可随 `run-gates.sh` 重跑再生，属可选瘦身项。
2. **同会话采集**：这些产物与分析它们结论的文档出自同一会话，不构成独立验证。`MANIFEST.sha256` 只保证传输不被篡改。
3. **命名不变**：副本保持原文件名，是为了让 `log.md`／`findings/` 里的引用能按上表直接换算，不要重命名。
