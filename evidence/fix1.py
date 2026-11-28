P="/home/nikos/Home/Documents/Hypervisor/review/findings/20261128-milestone-regression-concurrency.md"
s=open(P).read()
subs=[
 ("5/5 次 rc=0、stdout 601 字节、stderr 0",
  "5/5 次 rc=0、stdout 599~601 字节／18 行、stderr 0 字节"),
 ("机制链：SPSel 复位为 0（用 SP_EL0）且 QEMU cortex-a72 复位后 SP=0 → `bl murus_early_abort` 的序言以 `sp` 为基做入栈（形如 `stp …, [sp,#-0x10]!`，地址回绕为 0xFFFF_FFFF_FFFF_FFF0）→ EL1 数据异常 → VBAR_EL1=0 → 落到偏移 0x200（RRYXCL 的 Current-EL／SP_ELx sync 项，与实测 pc 一致）→ 无向量内容可用 → 死循环",
  "机制链：QEMU arm_cpu_reset 对 AArch64 以 EL1h 进入（SPSel=1、PSTATE 全屏蔽），但 SP_EL1 复位值为 0，实测 hbreak 处 `sp=0x0` → `bl murus_early_abort` 的序言以 `sp` 为基做入栈（形如 `stp …, [sp,#-0x10]!`）→ 栈地址回绕为 0xFFFF_FFFF_FFFF_FFF0，不在 virt 机器任何 RAM／设备区 → EL1 同步数据异常 → VBAR_EL1=0 → 落到偏移 0x200（RRYXCL 的 `Current EL using SP_ELx` sync 项，与实测 pc=0x200 完全一致）→ 该地址无有效向量处理程序 → 死循环，串口 0 字节"),
]
for a,b in subs:
    assert s.count(a)==1, (a[:40], s.count(a))
    s=s.replace(a,b)
open(P,"w").write(s)
print("patched", len(subs))
