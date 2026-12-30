# 移交：4-VM 各自独立系统镜像（ADR-019 草案 + 里程碑 M6–M9）

> 日期：2026-12-29。性质：目标级移交（不是 review 轮次，不派 N 编号；无门禁复跑结论）。
> 依据工作区快照：`murus` develop `40bd417`、`guests` develop `d466787`、`service-vm` develop `aba1e38`、`docs` develop `98d484d`（2026-12-30 核对：开发机强制推送重写历史后更新；`murus`/`docs` 树内容与 2026-12-29 快照相比无影响本移交的变更，`murus` 仅增 `.gitignore` 与 `Makefile` 的 `python-check`，`docs` 树相同）。
> 附 ADR 草案：`doc/ADR-019-四VM四种独立系统镜像-草案.md`（工作区起草区，不属任何 git 仓库；随本移交单独提供给开发机，可直接放入开发机工作区；成稿后合入 `docs/murus-archive/design/architecture-decisions.md` 的 ADR-019 节并移除草案副本）。
> 本文件只读引用 `murus`/`guests`/`service-vm`/`docs`，不修改它们；所有改动由开发机侧执行。

## 0. 目标与边界

**目标**：QEMU 作为 Murus 的产品形态（特性展示 + 真板部署前技术研发），支持 4 个 VM 各持一份独立系统镜像——hypervisor ELF 不再内嵌 guest 镜像，4 个镜像独立构建、独立身份、由平台/引导器预置到静态配置的镜像暂存区（staging）；为真板「保留 RAM 暂存区 + 引导器加载」建立同构模型。工作量较大是已接受的代价。

**依据**：用户 2026-12-29 决策——「4 个 VM 四种不同的系统镜像」是产品形态必要能力，应设 ADR 并排开发里程碑。技术可行性与三层打包现状分析见本会话讨论（三层打包：ELF `include_bytes!` 内嵌、Linux `Image` 内嵌 initramfs/rootfs、3 个 Linux VM 共用 1 份 `Image`）。

**边界（不得越界）**：
- 不新增 guest hypercall（`HVC #0`–`#6` 不变）；不改调度/TDM、stage-2 语义、SMMU program-then-lock 五步次序、ADR-018 平台事件通道语义。
- 不引入 EL2 存储驱动/文件系统解析；不引入运行时 TOML 配置解析（INV-3 静态可审计保持）。
- 不把期望 SHA-256/签名/验签绑定进配置或 MURU 头（留 Phase 2 安全决策）。
- 真实 RTOS/Android 用户态替换不在本次移交；本次交付是「4 份独立镜像 + 外置镜像源 + 按角色构建 + QEMU 累积形态验证」。
- 既有 ASIL-D 不变量（ADR-017 INV-1..10）不得回退；本目标只在 INV-2/3/10 做追加确认。

**命名约定（实现代码/目录，2026-12-30 用户要求）**：实现代码、目录、脚本、测试、配置、产物目录与镜像标识一律采用角色或功能语义名，不得以里程碑编号（`M3`/`M4`/…/`M9`、`m3` 等）命名；里程碑编号只作为排期/移交标签出现在文档（本移交、ADR 里程碑说明）中。现存 `tarball/m3` 产物目录及跨仓库引用须在 M6 施工前完成去编号清理（见 §1 第 3 项）；所改源码注释中遗留的里程碑编号（如 `boot.rs`、`config.rs`、`linker.ld` 中的 M3/M4 字样）随该文件一并清除为语义描述。历史记录（`CHANGELOG.md`、`NOTES.md`、ADR 正文、`murus-archive/refactor-2026-12-22/` 与历史证据）不改写；`tools/test-full.py`/`tools/test-ipc.py` 中的 `m3-c3` 为 IPC 消息载荷字符串，不属里程碑命名，不在此列。

## 1. 起手落档与命名前置清理（先于 M6 施工）

