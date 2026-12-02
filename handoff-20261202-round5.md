# 第五轮施工顺序（`murus/` develop @ a1efb21 修复核实后）

> 生成时间：2026-12-02 09:33（`date` 实测；同批登记于 [log.md](log.md) §3 与 §6）。
>
> 来源：[findings/20261202-round5-develop-verification.md](findings/20261202-round5-develop-verification.md) §2.1（E1 部分闭合）与 §4 新发现 N-25～N-28（P2 2、P3 2）。**未新增任何未经取证的判断**；每条给「落点＋依据指针＋闭合判据」。
>
> 判据写法沿用反向注入：不写「存在一处检查」，而写「**把另一侧改掉时必有一处失败，且不改时全绿**」。本轮新增一条：涉及「对账等式」的文本，判据必须是**命令输出与表逐项相等**，不是「表已存在」——缩进（列 0 vs 缩进 4）与单复数标题（`# Example` vs `# Examples`）都是 grep 盲区（findings §7 CAL-15）。
>
> 交付方式不变：本工作区对 `murus/` 全程只读（a1efb21 实测 `git status --porcelain -uall` **0 行**），所有条目由开发机侧执行。

## 0. 横切要求（每一步都要满足）

1. **计数必带命令＋作用域**：本轮所有数字（42／24／18／19／46／47／28）必须附 grep 原文与作用域（`crates --include='*.rs'`）。缩进三口径（全部／列 0／缩进 4）不可混用；换口径必须重测（CAL-05／CAL-08）。
2. **段名口径唯一**：全仓只用 `# Examples`（复数）。单数 `# Example` 与中文 `# 示例` 均应为 0 命中；每次改动后用 `grep -rn '/// # Example$'` 反向自查（CAL-15 的直接落点）。
3. **对账必须可复算**：§6.3 的命令输出必须与表内数字逐项相等（47＝28＋19；doctest 19），不是「表已存在」。
4. **本轮改动本轮验证**：交付说明附命令原文与输出（doctest／单测／`unsafe_check`／`test-run`；geiger／`test-inject` 本机缺环境时明示并给 review 侧证据指针）。
5. **反向注入留痕**：每个改动至少给一次「改坏 ⇒ 哪条命令变红」的实跑记录；只写「已改」不算。

## 0.1 基线与目标（先对账再动手）

以下均为 review 侧在 a1efb21 上的实测值（2026-12-02 09:32，命令见 §3）：

| 口径 | a1efb21 实测 | 修复后目标 |
| --- | --- | --- |
| `grep -rh '/// # Examples' crates --include='*.rs' \| wc -l`（**全部**） | 42 | **47** |
| `grep -rh '^/// # Examples' …`（**列 0**） | 24 | **28** |
| `grep -rh '^    /// # Examples' …`（**缩进 4**） | 18 | **19** |
| 单数 `/// # Example` | 1（`stage2.rs:111`） | **0** |
| `cargo test --doc -- --list \| grep -c ': test'` | 19 | **19**（不变） |
| `pub fn` 全量（含 `const`／`unsafe`／`extern "C"` 家族） | 46 | 46（分母不变） |
| §6.1 项数 | 18 | **19**（＋`Partition` struct） |
| §6.2 项数 | 24 | **28**（＋4 个 handler） |

验算：43 段（42 复数＋1 单数）＋4（handler）＝**47**；列 0 24＋4＝**28**；缩进 4 18＋1（build 复数化）＝**19**；28＋19＝47＝19 doctest＋28 降级。

## 0.2 交付物配对

| 项 | 值 |
| --- | --- |
| 被审仓库 / commit | 工作区 `murus/`，**develop @ a1efb21**（第四轮基线 6836414，间隔 2 提交／24 文件／＋756 −92） |
| 判据基线 | `murus/doc/`（同 commit）。本轮改动点：`requirements.md:31-57`（模板）、`:93-130`（§6 覆盖表） |
| 工具版本 | rustc／cargo **1.99.1**、QEMU **10.2.2**、cargo-geiger **0.14.0**、gdb-multiarch 12.1、cargo-deny、REUSE |
| 第五轮门禁 | [gates/20261202-a1efb21.log](gates/20261202-a1efb21.log)：G1–G9 全绿（G9a 的 advisories 段因网络不可达判「无法判定」）；G2／G3／G7b 含环境残留（`CARGO_BUILD_TARGET`）两向复跑段 |
| 本轮取证 | `evidence/r5_*` 10 件 ＋ 汇总复算 [evidence/r5_tally.sh](evidence/r5_tally.sh)（12 项期望全 ok，rc=0） |
| 人工裁决 | 无新增；沿用 2026-12-01 裁决（`ALLOWED_CRATES` 白名单入库、geiger 固定 0.14.0） |

## 1. 排序原则（为什么必须串行）

