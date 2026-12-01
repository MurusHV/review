# 第四轮施工顺序（`murus/` develop @ 6836414 修复核实后）

> 生成时间：2026-12-01 11:20（主会话，`date` 实测；同批登记于 [log.md](log.md) §3 与 §6）。
>
> 来源：[findings/20261201-round4-develop-verification.md](findings/20261201-round4-develop-verification.md) 的未闭合判定（§2 步 4／步 5、§2.1 F4 步 4）与 §4 新发现 N-12～N-24（P1 2、P2 11）。**未新增任何未经取证的判断**；每条给「落点＋依据指针＋闭合判据」。
>
> 判据写法沿用第三轮：一律**反向注入形式**——不写「存在一处检查」，而写「**把另一侧改掉时必有一处失败，且不改时全绿**」。本轮新增一条：涉及证据指针的门禁，判据必须是「**指针指空时必红**」，非空不算（findings §7 CAL-09）。
>
> 交付方式不变：本工作区对 `murus/` 全程只读（本轮实测 `git status --porcelain -uall` **0 行**），所有条目由开发机侧执行。

## 0. 横切要求（先于六步阅读，每一步都要满足）

本轮 13 条新发现中 11 条属前轮已出现的模式（血缘见 [open-items.md](open-items.md) §2）。逐条点修只覆盖被点名那处，同模式的第二、三份拷贝会留到下一轮——为打断这个循环，六步中每一步除各自的闭合判据外，还必须满足以下五条，且交付时附证据：

1. **按模式清扫**：动手前全仓 grep 该模式的全部实例（同一常量／同一原语／同一注释句式／同一门禁判据），逐个列「修／不修＋理由」。附命令与命中数，并写明作用域（CAL-05／CAL-08：不声明作用域，数字跨轮不可比）。
2. **门禁两向自证，且在干净环境实跑**：红向＝注入故障 ⇒ rc≠0 且错误指向该故障；绿向＝正常路径 ⇒ rc=0。CI 里那条命令**原文照抄**到本地跑一遍，不许改路径或参数——N-13 的教训是「本地手动跑过 geiger，CI 里那条命令却是坏的」。
3. **文档声称必须有对应断言**：AoU／ADR 每句「保证／强制／验证」要么指到可执行断言（测试名或 CI 步骤），要么改写为条件式；改文本时**整段复核**，不只改被点名那句（N-12 的教训：N-10 只改半句）。
4. **单源化查全部拷贝**：`-m`、断点地址、阈值、路径这类真值，全仓找全部拷贝点，收敛到一处或由一处生成；工具脚本与产品代码同等对待（N-18／N-22 的教训）。
5. **本轮改动本轮验证**：本轮碰过的每条门禁／脚本，收工前至少跑一遍「坏输入必红、好输入必绿」并留日志；开发机侧日志附 PR 或 CI artifact。

这五条不替代各步的「闭合判据」列，而是其前置条件；只有五条与判据同时满足，才在下一轮核实时判「已修」。

## 0.1 交付物配对

| 项 | 值 |
| --- | --- |
| 被审仓库 / commit | 工作区 `murus/`，**develop @ 6836414**（第三轮基线 2214a47，第二轮 1ce91da，首轮 758a311） |
| 判据基线 | `murus/doc/`（同 commit）。本轮被改动的判据行：`aou-assumptions.md:63`（AOU-005）、`architecture-decisions.md:64`（ADR-005 第 4 条）——两者仍各有一处与实现不符（N-12、N-21） |
| 工具版本 | rustc／cargo **1.99.1**、QEMU **10.2.2**（开发机 CI 为另一版本 ⇒ 集成数值不可两台互认）、cargo-geiger **0.14.0**、cargo-deny 0.22.2、REUSE 6.3.0、gdb-multiarch（注入用） |
| 第四轮门禁 | [gates/20261201-6836414.log](gates/20261201-6836414.log)：G1–G5、G5b×3、G7a／G7b、G9b 全 rc=0；G9a 因 advisory DB 网络握手失败判「无法判定」。**G5／G5b 的执行器缺陷已修正**（`</dev/null` ＋ 行首锚定 grep），见 findings §5.2 |
| 本轮取证 | `evidence/r4_*` 共 26 件（含 5 个可复跑脚本／awk）＋ `evidence/mimic-g5.log`／`mimic-g1g5.log`；汇总复算 `evidence/r4_tally.sh`（10 项期望全 ok，rc=0） |
| 人工裁决记录 | ① crate 白名单：**已批准入库**（2026-12-01 15:57 人工确认）——步 4④ 建 `ALLOWED_CRATES = {"hv-core","platform-qemu-virt"}` 校验，步 6③ 按「已落地」改写 ADR-005；② 步 5 的 `TEST FAIL` 退出路径改动：**按步 5② 执行**（不改则停止自增后故障路径到不了阈值，注入测试必超时）；③ geiger 版本：**按步 1③ 固定 0.14.0**。 |