1. **ADR 合入（`docs` 仓库 develop）**：把草案作为 ADR-019 追加到 `docs/murus-archive/design/architecture-decisions.md`（紧随 ADR-018 之后；状态条目写「草案/已裁决」按实际进度）；合入时去掉草案头部的位置说明行，不反向链接历史交接目录（`murus-archive/refactor-2026-12-22/` 不在 ADR 正文建链接，证据引用保持纯文字）。`doc/ADR-019-四VM四种独立系统镜像-草案.md` 为起草区文件，合入后不进入任何仓库。
2. **同步文档（`docs` 仓库 develop；路径为 2026-12-28 迁移后的最终路径）**：

| 文档 | 需要追加/更新的内容 | 时机 |
| --- | --- | --- |
| `docs/murus-archive/design/architecture-decisions.md` | ADR-019 全文；INV-2/3/10 表述不修改历史段，只在 ADR-019 与实现说明中追加 | M6 前 |
| `docs/murus-archive/design/project-vision.md` | 路线图追加「Phase 1.5 / M6–M9：4-VM 独立系统镜像（QEMU 产品形态 + 真板前研）」行；4-VM 表追加日期说明（当前占位共享镜像 → 独立镜像目标形态） | M6 前 |
| `docs/murus-archive/design/phase2-preflight.md` | 新增「真板引导器/分区加载」前置项（staging 布局、引导器加载契约、失败出口）；按 M6–M9 收口追加勾选（不改写历史条目） | M6 前列项，收口时勾选 |
| `docs/murus-archive/design/aou-assumptions.md` | 新增/更正 AOU：staging 由可信平台/引导器一次预置、EL2 读取校验、staging 不映射任何 guest stage-2、重载共用校验；逐条附证据 | M6 前列项，收口时登记 |
| `docs/murus-archive/design/requirements.md` 与 `traceability-report.md` | 新需求 ID（staging 校验、布局校验、重载一致性）与 E1 对账/追踪报告重生成 | M6–M8 各批 |
| `docs/murus-archive/design/platform-trait-freeze.md` | 本 ADR 预期不改 `Platform` trait；注明「不在本次冻结变更面」；若实施确需接口则按 EVOLUTION 记录并升版本 | 确认后 |
| `docs/murus-archive/design/architecture-freeze.md` | 若镜像源模型触及冻结面，追加说明（不修改冻结历史正文） | 按需 |
| `murus` 仓库 `doc/user/scenarios.md`、`CHANGELOG.md`、`README.md` | 场景/产物清单与用户可见说明更新（`doc/` 只保留产品使用者文档，不改回 `murus/doc` 归档路径） | M6/M8 |
| `guests` 仓库 `README.md` | 4 份独立镜像构建与校验说明（`docs/murus-archive/design/toolchain-setup.md` 等已迁文档引用按现状指 `docs/murus-archive/...`） | M7 |

3. **前置清理：实现命名去里程碑编号（先于 M6 施工；建议独立提交并先回归一次）**：按 §0「命名约定」把产物目录 `tarball/m3` 改为语义名（建议 `tarball/artifacts`，实施时定案），同步更新全部引用：
   - `murus`：`scenarios.json` 的 `artifact_dir`、`tools/testlib.py` 的 `ARTIFACTS`、`tools/check-rename.py` 的 `tarball/m3/Image` 断言（防回归旧名 denylist 保留不动）、12 个 `crates/platform-qemu-virt/config/*.toml` 的 `image = "../../../../tarball/m3/Image"`、`qemu-4vm/virtio/smmu-pcie/smmu-audit-reject/tdm*.toml` 的 `[hypervisor] name = "m3"/"m4"/"m4-sa003"/"m5"` 改为语义名、`README.md`、`CONTRIBUTING.md`、`doc/user/quickstart.md`、`doc/user/troubleshooting.md`。
   - `guests`：`README.md`、`kernel/README.md`、`kernel/patches/README.md`、`scripts/{build-all,build-initramfs,build-kernel,build-rootfs,build-tests}.sh`、`scripts/verify-artifacts.py` 的 `DEFAULT_OUT`；`service-vm`：`README.md`、`busybox/README.md`、`rootfs/README.md`、`rootfs/usr/bin/README.md`、`scripts/{build-busybox,build-service}.sh`。
   - `docs`：仅同步现行操作指引 `murus-archive/design/toolchain-setup.md` 等处的旧产物路径；`phase2-preflight.md`、`audits/phase1-audit.md`、`aou-assumptions.md` 只更新现行引用，历史记录不改写。
   - 产物目录不入 git：改名后需重新构建（或迁移既有产物）并重跑 `make check` 与代表性场景，确认 `guests` 自检与 `murus` 场景 precheck 无硬编码旧路径。

