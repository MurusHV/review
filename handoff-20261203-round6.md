# 第六轮施工顺序（`murus/` develop @ 6bc9193 修复核实后）

> 对应 findings：[findings/20261203-round6-develop-verification.md](findings/20261203-round6-develop-verification.md)。
> 本轮只余 3 个 P3 事项（N-29、N-30 两落点），全部是文案／流程证据，无代码语义改动。
> 上一轮的 N-25～N-28 全部关闭，E1 与 F4 两个汇总行已整行关闭，本文件不再排期。

## 0. 横切要求（每一步都要满足）
1. 改文案不得改变 E1 计数：改完三 grep 仍须 **47／28／19**，`--list` 仍须 **19**；
2. 段名一律英文（`# Examples` 等），不得引入中文节名或单数形式；
3. 每步完成后立即跑 §3 的复验命令，输出原文（命令＋rc＋关键行）留档；
4. 文案修改不顺手改动相邻正文（只改被点名的句子）。

## 0.1 基线与目标
| 项 | 基线（6bc9193 实测） | 目标 |
| --- | --- | --- |
| `/// # Examples` 总数 | 47 | 47（不变） |
| 列 0／缩进 4 | 28／19 | 28／19（不变） |
| doctest（`--list`） | 19 | 19（不变） |
| 单数 `/// # Example$` | 0 | 0 |
| `# 示例`（全作用域） | 0 | 0 |
| 门禁 G1–G7b | 全 0 | 全 0 |

## 1. 排序原则（为什么必须串行）
- 步 1、步 2 都改 `doc/requirements.md` §6，且步 2 的措辞要引用步 1 定稿后的「三条 grep 命令」句式——先改步 1 再改步 2，避免两次改同一句造成口径漂移；
- 步 3 是流程项（交付说明），必须在步 1／2 落地并跑完复验之后写，否则证据对不上最终文本。

## 2. 施工顺序
| 步 | 动作 | 落点 | 依据指针 | 闭合判据（反向注入形式） |
| --- | --- | --- | --- | --- |
| 1 | **N-30① §6.3 首句措辞**：把「三条命令的输出必须与下面的构成逐项相等」改为「三条 grep 命令的输出必须与下面的构成逐项相等（`cargo test --doc -- --list` 另行验证 doctest 数为 19）」 | `doc/requirements.md:126`（§6.3 首句） | findings round6 §4 N-30① | **正向**：`grep -c '三条 grep 命令'`＝1；原句 `grep -c '三条命令的输出必须'`＝0。**反向**：改回原句 ⇒ 前者 0 后者 1 ⇒ 红 |
| 2 | **N-30② trap 覆盖声明修正**：① §6.2 trap 类不再声称 4 项都由两条测试覆盖，改为「向量表接线由 `make test-run` 覆盖；`hv_sync_handler` 的 stage-2 fault 路径另由 `make test-inject` 覆盖；`el2`／`lower` unexpected 为防御路径，两条用例均不触发」；② `boot.rs` 的 `lower_unexpected_handler` 段把「Exercised by `make test-run`」改为「Wired into the lower-EL FIQ/SError vector; exercised only on hardware, no host-side doctest is possible」 | `doc/requirements.md:119`（§6.2 trap 类行）；`crates/hv-core/src/boot.rs:312-316`（lower 段） | findings round6 §4 N-30②；`vectors.rs:105,113`（仅 `bl` 引用，无注入点） | **正向**：§6.2 含「防御路径」；`boot.rs` lower 段不含「Exercised by `make test-run`」；E1 三计数与 `--list` 不变。**反向**：恢复原句 ⇒ 对应 grep 命中 1 ⇒ 红 |
| 3 | **N-29 交付证据补齐**（流程项）：在交付说明（commit message／PR 描述）附三项 **命令原文＋rc**：① `grep -rnP '\t' crates --include='*.rs' doc/requirements.md \| wc -l` ⇒ 0；② JSON 硬门原文（`cargo geiger --manifest-path "$PWD/crates/guest-stub/Cargo.toml" --output-format Json` ＋ python judge）⇒ `forbids_unsafe all True` rc=0；③ 反向三向各自的命令与 rc（build 回单数 ⇒ 46；Partition 围栏改 text ⇒ `--list` 18；删 handler 段 ⇒ 46） | PR／交付说明（不落 `murus/` 之外的私有笔记） | findings round6 §2 步 5、§3；handoff round5 §3 | **机判清单**：三项（TAB／JSON 硬门／反向三向）均出现「命令原文＋rc＋关键输出行」；缺一即未闭合 |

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
make test-inject                                                   # 目标 PASS（QEMU rc=4 断言过）

# --- N-30 两落点的正向断言 ---
grep -c '三条 grep 命令' doc/requirements.md                       # 目标 1
grep -c '三条命令的输出必须' doc/requirements.md                   # 目标 0
grep -c '防御路径' doc/requirements.md                             # 目标 ≥1
grep -c 'Exercised by .make test-run..; no host-side doctest' crates/hv-core/src/boot.rs  # 目标 0（lower 段已改）
```

JSON 硬门原文（与 `ci.yml:191-211` 一致，供步 3 引用）：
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

## 4. 本轮不排期（诚实标注，勿写成已修）
1. **G9a advisories 段**：本机网络不可达 RustSec DB（`gnutls_handshake`）；licenses 段已离线绿。联网环境可补跑。
2. **GitHub Actions runner 实跑**：无远端 runner 权限；以 CI 命令原文本机等价复现。
3. **真板类**（内存类型效果、CNTHP PPI 路由、PL011／SCTLR_EL2 复位值）：QEMU 不建模，留 Phase 1 硅片核对。

## 5. 明确不做的事（写进本表以免顺手加回来）
- 不为了「多一个 doctest」给 4 个 trap 入口硬造可执行示例——`#[no_mangle] pub unsafe extern "C"` 入口在 host 侧无法构造 `GuestContext`，降级是正确形态；
- 不把 `cargo-geiger` ASCII 表或 rc 重新接回硬失败——强制判据是 JSON `forbids_unsafe` 与 `unsafe_check.py` 集合相等（F4 定案），ASCII 仅供日志留档；
- 不在 `inject-stage2-fault.sh` 里硬编码任何本机路径（gdb 查找顺序与 `GDB=` 覆盖已足够）。

## 6. 下一轮入口条件
- 步 1／2 的文本断言全绿（§3 末四条）；
- E1 三口径与 `--list` 不变（47／28／19、19）；
- 步 3 的三项证据出现在交付说明；
- `murus/` 工作区干净（`git status --porcelain -uall` 0 行）。
