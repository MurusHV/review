# F4 取证：unsafe 计数源的可信度对比（2026-11-30 下午，答疑期新增）

本件服务于一个具体问题：**「unsafe 密度」要进门禁，数从哪里来。**
结论先行：**geiger 的数与源码级探针的数不可互换**，二者各有一处实测盲区；
F4 因此不采用任何数值阈值，改为「落点清单集合相等制」，计数源取源码级探针
（[r3_unsafe_density.py](r3_unsafe_density.py)），geiger 降级为交叉核对。
方案正文见 [../handoff-20261130-round3.md](../handoff-20261130-round3.md) §4.1。

被审对象：`murus/` @ `2214a47`（develop，只读）。所有命令均在 `review/` 根目录执行，
输出中的路径已改为仓库相对路径（原命令回显含绝对路径，为控制泄露计数不复用原文）。

---

## 1. cargo-geiger 的实测输出（`--output-format Json`）

命令：`cd murus/crates/hv-core && cargo geiger --target aarch64-unknown-none --output-format Json`

```json
{"packages":[{"package":{"id":{"name":"murus-hv-core","version":"0.1.0"}},
  "unsafety":{
    "used":   {"functions":{"safe":0,"unsafe_":0},  "exprs":{"safe":204,"unsafe_":0},
               "item_impls":{"safe":8,"unsafe_":0},  "item_traits":{"safe":1,"unsafe_":0},
               "methods":{"safe":20,"unsafe_":0}},
    "unused": {"functions":{"safe":3,"unsafe_":17}, "exprs":{"safe":74,"unsafe_":342},
               "item_impls":{"safe":0,"unsafe_":0},  "item_traits":{"safe":0,"unsafe_":0},
               "methods":{"safe":0,"unsafe_":0}},
    "forbids_unsafe": false}}]}
```

三条读法上的坑（本轮此前未记录）：

1. **`Functions` 与 `Methods` 是两个桶**：ASCII 表第一列只是 free function，`impl` 内的
   关联函数走 `Methods` 列。把第一列当「函数数」会漏。
2. **`used` / `unused` 分桶随构建图变化**：hv-core 作为根 crate 直接跑时，17 个 unsafe
   函数全落在 `unused`（因为没有被二进制链接）；作为 `platform` 的依赖跑时同一批数落到
   合计行。也就是说 **x 值取决于你怎么调用它**，不能当基线。
3. **`exprs` 是展开后的 MIR 级表达式数**（342），与源码书写点数（本件 §3 的 56）差一个
   数量级——差额主要是 `mrs!`／`msr!` 宏展开（见 §4）。

第三轮门禁当时取的是 ASCII 表的 `x/y`（`17/17`、`342/342`），见
`gates/20261130-2214a47.log` G8 段；该取法在「圈禁是否生效」这个问题上够用，
在「密度分母」上不够用。

## 2. geiger 的一处真实漏检（guest-stub）

ASCII 表（同次运行）：

```
17/17      342/342      0/0    0/0     0/0      ☢️  murus-hv-core 0.1.0
8/8        136/136      0/0    0/0     0/0      ☢️  murus-platform-qemu-virt 0.1.0
0/0        0/0          0/0    0/0     0/0      ❓  murus-guest-stub 0.1.0
```

而 `crates/guest-stub/src/main.rs` 第 53-63 行确有 Rust 的 unsafe 使用点：

```rust
#[panic_handler]
fn panic(_info: &PanicInfo) -> ! {
    loop {
        // SAFETY: `wfi` is always safe to execute at EL1; ...
        unsafe {
            core::arch::asm!("wfi", options(nomem, nostack, preserves_flags));
        }
    }
}
```

即：`❓`（"No `unsafe` usage found, missing `#![forbid(unsafe_code)]`"）**在这里是假的**。
机制我没有逐层核到底（怀疑 `#[panic_handler]` 函数不在 geiger 的可达性图里），
但结论够稳：**geiger 的函数桶不能单独当清单真值**。
该文件第 18-21 行的模块 doc-comment 还主动解释了「0 unsafe functions 不代表没有 unsafe」，
说明这个现象在项目里已被察觉，只是没上升到门禁层。