路径引用规则（2026-12-28 整理后）：docs 树内互引用相对路径（同级文件直接用文件名作相对目标，例如引用 `project-vision.md`）；跨仓库引用用 GitHub URL（`https://github.com/MurusHV/murus/blob/develop/<path>`、`https://github.com/MurusHV/review/blob/main/<path>`）；不要写工作区专用 `../../murus/...` 作为 Markdown 链接。本移交中全部 docs 路径均为最终路径，勿写回 `murus/doc/<迁出文件>`。

## 2. 里程碑总览（M6–M9，串行，可分批提交）

编号沿用 Phase 1 里程碑序列（M1–M5 之后），定位为 **Phase 1.5（QEMU 产品形态）**，同时是 Phase 2 真板加载路径的前研。每批结束更新 CHANGELOG 与证据行；各批独立可回归。

| 里程碑 | 目标 | 主要落点 | 闭合判据（摘要） |
| --- | --- | --- | --- |
| M6 镜像外置（hypervisor 侧） | ELF 不再内嵌 guest 镜像；staging 静态布局 + 启动期校验 + 四条装载路径统一 | `murus`：`hv-core`、`config-tool`、`platform-qemu-virt`、`tools/scenario.py`/`testlib.py`、`scenarios.json` | `make check` 全绿；既有场景回归 PASS；负向（缺镜像/坏 CRC/kind 不符/超上限/布局重叠）整机拒绝 |
| M7 按角色独立镜像（guests/service-vm） | 4 份角色专属 MURU 包装镜像产物 + 去掉单一 initramfs/rootfs 混装 + 每镜像身份标记 + 日志可观测性小需求（stub 串口心跳、printk 时间戳） | `guests/scripts/*`、`service-vm` 载荷、`verify-artifacts.py`、`murus/crates/guest-stub` | 4 份镜像 SHA-256 互不相同且自检 PASS；构建产物清单与文档同步；心跳与时间戳生效且既有测试全绿 |
| M8 QEMU 累积形态承载 4 独立镜像 | 全部 11 份含 Linux VM 的 QEMU 场景配置统一切到 4 份角色独立镜像（`qemu-4vm-full` 做完整断言）；场景断言每 VM 从自己镜像启动；重启/隔离保持 | `murus` 配置/场景/测试脚本、CI `qemu-guest-scenarios` | 全部场景配置无共享镜像残留且 PASS；身份/错配负例可机判；文档与证据回填 |
| M9 真板前研契约与证据收口 | staging 布局/引导器加载契约文档化；内存/性能/认证证据收口 | `docs/murus-archive/design/*`、`murus` NOTES/CHANGELOG、AOU/E1 | 文档无漂移；Phase 2 前置项已列并标注真板待验；逐项证据可复跑 |

**M6–M9 全部是 Phase 1.5 必做闭口，不推迟、不并入 Phase 2**（用户 2026-12-29 明确）：QEMU 产品形态的出发点就是在真板之前尽可能验证、处理好所有功能，因此 M9 的真板前研契约与证据收口须在 Phase 1.5 内完成，Phase 2 只承接真板实测验证（真板地址、引导器实现细节、真板待验项确认）。

