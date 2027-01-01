#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Murus contributors
# SPDX-License-Identifier: Apache-2.0
"""R10 reverse injection: corrupt SMMU-owner service staging, then restart it.

Mirrors musr/tools/test-image-reload.py (which targets guest1), but targets
the SMMU owner `service` so the shim-owner branch of reset_vm is exercised.
Expected observation (defect repro): the external restart of service is
accepted and reports completed/running, then the shim runs, triggers the
post-lock probe fault, load_vm_image(service) fails and the hypervisor exits
with status 2 (`[smmu] LOCK FAILED: invalid service Linux image`), instead of
rejecting the reset with `rebuild-failed` like the guest1 path.

Run with MURUS_DIR=<path to murus checkout> (the checkout is treated read-only;
logs and the rebuilt kernel land in its ignored target/ directory).
"""
from __future__ import annotations

import os
import sys
import subprocess
import threading
import time
from pathlib import Path

MURUS_DIR = os.environ.get("MURUS_DIR")
if not MURUS_DIR:
    raise SystemExit("set MURUS_DIR to the murus checkout")
sys.path.insert(0, str(Path(MURUS_DIR) / "tools"))
import testlib as tl

GICR_BASE = 0x080A0000
GICR_STRIDE = 0x20000
GICR_SGI_BASE = 0x10000
GICR_ISPENDR0 = 0x200
FIQ_FIXTURE_SGI = 15
ACTION_RESTART = 1
IMAGE_CRC_OFFSET = 28
SERVICE_INDEX = 1
SERVICE_CORE = 1
SCENARIO = "qemu-4vm-full"


def text_of(paths) -> str:
    return "".join(p.read_text(errors="replace") if p.exists() else "" for p in paths)


def gdb_header() -> str:
    return (
        "set pagination off\n"
        "set confirm off\n"
        "target remote localhost:1234\n"
    )


def gdb_fault_script(handler: int, cpu: int) -> str:
    gicr = GICR_BASE + cpu * GICR_STRIDE + GICR_SGI_BASE + GICR_ISPENDR0
    return (
        gdb_header()
        + f"break *{hex(handler)}\n"
        + "continue\n"
        + f"set *(unsigned int*){hex(gicr)} = {hex(1 << FIQ_FIXTURE_SGI)}\n"
        + "delete breakpoints\n"
        + "detach\n"
        + "quit\n"
    )


def gdb_command_script(handler: int, control: int, target: int, seq: int) -> str:
    slot = control + 8
    return (
        gdb_header()
        + f"break *{hex(handler)}\n"
        + "continue\n"
        + f"set *(unsigned int*){hex(slot + 4)} = {ACTION_RESTART}\n"
        + f"set *(unsigned int*){hex(slot + 8)} = {target}\n"
        + f"set *(unsigned int*){hex(slot + 12)} = {seq}\n"
        + f"set *(unsigned int*){hex(slot)} = 1\n"
        + "delete breakpoints\n"
        + "detach\n"
        + "quit\n"
    )


def gdb_flip_script(handler: int, crc_addr: int) -> str:
    return (
        gdb_header()
        + f"break *{hex(handler)}\n"
        + "continue\n"
        + f"set *(unsigned int*){hex(crc_addr)} = *(unsigned int*){hex(crc_addr)} ^ 1\n"
        + "delete breakpoints\n"
        + "detach\n"
        + "quit\n"
    )