## 3. 探针 v1 的漏检（我自己的错，登记为取证更正）

`r3_unsafe_density.py` 的 v1 用 `(?:(pub|unsafe|async|const)\s+)*fn` 形态匹配签名，
**不容 `extern "C"`**，因此整体漏掉 4 个函数：

| 落点 | 函数 | 为什么关键 |
| --- | --- | --- |
| `crates/hv-core/src/boot.rs:189` | `pub unsafe extern "C" fn hv_sync_handler` | 同步异常处理入口（N-6 的主战场） |
| `crates/hv-core/src/boot.rs:260` | `pub unsafe extern "C" fn hv_irq_handler` | EL2 定时器中断入口（N-7 相关） |
| `crates/hv-core/src/boot.rs:282` | `pub unsafe extern "C" fn el2_unexpected_handler` | 意外异常遏制 |
| `crates/hv-core/src/boot.rs:292` | `pub unsafe extern "C" fn lower_unexpected_handler` | guest 非法访问终止（A3 路径） |

后果：v1 报「`unsafe fn` 声明 18 个」，实为 **22 个**；且漏掉的正好是 F4 最需要登记论证义务的
四个致命路径入口。同时它也解释了 §4 表里「geiger 17 vs 探针 13」的差值 4——
**那一项上错的是我的探针，不是 geiger**。v2 修正正则后 hv-core 报 18 个含 unsafe 的函数／方法。

另修正一处：v1 只记每个函数体内**第一个** `unsafe {`，粒度不足（`run()` 有 5 个块只记 1 个）。

### 3.1 v2 的反向注入自检（14:43 实测，通过）

一个未经验证的计数源不能当门禁。本节对**探针本身**做与 handoff §4.1 第 1 步同形的反向注入：
在 `crates/` 的一次性副本（`.firecrawl/rc/inj/`，非 `murus/`）上插入→删除，要求行数必涨必回落。
两类注入故意选 v1 的两个真实盲区：

| 步骤 | 注入内容 | 预期 | 实测 | 归属是否正确 |
| --- | --- | --- | --- | --- |
| 基线 | — | 56 | **56** | — |
| A | `fn r3_inject_block() { unsafe { core::arch::asm!("nop") } }`（追加到一个原本 0 落点的文件 `hv-core/src/lib.rs`） | 57 | **57** | `hv-core / lib.rs / r3_inject_block / unsafe-block` ✔ |
| B | `pub unsafe extern "C" fn r3_inject_extern() -> ! { loop {} }`（**即 §3 里 v1 漏掉的那一形态**） | 58 | **58** | `hv-core / lib.rs / r3_inject_extern / unsafe-decl` ✔ |
| 删回 | 恢复原文件 | 56 | **56**（`--density` 分母同步 98→99→100→98） | ✔ |

`diff -r .firecrawl/rc/inj/crates murus/crates` 无输出（逐字节一致），`murus/` 本身 `git status --porcelain` 为 0 行。
自检脚本：`.firecrawl/rc/inj_probe.py`（在工作区外，不入本包；结论与数据以上表形式归档）。

判定：**v2 可作 CI 集合相等断言的唯一真值源**，geiger 降为交叉核对（§4）。两个限定仍然成立：
① 探针是正则级而非 AST 级，对跨行宏体内的 `unsafe` 等奇异形态无覆盖声明，因此清单必须包含
`UNATTRIBUTED` 行而不能丢弃它们（§5）；② 自检只证明「新增可检出」，不证明「全部可检出」，
所以第 3 步的集合相等必须同时跑两个方向（加不改→红、删不改→红）而不能只跑单向。

## 4. 三口径对照（同一份代码，14:29–14:38 实测，区间由文件 mtime 界定）

