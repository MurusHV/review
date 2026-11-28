
target/aarch64-unknown-none/release/murus:	file format elf64-littleaarch64

Disassembly of section .text:

0000000040080f88 <memset>:
40080f88:      	mov	x3, x0
40080f8c:      	cbz	x2, 0x40080f9c <memset+0x14>
40080f90:      	strb	w1, [x3], #0x1
40080f94:      	subs	x2, x2, #0x1
40080f98:      	b.ne	0x40080f90 <memset+0x8>
40080f9c:      	ret

0000000040080fa0 <memcpy>:
40080fa0:      	mov	x3, x0
40080fa4:      	cbz	x2, 0x40080fb8 <memcpy+0x18>
40080fa8:      	ldrb	w4, [x1], #0x1
40080fac:      	strb	w4, [x3], #0x1
40080fb0:      	subs	x2, x2, #0x1
40080fb4:      	b.ne	0x40080fa8 <memcpy+0x8>
40080fb8:      	ret

0000000040080fbc <memmove>:
40080fbc:      	mov	x3, x0
40080fc0:      	cbz	x2, 0x40080ff8 <memmove+0x3c>
40080fc4:      	cmp	x0, x1
40080fc8:      	b.hi	0x40080fe0 <memmove+0x24>
40080fcc:      	ldrb	w4, [x1], #0x1
40080fd0:      	strb	w4, [x3], #0x1
40080fd4:      	subs	x2, x2, #0x1
40080fd8:      	b.ne	0x40080fcc <memmove+0x10>
40080fdc:      	ret
40080fe0:      	add	x1, x1, x2
40080fe4:      	add	x3, x3, x2
40080fe8:      	ldrb	w4, [x1, #-0x1]!
40080fec:      	strb	w4, [x3, #-0x1]!
40080ff0:      	subs	x2, x2, #0x1
40080ff4:      	b.ne	0x40080fe8 <memmove+0x2c>
40080ff8:      	ret

0000000040080ffc <memcmp>:
40080ffc:      	cbz	x2, 0x40081018 <memcmp+0x1c>
40081000:      	ldrb	w3, [x0], #0x1
40081004:      	ldrb	w4, [x1], #0x1
40081008:      	cmp	w3, w4
4008100c:      	b.ne	0x40081020 <memcmp+0x24>
40081010:      	subs	x2, x2, #0x1
40081014:      	b.ne	0x40081000 <memcmp+0x4>
40081018:      	mov	w0, #0x0                // =0
4008101c:      	ret
40081020:      	sub	w0, w3, w4
40081024:      	ret

0000000040081028 <restore_and_eret>:
40081028:      	mov	x30, x0
4008102c:      	ldp	x0, x1, [x30]
40081030:      	ldp	x2, x3, [x30, #0x10]
40081034:      	ldp	x4, x5, [x30, #0x20]
40081038:      	ldp	x6, x7, [x30, #0x30]
4008103c:      	ldp	x8, x9, [x30, #0x40]
40081040:      	ldp	x10, x11, [x30, #0x50]
40081044:      	ldp	x12, x13, [x30, #0x60]
40081048:      	ldp	x14, x15, [x30, #0x70]
4008104c:      	ldp	x16, x17, [x30, #0x80]
40081050:      	ldp	x18, x19, [x30, #0x90]
40081054:      	ldp	x20, x21, [x30, #0xa0]
40081058:      	ldp	x22, x23, [x30, #0xb0]
4008105c:      	ldp	x24, x25, [x30, #0xc0]
40081060:      	ldp	x26, x27, [x30, #0xd0]
40081064:      	ldp	x28, x29, [x30, #0xe0]
40081068:      	ldr	x30, [x30, #0xf0]
4008106c:      	eret

0000000040081070 <sync_lower_el>:
40081070:      	str	x30, [sp, #-0x10]!
40081074:      	adrp	x30, 0x40084000 <__bss_start>
40081078:      	ldr	x30, [x30]
4008107c:      	stp	x0, x1, [x30]
40081080:      	stp	x2, x3, [x30, #0x10]
40081084:      	stp	x4, x5, [x30, #0x20]
40081088:      	stp	x6, x7, [x30, #0x30]
4008108c:      	stp	x8, x9, [x30, #0x40]
40081090:      	stp	x10, x11, [x30, #0x50]
40081094:      	stp	x12, x13, [x30, #0x60]
40081098:      	stp	x14, x15, [x30, #0x70]
4008109c:      	stp	x16, x17, [x30, #0x80]
400810a0:      	stp	x18, x19, [x30, #0x90]
400810a4:      	stp	x20, x21, [x30, #0xa0]
400810a8:      	stp	x22, x23, [x30, #0xb0]
400810ac:      	stp	x24, x25, [x30, #0xc0]
400810b0:      	stp	x26, x27, [x30, #0xd0]
400810b4:      	stp	x28, x29, [x30, #0xe0]
400810b8:      	ldr	x1, [sp], #0x10
400810bc:      	str	x1, [x30, #0xf0]
400810c0:      	ldr	x1, 0x40081138 <irq_lower_el+0x64>
400810c4:      	mov	sp, x1
400810c8:      	mov	x0, x30
400810cc:      	bl	0x40082374 <hv_sync_handler>
400810d0:      	b	0x400810d0 <sync_lower_el+0x60>

00000000400810d4 <irq_lower_el>:
400810d4:      	str	x30, [sp, #-0x10]!
400810d8:      	adrp	x30, 0x40084000 <__bss_start>
400810dc:      	ldr	x30, [x30]
400810e0:      	stp	x0, x1, [x30]
400810e4:      	stp	x2, x3, [x30, #0x10]
400810e8:      	stp	x4, x5, [x30, #0x20]
400810ec:      	stp	x6, x7, [x30, #0x30]
400810f0:      	stp	x8, x9, [x30, #0x40]
400810f4:      	stp	x10, x11, [x30, #0x50]
400810f8:      	stp	x12, x13, [x30, #0x60]
400810fc:      	stp	x14, x15, [x30, #0x70]
40081100:      	stp	x16, x17, [x30, #0x80]
40081104:      	stp	x18, x19, [x30, #0x90]
40081108:      	stp	x20, x21, [x30, #0xa0]
4008110c:      	stp	x22, x23, [x30, #0xb0]
40081110:      	stp	x24, x25, [x30, #0xc0]
40081114:      	stp	x26, x27, [x30, #0xd0]
40081118:      	stp	x28, x29, [x30, #0xe0]
4008111c:      	ldr	x1, [sp], #0x10
40081120:      	str	x1, [x30, #0xf0]
40081124:      	ldr	x1, 0x40081138 <irq_lower_el+0x64>
40081128:      	mov	sp, x1
4008112c:      	mov	x0, x30
40081130:      	bl	0x40082068 <hv_irq_handler>
40081134:      	b	0x40081134 <irq_lower_el+0x60>
40081138: 00 00 18 40  	.word	0x40180000
4008113c: 00 00 00 00  	.word	0x00000000

0000000040081140 <_RNvCs5fGHjzWXRav_7___rustc17rust_begin_unwind>:
40081140:      	sub	sp, sp, #0x30
40081144:      	stp	x30, x19, [sp, #0x20]
40081148:      	nop
4008114c:      	adr	x1, 0x40082808
40081150:      	mov	w2, #0xc                // =12
40081154:      	mov	x19, x0
40081158:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
4008115c:      	ldr	x19, [x19, #0x8]
40081160:      	nop
40081164:      	adr	x1, 0x40082818
40081168:      	mov	w2, #0x4                // =4
4008116c:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
40081170:      	ldp	x1, x2, [x19]
40081174:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
40081178:      	nop
4008117c:      	adr	x1, 0x40082824
40081180:      	mov	w2, #0x1                // =1
40081184:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
40081188:      	ldr	w9, [x19, #0x10]
4008118c:      	mov	x10, #-0x3333333333333334 // =-3689348814741910324
40081190:      	mov	w8, #0x13               // =19
40081194:      	movk	x10, #0xcccd
40081198:      	mov	w11, #0xa               // =10
4008119c:      	add	x12, sp, #0x8
400811a0:      	str	wzr, [sp, #0x18]
400811a4:      	stp	xzr, xzr, [sp, #0x8]
400811a8:      	cmp	x8, #0x13
400811ac:      	b.hi	0x40081224 <_RNvCs5fGHjzWXRav_7___rustc17rust_begin_unwind+0xe4>
400811b0:      	umulh	x13, x9, x10
400811b4:      	cmp	x9, #0x9
400811b8:      	lsr	x13, x13, #3
400811bc:      	msub	w14, w13, w11, w9
400811c0:      	orr	w9, w14, #0x30
400811c4:      	strb	w9, [x12, x8]
400811c8:      	sub	x8, x8, #0x1
400811cc:      	mov	x9, x13
400811d0:      	b.hi	0x400811a8 <_RNvCs5fGHjzWXRav_7___rustc17rust_begin_unwind+0x68>
400811d4:      	mov	w9, #0x18               // =24
400811d8:      	add	x8, x8, #0x1
400811dc:      	add	x10, sp, #0x8
400811e0:      	movk	w9, #0x900, lsl #16
400811e4:      	mov	w11, #0x9000000         // =150994944
400811e8:      	ldrb	w12, [x10, x8]
400811ec:      	ldr	w13, [x9]
400811f0:      	tbz	w13, #0x5, 0x400811fc <_RNvCs5fGHjzWXRav_7___rustc17rust_begin_unwind+0xbc>
400811f4:      	isb
400811f8:      	b	0x400811ec <_RNvCs5fGHjzWXRav_7___rustc17rust_begin_unwind+0xac>
400811fc:      	add	x8, x8, #0x1
40081200:      	str	w12, [x11]
40081204:      	cmp	x8, #0x14
40081208:      	b.ne	0x400811e8 <_RNvCs5fGHjzWXRav_7___rustc17rust_begin_unwind+0xa8>
4008120c:      	nop
40081210:      	adr	x1, 0x40082825
40081214:      	mov	w2, #0x2                // =2
40081218:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
4008121c:      	isb
40081220:      	b	0x4008121c <_RNvCs5fGHjzWXRav_7___rustc17rust_begin_unwind+0xdc>
40081224:      	nop
40081228:      	adr	x0, 0x400827f0
4008122c:      	bl	0x40081a04 <_RNvNtCs7lSJcZ2xHH9_4core9panicking18panic_bounds_check>

0000000040081230 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform10guest_stub>:
40081230:      	nop
40081234:      	adr	x0, 0x40082ba4
40081238:      	mov	w1, #0x1c               // =28
4008123c:      	ret

0000000040081240 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform13memory_layout>:
40081240:      	nop
40081244:      	adr	x0, 0x40082828
40081248:      	ret

000000004008124c <murus_early_abort>:
4008124c:      	str	x30, [sp, #-0x20]!
40081250:      	stp	x20, x19, [sp, #0x10]
40081254:      	mov	w20, #0x18              // =24
40081258:      	nop
4008125c:      	adr	x1, 0x40082858
40081260:      	mov	w2, #0x2e               // =46
40081264:      	mov	x19, x0
40081268:      	movk	w20, #0x900, lsl #16
4008126c:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
40081270:      	mov	w8, #0x10               // =16
40081274:      	mov	w9, #0x9000000          // =150994944
40081278:      	sub	x10, x8, #0x1
4008127c:      	mov	w12, #0x30              // =48
40081280:      	ldr	w14, [x20]
40081284:      	lsl	x11, x10, #2
40081288:      	lsr	x11, x19, x11
4008128c:      	and	w13, w11, #0xf
40081290:      	bfxil	w12, w11, #0, #4
40081294:      	add	w11, w13, #0x57
40081298:      	cmp	w13, #0xa
4008129c:      	csel	w11, w12, w11, lo
400812a0:      	tbz	w14, #0x5, 0x400812b0 <murus_early_abort+0x64>
400812a4:      	isb
400812a8:      	ldr	w12, [x20]
400812ac:      	tbnz	w12, #0x5, 0x400812a4 <murus_early_abort+0x58>
400812b0:      	cmp	x8, #0x1
400812b4:      	mov	x8, x10
400812b8:      	str	w11, [x9]
400812bc:      	b.hi	0x40081278 <murus_early_abort+0x2c>
400812c0:      	nop
400812c4:      	adr	x1, 0x40082886
400812c8:      	mov	w2, #0x3                // =3
400812cc:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
400812d0:      	isb
400812d4:      	b	0x400812d0 <murus_early_abort+0x84>

00000000400812d8 <murus_platform_run>:
400812d8:      	str	x30, [sp, #-0x10]!
400812dc:      	bl	0x40081c28 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot3run>

00000000400812e0 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_>:
400812e0:      	stp	x29, x30, [sp, #-0x50]!
400812e4:      	stp	x26, x25, [sp, #0x10]
400812e8:      	stp	x24, x23, [sp, #0x20]
400812ec:      	stp	x22, x21, [sp, #0x30]
400812f0:      	stp	x20, x19, [sp, #0x40]
400812f4:      	mov	x29, sp
400812f8:      	ldr	w22, [x1, #0x10]
400812fc:      	ldp	x19, x20, [x0]
40081300:      	tst	w22, #0x18000000
40081304:      	b.eq	0x4008155c <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x27c>
40081308:      	tbnz	w22, #0x1c, 0x4008133c <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x5c>
4008130c:      	cmp	x20, #0x20
40081310:      	b.hs	0x400813ac <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0xcc>
40081314:      	mov	x8, xzr
40081318:      	cbz	x20, 0x40081530 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x250>
4008131c:      	mov	x9, x19
40081320:      	mov	x10, x20
40081324:      	ldrsb	w11, [x9], #0x1
40081328:      	cmn	w11, #0x41
4008132c:      	cinc	x8, x8, gt
40081330:      	subs	x10, x10, #0x1
40081334:      	b.ne	0x40081324 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x44>
40081338:      	b	0x40081530 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x250>
4008133c:      	ldrh	w8, [x1, #0x16]
40081340:      	cbz	x8, 0x400814d8 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x1f8>
40081344:      	add	x10, x19, x20
40081348:      	mov	w11, #0x3               // =3
4008134c:      	mov	x12, x19
40081350:      	mov	x9, x8
40081354:      	mov	x20, xzr
40081358:      	b	0x4008137c <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x9c>
4008135c:      	cmp	w13, #0xef
40081360:      	cinc	x13, x11, hi
40081364:      	add	x13, x12, x13
40081368:      	sub	x12, x13, x12
4008136c:      	subs	x9, x9, #0x1
40081370:      	add	x20, x12, x20
40081374:      	mov	x12, x13
40081378:      	b.eq	0x400813a4 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0xc4>
4008137c:      	cmp	x12, x10
40081380:      	b.eq	0x400813a4 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0xc4>
40081384:      	mov	x13, x12
40081388:      	ldrsb	w14, [x13], #0x1
4008138c:      	tbz	w14, #0x1f, 0x40081368 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x88>
40081390:      	and	w13, w14, #0xff
40081394:      	cmp	w13, #0xe0
40081398:      	b.hs	0x4008135c <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x7c>
4008139c:      	add	x13, x12, #0x2
400813a0:      	b	0x40081368 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x88>
400813a4:      	sub	x8, x8, x9
400813a8:      	b	0x40081530 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x250>
400813ac:      	add	x8, x19, #0x7
400813b0:      	and	x13, x8, #0xfffffffffffffff8
400813b4:      	subs	x8, x13, x19
400813b8:      	sub	x11, x20, x8
400813bc:      	cmp	x13, x19
400813c0:      	mov	x8, xzr
400813c4:      	and	x10, x11, #0x7
400813c8:      	b.eq	0x400813e8 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x108>
400813cc:      	sub	x9, x19, x13
400813d0:      	mov	x12, x19
400813d4:      	ldrsb	w14, [x12], #0x1
400813d8:      	cmn	w14, #0x41
400813dc:      	cinc	x8, x8, gt
400813e0:      	adds	x9, x9, #0x1
400813e4:      	b.lo	0x400813d4 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0xf4>
400813e8:      	lsr	x9, x11, #3
400813ec:      	mov	x12, xzr
400813f0:      	cbz	x10, 0x40081410 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x130>
400813f4:      	and	x11, x11, #0x7ffffffffffffff8
400813f8:      	add	x11, x13, x11
400813fc:      	ldrsb	w14, [x11], #0x1
40081400:      	cmn	w14, #0x41
40081404:      	cinc	x12, x12, gt
40081408:      	subs	x10, x10, #0x1
4008140c:      	b.ne	0x400813fc <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x11c>
40081410:      	add	x8, x12, x8
40081414:      	mov	w10, #0xc0              // =192
40081418:      	mov	x11, #0x1000100010001   // =281479271743489
4008141c:      	b	0x40081448 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x168>
40081420:      	lsr	x16, x15, #8
40081424:      	and	x15, x15, #0xff00ff00ff00ff
40081428:      	add	x13, x12, x13
4008142c:      	sub	x9, x9, x14
40081430:      	and	x16, x16, #0xff00ff00ff00ff
40081434:      	add	x15, x16, x15
40081438:      	mul	x16, x15, x11
4008143c:      	and	x15, x14, #0x3
40081440:      	add	x8, x8, x16, lsr #48
40081444:      	cbnz	x15, 0x400814e4 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x204>
40081448:      	cbz	x9, 0x40081530 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x250>
4008144c:      	cmp	x9, #0xc0
40081450:      	mov	x12, x13
40081454:      	mov	x15, xzr
40081458:      	csel	x14, x9, x10, lo
4008145c:      	lsl	x13, x14, #3
40081460:      	ands	x16, x13, #0x7e0
40081464:      	b.eq	0x40081420 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x140>
40081468:      	add	x16, x12, x16
4008146c:      	mov	x17, x12
40081470:      	ldp	x18, x0, [x17]
40081474:      	ldp	x2, x3, [x17, #0x10]
40081478:      	add	x17, x17, #0x20
4008147c:      	cmp	x17, x16
40081480:      	mvn	x4, x18
40081484:      	mvn	x5, x0
40081488:      	mvn	x6, x2
4008148c:      	lsr	x4, x4, #7
40081490:      	lsr	x5, x5, #7
40081494:      	lsr	x6, x6, #7
40081498:      	mvn	x7, x3
4008149c:      	lsr	x7, x7, #7
400814a0:      	orr	x18, x4, x18, lsr #6
400814a4:      	orr	x0, x5, x0, lsr #6
400814a8:      	orr	x2, x6, x2, lsr #6
400814ac:      	orr	x3, x7, x3, lsr #6
400814b0:      	and	x18, x18, #0x101010101010101
400814b4:      	and	x0, x0, #0x101010101010101
400814b8:      	and	x2, x2, #0x101010101010101
400814bc:      	add	x15, x18, x15
400814c0:      	add	x18, x2, x0
400814c4:      	add	x15, x18, x15
400814c8:      	and	x18, x3, #0x101010101010101
400814cc:      	add	x15, x18, x15
400814d0:      	b.ne	0x40081470 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x190>
400814d4:      	b	0x40081420 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x140>
400814d8:      	mov	x20, xzr
400814dc:      	sub	x8, x8, xzr
400814e0:      	b	0x40081530 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x250>
400814e4:      	and	x9, x14, #0xfc
400814e8:      	lsl	x10, x15, #3
400814ec:      	mov	x11, xzr
400814f0:      	add	x9, x12, x9, lsl #3
400814f4:      	ldr	x12, [x9], #0x8
400814f8:      	subs	x10, x10, #0x8
400814fc:      	mvn	x13, x12
40081500:      	lsr	x13, x13, #7
40081504:      	orr	x12, x13, x12, lsr #6
40081508:      	and	x12, x12, #0x101010101010101
4008150c:      	add	x11, x12, x11
40081510:      	b.ne	0x400814f4 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x214>
40081514:      	lsr	x9, x11, #8
40081518:      	and	x10, x11, #0xff00ff00ff00ff
4008151c:      	and	x9, x9, #0xff00ff00ff00ff
40081520:      	add	x9, x9, x10
40081524:      	mov	x10, #0x1000100010001   // =281479271743489
40081528:      	mul	x9, x9, x10
4008152c:      	add	x8, x8, x9, lsr #48
40081530:      	ldrh	w9, [x1, #0x14]
40081534:      	cmp	x8, x9
40081538:      	b.hs	0x4008155c <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x27c>
4008153c:      	ubfx	w10, w22, #29, #2
40081540:      	mov	w23, wzr
40081544:      	sub	w24, w9, w8
40081548:      	cmp	w10, #0x1
4008154c:      	b.gt	0x40081584 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x2a4>
40081550:      	cbz	w10, 0x40081590 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x2b0>
40081554:      	mov	w23, w24
40081558:      	b	0x40081590 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x2b0>
4008155c:      	ldp	x0, x8, [x1]
40081560:      	mov	x1, x19
40081564:      	ldr	x3, [x8, #0x18]
40081568:      	mov	x2, x20
4008156c:      	ldp	x20, x19, [sp, #0x40]
40081570:      	ldp	x22, x21, [sp, #0x30]
40081574:      	ldp	x24, x23, [sp, #0x20]
40081578:      	ldp	x26, x25, [sp, #0x10]
4008157c:      	ldp	x29, x30, [sp], #0x50
40081580:      	br	x3
40081584:      	cmp	w10, #0x2
40081588:      	b.ne	0x40081590 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x2b0>
4008158c:      	ubfx	w23, w24, #1, #15
40081590:      	ldp	x21, x25, [x1]
40081594:      	mov	w26, wzr
40081598:      	and	w8, w26, #0xffff
4008159c:      	cmp	w8, w23, uxth
400815a0:      	b.hs	0x400815c0 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x2e0>
400815a4:      	ldr	x8, [x25, #0x20]
400815a8:      	and	w1, w22, #0x1fffff
400815ac:      	mov	x0, x21
400815b0:      	add	w26, w26, #0x1
400815b4:      	blr	x8
400815b8:      	tbz	w0, #0x0, 0x40081598 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x2b8>
400815bc:      	b	0x40081604 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x324>
400815c0:      	ldr	x8, [x25, #0x18]
400815c4:      	mov	x0, x21
400815c8:      	mov	x1, x19
400815cc:      	mov	x2, x20
400815d0:      	blr	x8
400815d4:      	tbnz	w0, #0x0, 0x40081604 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x324>
400815d8:      	mov	w19, wzr
400815dc:      	sub	w20, w24, w23
400815e0:      	and	w8, w19, #0xffff
400815e4:      	cmp	w8, w20, uxth
400815e8:      	b.hs	0x40081620 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x340>
400815ec:      	ldr	x8, [x25, #0x20]
400815f0:      	and	w1, w22, #0x1fffff
400815f4:      	mov	x0, x21
400815f8:      	add	w19, w19, #0x1
400815fc:      	blr	x8
40081600:      	cbz	w0, 0x400815e0 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x300>
40081604:      	mov	w0, #0x1                // =1
40081608:      	ldp	x20, x19, [sp, #0x40]
4008160c:      	ldp	x22, x21, [sp, #0x30]
40081610:      	ldp	x24, x23, [sp, #0x20]
40081614:      	ldp	x26, x25, [sp, #0x10]
40081618:      	ldp	x29, x30, [sp], #0x50
4008161c:      	ret
40081620:      	mov	w0, wzr
40081624:      	b	0x40081608 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_+0x328>

0000000040081628 <_RNvXs1g_NtCs7lSJcZ2xHH9_4core3fmtRDNtB6_5DebugEL_Bx_3fmtB8_>:
40081628:      	ldp	x0, x8, [x0]
4008162c:      	ldr	x2, [x8, #0x18]
40081630:      	br	x2

0000000040081634 <_RNvNtCs7lSJcZ2xHH9_4core9panicking9panic_fmt>:
40081634:      	sub	sp, sp, #0x40
40081638:      	stp	x29, x30, [sp, #0x30]
4008163c:      	add	x29, sp, #0x30
40081640:      	add	x8, sp, #0x8
40081644:      	stp	x0, x1, [sp, #0x8]
40081648:      	add	x0, sp, #0x18
4008164c:      	stp	x8, x2, [sp, #0x18]
40081650:      	mov	w8, #0x1                // =1
40081654:      	strh	w8, [sp, #0x28]
40081658:      	bl	0x40081140 <_RNvCs5fGHjzWXRav_7___rustc17rust_begin_unwind>

000000004008165c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt>:
4008165c:      	sub	sp, sp, #0x80
40081660:      	stp	x29, x30, [sp, #0x20]
40081664:      	stp	x28, x27, [sp, #0x30]
40081668:      	stp	x26, x25, [sp, #0x40]
4008166c:      	stp	x24, x23, [sp, #0x50]
40081670:      	stp	x22, x21, [sp, #0x60]
40081674:      	stp	x20, x19, [sp, #0x70]
40081678:      	add	x29, sp, #0x20
4008167c:      	ldr	x9, [x0]
40081680:      	nop
40081684:      	adr	x8, 0x400828e0
40081688:      	cmp	x9, #0x3e8
4008168c:      	b.lo	0x400817d4 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x178>
40081690:      	mov	x11, #0x594b            // =22859
40081694:      	add	x10, sp, #0xc
40081698:      	mov	w16, #0x967f            // =38527
4008169c:      	movk	x11, #0x3886, lsl #16
400816a0:      	mov	w24, #0x14              // =20
400816a4:      	mov	w12, #0x2710            // =10000
400816a8:      	movk	x11, #0xc5d6, lsl #32
400816ac:      	mov	w13, #0x147b            // =5243
400816b0:      	add	x14, x10, #0x13
400816b4:      	movk	x11, #0x346d, lsl #48
400816b8:      	mov	w15, #0x64              // =100
400816bc:      	movk	w16, #0x98, lsl #16
400816c0:      	mov	x17, x9
400816c4:      	umulh	x10, x17, x11
400816c8:      	add	x3, x14, x24
400816cc:      	cmp	x17, x16
400816d0:      	sub	x24, x24, #0x4
400816d4:      	lsr	x10, x10, #11
400816d8:      	msub	w18, w10, w12, w17
400816dc:      	mov	x17, x10
400816e0:      	ubfx	w0, w18, #2, #14
400816e4:      	mul	w0, w0, w13
400816e8:      	lsr	w0, w0, #17
400816ec:      	msub	w18, w0, w15, w18
400816f0:      	add	x0, x8, w0, uxtw #1
400816f4:      	ldrb	w2, [x0]
400816f8:      	ldrb	w0, [x0, #0x1]
400816fc:      	add	x18, x8, w18, uxth #1
40081700:      	sturb	w2, [x3, #-0x17]
40081704:      	ldrb	w2, [x18]
40081708:      	ldrb	w18, [x18, #0x1]
4008170c:      	sturb	w0, [x3, #-0x16]
40081710:      	sturb	w2, [x3, #-0x15]
40081714:      	sturb	w18, [x3, #-0x14]
40081718:      	b.hi	0x400816c4 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x68>
4008171c:      	cmp	x10, #0x9
40081720:      	b.ls	0x40081764 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x108>
40081724:      	ubfx	w11, w10, #2, #14
40081728:      	mov	w12, #0x147b            // =5243
4008172c:      	add	x14, sp, #0xc
40081730:      	add	x15, x14, x24
40081734:      	mul	w11, w11, w12
40081738:      	mov	w12, #0x64              // =100
4008173c:      	lsr	w11, w11, #17
40081740:      	msub	w10, w11, w12, w10
40081744:      	sub	x12, x24, #0x2
40081748:      	mov	x24, x12
4008174c:      	add	x10, x8, w10, uxth #1
40081750:      	ldrb	w13, [x10]
40081754:      	ldrb	w10, [x10, #0x1]
40081758:      	strb	w13, [x14, x12]
4008175c:      	sturb	w10, [x15, #-0x1]
40081760:      	mov	x10, x11
40081764:      	cbz	x9, 0x4008176c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x110>
40081768:      	cbz	x10, 0x40081780 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x124>
4008176c:      	add	x8, x8, x10, lsl #1
40081770:      	sub	x24, x24, #0x1
40081774:      	add	x9, sp, #0xc
40081778:      	ldrb	w8, [x8, #0x1]
4008177c:      	strb	w8, [x9, x24]
40081780:      	ldr	w26, [x1, #0x10]
40081784:      	mov	w8, #0x14               // =20
40081788:      	ldrh	w27, [x1, #0x14]
4008178c:      	sub	x19, x8, x24
40081790:      	add	x25, sp, #0xc
40081794:      	and	x8, x26, #0x200000
40081798:      	ubfx	w20, w26, #23, #1
4008179c:      	add	x28, x19, x8, lsr #21
400817a0:      	cmp	w8, #0x0
400817a4:      	mov	w8, #0x2b               // =43
400817a8:      	csinv	w21, w8, wzr, ne
400817ac:      	cmp	x28, x27
400817b0:      	b.hs	0x400817e8 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x18c>
400817b4:      	tbnz	w26, #0x18, 0x4008181c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x1c0>
400817b8:      	ubfx	w8, w26, #29, #2
400817bc:      	sub	w27, w27, w28
400817c0:      	cmp	w8, #0x1
400817c4:      	b.gt	0x40081884 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x228>
400817c8:      	cbnz	w8, 0x400818c0 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x264>
400817cc:      	mov	w28, wzr
400817d0:      	b	0x400818c4 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x268>
400817d4:      	mov	w24, #0x14              // =20
400817d8:      	mov	x10, x9
400817dc:      	cmp	x10, #0x9
400817e0:      	b.hi	0x40081724 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0xc8>
400817e4:      	b	0x40081764 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x108>
400817e8:      	ldp	x22, x23, [x1]
400817ec:      	mov	w2, w21
400817f0:      	mov	x3, x20
400817f4:      	mov	x0, x22
400817f8:      	mov	x1, x23
400817fc:      	bl	0x4008198c <_RNvNvMsa_NtCs7lSJcZ2xHH9_4core3fmtNtB7_9Formatter12pad_integral12write_prefix>
40081800:      	tbnz	w0, #0x0, 0x40081928 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2cc>
40081804:      	ldr	x8, [x23, #0x18]
40081808:      	add	x1, x25, x24
4008180c:      	mov	x0, x22
40081810:      	mov	x2, x19
40081814:      	blr	x8
40081818:      	b	0x4008192c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2d0>
4008181c:      	ldp	x23, x26, [x1, #0x8]
40081820:      	mov	w8, #-0x60200000        // =-1612709888
40081824:      	ldr	x22, [x1]
40081828:      	str	x1, [sp]
4008182c:      	mov	w2, w21
40081830:      	mov	x3, x20
40081834:      	and	w8, w26, w8
40081838:      	mov	x0, x22
4008183c:      	orr	w8, w8, #0x30
40081840:      	orr	w8, w8, #0x20000000
40081844:      	str	w8, [x1, #0x10]
40081848:      	mov	x1, x23
4008184c:      	bl	0x4008198c <_RNvNvMsa_NtCs7lSJcZ2xHH9_4core3fmtNtB7_9Formatter12pad_integral12write_prefix>
40081850:      	tbnz	w0, #0x0, 0x40081928 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2cc>
40081854:      	mov	w20, wzr
40081858:      	sub	w21, w27, w28
4008185c:      	and	w8, w20, #0xffff
40081860:      	cmp	w8, w21, uxth
40081864:      	b.hs	0x40081898 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x23c>
40081868:      	ldr	x8, [x23, #0x20]
4008186c:      	mov	x0, x22
40081870:      	mov	w1, #0x30               // =48
40081874:      	add	w20, w20, #0x1
40081878:      	blr	x8
4008187c:      	tbz	w0, #0x0, 0x4008185c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x200>
40081880:      	b	0x40081928 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2cc>
40081884:      	cmp	w8, #0x2
40081888:      	mov	w28, w27
4008188c:      	b.ne	0x400818c4 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x268>
40081890:      	ubfx	w28, w27, #1, #15
40081894:      	b	0x400818c4 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x268>
40081898:      	ldr	x8, [x23, #0x18]
4008189c:      	add	x1, x25, x24
400818a0:      	mov	x0, x22
400818a4:      	mov	x2, x19
400818a8:      	blr	x8
400818ac:      	tbnz	w0, #0x0, 0x40081928 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2cc>
400818b0:      	ldr	x8, [sp]
400818b4:      	mov	w0, wzr
400818b8:      	str	x26, [x8, #0x10]
400818bc:      	b	0x4008192c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2d0>
400818c0:      	mov	w28, w27
400818c4:      	ldp	x22, x23, [x1]
400818c8:      	mov	w25, wzr
400818cc:      	and	w8, w25, #0xffff
400818d0:      	cmp	w8, w28, uxth
400818d4:      	b.hs	0x400818f4 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x298>
400818d8:      	ldr	x8, [x23, #0x20]
400818dc:      	and	w1, w26, #0x1fffff
400818e0:      	mov	x0, x22
400818e4:      	add	w25, w25, #0x1
400818e8:      	blr	x8
400818ec:      	tbz	w0, #0x0, 0x400818cc <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x270>
400818f0:      	b	0x40081928 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2cc>
400818f4:      	mov	x0, x22
400818f8:      	mov	x1, x23
400818fc:      	mov	w2, w21
40081900:      	mov	x3, x20
40081904:      	bl	0x4008198c <_RNvNvMsa_NtCs7lSJcZ2xHH9_4core3fmtNtB7_9Formatter12pad_integral12write_prefix>
40081908:      	tbnz	w0, #0x0, 0x40081928 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2cc>
4008190c:      	ldr	x8, [x23, #0x18]
40081910:      	add	x9, sp, #0xc
40081914:      	mov	x0, x22
40081918:      	add	x1, x9, x24
4008191c:      	mov	x2, x19
40081920:      	blr	x8
40081924:      	tbz	w0, #0x0, 0x4008194c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2f0>
40081928:      	mov	w0, #0x1                // =1
4008192c:      	ldp	x20, x19, [sp, #0x70]
40081930:      	ldp	x22, x21, [sp, #0x60]
40081934:      	ldp	x24, x23, [sp, #0x50]
40081938:      	ldp	x26, x25, [sp, #0x40]
4008193c:      	ldp	x28, x27, [sp, #0x30]
40081940:      	ldp	x29, x30, [sp, #0x20]
40081944:      	add	sp, sp, #0x80
40081948:      	ret
4008194c:      	mov	w19, wzr
40081950:      	sub	w20, w27, w28
40081954:      	and	w8, w19, #0xffff
40081958:      	cmp	w8, w20, uxth
4008195c:      	b.hs	0x40081984 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x328>
40081960:      	ldr	x8, [x23, #0x20]
40081964:      	and	w1, w26, #0x1fffff
40081968:      	mov	x0, x22
4008196c:      	add	w19, w19, #0x1
40081970:      	blr	x8
40081974:      	mov	w8, w0
40081978:      	mov	w0, #0x1                // =1
4008197c:      	tbz	w8, #0x0, 0x40081954 <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2f8>
40081980:      	b	0x4008192c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2d0>
40081984:      	mov	w0, wzr
40081988:      	b	0x4008192c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt+0x2d0>

000000004008198c <_RNvNvMsa_NtCs7lSJcZ2xHH9_4core3fmtNtB7_9Formatter12pad_integral12write_prefix>:
4008198c:      	stp	x29, x30, [sp, #-0x30]!
40081990:      	str	x21, [sp, #0x10]
40081994:      	stp	x20, x19, [sp, #0x20]
40081998:      	mov	x29, sp
4008199c:      	mov	x19, x3
400819a0:      	mov	x20, x1
400819a4:      	cmn	w2, #0x1
400819a8:      	mov	x21, x0
400819ac:      	b.eq	0x400819cc <_RNvNvMsa_NtCs7lSJcZ2xHH9_4core3fmtNtB7_9Formatter12pad_integral12write_prefix+0x40>
400819b0:      	ldr	x8, [x20, #0x20]
400819b4:      	mov	x0, x21
400819b8:      	mov	w1, w2
400819bc:      	blr	x8
400819c0:      	tbz	w0, #0x0, 0x400819cc <_RNvNvMsa_NtCs7lSJcZ2xHH9_4core3fmtNtB7_9Formatter12pad_integral12write_prefix+0x40>
400819c4:      	mov	w0, #0x1                // =1
400819c8:      	b	0x400819f4 <_RNvNvMsa_NtCs7lSJcZ2xHH9_4core3fmtNtB7_9Formatter12pad_integral12write_prefix+0x68>
400819cc:      	cbz	x19, 0x400819f0 <_RNvNvMsa_NtCs7lSJcZ2xHH9_4core3fmtNtB7_9Formatter12pad_integral12write_prefix+0x64>
400819d0:      	ldr	x3, [x20, #0x18]
400819d4:      	mov	x0, x21
400819d8:      	mov	x1, x19
400819dc:      	mov	x2, xzr
400819e0:      	ldp	x20, x19, [sp, #0x20]
400819e4:      	ldr	x21, [sp, #0x10]
400819e8:      	ldp	x29, x30, [sp], #0x30
400819ec:      	br	x3
400819f0:      	mov	w0, wzr
400819f4:      	ldp	x20, x19, [sp, #0x20]
400819f8:      	ldr	x21, [sp, #0x10]
400819fc:      	ldp	x29, x30, [sp], #0x30
40081a00:      	ret

0000000040081a04 <_RNvNtCs7lSJcZ2xHH9_4core9panicking18panic_bounds_check>:
40081a04:      	sub	sp, sp, #0x40
40081a08:      	stp	x29, x30, [sp, #0x30]
40081a0c:      	add	x29, sp, #0x30
40081a10:      	mov	x8, #-0x1               // =-1
40081a14:      	mov	w9, #0x14               // =20
40081a18:      	mov	x2, x0
40081a1c:      	stp	x8, x9, [sp]
40081a20:      	add	x8, sp, #0x8
40081a24:      	nop
40081a28:      	adr	x9, 0x4008165c <_RNvXsi_NtNtNtCs7lSJcZ2xHH9_4core3fmt3num3impjNtB9_7Display3fmt>
40081a2c:      	adrp	x0, 0x40082000 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context15restore_sysregs+0x6c>
40081a30:      	add	x0, x0, #0x7b7
40081a34:      	stp	x8, x9, [sp, #0x10]
40081a38:      	mov	x8, sp
40081a3c:      	add	x1, sp, #0x10
40081a40:      	stp	x8, x9, [sp, #0x20]
40081a44:      	bl	0x40081634 <_RNvNtCs7lSJcZ2xHH9_4core9panicking9panic_fmt>

0000000040081a48 <_RNvNtCs7lSJcZ2xHH9_4core6result13unwrap_failed>:
40081a48:      	sub	sp, sp, #0x50
40081a4c:      	stp	x29, x30, [sp, #0x40]
40081a50:      	add	x29, sp, #0x40
40081a54:      	mov	w8, #0x17               // =23
40081a58:      	nop
40081a5c:      	adr	x9, 0x400812e0 <_RNvXs1i_NtCs7lSJcZ2xHH9_4core3fmtReNtB6_7Display3fmtB8_>
40081a60:      	stp	x0, x8, [sp]
40081a64:      	nop
40081a68:      	adr	x8, 0x400829a8
40081a6c:      	stp	x1, x8, [sp, #0x10]
40081a70:      	mov	x8, sp
40081a74:      	adrp	x0, 0x40082000 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context15restore_sysregs+0x6c>
40081a78:      	add	x0, x0, #0x770
40081a7c:      	stp	x8, x9, [sp, #0x20]
40081a80:      	add	x8, sp, #0x10
40081a84:      	nop
40081a88:      	adr	x9, 0x40081628 <_RNvXs1g_NtCs7lSJcZ2xHH9_4core3fmtRDNtB6_5DebugEL_Bx_3fmtB8_>
40081a8c:      	add	x1, sp, #0x20
40081a90:      	stp	x8, x9, [sp, #0x30]
40081a94:      	bl	0x40081634 <_RNvNtCs7lSJcZ2xHH9_4core9panicking9panic_fmt>

0000000040081a98 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build>:
40081a98:      	str	x30, [sp, #-0x40]!
40081a9c:      	stp	x24, x23, [sp, #0x10]
40081aa0:      	stp	x22, x21, [sp, #0x20]
40081aa4:      	stp	x20, x19, [sp, #0x30]
40081aa8:      	ldr	x23, [x1]
40081aac:      	mov	x19, x0
40081ab0:      	tst	x23, #0x1fffff
40081ab4:      	b.eq	0x40081ac4 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build+0x2c>
40081ab8:      	mov	w8, #0x1                // =1
40081abc:      	strb	w8, [x19, #0x1]
40081ac0:      	b	0x40081b00 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build+0x68>
40081ac4:      	ldr	x24, [x1, #0x8]
40081ac8:      	mov	x21, x1
40081acc:      	cbz	x24, 0x40081af4 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build+0x5c>
40081ad0:      	and	x8, x24, #0x1fffff
40081ad4:      	cbnz	x8, 0x40081af4 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build+0x5c>
40081ad8:      	adds	x8, x24, x23
40081adc:      	b.hs	0x40081aec <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build+0x54>
40081ae0:      	mov	x9, #0x100000000        // =4294967296
40081ae4:      	cmp	x8, x9
40081ae8:      	b.ls	0x40081b18 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build+0x80>
40081aec:      	mov	w8, #0x3                // =3
40081af0:      	b	0x40081af8 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build+0x60>
40081af4:      	mov	w8, #0x2                // =2
40081af8:      	strb	w8, [x19, #0x1]
40081afc:      	mov	w8, #0x1                // =1
40081b00:      	strb	w8, [x19]
40081b04:      	ldp	x20, x19, [sp, #0x30]
40081b08:      	ldp	x22, x21, [sp, #0x20]
40081b0c:      	ldp	x24, x23, [sp, #0x10]
40081b10:      	ldr	x30, [sp], #0x40
40081b14:      	ret
40081b18:      	mov	x20, x2
40081b1c:      	mov	x0, x2
40081b20:      	mov	w1, wzr
40081b24:      	mov	w2, #0x2000             // =8192
40081b28:      	mov	x22, x3
40081b2c:      	bl	0x40080f88 <memset>
40081b30:      	lsr	x8, x23, #30
40081b34:      	add	x9, x22, #0x1, lsl #12  // =0x1000
40081b38:      	ldrb	w10, [x21, #0x11]
40081b3c:      	lsr	x13, x9, #40
40081b40:      	mov	w11, #0x3               // =3
40081b44:      	ldrb	w12, [x21, #0x10]
40081b48:      	add	x8, x20, x8, lsl #3
40081b4c:      	cmp	w10, #0x0
40081b50:      	lsr	x10, x9, #24
40081b54:      	strb	w13, [x8, #0x5]
40081b58:      	lsr	x13, x9, #16
40081b5c:      	strb	w11, [x8]
40081b60:      	and	x11, x9, #0xfffffffff000
40081b64:      	ubfx	x9, x9, #32, #16
40081b68:      	strb	w10, [x8, #0x3]
40081b6c:      	mov	w10, #0x80              // =128
40081b70:      	lsr	x11, x11, #8
40081b74:      	strb	w13, [x8, #0x2]
40081b78:      	csel	x10, xzr, x10, ne
40081b7c:      	ldrb	w13, [x21, #0x12]
40081b80:      	bfi	x10, x12, #2, #4
40081b84:      	mov	x12, #0x700             // =1792
40081b88:      	strb	w11, [x8, #0x1]
40081b8c:      	cmp	w13, #0x0
40081b90:      	mov	w11, #0x700             // =1792
40081b94:      	movk	x12, #0x20, lsl #48
40081b98:      	mov	x13, x8
40081b9c:      	csel	x8, x11, x12, ne
40081ba0:      	mov	w11, #0x41              // =65
40081ba4:      	orr	x8, x8, x11
40081ba8:      	strb	w9, [x13, #0x4]!
40081bac:      	orr	x8, x10, x8
40081bb0:      	lsr	x9, x24, #21
40081bb4:      	strb	wzr, [x13, #0x3]
40081bb8:      	lsr	x10, x8, #8
40081bbc:      	lsr	x11, x8, #48
40081bc0:      	strb	wzr, [x13, #0x2]
40081bc4:      	lsr	x12, x23, #18
40081bc8:      	and	x13, x23, #0xffffffe00000
40081bcc:      	subs	x9, x9, #0x1
40081bd0:      	orr	x13, x13, x8
40081bd4:      	add	x23, x23, #0x200, lsl #12 // =0x200000
40081bd8:      	and	x12, x12, #0xff8
40081bdc:      	lsr	x14, x13, #40
40081be0:      	lsr	x15, x13, #24
40081be4:      	add	x12, x20, x12
40081be8:      	add	x12, x12, #0x1, lsl #12 // =0x1000
40081bec:      	strb	w14, [x12, #0x5]
40081bf0:      	lsr	x14, x13, #16
40081bf4:      	lsr	x13, x13, #32
40081bf8:      	strb	w15, [x12, #0x3]
40081bfc:      	strb	w14, [x12, #0x2]
40081c00:      	strb	w10, [x12, #0x1]
40081c04:      	strb	w8, [x12]
40081c08:      	strb	w13, [x12, #0x4]!
40081c0c:      	strb	wzr, [x12, #0x3]
40081c10:      	strb	w11, [x12, #0x2]
40081c14:      	b.ne	0x40081bc4 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build+0x12c>
40081c18:      	mov	w8, wzr
40081c1c:      	mov	w9, #0x2000             // =8192
40081c20:      	str	x9, [x19, #0x8]
40081c24:      	b	0x40081b00 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build+0x68>

0000000040081c28 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot3run>:
40081c28:      	sub	sp, sp, #0x90
40081c2c:      	str	x30, [sp, #0x40]
40081c30:      	stp	x26, x25, [sp, #0x50]
40081c34:      	stp	x24, x23, [sp, #0x60]
40081c38:      	stp	x22, x21, [sp, #0x70]
40081c3c:      	stp	x20, x19, [sp, #0x80]
40081c40:      	nop
40081c44:      	adr	x1, 0x400829fe
40081c48:      	mov	w2, #0x2c               // =44
40081c4c:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
40081c50:      	nop
40081c54:      	adr	x1, 0x40082a2a
40081c58:      	mov	w2, #0x22               // =34
40081c5c:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
40081c60:      	nop
40081c64:      	adr	x0, 0x40080800 <el2_vector_table>
40081c68:      	msr	VBAR_EL2, x0
40081c6c:      	isb
40081c70:      	mov	w8, #0x39               // =57
40081c74:      	mov	w9, #0x3560             // =13664
40081c78:      	movk	w8, #0x8000, lsl #16
40081c7c:      	mov	w10, #0xff              // =255
40081c80:      	msr	SPSel, #0x1
40081c84:      	msr	HCR_EL2, x8
40081c88:      	msr	VTCR_EL2, x9
40081c8c:      	msr	MAIR_EL2, x10
40081c90:      	isb
40081c94:      	nop
40081c98:      	adr	x19, 0x40085000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot10VM0_STAGE2>
40081c9c:      	mov	w23, #0x50000000        // =1342177280
40081ca0:      	mov	w8, #0x10000000         // =268435456
40081ca4:      	mov	w21, #0x1               // =1
40081ca8:      	mov	w22, #0x60000000        // =1610612736
40081cac:      	mov	x0, sp
40081cb0:      	add	x1, sp, #0x28
40081cb4:      	mov	x2, x19
40081cb8:      	mov	x3, x19
40081cbc:      	stp	x23, x8, [sp, #0x28]
40081cc0:      	strb	w21, [sp, #0x3a]
40081cc4:      	strh	wzr, [sp, #0x38]
40081cc8:      	stp	x22, x8, [sp, #0x10]
40081ccc:      	strb	w21, [sp, #0x22]
40081cd0:      	strh	wzr, [sp, #0x20]
40081cd4:      	bl	0x40081a98 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build>
40081cd8:      	ldrb	w1, [sp, #0x1]
40081cdc:      	ldrb	w0, [sp]
40081ce0:      	nop
40081ce4:      	adr	x2, 0x40082a4c
40081ce8:      	nop
40081cec:      	adr	x3, 0x40082a68
40081cf0:      	bl	0x40081f74 <_RNvMNtCs7lSJcZ2xHH9_4core6resultINtB2_6ResultjNtNtCsbGu38OP9geg_13murus_hv_core6stage211Stage2ErrorE6expectBM_>
40081cf4:      	nop
40081cf8:      	adr	x2, 0x40087000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot10VM1_STAGE2>
40081cfc:      	mov	x0, sp
40081d00:      	add	x1, sp, #0x10
40081d04:      	mov	x3, x2
40081d08:      	bl	0x40081a98 <_RNvMNtCsbGu38OP9geg_13murus_hv_core6stage2NtB2_13Stage2Builder5build>
40081d0c:      	ldrb	w1, [sp, #0x1]
40081d10:      	ldrb	w0, [sp]
40081d14:      	nop
40081d18:      	adr	x2, 0x40082a80
40081d1c:      	nop
40081d20:      	adr	x3, 0x40082a98
40081d24:      	bl	0x40081f74 <_RNvMNtCs7lSJcZ2xHH9_4core6resultINtB2_6ResultjNtNtCsbGu38OP9geg_13murus_hv_core6stage211Stage2ErrorE6expectBM_>
40081d28:      	bl	0x400825fc <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform15init_interrupts>
40081d2c:      	mov	w10, #0x18              // =24
40081d30:      	mov	w8, #0xfffd             // =65533
40081d34:      	nop
40081d38:      	adr	x9, 0x40082ba4
40081d3c:      	movk	w10, #0x5000, lsl #16
40081d40:      	movk	w8, #0x17ff, lsl #16
40081d44:      	str	w8, [x10]
40081d48:      	mov	x12, x9
40081d4c:      	ldrb	w10, [x9, #0x2]
40081d50:      	ldrb	w13, [x12, #0x4]!
40081d54:      	ldrb	w14, [x12, #0x2]
40081d58:      	ldrb	w11, [x9, #0x1]
40081d5c:      	ldrb	w15, [x9]
40081d60:      	ldrb	w16, [x9, #0x3]
40081d64:      	ldrb	w17, [x9, #0x5]
40081d68:      	lsl	x10, x10, #16
40081d6c:      	ldrb	w12, [x12, #0x3]
40081d70:      	lsl	w14, w14, #16
40081d74:      	orr	x11, x15, x11, lsl #8
40081d78:      	ldrb	w18, [x9, #0xd]
40081d7c:      	orr	x10, x10, x16, lsl #24
40081d80:      	orr	w13, w13, w17, lsl #8
40081d84:      	ldrb	w17, [x9, #0x9]
40081d88:      	orr	w12, w14, w12, lsl #24
40081d8c:      	nop
40081d90:      	adr	x24, 0x40089000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot2HV>
40081d94:      	orr	x10, x10, x11
40081d98:      	mov	w25, #0x1000            // =4096
40081d9c:      	mov	x20, x24
40081da0:      	orr	w11, w12, w13
40081da4:      	movk	w25, #0x5000, lsl #16
40081da8:      	add	x0, x24, #0x18
40081dac:      	orr	x10, x10, x11, lsl #32
40081db0:      	mov	x11, x9
40081db4:      	mov	w1, wzr
40081db8:      	mov	w2, #0xf0               // =240
40081dbc:      	str	x10, [x23]
40081dc0:      	ldrb	w12, [x11, #0x8]!
40081dc4:      	ldrb	w13, [x11, #0x3]
40081dc8:      	ldrb	w14, [x11, #0x2]
40081dcc:      	ldrb	w15, [x11, #0x4]!
40081dd0:      	ldrb	w16, [x11, #0x2]
40081dd4:      	ldrb	w11, [x11, #0x3]
40081dd8:      	orr	x12, x12, x17, lsl #8
40081ddc:      	lsl	x14, x14, #16
40081de0:      	orr	w15, w15, w18, lsl #8
40081de4:      	lsl	w16, w16, #16
40081de8:      	orr	x13, x14, x13, lsl #24
40081dec:      	orr	w11, w16, w11, lsl #24
40081df0:      	orr	x12, x13, x12
40081df4:      	ldrb	w13, [x9, #0x11]
40081df8:      	orr	w11, w11, w15
40081dfc:      	orr	x11, x12, x11, lsl #32
40081e00:      	mov	w12, #0x8               // =8
40081e04:      	movk	w12, #0x5000, lsl #16
40081e08:      	str	x11, [x12]
40081e0c:      	ldrb	w12, [x9, #0x15]
40081e10:      	ldrb	w14, [x9, #0x10]!
40081e14:      	ldrb	w15, [x9, #0x3]
40081e18:      	ldrb	w16, [x9, #0x2]
40081e1c:      	ldrb	w17, [x9, #0x4]!
40081e20:      	ldrb	w18, [x9, #0x2]
40081e24:      	ldrb	w9, [x9, #0x3]
40081e28:      	orr	x13, x14, x13, lsl #8
40081e2c:      	lsl	x16, x16, #16
40081e30:      	orr	w12, w17, w12, lsl #8
40081e34:      	lsl	w18, w18, #16
40081e38:      	orr	x14, x16, x15, lsl #24
40081e3c:      	orr	w9, w18, w9, lsl #24
40081e40:      	orr	x13, x14, x13
40081e44:      	orr	w9, w9, w12
40081e48:      	mov	w12, #0x10              // =16
40081e4c:      	orr	x9, x13, x9, lsl #32
40081e50:      	mov	w13, #0x10              // =16
40081e54:      	movk	w12, #0x5000, lsl #16
40081e58:      	movk	w13, #0x6000, lsl #16
40081e5c:      	str	x9, [x12]
40081e60:      	mov	w12, #0x8               // =8
40081e64:      	str	x9, [x13]
40081e68:      	mov	w9, #0x18               // =24
40081e6c:      	movk	w12, #0x6000, lsl #16
40081e70:      	movk	w9, #0x6000, lsl #16
40081e74:      	str	x10, [x22]
40081e78:      	nop
40081e7c:      	adr	x10, 0x40082bc0 <_RNvCs4Nnre6zauvS_18platform_qemu_virt9QEMU_VIRT>
40081e80:      	str	w8, [x9]
40081e84:      	nop
40081e88:      	adr	x8, 0x40082890
40081e8c:      	str	x11, [x12]
40081e90:      	stp	x10, x8, [x24]
40081e94:      	str	x25, [x20, #0x10]!
40081e98:      	bl	0x40080f88 <memset>
40081e9c:      	mov	w26, #0x345             // =837
40081ea0:      	add	x8, x25, #0x7, lsl #12  // =0x7000
40081ea4:      	add	x0, x24, #0x128
40081ea8:      	mov	w1, wzr
40081eac:      	mov	w2, #0x88               // =136
40081eb0:      	stp	x23, x26, [x24, #0x108]
40081eb4:      	stp	xzr, x8, [x24, #0x118]
40081eb8:      	bl	0x40080f88 <memset>
40081ebc:      	ldp	x8, x9, [sp, #0x28]
40081ec0:      	mov	w23, #0x1000            // =4096
40081ec4:      	ldr	x10, [sp, #0x38]
40081ec8:      	movk	w23, #0x6000, lsl #16
40081ecc:      	add	x0, x24, #0x1d8
40081ed0:      	mov	w1, wzr
40081ed4:      	mov	w2, #0xf0               // =240
40081ed8:      	strb	wzr, [x24, #0x1c8]
40081edc:      	stp	x8, x9, [x24, #0x1b0]
40081ee0:      	str	x10, [x24, #0x1c0]
40081ee4:      	str	x23, [x24, #0x1d0]
40081ee8:      	bl	0x40080f88 <memset>
40081eec:      	add	x8, x23, #0x7, lsl #12  // =0x7000
40081ef0:      	add	x0, x24, #0x2e8
40081ef4:      	mov	w1, wzr
40081ef8:      	mov	w2, #0x88               // =136
40081efc:      	str	x22, [x24, #0x2c8]
40081f00:      	str	x26, [x24, #0x2d0]
40081f04:      	str	xzr, [x24, #0x2d8]
40081f08:      	str	x8, [x24, #0x2e0]
40081f0c:      	bl	0x40080f88 <memset>
40081f10:      	ldp	x8, x9, [sp, #0x10]
40081f14:      	nop
40081f18:      	adr	x1, 0x40082ab0
40081f1c:      	ldr	x10, [sp, #0x20]
40081f20:      	mov	w2, #0x39               // =57
40081f24:      	strb	w21, [x24, #0x388]
40081f28:      	str	x8, [x24, #0x370]
40081f2c:      	str	x9, [x24, #0x378]
40081f30:      	str	x10, [x24, #0x380]
40081f34:      	str	xzr, [x24, #0x390]
40081f38:      	strb	wzr, [x24, #0x398]
40081f3c:      	bl	0x40082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>
40081f40:      	and	x8, x19, #0xfffffffff000
40081f44:      	mov	x0, x20
40081f48:      	orr	x8, x8, #0x1000000000000
40081f4c:      	msr	VTTBR_EL2, x8
40081f50:      	isb
40081f54:      	tlbi	vmalls12e1is
40081f58:      	dsb	ish
40081f5c:      	isb
40081f60:      	adrp	x8, 0x40084000 <__bss_start>
40081f64:      	str	x20, [x8]
40081f68:      	bl	0x40081f94 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context15restore_sysregs>
40081f6c:      	mov	x0, x20
40081f70:      	bl	0x40081028 <restore_and_eret>

0000000040081f74 <_RNvMNtCs7lSJcZ2xHH9_4core6resultINtB2_6ResultjNtNtCsbGu38OP9geg_13murus_hv_core6stage211Stage2ErrorE6expectBM_>:
40081f74:      	tbnz	w0, #0x0, 0x40081f7c <_RNvMNtCs7lSJcZ2xHH9_4core6resultINtB2_6ResultjNtNtCsbGu38OP9geg_13murus_hv_core6stage211Stage2ErrorE6expectBM_+0x8>
40081f78:      	ret
40081f7c:      	str	x30, [sp, #-0x10]!
40081f80:      	strb	w1, [sp, #0xc]
40081f84:      	add	x1, sp, #0xc
40081f88:      	mov	x0, x2
40081f8c:      	mov	x2, x3
40081f90:      	bl	0x40081a48 <_RNvNtCs7lSJcZ2xHH9_4core6result13unwrap_failed>

0000000040081f94 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context15restore_sysregs>:
40081f94:      	ldr	x8, [x0, #0x108]
40081f98:      	msr	SP_EL0, x8
40081f9c:      	ldr	x8, [x0, #0x110]
40081fa0:      	msr	SP_EL1, x8
40081fa4:      	ldr	x8, [x0, #0x118]
40081fa8:      	msr	ELR_EL1, x8
40081fac:      	ldr	x8, [x0, #0x120]
40081fb0:      	msr	SPSR_EL1, x8
40081fb4:      	ldr	x8, [x0, #0x128]
40081fb8:      	msr	SCTLR_EL1, x8
40081fbc:      	ldr	x8, [x0, #0x130]
40081fc0:      	msr	TCR_EL1, x8
40081fc4:      	ldr	x8, [x0, #0x138]
40081fc8:      	msr	TTBR0_EL1, x8
40081fcc:      	ldr	x8, [x0, #0x140]
40081fd0:      	msr	TTBR1_EL1, x8
40081fd4:      	ldr	x8, [x0, #0x148]
40081fd8:      	msr	MAIR_EL1, x8
40081fdc:      	ldr	x8, [x0, #0x150]
40081fe0:      	msr	VBAR_EL1, x8
40081fe4:      	ldr	x8, [x0, #0x158]
40081fe8:      	msr	CPACR_EL1, x8
40081fec:      	ldr	x8, [x0, #0x160]
40081ff0:      	msr	MDSCR_EL1, x8
40081ff4:      	ldr	x8, [x0, #0x168]
40081ff8:      	msr	TPIDR_EL0, x8
40081ffc:      	ldr	x8, [x0, #0x170]
40082000:      	msr	TPIDR_EL1, x8
40082004:      	ldr	x8, [x0, #0x178]
40082008:      	msr	TPIDRRO_EL0, x8
4008200c:      	ldr	x8, [x0, #0x180]
40082010:      	msr	CNTV_CTL_EL0, x8
40082014:      	ldr	x8, [x0, #0x188]
40082018:      	msr	CNTV_CVAL_EL0, x8
4008201c:      	ldr	x8, [x0, #0x190]
40082020:      	msr	CNTV_TVAL_EL0, x8
40082024:      	ldr	x8, [x0, #0x198]
40082028:      	msr	CNTKCTL_EL1, x8
4008202c:      	ldr	x8, [x0, #0xf8]
40082030:      	msr	ELR_EL2, x8
40082034:      	ldr	x8, [x0, #0x100]
40082038:      	msr	SPSR_EL2, x8
4008203c:      	ret

0000000040082040 <_RNvXs_NtCsbGu38OP9geg_13murus_hv_core6stage2NtB4_11Stage2ErrorNtNtCs7lSJcZ2xHH9_4core3fmt5Debug3fmt>:
40082040:      	ldrb	w8, [x0]
40082044:      	ldp	x0, x10, [x1]
40082048:      	adrp	x9, 0x40082000 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context15restore_sysregs+0x6c>
4008204c:      	add	x9, x9, #0x820
40082050:      	ldrb	w2, [x9, x8]
40082054:      	nop
40082058:      	adr	x9, 0x40082bc0 <_RNvCs4Nnre6zauvS_18platform_qemu_virt9QEMU_VIRT>
4008205c:      	ldr	x1, [x9, x8, lsl #3]
40082060:      	ldr	x3, [x10, #0x18]
40082064:      	br	x3

0000000040082068 <hv_irq_handler>:
40082068:      	str	x30, [sp, #-0x10]!
4008206c:      	bl	0x40082088 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context12save_sysregs>
40082070:      	nop
40082074:      	adr	x8, 0x40089000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot2HV>
40082078:      	ldp	x0, x9, [x8]
4008207c:      	ldr	x8, [x9, #0x40]
40082080:      	blr	x8
40082084:      	bl	0x40082134 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot11switch_next>

0000000040082088 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context12save_sysregs>:
40082088:      	mrs	x8, ELR_EL2
4008208c:      	str	x8, [x0, #0xf8]
40082090:      	mrs	x8, SPSR_EL2
40082094:      	str	x8, [x0, #0x100]
40082098:      	mrs	x8, SP_EL0
4008209c:      	str	x8, [x0, #0x108]
400820a0:      	mrs	x8, SP_EL1
400820a4:      	str	x8, [x0, #0x110]
400820a8:      	mrs	x8, ELR_EL1
400820ac:      	str	x8, [x0, #0x118]
400820b0:      	mrs	x8, SPSR_EL1
400820b4:      	str	x8, [x0, #0x120]
400820b8:      	mrs	x8, SCTLR_EL1
400820bc:      	str	x8, [x0, #0x128]
400820c0:      	mrs	x8, TCR_EL1
400820c4:      	str	x8, [x0, #0x130]
400820c8:      	mrs	x8, TTBR0_EL1
400820cc:      	str	x8, [x0, #0x138]
400820d0:      	mrs	x8, TTBR1_EL1
400820d4:      	str	x8, [x0, #0x140]
400820d8:      	mrs	x8, MAIR_EL1
400820dc:      	str	x8, [x0, #0x148]
400820e0:      	mrs	x8, VBAR_EL1
400820e4:      	str	x8, [x0, #0x150]
400820e8:      	mrs	x8, CPACR_EL1
400820ec:      	str	x8, [x0, #0x158]
400820f0:      	mrs	x8, MDSCR_EL1
400820f4:      	str	x8, [x0, #0x160]
400820f8:      	mrs	x8, TPIDR_EL0
400820fc:      	str	x8, [x0, #0x168]
40082100:      	mrs	x8, TPIDR_EL1
40082104:      	str	x8, [x0, #0x170]
40082108:      	mrs	x8, TPIDRRO_EL0
4008210c:      	str	x8, [x0, #0x178]
40082110:      	mrs	x8, CNTV_CTL_EL0
40082114:      	str	x8, [x0, #0x180]
40082118:      	mrs	x8, CNTV_CVAL_EL0
4008211c:      	str	x8, [x0, #0x188]
40082120:      	mrs	x8, CNTV_TVAL_EL0
40082124:      	str	x8, [x0, #0x190]
40082128:      	mrs	x8, CNTKCTL_EL1
4008212c:      	str	x8, [x0, #0x198]
40082130:      	ret

0000000040082134 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot11switch_next>:
40082134:      	stp	x30, x21, [sp, #-0x20]!
40082138:      	stp	x20, x19, [sp, #0x10]
4008213c:      	nop
40082140:      	adr	x21, 0x40089000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot2HV>
40082144:      	mov	w8, #0x1c0              // =448
40082148:      	ldrb	w20, [x21, #0x398]
4008214c:      	nop
40082150:      	adr	x1, 0x400829c8
40082154:      	mov	w2, #0x8                // =8
40082158:      	umaddl	x8, w20, w8, x21
4008215c:      	ldr	x8, [x8, #0x1b0]
40082160:      	ldr	x19, [x8, #0x1000]
40082164:      	ldp	x0, x8, [x21]
40082168:      	ldr	x8, [x8, #0x18]
4008216c:      	blr	x8
40082170:      	ldp	x0, x8, [x21]
40082174:      	ldr	x9, [x21, #0x390]
40082178:      	add	x2, x9, #0x1
4008217c:      	ldr	x1, [x8, #0x20]
40082180:      	bl	0x400822b8 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec>
40082184:      	ldp	x0, x8, [x21]
40082188:      	nop
4008218c:      	adr	x1, 0x400829d0
40082190:      	mov	w2, #0x5                // =5
40082194:      	ldr	x8, [x8, #0x18]
40082198:      	blr	x8
4008219c:      	ldp	x0, x8, [x21]
400821a0:      	mov	x2, x20
400821a4:      	ldr	x1, [x8, #0x20]
400821a8:      	bl	0x400822b8 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec>
400821ac:      	ldp	x0, x8, [x21]
400821b0:      	nop
400821b4:      	adr	x1, 0x400829d5
400821b8:      	mov	w2, #0x9                // =9
400821bc:      	ldr	x8, [x8, #0x18]
400821c0:      	blr	x8
400821c4:      	ldp	x0, x8, [x21]
400821c8:      	mov	x2, x19
400821cc:      	ldr	x1, [x8, #0x20]
400821d0:      	bl	0x400822b8 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec>
400821d4:      	ldp	x0, x8, [x21]
400821d8:      	mov	w1, #0xa                // =10
400821dc:      	ldr	x8, [x8, #0x20]
400821e0:      	blr	x8
400821e4:      	ldr	x10, [x21, #0x390]
400821e8:      	ldrb	w9, [x21, #0x398]
400821ec:      	add	x10, x10, #0x1
400821f0:      	eor	x8, x9, #0x1
400821f4:      	cmp	x10, #0xb
400821f8:      	strb	w8, [x21, #0x398]
400821fc:      	str	x10, [x21, #0x390]
40082200:      	b.ls	0x40082254 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot11switch_next+0x120>
40082204:      	ldp	x0, x8, [x21]
40082208:      	nop
4008220c:      	adr	x1, 0x400829de
40082210:      	mov	w2, #0x1e               // =30
40082214:      	ldr	x8, [x8, #0x18]
40082218:      	blr	x8
4008221c:      	ldp	x0, x8, [x21]
40082220:      	ldr	x2, [x21, #0x390]
40082224:      	ldr	x1, [x8, #0x20]
40082228:      	bl	0x400822b8 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec>
4008222c:      	ldp	x0, x8, [x21]
40082230:      	nop
40082234:      	adr	x1, 0x400829fc
40082238:      	mov	w2, #0x2                // =2
4008223c:      	ldr	x8, [x8, #0x18]
40082240:      	blr	x8
40082244:      	ldp	x0, x8, [x21]
40082248:      	mov	x1, xzr
4008224c:      	ldr	x8, [x8, #0x48]
40082250:      	blr	x8
40082254:      	nop
40082258:      	adr	x10, 0x40085000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot10VM0_STAGE2>
4008225c:      	cmp	w9, #0x0
40082260:      	nop
40082264:      	adr	x9, 0x40087000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot10VM1_STAGE2>
40082268:      	mov	x11, #0x1000000000000   // =281474976710656
4008226c:      	csel	x9, x9, x10, eq
40082270:      	mov	w10, #0x1c0             // =448
40082274:      	mov	x12, #0x2000000000000   // =562949953421312
40082278:      	umaddl	x8, w8, w10, x21
4008227c:      	csel	x10, x12, x11, eq
40082280:      	and	x9, x9, #0xfffffffff000
40082284:      	orr	x9, x9, x10
40082288:      	msr	VTTBR_EL2, x9
4008228c:      	isb
40082290:      	tlbi	vmalls12e1is
40082294:      	dsb	ish
40082298:      	isb
4008229c:      	add	x19, x8, #0x10
400822a0:      	adrp	x8, 0x40084000 <__bss_start>
400822a4:      	mov	x0, x19
400822a8:      	str	x19, [x8]
400822ac:      	bl	0x40081f94 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context15restore_sysregs>
400822b0:      	mov	x0, x19
400822b4:      	bl	0x40081028 <restore_and_eret>

00000000400822b8 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec>:
400822b8:      	sub	sp, sp, #0x40
400822bc:      	stp	x30, x21, [sp, #0x20]
400822c0:      	stp	x20, x19, [sp, #0x30]
400822c4:      	mov	x3, x1
400822c8:      	mov	x19, x0
400822cc:      	cbz	x2, 0x40082350 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec+0x98>
400822d0:      	mov	x9, #-0x3333333333333334 // =-3689348814741910324
400822d4:      	mov	w8, #0x13               // =19
400822d8:      	mov	w10, #0xa               // =10
400822dc:      	movk	x9, #0xcccd
400822e0:      	add	x11, sp, #0x8
400822e4:      	str	wzr, [sp, #0x18]
400822e8:      	stp	xzr, xzr, [sp, #0x8]
400822ec:      	cmp	x8, #0x14
400822f0:      	b.hs	0x40082368 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec+0xb0>
400822f4:      	umulh	x12, x2, x9
400822f8:      	cmp	x2, #0x9
400822fc:      	lsr	x12, x12, #3
40082300:      	msub	w13, w12, w10, w2
40082304:      	mov	x2, x12
40082308:      	orr	w13, w13, #0x30
4008230c:      	strb	w13, [x11, x8]
40082310:      	sub	x8, x8, #0x1
40082314:      	b.hi	0x400822ec <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec+0x34>
40082318:      	add	x9, sp, #0x8
4008231c:      	sub	x21, x8, #0x13
40082320:      	str	x3, [sp]
40082324:      	add	x20, x9, #0x14
40082328:      	ldrb	w1, [x20, x21]
4008232c:      	ldr	x2, [sp]
40082330:      	mov	x0, x19
40082334:      	blr	x2
40082338:      	adds	x21, x21, #0x1
4008233c:      	b.lo	0x40082328 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec+0x70>
40082340:      	ldp	x20, x19, [sp, #0x30]
40082344:      	ldp	x30, x21, [sp, #0x20]
40082348:      	add	sp, sp, #0x40
4008234c:      	ret
40082350:      	mov	x0, x19
40082354:      	ldp	x20, x19, [sp, #0x30]
40082358:      	ldp	x30, x21, [sp, #0x20]
4008235c:      	mov	w1, #0x30               // =48
40082360:      	add	sp, sp, #0x40
40082364:      	br	x3
40082368:      	nop
4008236c:      	adr	x0, 0x40082af0
40082370:      	bl	0x40081a04 <_RNvNtCs7lSJcZ2xHH9_4core9panicking18panic_bounds_check>

0000000040082374 <hv_sync_handler>:
40082374:      	str	x30, [sp, #-0x30]!
40082378:      	stp	x22, x21, [sp, #0x10]
4008237c:      	stp	x20, x19, [sp, #0x20]
40082380:      	mov	x19, x0
40082384:      	bl	0x40082088 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context12save_sysregs>
40082388:      	mrs	x20, ESR_EL2
4008238c:      	lsr	w21, w20, #26
40082390:      	cmp	x21, #0x16
40082394:      	b.ne	0x40082428 <hv_sync_handler+0xb4>
40082398:      	ands	w8, w20, #0xffff
4008239c:      	b.eq	0x40082514 <hv_sync_handler+0x1a0>
400823a0:      	cmp	w8, #0x1
400823a4:      	b.ne	0x40082518 <hv_sync_handler+0x1a4>
400823a8:      	nop
400823ac:      	adr	x22, 0x40089000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot2HV>
400823b0:      	ldr	x20, [x19]
400823b4:      	ldp	x0, x8, [x22]
400823b8:      	ldrb	w21, [x22, #0x398]
400823bc:      	nop
400823c0:      	adr	x1, 0x40082b3d
400823c4:      	mov	w2, #0xe                // =14
400823c8:      	ldr	x8, [x8, #0x18]
400823cc:      	blr	x8
400823d0:      	ldp	x0, x8, [x22]
400823d4:      	mov	x2, x21
400823d8:      	ldr	x1, [x8, #0x20]
400823dc:      	bl	0x400822b8 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec>
400823e0:      	ldp	x0, x8, [x22]
400823e4:      	nop
400823e8:      	adr	x1, 0x40082b4b
400823ec:      	mov	w2, #0x5                // =5
400823f0:      	ldr	x8, [x8, #0x18]
400823f4:      	blr	x8
400823f8:      	ldp	x0, x8, [x22]
400823fc:      	mov	x3, x20
40082400:      	ldp	x1, x2, [x8, #0x18]
40082404:      	bl	0x40082568 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_hex>
40082408:      	ldp	x0, x8, [x22]
4008240c:      	mov	w1, #0xa                // =10
40082410:      	ldr	x8, [x8, #0x20]
40082414:      	blr	x8
40082418:      	mov	x0, x19
4008241c:      	bl	0x40081f94 <_RNvNtNtCsbGu38OP9geg_13murus_hv_core4arch7context15restore_sysregs>
40082420:      	mov	x0, x19
40082424:      	bl	0x40081028 <restore_and_eret>
40082428:      	nop
4008242c:      	adr	x19, 0x40089000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot2HV>
40082430:      	nop
40082434:      	adr	x1, 0x40082b6e
40082438:      	ldp	x0, x8, [x19]
4008243c:      	mov	w2, #0x20               // =32
40082440:      	ldr	x8, [x8, #0x18]
40082444:      	blr	x8
40082448:      	ldp	x0, x8, [x19]
4008244c:      	mov	x3, x21
40082450:      	ldp	x1, x2, [x8, #0x18]
40082454:      	bl	0x40082568 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_hex>
40082458:      	ldp	x0, x8, [x19]
4008245c:      	nop
40082460:      	adr	x1, 0x40082b8e
40082464:      	mov	w2, #0x5                // =5
40082468:      	ldr	x8, [x8, #0x18]
4008246c:      	blr	x8
40082470:      	ldp	x0, x8, [x19]
40082474:      	mov	x3, x20
40082478:      	ldp	x1, x2, [x8, #0x18]
4008247c:      	bl	0x40082568 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_hex>
40082480:      	ldp	x0, x8, [x19]
40082484:      	nop
40082488:      	adr	x1, 0x40082b93
4008248c:      	mov	w2, #0x5                // =5
40082490:      	ldr	x8, [x8, #0x18]
40082494:      	blr	x8
40082498:      	ldp	x0, x8, [x19]
4008249c:      	mrs	x3, ELR_EL2
400824a0:      	ldp	x1, x2, [x8, #0x18]
400824a4:      	bl	0x40082568 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_hex>
400824a8:      	ldp	x0, x8, [x19]
400824ac:      	nop
400824b0:      	adr	x1, 0x40082b98
400824b4:      	mov	w2, #0x5                // =5
400824b8:      	ldr	x8, [x8, #0x18]
400824bc:      	blr	x8
400824c0:      	ldp	x0, x8, [x19]
400824c4:      	mrs	x3, FAR_EL2
400824c8:      	ldp	x1, x2, [x8, #0x18]
400824cc:      	bl	0x40082568 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_hex>
400824d0:      	ldp	x0, x8, [x19]
400824d4:      	nop
400824d8:      	adr	x1, 0x40082b9d
400824dc:      	mov	w2, #0x7                // =7
400824e0:      	ldr	x8, [x8, #0x18]
400824e4:      	blr	x8
400824e8:      	ldp	x0, x8, [x19]
400824ec:      	mrs	x3, HPFAR_EL2
400824f0:      	ldp	x1, x2, [x8, #0x18]
400824f4:      	bl	0x40082568 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_hex>
400824f8:      	ldp	x0, x8, [x19]
400824fc:      	mov	w1, #0xa                // =10
40082500:      	ldr	x8, [x8, #0x20]
40082504:      	blr	x8
40082508:      	ldp	x0, x8, [x19]
4008250c:      	mov	w1, #0x2                // =2
40082510:      	b	0x40082560 <hv_sync_handler+0x1ec>
40082514:      	bl	0x40082134 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot11switch_next>
40082518:      	nop
4008251c:      	adr	x19, 0x40089000 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot2HV>
40082520:      	nop
40082524:      	adr	x1, 0x40082b50
40082528:      	ldp	x0, x8, [x19]
4008252c:      	mov	w2, #0x1e               // =30
40082530:      	ldr	x8, [x8, #0x18]
40082534:      	blr	x8
40082538:      	ldp	x0, x8, [x19]
4008253c:      	and	x2, x20, #0xffff
40082540:      	ldr	x1, [x8, #0x20]
40082544:      	bl	0x400822b8 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_dec>
40082548:      	ldp	x0, x8, [x19]
4008254c:      	mov	w1, #0xa                // =10
40082550:      	ldr	x8, [x8, #0x20]
40082554:      	blr	x8
40082558:      	ldp	x0, x8, [x19]
4008255c:      	mov	w1, #0x1                // =1
40082560:      	ldr	x8, [x8, #0x48]
40082564:      	blr	x8

0000000040082568 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_hex>:
40082568:      	stp	x30, x23, [sp, #-0x30]!
4008256c:      	stp	x22, x21, [sp, #0x10]
40082570:      	stp	x20, x19, [sp, #0x20]
40082574:      	mov	x20, x2
40082578:      	mov	x8, x1
4008257c:      	nop
40082580:      	adr	x1, 0x40082b08
40082584:      	mov	w2, #0x2                // =2
40082588:      	mov	x19, x3
4008258c:      	mov	x21, x0
40082590:      	blr	x8
40082594:      	mov	w22, wzr
40082598:      	mov	w23, #0x3c              // =60
4008259c:      	lsr	x8, x19, x23
400825a0:      	ands	w8, w8, #0xf
400825a4:      	cset	w9, ne
400825a8:      	cmp	x23, #0x0
400825ac:      	cset	w10, eq
400825b0:      	orr	w10, w10, w22
400825b4:      	orr	w22, w10, w9
400825b8:      	tbz	w22, #0x0, 0x400825d8 <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_hex+0x70>
400825bc:      	and	w9, w8, #0xff
400825c0:      	orr	w10, w8, #0x30
400825c4:      	add	w8, w8, #0x57
400825c8:      	cmp	w9, #0xa
400825cc:      	mov	x0, x21
400825d0:      	csel	w1, w10, w8, lo
400825d4:      	blr	x20
400825d8:      	sub	x23, x23, #0x4
400825dc:      	cmn	x23, #0x4
400825e0:      	b.ne	0x4008259c <_RNvNtCsbGu38OP9geg_13murus_hv_core4boot7put_hex+0x34>
400825e4:      	ldp	x20, x19, [sp, #0x20]
400825e8:      	ldp	x22, x21, [sp, #0x10]
400825ec:      	ldp	x30, x23, [sp], #0x30
400825f0:      	ret

00000000400825f4 <kernel_main>:
400825f4:      	str	x30, [sp, #-0x10]!
400825f8:      	bl	0x400812d8 <murus_platform_run>

00000000400825fc <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform15init_interrupts>:
400825fc:      	mov	w9, #0x1                // =1
40082600:      	msr	ICC_SRE_EL2, x9
40082604:      	mov	w8, #0xff               // =255
40082608:      	msr	ICC_PMR_EL1, x8
4008260c:      	mov	w8, #0x14               // =20
40082610:      	mov	w10, #0x8000000         // =134217728
40082614:      	msr	ICC_IGRPEN1_EL1, x9
40082618:      	mov	w11, #0x12              // =18
4008261c:      	movk	w8, #0x80a, lsl #16
40082620:      	str	w11, [x10]
40082624:      	str	wzr, [x8]
40082628:      	ldr	w9, [x8]
4008262c:      	tst	w9, #0x6
40082630:      	b.eq	0x4008263c <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform15init_interrupts+0x40>
40082634:      	isb
40082638:      	b	0x40082628 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform15init_interrupts+0x2c>
4008263c:      	mov	w8, #0x80               // =128
40082640:      	mov	w10, #0xa0              // =160
40082644:      	movk	w8, #0x80b, lsl #16
40082648:      	ldr	w9, [x8]
4008264c:      	orr	w9, w9, #0x4000000
40082650:      	str	w9, [x8]
40082654:      	ldr	w9, [x8, #0x398]
40082658:      	bfi	w9, w10, #16, #8
4008265c:      	str	w9, [x8, #0x398]
40082660:      	ldr	w9, [x8, #0x80]
40082664:      	orr	w9, w9, #0x4000000
40082668:      	str	w9, [x8, #0x80]
4008266c:      	mov	x9, #0xf7cf             // =63439
40082670:      	mrs	x8, CNTFRQ_EL0
40082674:      	movk	x9, #0xe353, lsl #16
40082678:      	lsr	x8, x8, #3
4008267c:      	movk	x9, #0x9ba5, lsl #32
40082680:      	movk	x9, #0x20c4, lsl #48
40082684:      	umulh	x8, x8, x9
40082688:      	lsr	x8, x8, #4
4008268c:      	msr	CNTHP_TVAL_EL2, x8
40082690:      	mov	w8, #0x1                // =1
40082694:      	msr	CNTHP_CTL_EL2, x8
40082698:      	ret

000000004008269c <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform16on_el2_timer_irq>:
4008269c:      	mrs	x8, ICC_IAR1_EL1
400826a0:      	mov	x10, #0xf7cf            // =63439
400826a4:      	mrs	x9, CNTFRQ_EL0
400826a8:      	movk	x10, #0xe353, lsl #16
400826ac:      	and	x8, x8, #0xffffff
400826b0:      	lsr	x9, x9, #3
400826b4:      	movk	x10, #0x9ba5, lsl #32
400826b8:      	movk	x10, #0x20c4, lsl #48
400826bc:      	umulh	x9, x9, x10
400826c0:      	lsr	x9, x9, #4
400826c4:      	msr	CNTHP_TVAL_EL2, x9
400826c8:      	msr	ICC_EOIR1_EL1, x8
400826cc:      	ret

00000000400826d0 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4exit>:
400826d0:      	mov	w8, #0x26               // =38
400826d4:      	movk	w8, #0x2, lsl #16
400826d8:      	stp	x8, x1, [sp, #-0x10]!
400826dc:      	mov	x8, sp
400826e0:      	mov	x0, #0x18               // =24
400826e4:      	mov	x1, x8
400826e8:      	hlt	#0xf000
400826ec:      	brk	#0x1

00000000400826f0 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4putc>:
400826f0:      	mov	w8, #0x18               // =24
400826f4:      	movk	w8, #0x900, lsl #16
400826f8:      	ldr	w9, [x8]
400826fc:      	tbz	w9, #0x5, 0x40082708 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4putc+0x18>
40082700:      	isb
40082704:      	b	0x400826f8 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4putc+0x8>
40082708:      	and	w8, w1, #0xff
4008270c:      	mov	w9, #0x9000000          // =150994944
40082710:      	str	w8, [x9]
40082714:      	ret

0000000040082718 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts>:
40082718:      	cbz	x2, 0x4008276c <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts+0x54>
4008271c:      	mov	w9, #0x18               // =24
40082720:      	add	x8, x1, x2
40082724:      	mov	w10, #0x9000000         // =150994944
40082728:      	movk	w9, #0x900, lsl #16
4008272c:      	mov	w11, #0xd               // =13
40082730:      	ldrb	w12, [x1], #0x1
40082734:      	cmp	w12, #0xa
40082738:      	b.ne	0x40082758 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts+0x40>
4008273c:      	ldr	w13, [x9]
40082740:      	tbz	w13, #0x5, 0x4008274c <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts+0x34>
40082744:      	isb
40082748:      	b	0x4008273c <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts+0x24>
4008274c:      	str	w11, [x10]
40082750:      	b	0x40082758 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts+0x40>
40082754:      	isb
40082758:      	ldr	w13, [x9]
4008275c:      	tbnz	w13, #0x5, 0x40082754 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts+0x3c>
40082760:      	cmp	x1, x8
40082764:      	str	w12, [x10]
40082768:      	b.ne	0x40082730 <_RNvXCs4Nnre6zauvS_18platform_qemu_virtNtB2_8QemuVirtNtNtCsbGu38OP9geg_13murus_hv_core8platform8Platform4puts+0x18>
4008276c:      	ret