def run_gdb(gdb: str, script_text: str, path: Path, timeout: int = 40) -> None:
    path.write_text(script_text)
    out = subprocess.run(
        [gdb, "-batch", "-x", str(path)],
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    (path.with_suffix(".out")).write_text(out.stdout + out.stderr)
    if out.returncode != 0:
        raise AssertionError(f"gdb failed rc={out.returncode}: {out.stdout + out.stderr}")


def wait_added(logs, base_text, markers, timeout, label, proc, forbidden=()) -> str:
    paths = list(logs)
    base = {marker: base_text.count(marker) for marker in markers}
    start = time.monotonic()
    deadline = start + timeout
    while time.monotonic() < deadline:
        text = text_of(paths)
        for bad in forbidden:
            if bad in text:
                tl.print_tail(paths, label)
                raise AssertionError(f"{label}: unexpected marker {bad!r}")
        if proc.poll() is not None:
            tl.print_tail(paths, label)
            raise AssertionError(f"{label}: QEMU exited with {proc.returncode}")
        if all(text.count(marker) > base[marker] for marker in markers):
            print(f"{label}: condition met in {time.monotonic() - start:.1f}s", flush=True)
            return text
        time.sleep(0.25)
    tl.print_tail(paths, label)
    text = text_of(paths)
    missing = [marker for marker in markers if text.count(marker) <= base[marker]]
    raise AssertionError(f"{label}: timeout after {timeout:.0f}s; missing={missing}")


def main() -> int:
    item = tl.scenario(SCENARIO)
    name = "r10-reverse-service-shim-owner"
    gdb = tl.gdb()
    if not gdb:
        raise SystemExit("gdb (gdb-multiarch) is required")
    kernel = tl.build_hypervisor(item, item.get("test_features", []))
    handler = tl.symbol_address(kernel, "hv_irq_handler")
    control = tl.symbol_address(kernel, "murus_platform_control")
    service = next(
        image for image in tl.staging_images(item["config"]) if image["vm"] == "service"
    )
    crc_addr = service["base"] + IMAGE_CRC_OFFSET
    print(
        f"{name}: service staging base={hex(service['base'])} crc_addr={hex(crc_addr)}",
        flush=True,
    )

    logs = tl.REPO / "target" / f"test-{name}-logs"
    logs.mkdir(parents=True, exist_ok=True)
    hv_log = logs / "hv-uart.log"
    vm_log = logs / "vm-uart.log"
    hv_log.write_text("")
    vm_log.write_text("")
    serial_sock = logs / "serial.sock"
    if serial_sock.exists():
        serial_sock.unlink()
    net_port = tl.free_port()
    serial_args = [
        "-monitor", "none",
        "-serial", f"file:{hv_log}",
        "-serial", f"file:{vm_log}",
        "-drive", f"file={tl.ARTIFACTS / 'rootfs.guest1.ext2'},if=none,id=svcblk,format=raw,snapshot=on",
        "-device", "virtio-blk-pci,drive=svcblk",
        "-netdev", f"socket,id=svcnet,listen=127.0.0.1:{net_port}",
        "-device", "virtio-net-pci,netdev=svcnet",
        "-chardev", f"socket,id=svcser,path={serial_sock},server=on,wait=off",
        "-device", "virtio-serial-pci",
        "-device", "virtserialport,chardev=svcser,name=org.murus.serial",
    ]
    proc = tl.start_qemu(
        kernel, item, hv_log, vm_log, serial_args=serial_args, extra_args=["-s"]
    )
    stop = threading.Event()
    threading.Thread(target=tl.net_peer, args=(net_port, stop), daemon=True).start()
    threading.Thread(target=tl.serial_peer, args=(serial_sock, stop), daemon=True).start()
    logs_list = [hv_log, vm_log]
    gdb_dir = logs / "gdb"
    gdb_dir.mkdir(exist_ok=True)
    boot_forbidden = (
        "[Murus] guest fault",
        "unexpected lower-EL exception",
        "unexpected EL2 exception",
        "platform exit status=",
        "TEST FAIL",
        "Kernel panic",
        "[smmu] audit failed",
    )
    try:
        tl.wait_for(
            logs_list,
            [
                "vms=4",
                *tl.role_wait_markers(item["config"]),
                "[smmu] audit ok",
                "[smmu] lock ok",
                "[smmu] lock probe fault",
                "[smmu] shim->linux switch",
                "[service] linux booted",
                "[service] virtio_blk virtio0: [vda]",
                "[guest1] linux booted",
                "[guest2] linux booted",
            ],
            item["timeout_s"],
            name + " boot",
            forbidden=boot_forbidden,
        )

        # Halt the SMMU owner service through the lower-EL Group-0 FIQ fixture.
        before = text_of(logs_list)
        run_gdb(gdb, gdb_fault_script(handler, SERVICE_CORE), gdb_dir / "fault-service.gdb")
        wait_added(
            logs_list,
            before,
            [
                '[Murus] guest async fault vm1 name="service" kind=fiq core=1',
                "[Murus] vm-state vm=service idx=1 state=halted reason=async-fault seq=0",
            ],
            60,
            name + " service fault",
            proc,
            forbidden=boot_forbidden,
        )

        # Corrupt the service Linux staging CRC, then request an external restart.
        run_gdb(gdb, gdb_flip_script(handler, crc_addr), gdb_dir / "corrupt-crc.gdb")
        before = text_of(logs_list)
        run_gdb(
            gdb,
            gdb_command_script(handler, control, SERVICE_INDEX, 1),
            gdb_dir / "restart-bad.gdb",
        )
        wait_added(
            logs_list,
            before,
            [
                "[Murus] external restart accepted vm=service idx=1 action=1 seq=1",
                "[Murus] vm-state vm=service idx=1 state=restart-accepted reason=external-restart seq=1",
                "[Murus] external restart completed vm=service idx=1 action=1 seq=1",
                "[Murus] vm-state vm=service idx=1 state=restart-completed reason=external-restart seq=1",
                "[Murus] vm-state vm=service idx=1 state=running reason=external-restart seq=1",
            ],
            60,
            name + " service restart reported completed",
            proc,
            forbidden=boot_forbidden,
        )

        # The shim now runs, hits the post-lock probe fault, and the deferred
        # service Linux load fails: whole-machine exit with status 2 (on QEMU
        # this ends in PSCI SYSTEM_RESET, i.e. a fresh hypervisor boot).
        deadline = time.monotonic() + 60
        final = ""
        while time.monotonic() < deadline:
            final = text_of(logs_list)
            if (
                "[smmu] LOCK FAILED: invalid service Linux image" in final
                and "[Murus] platform exit status=2" in final
            ):
                break
            time.sleep(0.25)
        if "[smmu] LOCK FAILED: invalid service Linux image" not in final:
            tl.print_tail(logs_list, name)
            raise AssertionError("expected deferred-load failure marker missing")
        if "[Murus] platform exit status=2" not in final:
            tl.print_tail(logs_list, name)
            raise AssertionError("expected platform exit status=2 missing")
        if "[Murus] external restart rejected" in final:
            raise AssertionError("unexpected rejection marker in shim-owner path")
        time.sleep(2.0)
        final = text_of(logs_list)
        reboots = final.count("Type-1 hypervisor booting")
        print(
            f"{name}: restart reported completed/running then "
            f"[smmu] LOCK FAILED + platform exit status=2; "
            f"reboots={reboots} qemu_poll={proc.poll()}",
            flush=True,
        )
        print(
            f"{name}: DEFECT REPRODUCED (guest1 path rejects with rebuild-failed; "
            f"service owner path completes then exits/reboots whole machine)",
            flush=True,
        )
    finally:
        stop.set()
        tl.stop(proc)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