## 1. 排序原则（为什么必须串行）

1. **先修「恒红的门」**：N-13 使 CI 的 F4 硬门 1 **从诞生起每次都是红的**。一个永远红的步骤会让团队把红当常态，进而掩盖真正的红——这比缺少门禁更危险。改动最小，收益最大，排第一。
2. **再把 N-6 的回归保护接进自动化**：N-23 让注入用例只存在于手工动作里；N-24 的错误注释使脚本放弃了 rc 断言。先修注释与断言（步 2 前半），再接进 `make`／CI（步 2 后半），否则接进去也判不了。
3. **然后让注入脚本自身可移植**：N-18／N-22 把 `-m 2048` 与断点地址写死，布局一改就静默打偏。前两步完成后，脚本会成为门禁的一部分，必须先让它的失败模式是「报错」而不是「静默通过」。
4. **再升级 F4 证据链**：清单制的论证基础是「每行 evidence 能解析到实际段落」。N-14（14 行指空）、N-15（category 错配）不修，「集合相等即合规」就只是形式。
5. **最后改运行时语义与文档**：N-17／N-19／N-20 会改变日志形态与退出路径，N-12／N-16／N-21 是文本对齐——都放在门禁稳定之后，避免对照失真。

## 2. 施工顺序

| 步 | 动作 | 落点 | 依据指针 | 闭合判据（反向注入形式） |
| --- | --- | --- | --- | --- |
| 1 | **修 F4 硬门 1**（N-13）：① `--manifest-path` 改绝对路径（`"$PWD/crates/guest-stub/Cargo.toml"` 或 `"$GITHUB_WORKSPACE/..."`）；② 判据不再依赖 JSON 空白——把 geiger JSON 落盘后用 python 递归取 `forbids_unsafe` 全为 `true`（不要写 `grep '"forbids_unsafe": true'`，实测 JSON 是紧凑无空格，该模式恒不命中）；③ 固定 geiger 版本（`--version 0.14.0`），避免上游改格式使门禁漂移 | `.github/workflows/ci.yml:151-156`（硬门 1）、`:137-138`（install 步骤） | findings §3.1、§4 N-13；`evidence/r4_ci_hardgate1.log`（两种失败原样复现）、`evidence/r4_geiger_guest.json`（值本身为 true） | **正向**：当前工作树跑该 step ⇒ 绿（修复前恒红，这是本轮判未修的唯一依据）。**反向**：临时删掉 `crates/guest-stub/src/main.rs` 的 `#![forbid(unsafe_code)]` ⇒ 该 step 必红；恢复 ⇒ 必绿。只满足正向不算闭合（门禁可能仍依赖某个偶然的空白形态） |
| 2 | **注入脚本补 rc 断言并接入门禁**（N-24＋N-23）：① 删除「QEMU itself always returns 0 for a semihosting exit」错误注释（M6 已证伪：`exit(4)` ⇒ `qemu_rc=4`）；② `wait "$QEMU_PID" \|\| true` 改为捕获 `QEMU_RC` 并断言 `= 4`（`set -e` 下用 `set +e`／`if ! wait; then`）；③ 新增 `make test-inject`（依赖 build，`--features test-run`）；④ CI 在 `make test-run` 之后加一步跑它，并安装 `gdb-multiarch` | `tools/inject-stage2-fault.sh:88-98`（注释与 `wait`）、`:99-116`（三条断言）；`Makefile:48`（`.PHONY`）、`:59-61`（test）、`:77-81`（test-run）；`.github/workflows/ci.yml:70-72`（test-run 步骤之后） | findings §3.5、§4 N-23／N-24；`evidence/r4_m6.log`（exit(4)⇒4、exit(0)⇒0）、`evidence/r4_m2.out`（改坏 bitmap 条件后脚本 rc=1） | **三向**：(a) 正常注入 ⇒ `make test-inject` rc=0 且日志含 `TEST FAIL (vm halted = 0x1`；(b) 删掉 `boot.rs:216` 的 `halted = true` ⇒ rc≠0（M2 同族）；(c) **把 `boot.rs:384` 的 `exit(4)` 改成 `exit(0)` ⇒ rc≠0**——这一条是新增判据，当前脚本会漏（它不读 rc）。三者同时成立才算闭合 |
| 3 | **注入脚本参数单源与断点符号化**（N-18＋N-22）：① `-m 2048` 改为与 `Makefile:35-38` 同一 sed 派生 `RAM_MIB`（建议抽成 `tools/ram_mib.sh` 由两处共同调用，空值报错）；② `hbreak *0x5000000c` 改为从 guest-stub ELF 取符号：`entry.s` 循环标签加 `.global guest_loop`，脚本用 `nm target/aarch64-unknown-none/release/guest-stub \| awk '$3=="guest_loop"{print "0x"$1}'` 取偏移，再叠加分区基址；取不到时**报错退出**，不得回落到硬编码 | `tools/inject-stage2-fault.sh:67`（断点）、`:76`（`-m`）；`crates/guest-stub/src/entry.s:24-28`（循环体，当前仅局部标签 `1:`）；`Makefile:35-44` | findings §3.5、§4 N-18／N-22 | **正向**：`make test-inject` 仍命中并 rc=0。**反向**：在 `entry.s` 循环体前插入一条 `nop` ⇒ 脚本仍命中（符号寻址）；若仍用硬编码则必须**报错**「断点位置不是 ldr」而不是静默打偏——静默通过即判未闭合。**参数**：把 `RAM_SIZE_MIB` 改为 1024 ⇒ 脚本实跑参数跟随为 `-m 1024`（`bash -x` 可见），与 Makefile 一致；改回 ⇒ 2048 |
| 4 | **升级 F4 证据链**（N-14＋N-15＋N-21 的代码侧）：① 给 10 个宿主补 `/// # Safety`（`halt`、`read_mmio32`、`write_mmio32`、`semihosting_exit`、`cntfrq`、`putc`、`init_interrupts`、`on_el2_timer_irq`、`timer_reload`、`read_cntpct`），`kernel_main` 与 3 行 inline-only 的 evidence 改为指向真实段落（建议 evidence 语法区分 `self # Safety` 与 `self // SAFETY`）；② `tools/unsafe_check.py` 增加**可解析性**校验：evidence 为 `self # Safety` 的行，宿主 fn 上必须能找到 `/// # Safety`；③ 3 行 category=`extern-asm-decl` 按实际语义重分类（源码行既无 `extern` 也无 `asm!`），并加「category=extern-asm-decl 必须能在源码匹配 extern／asm」的校验，或新增 `call` 类别；④ crate 白名单（**已批准**，12-01 人工）：`ALLOWED_CRATES = {"hv-core","platform-qemu-virt"}` 并在集合门后校验，清单出现其他 crate ⇒ rc=1 | `tools/unsafe-inventory.tsv`（61 行）；`tools/unsafe_check.py:114-121`；`crates/platform-qemu-virt/src/{lib,memory,uart,gic}.rs` 与 `crates/hv-core/src/boot.rs`（宿主）；`crates/hv-core/src/arch/boot.rs:64`（`kernel_main`） | findings §3.4、§4 N-14／N-15；`evidence/r4_evidence_audit.log`（45／3／1）、`evidence/r4_inventory_audit.log`（[C] 段）、`evidence/r4_f4_evidence_empty.log`（现状只判非空） | **三向**：(a) 把任一行 evidence 改成 `self # Safety` 而宿主无该段 ⇒ `python3 tools/unsafe_check.py` rc=1（当前为 0，这就是缺口）；恢复 ⇒ 0。(b) 在 `crates/guest-stub/src/lib.rs` 追加 `pub unsafe fn x(){ unsafe { core::arch::asm!("nop") } }` 并**登记清单** ⇒ 集合门绿，但白名单门必红（④ 已批准）；删回 ⇒ 全绿。(c) 把某 plain-call 行的 category 改回 `extern-asm-decl` ⇒ 语义校验必红（若采纳 ③） |
| 5 | **运行时语义与阈值清扫**（N-17＋N-19＋N-20）：① `record_switch(to)` 在 `to == current` 时不自增；② `switch_next()` 的 test-run 分支加「`halted_bitmap != 0` 且本轮 `to == from`（自切换）⇒ 打印 `TEST FAIL (vm halted = …, switches = N)` 并 `exit(4)`」——否则停止自增后故障路径永远到不了阈值、测试会超时（现有 `pick_next_live` 在只剩一个 VM 时返回当前 VM，见 `scheduler.rs:100-110` 单测）；③ counter 阈值 100 tick 提到「实测最小值 350,654 的同一量级下方」（建议 100,000，并注释实测来源）；④ `timer_reload()` 的 `(before, after)` 暂存到下一条 `[switch]` 行（`reload=<before>..<after>`），**不得在 reload 之后立即打印**（真实 UART 上一行打印可超过 1 ms 量子） | `crates/hv-core/src/scheduler.rs:62-72`、`:100-110`；`crates/hv-core/src/boot.rs:371-390`（记录与阈值）、`:402`（`let _ =`）；`.github/workflows/ci.yml:108-116`（阈值 100）；`crates/platform-qemu-virt/src/timer.rs:31-44` | findings §3.3、§4 N-17／N-19／N-20；`evidence/r4_inject.out`（故障后 7～9 次 vm1→vm1）、`evidence/r4_normal.out`（相邻增量最小 350,654） | **三向**：(a) 把 `record_switch` 改回无条件自增 ⇒ 注入日志出现连续同 VM 行 ⇒ 注入脚本新增的「无连续同 VM 行」断言必红；恢复 ⇒ 绿。(b) 删掉 `timer_reload()` ⇒ CI 的 counter awk 仍必红（M1 已证；增量为 0，提高阈值不破坏该反证）。(c) 把 reload 的 `after` 改成 `before.saturating_sub(1)` ⇒ 新增的 `after>=before` 断言必红 |
| 6 | **AoU／ADR 文本与判据对齐**（N-12＋N-16＋N-21 的文本侧）：① AOU-005 `aou-assumptions.md:63` 二选一——(a) 实现镜像重叠检查（`MemoryLayout` 加镜像范围字段，从 `__kernel_start/__kernel_end` 取，`validate()` 检查并补单测），或 (b) 如实改写：`validate()` 只保证两分区在 RAM 内且互不重叠，与镜像的重叠未建模；「`-m` 改变则启动即失败」改为「`-m` 小于 VM1 上界时 `validate()` 仍通过（输入是常量），越界在 guest 首次访问时以 stage-2 fault 出现并被 N-6 路径捕获」；② 删掉「原「主机侧单测」表述」这句自引用（N-16 的判据自命中源），判据恢复为 `grep -c "主机侧单测"` = 0；③ ADR-005 第 4 条：crate 白名单**已落地**（步 4④），按「已落地＋`ALLOWED_CRATES` 集合」改写；geiger `0/0` 旧举例更新（本轮 guest-stub 已无 Rust unsafe，`0/0` 为正确） | `doc/aou-assumptions.md:59-65`；`doc/architecture-decisions.md:64`；`crates/hv-core/src/platform.rs:16-48`（若走 (a)） | findings §3.2、§4 N-12／N-16／N-21；`evidence/r4_1g.log`（`-m 1024` 实测 rc=0 ＋ TEST PASS）、`evidence/r4_geiger_guest.json` | **文本可对审**：AOU-005 每一条「由 X 保证」的 X 必须能在代码里指到具体函数／常量断言——`grep -n "不重叠" doc/aou-assumptions.md` 的每一处都有对应检查，否则改文本。**反向**：若走 (a)，把 `vm0_base` 改到镜像范围内（`0x4008_0000`）⇒ G2 单测必红；恢复 ⇒ 绿。`grep -c "主机侧单测" doc/aou-assumptions.md` = 0 |