## 3. 逐里程碑工作项与闭合判据

### M6 镜像外置（hypervisor 侧）

工作项（文件级落点，具体类型/命名实施时定案并登记）：

1. `crates/hv-core/src/config.rs`：`VmConfig.image` 与 `ShimConfig.image` 从 `&'static [u8]` 改为 staging 镜像源描述（至少含物理基址 base、长度上限 max_len、期望 kind）；运行时配置仍为编译期静态生成、无 TOML 解析（INV-3）。
2. `crates/hv-core/src/image.rs`：`validate` 与 `ImageInfo.payload` 去掉 `'static` 约束或改为返回 `(pa, len)` + 校验结果；校验项保持现有 0x101–0x10A 错误码语义，**新增** kind 与 VM kind 匹配、payload 不越 staging 上限；物理内存访问的 `unsafe` 站点必须登记 `tools/unsafe-inventory.tsv`/`unsafe_check.py` 并通过 `tools/fp-audit.sh`。
3. `crates/config-tool/src/lib.rs`：`generate_with_shim` 不再 `fs::read` 镜像、不再写 `vm*.mimg`、`generate_code` 不再发射 `include_bytes!`；改为发射每 VM staging 布局与期望 kind；清理镜像的 `rerun-if-changed`；保留 DTB 生成。配置校验新增 staging 布局规则（互不重叠、不越 RAM、对齐、上限）并分配新 `ErrorCode`（同步 `config.rs` 稳定码表与 host 单测）。由于不再解析并包装 `guest-stub`/`smmu-shim`，这两个镜像的 MURU 包装产物改由 `crates/platform-qemu-virt/build.rs`（或独立构建步骤）产出，并提供场景可发现的稳定路径（具体路径实施时定案并登记到 `scenarios.json`）；`guests` 侧 Linux 包装产物仍由 `guests/scripts` 产出（见 M7）。
4. `crates/hv-core/src/boot.rs`：冷启动、PSCI `CPU_ON` 二次拉起、`reset_vm`（INV-10）、SMMU owner 锁定后现场装载（`smmu_handle_probe_fault` 路径）四条路径统一调用同一「校验 + 拷贝」helper；冷启动须在首个 VM 启动前完成全部 VM（含 shim）镜像校验，失败整机拒绝启动、不得部分启动（保留既有日志与非 0 退出语义）；service Linux 镜像仍只在 SMMU 锁定与锁定后写探测完成后才写入分区（ADR-003 语义不变）。
5. `crates/platform-qemu-virt/linker.ld`：更新「镜像内嵌 Linux payload」相关注释与断言，确认 ELF 与 `0x4F000000` 栈区/`0x4F100000` locked stage-2 布局断言仍成立。
6. `tools/scenario.py` + `tools/testlib.py` + `scenarios.json`：场景元数据加入每 VM 镜像文件与 staging 映射，QEMU 参数追加通用加载（`-device loader,file=<img>,addr=<pa>,force-raw=on`，QEMU 10.2.1 与 11.1.3 均需验证）；`-kernel murus` 不变；`artifact_files` 与 precheck 同步。布局可选区间供实施参考：ELF 之后、EL2 每核栈区（`0x4EFC0000`–`0x4F000000`，4 × `0x10000`）之前 `0x44000000`–`0x4EFC0000`（约 175.75 MiB）；guest2 分区之上须避开 IPC 共享页（`qemu-4vm-full` 6 通道 × `IPC_MAP_BYTES`=`0x2000`，占 `0xB9000000`–`0xB900C000`），可用 `0xB8000000`–`0xB9000000`（约 16 MiB）与 `0xB900C000`–`0xC0000000`（约 112 MiB）。最终地址由校验器与场景元数据定，本文不固定；校验器必须拒绝与 VM 分区、EL2 栈区、locked stage-2 池、ELF 区间、MMIO/ECAM/共享区任一重叠。
7. `tools/check-rename.py`、`tools/check-docs-commands.py`、`tools/traceability.py`、`tools/unsafe_check.py`、`tools/fp-audit.sh`：新常量/错误码/unsafe 站点与文档文案同步，不弱化既有检查。
8. 镜像来源过渡：M6 先让 3 个 Linux VM 都从同一份现有 `guest-linux.img`（已包装 kind 3）启动，bare-metal stub 与 SMMU shim 也统一走 staging（`guest-stub`/`smmu-shim` 的 MURU 包装产物由 `platform-qemu-virt/build.rs` 或独立构建步骤产出，在 `murus` 内暴露场景可发现的稳定路径供 QEMU 夹具装载；真板/RTOS 替换留后续批次），以最小变量验证「外置路径」全绿。

