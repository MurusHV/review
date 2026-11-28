#![no_std]
#![no_main]
use core::panic::PanicInfo;
#[panic_handler]
fn p(_: &PanicInfo) -> ! { loop { core::hint::spin_loop(); } }
core::arch::global_asm!(r#"
    .section .text.boot, "ax"
    .global _start
_start:
    msr spsel, #1
    ldr x0, =__stack_top
    mov sp, x0
    mov x1, #0x26
    movk x1, #0x2, lsl #16
    mov x0, #0x18
    hlt #0xf000
    1: b 1b
    .size _start, . - _start
    .balign 8
    .section .rodata, "a"
BLK:
    .quad 0x20026
    .quad 7
"#);