| 计数源 | hv-core | platform-qemu-virt | guest-stub | 备注 |
| --- | --- | --- | --- | --- |
| geiger `Functions` 列（x/y） | 17/17 | 8/8 | **0/0 ❓** | 不含 `Methods` 列；随构建图变 |
| 探针 v1（函数体内出现 unsafe） | 13 | 13 | 1 | 漏 4 个 `extern "C"`，见 §3 |
| 探针 v2（同口径，修正签名正则） | 18 | 15 | 1 | 含方法与宏定义处的归属 |
| 裸 grep `unsafe fn`（相邻形态） | 12 | 6 | 0 | 同样漏 `unsafe extern "C" fn` |

**密度（探针 v2 口径，分母＝函数＋方法定义数）**：

```
guest-stub             函数/方法   1  含 unsafe   1  密度 100.0%
hv-core                函数/方法  73  含 unsafe  18  密度  24.7%
platform-qemu-virt     函数/方法  24  含 unsafe  15  密度  62.5%
合计                     函数/方法  98  含 unsafe  34  密度  34.7%
```

两个必须标注的细节：① 分母里含 `extern "C" {}` 块内的**无体声明**（如
`arch/context.rs:125 pub fn restore_and_eret`），它们由汇编实现，是真实存在的边界，
但不是 Rust 可检查的函数体；② guest-stub 的 100% 无意义（1 个函数）。
**这正是「密度」不适合作红门的原因之一：分母的组成里有好几类是口径选择而非事实。**

## 5. 落点清单（探针 v2 `--sites`，56 行，作为开发机侧 `tools/unsafe-inventory.tsv` 的种子）

命令：`python3 evidence/r3_unsafe_density.py ../murus --sites`

`kind` 分布：`unsafe-block` 34 ＋ `unsafe-decl` 22 ＝ **56**；另有属性行 4 处提及 `unsafe`
（`deny(unsafe_op_in_unsafe_fn)` 等策略声明，不计入落点）；`unsafe impl` **0** 处。
`UNATTRIBUTED` **2** 处＝`arch/sysregs.rs:17`／`:35`，即 `mrs!`／`msr!` 宏模板内的
`unsafe {}`——它们必须进清单，但展开面另算（见 §6）。