闭合判据（可机判；涉及反向注入的必须给出注入前后两向结果）：

- `make check` 全绿（含新 unsafe 登记、`traceability.py --check`、`check-rename.py`、`check-docs-commands.py`）。
- 既有场景回归 PASS：`qemu-4vm`、`qemu-4vm-full`、`qemu-4vm-vm-restart`、`qemu-4vm-vm-fault-isolation`（并在证据中注明本机 QEMU 版本；CI 10.2.1 以 CI 日志为准）。
- 整机拒绝负例（必须由真实 EL2 路径触发，不以单测替代场景）：缺镜像、镜像 <64 字节、坏 magic、坏 version、`kind` 与 VM 不匹配、CRC 错、payload 超 64 MiB、payload 超 staging 上限——每种均整机拒绝启动且日志含稳定错误码，无「部分 VM 已启动」。
- 配置校验负例（host 单测 + 负向夹具）：staging 与 VM 分区、EL2 栈区、locked stage-2 池、hypervisor ELF 区间、MMIO/ECAM/共享区任一重叠即被拒绝。
- 重载不绕过校验（反向注入）：在测试夹具或调试入口破坏 staging 处镜像 CRC 后触发 `reset_vm`（或 `CPU_ON` 二次拉起），必须拒绝装载并走确定性失效出口；恢复镜像后同一路径正常重载。
- staging 不可见性：stage-2 映射表生成与场景检查证明 staging 未出现在任何 VM 的 stage-2 映射中（读或写均无）。
- ELF 尺寸下降记录（不再内嵌约 12 MB Image）与 2 GiB 内存图/`RAM_SIZE_MIB` 预算核验（staging 常驻占用计入）。

### M7 按角色独立镜像（guests + service-vm）

工作项：

