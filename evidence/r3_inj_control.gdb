file /home/nikos/Home/Documents/Hypervisor/murus/target/aarch64-unknown-none/release/murus
target remote localhost:1234
hbreak *0x5000000c
ignore 1 12
continue
printf "=== CONTROL hit13 x19=%p\n", $x19
delete
continue
