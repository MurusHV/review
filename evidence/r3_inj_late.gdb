file /home/nikos/Home/Documents/Hypervisor/murus/target/aarch64-unknown-none/release/murus
target remote localhost:1234
hbreak *0x5000000c
ignore 1 12
continue
printf "=== late injection: x19 %p -> 0x10000000\n", $x19
set $x19 = 0x10000000
delete
continue
