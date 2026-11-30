# `ARM-SPEC-POINTERS.md` — DDI 0487 条文引用点清单（不含 Arm 原文）

> **本文件取代 10 个条文提取件入库**。原因：Arm DDI 0487 第 ii 页的「Non-Confidential **Proprietary** Notice」写明
> “No part of this document may be reproduced in any form by any means without the express prior written permission of Arm Limited”，
> 每页页脚亦为 “Copyright © 2013-2025 Arm Limited or its affiliates. All rights reserved. / Non-Confidential”。
> 「Non-Confidential」只表示该文件不受 NDA 约束、人人可下载，**不授予再分发权**；把它逐字放进一个 Apache-2.0 仓库，等于替 Arm 向下游授予了 Arm 从未给出的权利（与本项目 ADR-011 已定 P0 的 CC BY-NC-SA 整理版入库属同一类）。
>
> 下表左侧是**规范事实**（位段编号、编码含义）——事实与数值不受版权保护，可自由复述；右侧给出定位方式，任何持该 PDF 的人可自行核对。

## 版本与定位方法

- 文档：**Arm® Architecture Reference Manual Armv9, for A-profile architecture**，文档编号 **ARM DDI 0487**，版次标注 `M.a.a`（含 Armv9.6 EAC 内容），非保密版。
- 本机核对用的文件：`DDI0487_M_a_a_a-profile_architecture_reference_manual.pdf`，共 **16825** 页（该 PDF 不入任何仓库，体积 162 MB）。
- **定位一律用「章节号 ＋ 表号」，其次用页码**：Arm 的内部页码标签（如 `D8-7634`）与 PDF 阅读器页码相差 1 页，且不同版次的页码会漂移；表号在同一版次内是稳定的。
- 复现提取（如需自行核对，本地执行，不要把输出入库）：
  ```sh
  pdftotext -f 7634 -l 7634 DDI0487_M_a_a_a-profile_architecture_reference_manual.pdf /tmp/p7634.txt
  ```

## 引用点清单

