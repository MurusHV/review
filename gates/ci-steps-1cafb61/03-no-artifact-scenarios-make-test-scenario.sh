make test SCENARIO=qemu-4vm
make test SCENARIO=qemu-4vm-smoke
make test SCENARIO=qemu-4vm-image-reject
timeout 60s make test SCENARIO=qemu-4vm-stage2-fault
timeout 60s make test SCENARIO=qemu-4vm-nested-el2-fault