1. `guests/scripts/build-rootfs.sh` / `build-initramfs.sh`：按角色参数化 overlay 与内容（service 镜像含服务后端与 rootfs overlay；guest1/guest2 镜像各自角色载荷与标记），去掉「单一 initramfs/rootfs 同时装 service 后端 + guest 测试载荷」的混装；`/init` 角色行为收敛到各自镜像（可保留通用入口但不得依赖跨镜像内容）。
2. `guests/scripts/build-kernel.sh`：支持按角色产出独立 `Image`（可复用内核构建缓存，但每角色独立嵌入各自主导的 initramfs；产出文件独立）。
3. `guests/scripts/build-all.sh`：产出 4 份独立 MURU 包装镜像（命名在实施时定案并统一登记到 `scenarios.json`、`verify-artifacts.py`、`guests/README.md`、`murus/doc/user/scenarios.md`）；`SHA256SUMS` 覆盖全部产物；`primacy` 若为 bare-metal stub，其来源（murus guest-stub 构建 vs guests 产物）在实施时定案并写入文档，模型保持一致。
4. `guests/scripts/verify-artifacts.py` / `wrap-image.py`：逐镜像校验 MURU 头/CRC/kind 与角色内容契约；每镜像带可机判的角色/身份标记（供 M8 断言）。
5. `service-vm`：service 载荷（`murus-service`、rootfs overlay）与 guest 镜像解耦，不再通过单棵共享 rootfs 隐式耦合。
6. 附加小需求（2026-12-30 用户提出，纳入本次）：
   - bare-metal stub 串口心跳：在 `murus/crates/guest-stub/src/entry.s` 的 `guest_loop` 中基于虚拟计数器（`CNTVCT_EL0` + `CNTFRQ_EL0`，EL1 可直接访问；不新增 HVC/EL2 接口）每 5 秒向虚拟 PL011 输出一次已开机时长（如 `stub alive uptime=5s\n`），便于 Ctrl-A 切到 stub 时确认存活；保持 `guest_loop` 符号与 `x19` 计数地址语义（`tools/test-stage2-fault.py` 注入点不变）、保持 `stub_print` 关中断原子打印语义，且扁平化镜像仍须低于分区偏移 `0x1000` 的 guest counter；IPC stub 同样生效（不依赖 vtimer 中断）。
   - Linux printk 时间戳：在 `guests/kernel/murus-defconfig` 启用 `CONFIG_PRINTK_TIME=y`（`guests/scripts/build-kernel.sh` 的 required options 列表加入 `CONFIG_PRINTK_TIME`；`guests/README.md`/`guests/kernel/README.md` 同步必选项说明）。printk 行将新增 `[   x.yyyyyy]` 格式的时间戳前缀，需检查并适配 `murus/tools/test-*.py` 中匹配内核日志行的断言（不得弱化校验，可用正则容忍时间戳前缀），并重跑受影响场景。

闭合判据：

- `build-all.sh` 产出 4 份独立包装镜像；`verify-artifacts.py` PASS；4 份镜像 SHA-256 互不相同且角色标记可机判。
- 角色错配语义明确并被覆盖：`kind` 不同的错配（如把 bare-metal 镜像放到 Linux VM staging）由 EL2 拒绝；同 `kind` 的 Linux 镜像互换不宣称是安全边界（staging 由受信平台写入），以「每 VM 日志含自己角色标记」证明各自镜像启动，不得把该负例写成 EL2 拒绝。
- `guests` 自检与 `murus` 消费路径一致（产物清单、缺失任一镜像时 `make test` precheck 清晰拒绝运行）。
- 构建时长与 CI `qemu-guest-scenarios` setup 影响记录（含日志）。
- 心跳与时间戳：在长时间场景（如 `qemu-4vm-full`）中可见 stub `stub alive uptime=...` 每 5 秒递增输出且不破坏 `test-stage2-fault.py` 等既有 stub 断言；各 Linux VM 内核日志行带 printk 时间戳前缀，受影响的 `tools/test-*.py` 断言全部绿灯且校验强度不降。

### M8 QEMU 累积形态承载 4 独立镜像

工作项：