| 编号 | 条文位置（章节号／表号／页码） | 本次 review 得出的结论（本工作区自述，非 Arm 原文） | 引用它的报告行 |
| --- | --- | --- | --- |
| S-1 | **D24.2.224 VTCR_EL2**（内部页码 D24-9984 起，PDF 约 p9983–9995） | 字段偏移为 `T0SZ[5:0]`、`SL0[7:6]`、`IRGN0[9:8]`、`ORGN0[11:10]`、`SH0[13:12]`、`TG0[15:14]`、`PS[18:16]`、`VS[19]`、`DS[32]`。据此 `crates/hv-core/src/arch/sysregs.rs:59-79` 的常量 `0x3560` 解码为 `T0SZ=32, IRGN0=0b01, ORGN0=0b01, SH0=0b01, TG0=0b11, SL0=0b00, PS=0b000`——整体相对 TCR_EL1 布局错开一档，且 `SL0=0b00` 与三处文档声明不符 | 并发层 RC-01；`log.md` §3 的 03:52 取证更正行；`rules.md` §4 R-001 |
| S-2 | **Table D8-53「Stage 2 translation table descriptor format」**（D8.3 Translation table descriptor formats，PDF 约 p7634） | stage-2 描述符 **`bit[54] = XN`**、**`bit[53] = RES0`**、`bit[55]` 为 NS/Realm 相关位（仅 Realm state 条件下有意义）。故 `stage2.rs:174-177` 的 `desc |= 1 << 53` 写法是把 XN 落进了保留位，**不产生禁止执行效果** | **H-1（P0）**；并发层 RC-05、RC-28；交付清单 §1.1／D3 |
| S-3 | **Table D8-96「Stage 2 MemAttr[3:0] encoding」**（D8.4 Memory access control，PDF 约 p7687） | `VTCR_EL2.DS=0` 时 MemAttr[3:0] 是**直接编码**而非 MAIR 索引，取值 `0000` = **Device-nGnRnE**。故 `boot.rs:72,79 memattr: 0` 使全部 RAM 以 device 语义映射，`stage2.rs:163` 注释「4-bit MAIR 索引」失实，`MAIR_EL2.attr0 = 0xFF` 为死配置 | **H-1（P0）** 的 A2 半；一致性层与需求层相关行 |
| S-4 | **Table D8-76 / D8-77 / D8-78**（D8.4，PDF 约 p7656） | stage-2 的 `S2AP[1:0]` 位于描述符 **bit[7:6]**，`S2AP[0]` 控读、`S2AP[1]` 控写：`0b11` 可读可写、`0b01` 只读。据此核对 `stage2.rs:165-167`（拆成两条语句分别把 `& 0b01`、`& 0b10` 移到 [6]／[7]）与 `partition.rs:15-18` 的注释、单测 `stage2.rs:276` 的 `S2AP = 01 = read-only` 断言均与之一致（**本项未发现问题**，属反向验证；注意 stage-2 的 S2AP 编码不同于 stage-1 的 AP） | 并发层 RC-05；`gates/20261128-758a311.log` 行 37 |
| S-5 | **D8.17「Break-before-make」**（PDF 约 p7747–7748、p13539–13540，含规则 ID **RDDMVT**） | 把「本会产生 fault 的表项」改为「不产生 fault 的表项」时无需 TLBI，但必须补一次 **context synchronization event**；反向（不产生 fault → 产生 fault）必须走 break-before-make 序列。据此判定 stage-2 重建路径缺 `DSB ISH` ＋ `TLBI VALE2` ＋ `ISB` 的组合 | 并发层 HA-10、RC-03；交付清单 §1.2 的 B 组动作 |
| S-6 | **D1.4 Exceptions**（PDF 约 p7092） | 异常进入 ELx 时硬件把返回地址写入 `ELR_ELx`、PSTATE 写入 `SPSR_ELx`；`ERET` 从这两个寄存器取值。据此核对 `vectors.rs` 的保存／恢复顺序与 `vm.rs` 入口上下文（`x0`/`PC`/`SPSR_EL2` 的 `M` 域 = EL1h） | 并发层 RC-14；附录 E-3 |
| S-7 | **D1.4／Exclusives 相关段**（PDF 约 p7098） | 异常返回后 local 与 global Exclusives monitor 的清除条件；用于判定 VM 切换是否需要显式清 monitor（结论：Phase 0 单核、guest 不用 exclusive，属 Phase 1 SMP 才暴露的假设） | 并发层附录 E-3；每核假设清单 |
| S-8 | **内存访问序表 ＋ D4.2 Programmers' model**（PDF 约 p7130、p7244–7245） | 用于核对 Device 类型与 barrier 的强弱关系（`nGnRnE` 不可重排、`DMB`/`DSB` 的作用域），支撑「SMMU／MMIO 写入序」类结论 | 并发层 RC-22；`log.md` §3 相关行 |
| S-9 | **D24.10 Generic Timer：`CNTHP_CTL_EL2`／`CNTHP_CVAL_EL2`／`CNTHPS_*`**（PDF 约 p7823、p7832–p7833） | EL2 物理定时器的 ENABLE／IMASK／STATUS 与 CVAL 比较语义；据此判定「首个 1 ms 量子被 ERET 之前的 EL2 串口打印吃掉」以及 `timer.rs` 重装路径 | 交付清单 §1.3 的 C1；并发层 RC-11、RC-20 |
| S-10 | **D24.10.27 `CNTV_TVAL_EL0`**（含 `CNTVCT_EL0`，PDF 约 p11169） | `TVAL` 是「写入即设定剩余值」的读回型寄存器（`COUNT - CNTVCT`），与 `CVAL` 的绝对值语义不同；用于核对超时分派的到期计算 | 并发层 RC-20；附录 E-3 |
| S-11 | **D24.2.224 VTCR_EL2 的 `DS, bit [32]`**（PDF p9988 起，取值表跨到 p9989；内部页码 D24-9988／D24-9989） | 该位的前提是 **FEAT_LPA2**（未实现时为 Reserved, RES0）。文档列出的影响只有三项：能否描述 52-bit 输出地址、`T0SZ` 的最小值、Block／Page 描述符 **shareability** 的编码位置与方式；`DS=0`／`DS=1` 的取值表里逐条对比的是 bits[49:48]、bits[9:8]、T0SZ 下限与 TLBI range 格式，**没有任何一条把 MemAttr[3:0] 改成 MAIR 索引**。据此判定第二轮 develop 上新增的 `VTCR_EL2_DS = 1 << 32`（`crates/hv-core/src/arch/sysregs.rs:84-98`）前提是错的，且 Cortex-A72 不实现 FEAT_LPA2（首轮取证 `id2.gdb.out`：`ID_AA64MMFR1_EL1 = 0x0`）⇒ 写入被忽略 | 第二轮 [../findings/20261128-round2-develop-verification.md](../findings/20261128-round2-develop-verification.md) §3.1 与 §4 N-1 |
| S-12 | **D24.2 `MAIR_EL2, Memory Attribute Indirection Register (EL2)`**（PDF p9336 ＝ 内部页码 D24-9336） | Purpose 段把该寄存器限定为「Long-descriptor 翻译表条目里 AttrIndx 的内存属性编码，**用于 EL2 的 stage 1 翻译**」。本项目 `HCR_EL2.E2H = 0`（判据 `murus/doc/prompt-phase0.md:41` 明写 Type-1 典型），EL2 无 stage 1 翻译 regime ⇒ 新增的 `MAIR_EL2_INIT` 与 `msr mair_el2`（`sysregs.rs:101-108,132`）不参与 stage-2 属性解码，属死配置（首轮 U-4 的同类缺陷复现） | 同上报告 §3.1 第 3 点 |
| S-13 | **D24.2 `ESR_EL2, Exception Syndrome Register (EL2)` 的 `EC, bits [31:26]` 取值表**（PDF p13583） | 该页同时列出两条相邻编码：`0b100100`（＝0x24）对应 **Data Abort from a lower Exception level**，`0b100101`（＝0x25）对应 **Data Abort taken without a change in Exception level**。据此判定第三轮故障注入实测到的 `EC=0x24` 正是「来自低异常级（EL1 guest）的 Data Abort」，路由正确；同时**更正本工作区第二轮报告 §3.2 的「stage-2 translation fault（EC = 0x20/0x21）」**——0x20／0x21 是 Instruction Abort 的编码，data abort 应为 0x24／0x25 | 第三轮 [../findings/20261130-round3-develop-verification.md](../findings/20261130-round3-develop-verification.md) §3.1 与 §7 CAL-04 |
| S-14 | **Data Abort ISS 的 `DFSC, bits [5:0]` 故障类型表**（PDF p8561 首现，同族页 8637／8648／8710／8724／9389） | `0b000100`＝Translation fault, level 0；`0b000101`＝**Translation fault, level 1**；`0b000000`–`0b000011`＝Address size fault level 0–3。实测注入日志的 `ESR_EL2=0x93d48005` 其 ISS[5:0]=`0b000101` ⇒ stage-2 Level-1 表项缺失的转换故障（注入的 IPA `0x1000_0000` 落在任何分区之外），证明注入点确实触发了 A3 想捕获的那类 guest 故障，而不是别的异常 | 同上报告 §3.1、§5 注入实验 |

## 对「无提取件」的显式声明

**S-3（Table D8-96）没有对应的文本提取件**——主会话当时是直接在 PDF 上核对，未落盘提取文件。该结论的证据链因此只有两层：① 本表所述的表号／页码（任何人可复核）；② `log.md` §3 的 04:05 与 11:11 裁决行记录了核对过程。它不像 S-1／S-2 那样曾有过可查的提取件。**这条限制写在这里而不是略过，是因为 `evidence/README.md` 早前的版本把 D8-96 也算作提取件内容之一，属描述不准确，已更正。**

## 若开发机需要原始提取件

原始提取件仍留在分析工作区的 `.firecrawl/rc/`（10 个文件：`vtcr_el2_fields.txt`、`armarm_vtcr_pages.txt`、`p7634.txt`、`p7656.txt`、`bbm.txt`、`vec.txt`、`ctxlist.txt`、`ctxsync.txt`、`el2pt.txt`、`tval.txt`），**不入本仓库、不随 clone 交付**。需要时按上表页码本地重新提取，或从工作区单独取；跨公网/公开托管场景请勿分发，理由见本文件开头。