## 3. 每步之后的复验命令（开发机侧）

```sh
bash review/run-gates.sh                       # 全套 G1–G9（注意：G5 必须带 </dev/null，见 findings §5.2）
make test-run                                  # 正常路径：rc=0、switches = 12、TEST PASS
make test-inject                               # 步 2 之后：注入路径 rc=0、TEST FAIL (vm halted = 0x1)
python3 tools/unsafe_check.py                  # 步 4 之后：OK: 61 unsafe sites …
cargo test -p murus-hv-core -p murus-platform-qemu-virt   # 步 5、6：单测全绿
cargo clippy --target aarch64-unknown-none --workspace --lib --bins -- -D warnings
```

CI 硬门 1 的本机等价复验（步 1）：

```sh
cargo geiger --manifest-path "$PWD/crates/guest-stub/Cargo.toml" --output-format Json \
  | python3 -c 'import json,sys
def walk(o):
    if isinstance(o,dict):
        if "forbids_unsafe" in o: yield o["forbids_unsafe"]
        for v in o.values(): yield from walk(v)
    elif isinstance(o,list):
        for v in o: yield from walk(v)
vals=list(walk(json.load(sys.stdin)))
assert vals and all(v is True for v in vals), vals'
```

注入用例复验（步 2、3、5；本机 QEMU 10.2.2，开发机 CI 版本不同需重测数值）：

