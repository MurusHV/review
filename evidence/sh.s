    .text
    .globl _start
_start:
    mov   x8, #0x26
    movk  x8, #2, lsl #16
    adrp  x10, block
    add   x10, x10, :lo12:block
    str   x8, [x10]
    mov   x11, #42
    str   x11, [x10, #8]
    mov   x0, #0x18
    mov   x1, x10
    hlt   #0xf000
1:  b 1b
    .section .data
    .balign 16
block:
    .space 16