1. **先补「分母」**（N-25）：4 个 handler 是「pub fn 46 vs 覆盖表 42」的全部差额；不补，§6.2 的 28 与 §6.3 的 47 都无从成立。
2. **再统一「口径」**（N-26）：单数标题、列 0 的构成、doctest 18→19 是**同一张表上的三处数字**，必须一次改对；分次改会改一处错一处。
3. **然后改「模板」**（N-27）：模板是后续所有 pub 项的判据源头，放在口径统一之后，避免再引入第三种写法。
4. **最后改「注释」**（N-28）：一句话，风险最低，放在代码类改动稳定之后。
5. **流程项**（步 5）与代码并行，交付时一次性给清扫证据与验证日志。

## 2. 施工顺序

| 步 | 动作 | 落点 | 依据指针 | 闭合判据（反向注入形式） |
| --- | --- | --- | --- | --- |
| 1 | **补 4 个 handler 的书面降级**（N-25）：各加 `/// # Examples` 段，正文写「Trap entry, never returns; exercised by `make test-run` / `make test-inject`」，**不得含可执行代码围栏**（降级不是 doctest） | `crates/hv-core/src/boot.rs:198`（`hv_sync_handler`）、`:269`（`hv_irq_handler`）、`:291`（`el2_unexpected_handler`）、`:301`（`lower_unexpected_handler`），段插在 `# Safety` 之前（模板顺序：行为→示例→Safety）；文案模板见 §6 | findings §3.1、§4 N-25；基线 pub fn **46** vs 表 42（`r5` 实测） | **正向**：4 段齐；`cargo test --doc -- --list \| grep -c ': test'` 仍为 **19**（降级段无可执行围栏）。**反向**：删任一段（步 2 落地后）⇒ 全部计数 47→46、列 0 28→27，§6.3 对账必红；恢复 ⇒ 47 |
| 2 | **统一命名与对账等式**（N-26）：① `stage2.rs:111` 单数 `# Example` → `# Examples`；② §6.1 标题 18→**19** 并补 `Partition` struct 一行；③ §6.2 标题 24→**28**，新增「trap／异常入口（4 项）」类，合计行改为 `18（fn doctest）＋28（降级）＝46 个 pub fn 项（另 1 个 pub struct doctest，见 6.1）`；④ §6.3 数字改 **47＝28＋19**，三条命令＋构成逐项写明（模板见 §6.2） | `crates/hv-core/src/stage2.rs:111`；`doc/requirements.md:97`（6.1 标题）、`:109`（6.2 标题）、`:113-117`（6.2 分类与合计）、`:119-130`（6.3） | findings §3.2；实测 42／24／18＋单数 1、doctest 19、pub fn 46；`partition.rs:62`（struct 的 `# Examples`）、`:64`（围栏） | **正向**：`grep -rh '/// # Examples' … \| wc -l`＝**47**；列 0＝**28**；缩进 4＝**19**；`--list \| grep -c ': test'`＝**19**。**反向三向**：(a) build 回单数 ⇒ 46 ⇒ 红；(b) 删 `Partition` doctest 围栏 ⇒ `--list` 18 ⇒ 红；(c) 删任一 handler 段 ⇒ 46 ⇒ 红 |
| 3 | **模板段名统一**（N-27）：`/// # 示例` → `/// # Examples`（模板代码块）；§6 标题 `# 示例` → `# Examples`；加一句「段名一律英文（rustdoc 只识别英文节名），正文可用中文」 | `doc/requirements.md:38`（模板代码块）、`:93`（§6 标题） | findings §3.3；基线 `grep '# 示例'` 命中 2 处 | **正向**：`grep -rn '# 示例' doc/requirements.md` ＝ **0**（作用域：本文件）。**反向**：把模板任一处改回中文 ⇒ 命中 1 ⇒ 红 |
| 4 | **CI 注释补白名单**（N-28）：硬门 2 注释末尾补「also enforced row-by-row by `ALLOWED_CRATES` in `tools/unsafe_check.py`」 | `.github/workflows/ci.yml:206-211`（`Unsafe inventory set-equality (F4)` 上方的注释块） | findings §3.4 | **注释点名可解析**：注释中出现的 `ALLOWED_CRATES` 在 `tools/unsafe_check.py:45` 可 grep 到（文档声称必指断言）。**反向**：隔离副本里把该集合改名 ⇒ 注释指向不存在符号，对审必失败 |
| 5 | **流程项：交付清扫证据与验证日志**（findings §5.3 的两条「过程证据缺」）：按 §3 的命令逐条实跑并附输出原文（rc＋关键行）；geiger／`test-inject` 若本机仍缺环境，明示「未跑」并引用 review 侧证据指针，不得写「按内容处理」 | PR／交付说明（不落 `murus/` 之外的私有笔记） | findings §5.3；第四轮 handoff §0 第 1、5 条 | **机判清单**：§3 的 6 条命令在交付说明中均出现「命令原文＋rc＋关键输出行」；缺一即未闭合。只附「已按建议修改」不算 |