```sh
gdb-multiarch -batch -ex 'target remote localhost:1234' -x <脚本生成的 gdb 片段>
# 期望：serial 日志含 [guest fault] …／[Murus] TEST FAIL (vm halted = 0x1)；
#       无 TEST PASS；QEMU 退出码 = 4（M6 已实测半主机码可传回）
```

## 4. 本轮不排期（诚实标注，勿写成已修）

| 项 | 为什么不排期 | 需要什么 |
| --- | --- | --- |
| 3 VM 编译期实验（round-3 步 4 判据②） | 需要人工定义 3 VM 的分区布局与调度期望；本轮 `pick_next_live` 已按 `VmId::COUNT` 泛化，但没有 3 VM 场景可跑 | Phase 1 多 VM 参考形态（`VmId` 扩枚）时随做随验 |
| 真机内存类型／CNTHP PPI 路由／PL011 与 SCTLR_EL2 复位值 | QEMU 不建模（findings §6） | 真板／硅片 Rev 核对（Phase 1 出口） |
| geiger 版本升级策略 | 固定到 0.14.0 只是止血；升级节奏属工程决策 | 人工决定是否由 Dependabot 管理 `cargo-geiger` 版本 |
| counter 阈值的严格推导 | 阈值与「一个量子」的严格关系依赖 CNTFRQ 与 CI 机器速度，本轮只能给实测下界 | 在 CI 日志里先打印 `CNTFRQ_EL0`，再据量子换算阈值（Phase 1 可做） |