```tsv
guest-stub	crates/guest-stub/src/main.rs	panic	unsafe-block	59
hv-core	crates/hv-core/src/arch/boot.rs	kernel_main	unsafe-block	65
hv-core	crates/hv-core/src/arch/context.rs	save_sysregs	unsafe-decl	24
hv-core	crates/hv-core/src/arch/context.rs	restore_sysregs	unsafe-decl	60
hv-core	crates/hv-core/src/arch/sysregs.rs	UNATTRIBUTED	unsafe-block	17
hv-core	crates/hv-core/src/arch/sysregs.rs	UNATTRIBUTED	unsafe-block	35
hv-core	crates/hv-core/src/arch/sysregs.rs	configure_el2	unsafe-decl	120
hv-core	crates/hv-core/src/arch/sysregs.rs	configure_el2	unsafe-block	121
hv-core	crates/hv-core/src/arch/sysregs.rs	set_vttbr	unsafe-decl	147
hv-core	crates/hv-core/src/arch/sysregs.rs	set_vttbr	unsafe-block	153
hv-core	crates/hv-core/src/arch/sysregs.rs	read_esr	unsafe-decl	169
hv-core	crates/hv-core/src/arch/sysregs.rs	read_elr_el2	unsafe-decl	177
hv-core	crates/hv-core/src/arch/sysregs.rs	read_far_el2	unsafe-decl	185
hv-core	crates/hv-core/src/arch/sysregs.rs	read_hpfar_el2	unsafe-decl	194
hv-core	crates/hv-core/src/arch/vectors.rs	install	unsafe-decl	122
hv-core	crates/hv-core/src/arch/vectors.rs	install	unsafe-block	123
hv-core	crates/hv-core/src/boot.rs	hv	unsafe-decl	58
hv-core	crates/hv-core/src/boot.rs	hv	unsafe-block	61
hv-core	crates/hv-core/src/boot.rs	run	unsafe-decl	75
hv-core	crates/hv-core/src/boot.rs	run	unsafe-block	80
hv-core	crates/hv-core/src/boot.rs	run	unsafe-block	106
hv-core	crates/hv-core/src/boot.rs	run	unsafe-block	117
hv-core	crates/hv-core/src/boot.rs	run	unsafe-block	144
hv-core	crates/hv-core/src/boot.rs	run	unsafe-block	165
hv-core	crates/hv-core/src/boot.rs	hv_sync_handler	unsafe-decl	189
hv-core	crates/hv-core/src/boot.rs	hv_sync_handler	unsafe-block	190
hv-core	crates/hv-core/src/boot.rs	hv_irq_handler	unsafe-decl	260
hv-core	crates/hv-core/src/boot.rs	hv_irq_handler	unsafe-block	261
hv-core	crates/hv-core/src/boot.rs	el2_unexpected_handler	unsafe-decl	282
hv-core	crates/hv-core/src/boot.rs	lower_unexpected_handler	unsafe-decl	292
hv-core	crates/hv-core/src/boot.rs	lower_unexpected_handler	unsafe-block	293
hv-core	crates/hv-core/src/boot.rs	halt	unsafe-block	308
hv-core	crates/hv-core/src/boot.rs	switch_next	unsafe-decl	322
hv-core	crates/hv-core/src/boot.rs	switch_next	unsafe-block	323
platform-qemu-virt	crates/platform-qemu-virt/src/gic.rs	init	unsafe-decl	37
platform-qemu-virt	crates/platform-qemu-virt/src/gic.rs	init	unsafe-block	39
platform-qemu-virt	crates/platform-qemu-virt/src/gic.rs	ack	unsafe-decl	86
platform-qemu-virt	crates/platform-qemu-virt/src/gic.rs	ack	unsafe-block	88
platform-qemu-virt	crates/platform-qemu-virt/src/gic.rs	eoi	unsafe-decl	98
platform-qemu-virt	crates/platform-qemu-virt/src/gic.rs	eoi	unsafe-block	99
platform-qemu-virt	crates/platform-qemu-virt/src/gic.rs	read_mmio32	unsafe-block	107
platform-qemu-virt	crates/platform-qemu-virt/src/gic.rs	write_mmio32	unsafe-block	113
platform-qemu-virt	crates/platform-qemu-virt/src/lib.rs	init_interrupts	unsafe-block	71
platform-qemu-virt	crates/platform-qemu-virt/src/lib.rs	on_el2_timer_irq	unsafe-block	81
platform-qemu-virt	crates/platform-qemu-virt/src/lib.rs	semihosting_exit	unsafe-block	126
platform-qemu-virt	crates/platform-qemu-virt/src/main.rs	murus_early_abort	unsafe-block	43
platform-qemu-virt	crates/platform-qemu-virt/src/main.rs	murus_platform_run	unsafe-block	54
platform-qemu-virt	crates/platform-qemu-virt/src/main.rs	murus_platform_run	unsafe-block	57
platform-qemu-virt	crates/platform-qemu-virt/src/timer.rs	init	unsafe-decl	16
platform-qemu-virt	crates/platform-qemu-virt/src/timer.rs	init	unsafe-block	17
platform-qemu-virt	crates/platform-qemu-virt/src/timer.rs	reload	unsafe-decl	33
platform-qemu-virt	crates/platform-qemu-virt/src/timer.rs	reload	unsafe-block	36
platform-qemu-virt	crates/platform-qemu-virt/src/timer.rs	cntfrq	unsafe-block	46
platform-qemu-virt	crates/platform-qemu-virt/src/uart.rs	init	unsafe-decl	24
platform-qemu-virt	crates/platform-qemu-virt/src/uart.rs	init	unsafe-block	25
platform-qemu-virt	crates/platform-qemu-virt/src/uart.rs	putc	unsafe-block	37
```