## 3. 每步之后的复验命令（开发机侧）

```sh
# --- 命名与缩进三口径（作用域：crates 全部 .rs；换口径必须重测）---
grep -rh '/// # Examples' crates --include='*.rs' | wc -l          # 目标 47
grep -rh '^/// # Examples' crates --include='*.rs' | wc -l         # 目标 28（列 0）
grep -rh '^    /// # Examples' crates --include='*.rs' | wc -l     # 目标 19（缩进 4）
grep -rn '/// # Example$' crates --include='*.rs' | wc -l          # 目标 0（单数）
grep -rnP '\t' crates --include='*.rs' doc/requirements.md | wc -l # 目标 0（TAB；CAL-15）

# --- 运行类 ---
cargo test --doc --workspace                                       # 目标 19 passed
cargo test --doc -- --list 2>/dev/null | grep -c ': test'          # 目标 19
cargo test -p murus-hv-core                                        # 目标 24 passed
python3 tools/unsafe_check.py                                      # 目标 OK: 61 unsafe sites …
make test-run                                                      # 目标 TEST PASS (switches = 12)
make test-inject                                                   # 需 gdb-multiarch；目标 PASS（QEMU rc=4 断言过）
```

CI 硬门 1 的本机等价复验（需 cargo-geiger 0.14.0；命令与 `ci.yml:173-205` 原文一致）：

```sh
cargo geiger --version                                             # 目标 0.14.0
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

## 4. 本轮不排期（诚实标注，勿写成已修）

| 项 | 为什么不排期 | 需要什么 |
| --- | --- | --- |
| GitHub Actions 端真实执行 | 本工作区不能触发远端 CI；已用 CI 命令原文在本机等价执行 | 开发机推送后看 Actions 结果（本轮新增步骤应为绿） |
| `cargo deny check` advisories 段 | RustSec advisory DB 网络握手失败 | 网络可用时重跑，或离线 DB |
| 覆盖表自动生成器 | 会引入第二真值源；当前 46＋1 项的规模用三条 grep 对账足够 | Phase 1 若 pub 项数量增长到人工维护易漂移时再议（届时须单源生成） |
| 真板内存类型／CNTHP PPI 路由／PL011 与 SCTLR_EL2 复位值 | QEMU 不建模 | 真板／硅片 Rev 核对（Phase 1 出口） |

## 5. 明确不做的事（写进本表以免顺手加回来）

1. **不给 4 个 handler 写可执行 doctest**——它们是 `#[no_mangle] pub unsafe extern "C"` 的 trap／异常入口，host 侧无法构造合法 `GuestContext`；书面降级是模板允许的等价项（`requirements.md:95`）。
2. **不为凑 47 给非 pub 项加段**——分母固定为 46 个 pub fn ＋1 个 pub struct；新增段落必须对应 pub 项。
3. **不新增覆盖表生成脚本、不改 doctest 执行方式**——本轮只要求「三条命令可复算」；`cargo test --doc` 的 CI 地位不变。
4. **不把 `# Examples` 与 `# 示例` 混用**——段名唯一（英文复数）；中文只进正文。

## 6. 附：文案与表格模板（供直接落地）

### 6.1 4 个 handler 的降级段（放在各 handler 的 `# Safety` 之前）

```rust
/// # Examples
///
/// Trap entry: entered from the exception vector with a live guest context and
/// never returns. Exercised end-to-end by `make test-run` and
/// `make test-inject`; no host-side doctest is possible.
///
```

同一段文案适用于四个 handler；差异只在首句可点明触发源（sync exception／IRQ／unexpected from EL2／unexpected from lower EL）。

### 6.2 §6.3 的目标写法（数字与命令一一对应）

```text
47 = 28（列 0：19 个 asm/MMIO 降级 + 4 个入口降级 + 4 个 trap/异常入口降级
        + 1 个 Partition struct 的 doctest）
   + 19（缩进 4：18 个 fn doctest + 1 个 restore_and_eret 降级）
   = 19 个 doctest + 28 个降级

$ grep -rh '/// # Examples' crates --include='*.rs' | wc -l       # 47
$ grep -rh '^/// # Examples' crates --include='*.rs' | wc -l      # 28（列 0）
$ grep -rh '^    /// # Examples' crates --include='*.rs' | wc -l  # 19（缩进 4）
$ cargo test --doc -- --list | grep -c ': test'                   # 19
```

要点：列 0 的 28 里含 **1 个 doctest（struct）**，不是全降级；缩进 4 的 19 里含 **1 个降级（`restore_and_eret`）**，不是全 doctest——§6.3 必须把这两个「混装」写明，否则下轮仍会对账失败。