## 5. 明确不做的事（写进本表以免顺手加回来）

1. **不引入 unsafe 密度阈值、不做棘轮**——F4 定案（round-3 handoff §4.1）仍然有效；本轮只升级 evidence 的可解析性，不改变「清单相等制」。
2. **不在 `timer_reload()` 之后立即打印观测值**——真实 UART 上 60 字符可超过 1 ms 量子，会把下一个 VM 的量子吃掉（AOU-006 已记录首片量子被吃光的教训）。before/after 必须暂存到下一条 switch 行。
3. **不把 `switches` 改成按时间或比例计**——它只需「只计真实切换」＋「TEST FAIL 行打印它」；更复杂的指标不在 Phase 0 的判据里。
4. **不把注入脚本的断点回落到硬编码地址**——取不到符号就报错退出；静默打偏比失败更危险（CAL-12 的教训）。

## 6. 附：E1（跨轮遗留，本轮一并做，不占串行顺序）

> 来源：首轮（20261128）需求层 findings 第 79 行「示例 2/≈69」；第二轮、第三轮均判未修；第四轮曾丢失跟踪，2026-12-01 13:50 补登 [open-items.md](open-items.md) §1，15:57 人工决定并入本轮。本节与六步并行，同样适用 §0 横切要求。

| 项 | 值 |
| --- | --- |
| 动作 | 按 `murus/doc/requirements.md` §2 模板（`:31-57`）给 pub 项补 `# 示例`（doctest，`cargo test --doc` 会执行）；确实不适用示例的项（如平台寄存器访问在 host 侧不可执行）逐项写书面降级理由，并在 `requirements.md` 同步写明降级口径 |
| 落点 | `crates/` 三 crate 的 pub 项全量。第三轮 2214a47 口径：hv-core 16、platform-qemu-virt 9、guest-stub 0，合计 **25** 个；现有示例仅 **2** 个（`partition.rs`、`stage2.rs` 各一）。施工时以当前 HEAD 重新点数：`grep -rn 'pub fn \|pub unsafe fn ' crates --include='*.rs'`（作用域：三 crate 全部 .rs） |
| 依据 | `requirements.md:52-57`（示例＝行为说明＋回归测试，`cargo test --doc` 在 CI 强制执行）；首轮 findings 需求层第 79 行；第三轮 findings §2.1 E1 行与 CAL-05／CAL-08（口径：25 个 pub 项 0 新增示例） |
| 闭合判据 | ① `cargo test --doc --workspace` rc=0（主机侧）；② 每个 pub 项二选一：有 `# 示例` 且被 doctest 执行，或书面降级理由（逐项列出，不允许整段豁免）；③ 覆盖表随交付附上（pub 项 × 有示例／降级），与重新点数一致 |
| 复验命令 | `cargo test --doc --workspace`；`cargo test --doc -- --list`（列出现存 doctest，计数与覆盖表比对） |
| 反向自证 | 删除任一新增示例的围栏行 ⇒ `cargo test --doc -- --list` 计数减少；恢复 ⇒ 还原。降级项无书面理由 ⇒ 判未闭合 |