1. 场景配置全面升级（2026-12-30 用户选定方案 B：VM 独立镜像是产品最终形态）：全部 11 份含 Linux VM 的 QEMU 配置（`qemu-4vm-full`、`qemu-4vm-console`、`qemu-4vm-single-uart`、`qemu-4vm-ipc`、`qemu-4vm-virtio`、`qemu-4vm-irq`、`qemu-4vm-service-fault-isolation`、`qemu-4vm-smmu-pcie`、`qemu-4vm-smmu-audit-reject`、`qemu-4vm-tdm`、`qemu-4vm-tdm-budget`）中 `service`/`guest1`/`guest2` 的 `image` 各自指向按角色构建的独立 Linux 镜像（不再共享同一份 `Image`），`primacy` 指向 bare-metal stub 镜像；全 stub 基础配置 `qemu-4vm.toml` 保持 stub 语义不变（仍供 `qemu-4vm`/`qemu-4vm-smoke`/`qemu-4vm-stage2-fault`/`qemu-4vm-nested-el2-fault` 使用）。M8 收口后不得长期并存「共享镜像」与「独立镜像」两套 Linux 场景配置口径；过渡期可先在 `qemu-4vm-full` 验证，再统一切齐其余 10 份配置。
2. `scenarios.json`：登记每场景的镜像/布局元数据与 `artifact_files`；CI `qemu-guest-scenarios` 覆盖无遗漏；precheck 校验每场景所需镜像存在。
3. `tools/test-full.py`（及受影响测试）：`qemu-4vm-full`（4-VM + TDM + IPC + virtio + SMMU/PCIe + console 累积参考场景）断言 4 个 VM 各自从自己镜像启动（角色/身份标记）、服务与 guest 行为差异、virtio/SMMU/PCIe/IPC/console 保持；其余场景按既有断言回归；`tools/test-vm-restart.py` 验证从自己 staging 重载且不越权（INV-10）；`tools/test-vm-fault-isolation.py` 保持。
4. 配置一致性机判：在 `tools/check-rename.py` 或 `tools/check-docs-commands.py` 增加断言——全部含 Linux VM 的场景配置中 `service`/`guest1`/`guest2` 的 `image` 必须为互不相同的各角色产物路径，不得再引用共享镜像路径；`qemu-4vm.toml` 全 stub 除外。
5. 文档与证据：`murus/doc/user/scenarios.md`、`CHANGELOG.md`、`docs/murus-archive/design/phase2-preflight.md`（收口勾选）、`aou-assumptions.md`/`requirements.md`/`traceability-report.md` 回填；ADR-017 INV 表按需追加实现说明。

闭合判据：

- `make test SCENARIO=<全部含 Linux VM 的场景>`（含 `qemu-4vm-full`）与全 stub 场景均 PASS；`make check` 全绿；本机 QEMU 版本与 CI 结果分别记录。
- 4 个 VM 的启动日志各自含本镜像角色/身份标记（`qemu-4vm-full` 完整断言，其余 Linux 场景同样以角色标记与配置一致性检查覆盖）；缺失任一角色镜像时 precheck 明确失败；`kind` 错配/坏 CRC 的 EL2 拒绝仍成立（M6 负例回归）。
- 配置一致性：全部 11 份含 Linux VM 的配置中 `service`/`guest1`/`guest2` 的 `image` 互不相同且指向对应角色产物，无任何配置引用旧共享镜像路径；`qemu-4vm.toml` 仍保持 4 个 stub。
- 无回归：既有 `qemu-4vm`、`qemu-4vm-console`/`single-uart`、`qemu-4vm-irq`、`qemu-4vm-smmu-*`、`qemu-4vm-tdm*`、`qemu-4vm-service-fault-isolation` 等场景按 CI 清单回归。
- 证据行给出「命令原文 + 期望 rc 语义 + 关键输出行」。

### M9 真板前研契约与证据收口

工作项：

1. 文档化 staging 布局与引导器加载契约（`docs/murus-archive/design/phase2-preflight.md` 新增「真板引导器/分区加载」节，必要时在 `architecture-decisions.md` ADR-019 追加实现说明）：镜像在保留 RAM 的基址/上限/对齐、加载顺序与校验顺序、失败出口（整机拒绝启动，平台处置）、staging 不映射 guest、RK3588S 内存图预留（真板确认）。
2. 内存/启动影响复核：staging 常驻占用对 2 GiB 内存图、`RAM_SIZE_MIB` 与 TDM/ASIL-D 预算的影响；ELF 缩小与启动期 CRC 校验开销记录。
3. 认证证据收口：AOU 条目（staging 预置可信性、启动期校验、重载共用校验、staging 不可见）、需求 ID/E1 对账、unsafe 清单与 `fp-audit`/`traceability` 报告、`platform-trait-freeze.md` 确认不变或 EVOLUTION 记录。
4. Phase 2 前置清单新增项逐项列明并标注「真板待验」，不写成已满足。

闭合判据：

