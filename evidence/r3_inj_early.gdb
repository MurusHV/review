set architecture aarch64
target remote localhost:1234
hbreak *0x50000008
continue
printf "=== HIT VM0 loop, x19(before)=%p\n", $x19
set $x19 = 0x10000000
printf "=== x19(after)=%p\n", $x19
delete
continue
