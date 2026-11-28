    .text
    .globl _start
_start:
    mrs   x2, id_aa64mmfr1_el1
    mrs   x4, id_aa64mmfr0_el1
    mrs   x5, id_aa64pfr0_el1
    adrp  x3, tbl
    add   x3, x3, :lo12:tbl
    str   x2, [x3, #0]
    str   x4, [x3, #8]
    str   x5, [x3, #16]
    nop                    /* bp here */
1:  b     1b
    .balign 16
tbl:
    .space 64