- `docs` 与 `murus`/`guests` 文档无漂移；ADR-019 状态与实现说明齐全；`make check` 全绿。
- 受影响场景全绿（M6–M8 证据链可复跑）；Phase 2 前置清单新增项已列且未虚假勾选。
- 交付摘要含：改动文件清单、逐项验证命令原文与关键输出、未完成项。

## 4. 不排期（明确不做，保持诚实标注）

1. 真实 RTOS / Android 用户态替换：本 ADR 只要求镜像源模型支持任意 MURU 镜像与 4 份独立镜像；真实 OS 替换仍按 Phase 2 前置清单（「真实 Linux/Android guest 替换占位镜像」）与后续阶段执行。
2. 镜像期望哈希白名单、签名验证、Secure Boot、安全岛验签：留 Phase 2 安全决策与证据门（ADR-019 备选已记）。
3. EL2 读存储/文件系统加载器、QEMU fw_cfg DMA 拉取：不采用（ADR-019 备选已记）。
4. 运行时 TOML/动态配置解析：不采用（INV-3）。
5. 真板具体地址、时钟/pinmux、引导器实现细节：Phase 2 真板核对。

## 5. 路径与仓库落点速查（2026-12-28 文档整理后）

| 文档/文件 | 现位置（最终路径） | 备注 |
| --- | --- | --- |
| ADR 总表 | `docs/murus-archive/design/architecture-decisions.md` | ADR-019 追加在 ADR-018 之后 |
| 愿景/路线图 | `docs/murus-archive/design/project-vision.md` | 追加 M6–M9 与 4-VM 表说明 |
| Phase 2 前置 | `docs/murus-archive/design/phase2-preflight.md` | 新增引导器/分区加载条目 |
| AOU 假设 | `docs/murus-archive/design/aou-assumptions.md` | 追加 staging/校验/重载 AOU |
| 需求与追踪 | `docs/murus-archive/design/requirements.md`、`docs/murus-archive/design/traceability-report.md` | 新需求 ID 与 E1 对账 |
| 冻结记录 | `docs/murus-archive/design/platform-trait-freeze.md`、`docs/murus-archive/design/architecture-freeze.md` | 不改冻结历史，只追加说明 |
| 历史重构包 | `docs/murus-archive/refactor-2026-12-22/` | 仅历史证据，ADR 不链接、不修改 |
| murus 产品文档 | `murus/doc/README.md`、`murus/doc/user/{quickstart,scenarios,console,troubleshooting}.md` | 仍留在 murus 仓库 |
| murus 仓库根文档 | `murus/README.md`、`CONTRIBUTING.md`、`NOTES.md`、`CHANGELOG.md` | 按批次更新 |
| guests 文档 | `guests/README.md` | 4 镜像构建说明 |
| 本 ADR 草案 | `doc/ADR-019-四VM四种独立系统镜像-草案.md`（工作区起草区） | 合入 docs 后不保留副本 |

## 6. 交付与提交建议

- 仓库内提交（各仓库 `develop`，不 amend、不 force push、不动 git config）：
  - docs：`docs(adr): add ADR-019 four distinct VM images`（含同步文档与迁移路径）。
  - 前置清理（M6 前）：`murus`/`guests`/`service-vm` 各自一次，如 `refactor(artifacts): rename milestone artifact dir to tarball/artifacts`（目录名按实施定案）；`docs` 同步现行操作指引。
  - murus：按里程碑分提交，如 `feat(images): externalize guest images to staging sources`（M6）、`feat(scenarios): run 4-VM reference with per-role images`（M8）。
  - guests：`feat(images): build per-role guest images`（M7）；`service-vm` 如涉及载荷拆分单独提交。
- 推送按既有双远端纪律（github + gitee），推送后用 `git ls-remote` 复验分支与标签到位。
- 交付摘要须包含：各仓库改动文件清单、每项验证命令原文（POSIX 通用式）+ 期望 rc 语义 + 关键输出行、未完成项与原因。
