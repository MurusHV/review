make test SCENARIO=qemu-4vm-console
CONSOLE_ESCAPE=0x1d make test SCENARIO=qemu-4vm-console
make test SCENARIO=qemu-4vm-single-uart
CONSOLE_ESCAPE=0x02 make test SCENARIO=qemu-4vm-single-uart