## 6. 宏展开面（落点数会低估的真实范围）

命令：`grep -rn "\bmrs!(\|\bmsr!(" murus/crates/*/src --include="*.rs"`（去注释）

| 宏 | 调用点 | 分布 |
| --- | --- | --- |
| `mrs!` | 24 | `arch/context.rs` 与 `arch/sysregs.rs` |
| `msr!` | 20 | 同上（合计 44：context.rs 40／sysregs.rs 4） |

宏定义处只有 2 行，展开后是 **44 个裸 asm 使用点**——这也解释了 geiger 的 342 个
unsafe 表达式。所以清单里 `UNATTRIBUTED` 那 2 行必须带一列「展开面」，否则
56 这个数字会让评估者以为论证量只有实际的一半不到。

## 7. 业界先例（为何最终不采用数值阈值）

1. **cargo-geiger 作者本人的定位声明**：<https://github.com/geiger-rs/cargo-geiger> 的
   `Intended Use`：`This tool is not meant to advise directly whether the code ultimately is
   truly insecure or not.`／`The purpose of cargo-geiger is to provide statistical input to
   auditing`。并附《The Stigma around Unsafe》提醒报表误读。名字的隐喻写在末尾：
   unsafe 如电离辐射，「unavoidable in some situations and should be safely contained」。
2. **生态里真正流行的门槛是布尔式**：`rust-secure-code/safety-dance` 的标准流程第 5 步是
   「彻底清掉 unsafe 之后加 `#![forbid(unsafe_code)]` 并挂 badge」。即**要么 0，要么在许可清单里**。
3. **学术侧只有分布数据、没有安全关键阈值**：Evans 等《Is Rust Used Safely by Software
   Developers?》<https://www.cs.virginia.edu/~bjc8c/papers/evans20rust.pdf> §5.3.1：
   29% 的 crate 含 unsafe（最热门下载 crate 为 52.5%）；>90% 的 crate 的 `unsafe` 块少于 10 个；
   90% 的 crate 声明的 `unsafe fn` 少于 2 个；且**在至少有 1 个 `unsafe fn` 的 crate 中，
   69%（全量）／53%（热门）的所有 `unsafe fn` 函数体其实是纯安全 Rust**——
   直接否证「数 `unsafe fn` 声明个数」这个指标本身。
   另《Is unsafe an Achilles' Heel?》<https://arxiv.org/abs/2308.04785> 审 Rust std 的
   416 个 pub unsafe API，做的是**安全契约要素**的分类（19 条 safety properties），同样不给比例阈值。
4. **棘轮（ratchet）先例**（本件最终未采用，但记录以免重复调研）：Notion 公开的 ratcheting
   系统 <https://www.notion.com/blog/how-we-evolved-our-code-notions-ratcheting-system-using-custom-eslint-rules>
   ——用 TSV 存「每文件 × 每规则」计数当基线，修一处自动降基线、新增一处 CI 拦合并；
   选 TSV 而非 JSON 的理由是多人改动时的合并冲突。
5. **标准侧的事实纠正**：ISO/PAS 8926:2024 的标题是 *Road vehicles — Functional safety —
   Use of pre-existing software architectural elements*（SEooC），**与 Rust 语言子集无关**；
   主会话此前把它记成「Robust Rust subset」是错的（登记见 `../log.md` §3 取证更正 16）。
   公开标准中目前查不到任何 unsafe 占比阈值。

## 8. 与既有结论的关系

本件**不改变**第三轮任何判定：F4 在 `findings` §7 仍记为「无法判定／需人工定义」的口径问题，
N-6／N-7／C2 三条 P1 的判定与本件无关。本件新增的是：
(a) 对 geiger 计数能力的一条具体漏检证据（§2）与一条被误解的差值（§3）；
(b) F4 的可执行替代方案（handoff §4.1）；
(c) 我自查出的 v1 探针漏检（log §3 取证更正 15），以及 v2 的反向注入自检（§3.1，通过）。
