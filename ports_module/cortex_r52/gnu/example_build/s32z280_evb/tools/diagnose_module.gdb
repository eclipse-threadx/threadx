# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.
#
# Diagnostic run for the S32Z280 module manager demonstration.  Same attach and
# load as run_module_demo.gdb, but instead of judging the result it dumps the
# state needed to explain one:
#
#   * every ThreadX thread, with its run count -- which separates "the module
#     thread never ran" from "it ran and died", the first question to answer
#     when module_progress comes back zero.
#   * the raw fault info, which says whether an abort was captured even though
#     the notify callback never fired.
#   * the module instance, so the addresses the manager decided on can be
#     compared against where the module's code actually writes.
#   * the live MPU regions, read back from the hardware.
#
# Usage:
#   S32Z280_ELF=<manager elf> \
#   S32Z280_PROBE=s32dbg:<IP address of the S32 Debug Probe> \
#       arm-none-eabi-gdb-py -batch -x diagnose_module.gdb

# The probe and the S32DS installation, from the environment.  The probe has no
# default; the installation has the same ones as in run_module_demo.sh.  Mirrored
# in run_module_demo.gdb and diagnose_module.gdb rather than shared, because gdb
# resolves a relative "source" against the working directory and these are run
# from anywhere.
python
import os

_PROBE_IP = os.environ.get("S32Z280_PROBE")
if not _PROBE_IP:
    raise gdb.GdbError(
        "Set S32Z280_PROBE to your debug probe, for example s32dbg:192.0.2.10")

_S32DS_ROOT = os.environ.get("S32DS_ROOT")
if not _S32DS_ROOT:
    for _candidate in ("/opt/nxp/S32DS.3.6.10",
                       os.path.expanduser("~/NXP/S32DS.3.6.10")):
        if os.path.isdir(_candidate):
            _S32DS_ROOT = _candidate
            break

_S32DS_SCRIPT = os.path.join(
    _S32DS_ROOT or "",
    "S32DS/tools/S32Debugger/Debugger/scripts/s32z2e2",
    "s32z2e2_generic_bareboard_all_cores.py")

if not os.path.isfile(_S32DS_SCRIPT):
    raise gdb.GdbError(
        "S32DS core script not found at %s\n"
        "Set S32DS_ROOT to your S32 Design Studio installation."
        % (_S32DS_SCRIPT or "<unset>"))

gdb.execute("source " + _S32DS_SCRIPT)
end

py _SOC_NAME = "S32Z280"
py _CORE_NAME = "R52_0_0"
py _GDB_SERVER_PORT = 45000

py board_init()
py s32z2e2_cores.init(_CORE_NAME)
py s32z2e2_cores.start_debug_by_core_name(_CORE_NAME)

py gta_lib.set_context(context.CORE_CTX[_SOC_NAME + "_" + _CORE_NAME]).unwrap()
py gta_lib.stop_core().unwrap()
py gta_lib.attach().unwrap()

python
import gdb, os

CONTROL2 = 0x4DC11044
EDBGREQ_CORE0 = 0x00010000

def rd(addr):
    return int(gdb.parse_and_eval("*(unsigned int *)0x%x" % addr)) & 0xFFFFFFFF

c2 = rd(CONTROL2)
gdb.execute("set *(unsigned int *)0x%x = 0x%x" % (CONTROL2, c2 & ~EDBGREQ_CORE0))
if rd(CONTROL2) & EDBGREQ_CORE0:
    raise gdb.GdbError("CR52_RTU0_0_EDBGREQ is still set; the core will not run")

elf = os.environ.get("S32Z280_ELF", "s32z280_module.elf")
gdb.execute("file %s" % elf)
gdb.execute("load")
start = int(gdb.parse_and_eval("(unsigned int)&_start")) & ~1
gdb.execute("set $pc = 0x%x" % start)
gdb.execute("hbreak sample_threadx_module_manager.c:259")
gdb.execute("continue")
end

echo \n===== THREADS =====\n
python
import gdb

def ev(expr):
    return gdb.parse_and_eval(expr)

def u32(expr):
    return int(ev(expr)) & 0xFFFFFFFF

STATE = {0: "READY", 1: "COMPLETED", 2: "TERMINATED", 3: "SUSPENDED",
         4: "SLEEP", 5: "QUEUE_SUSP", 6: "SEMAPHORE_SUSP", 7: "EVENT_FLAG",
         8: "BLOCK_MEMORY", 9: "BYTE_MEMORY", 10: "IO_DRIVER", 11: "FILE",
         12: "TCP_IP", 13: "MUTEX_SUSP", 14: "PRIORITY_CHANGE"}

try:
    count = u32("_tx_thread_created_count")
    print("  _tx_thread_created_count = %d" % count)
    t = ev("_tx_thread_created_ptr")
    print("  %-18s %-4s %-14s %-5s %-10s %-10s %s"
          % ("name", "pri", "state", "runs", "stack_ptr", "entry", "module"))
    for i in range(count):
        name = t["tx_thread_name"].string() if int(t["tx_thread_name"]) else "(unnamed)"
        pri = int(t["tx_thread_priority"])
        st = int(t["tx_thread_state"])
        runs = int(t["tx_thread_run_count"]) & 0xFFFFFFFF
        sp = int(t["tx_thread_stack_ptr"]) & 0xFFFFFFFF
        entry = int(t["tx_thread_entry"]) & 0xFFFFFFFF
        try:
            mod = int(t["tx_thread_module_instance_ptr"]) & 0xFFFFFFFF
        except gdb.error:
            mod = 0
        print("  %-18s %-4d %-14s %-5d 0x%08X 0x%08X %s"
              % (name, pri, STATE.get(st, "?%d" % st), runs, sp, entry,
                 ("0x%08X" % mod) if mod else "-"))
        t = t["tx_thread_created_next"]
except gdb.error as e:
    print("  could not walk the thread list: %s" % e)

print("")
print("  _tx_thread_current_ptr  = 0x%08X" % u32("(unsigned int)_tx_thread_current_ptr"))
print("  _tx_thread_execute_ptr  = 0x%08X" % u32("(unsigned int)_tx_thread_execute_ptr"))
end

echo \n===== RAW FAULT INFO (was an abort captured at all?) =====\n
python
import gdb

def u32(expr):
    return int(gdb.parse_and_eval(expr)) & 0xFFFFFFFF

f = "_txm_module_manager_memory_fault_info"
try:
    info = gdb.parse_and_eval(f)
    for field in ("thread_ptr", "code_location", "dfsr", "dfar", "ifsr", "ifar",
                  "sp", "r0", "r1", "r9", "r10", "r11", "r12", "lr", "spsr"):
        key = "txm_module_manager_memory_fault_info_" + field
        try:
            v = int(info[key]) & 0xFFFFFFFF
            print("  %-14s = 0x%08X" % (field, v))
        except gdb.error:
            pass
except gdb.error as e:
    print("  no fault info: %s" % e)

print("")
print("  fault_count (sample's own counter) = %d" % u32("fault_count"))

# Was the callback ever registered?  The handler terminates the current thread
# and only then calls the notify hook, so a populated fault info with a zero
# counter has two explanations: the hook was never registered, or
# _tx_thread_terminate on the current thread did not return to the call site.
try:
    n = u32("(unsigned int)_txm_module_manager_fault_notify")
    want = u32("(unsigned int)&module_fault_notify")
    print("  _txm_module_manager_fault_notify   = 0x%08X" % n)
    print("  &module_fault_notify (sample's)    = 0x%08X" % want)
    if n == 0:
        print("  -> hook NEVER REGISTERED; that alone explains the zero counter")
    elif n == want:
        print("  -> hook IS registered, so the handler never reached the call:")
        print("     _tx_thread_terminate on the current thread did not return")
    else:
        print("  -> hook points somewhere unexpected")
except gdb.error as e:
    print("  could not read the notify hook: %s" % e)
end

echo \n===== MODULE INSTANCE =====\n
python
import gdb

def u32(expr):
    return int(gdb.parse_and_eval(expr)) & 0xFFFFFFFF

try:
    m = gdb.parse_and_eval("demo_module")
    for field in ("txm_module_instance_state",
                  "txm_module_instance_code_start",
                  "txm_module_instance_code_end",
                  "txm_module_instance_code_size",
                  "txm_module_instance_data_start",
                  "txm_module_instance_data_end",
                  "txm_module_instance_data_size",
                  "txm_module_instance_start_thread_entry",
                  "txm_module_instance_module_data_base_address",
                  "txm_module_instance_shell_entry_function",
                  "txm_module_instance_preamble_ptr",
                  "txm_module_instance_property_flags"):
        try:
            print("  %-46s = 0x%08X" % (field.replace("txm_module_instance_", ""),
                                        int(m[field]) & 0xFFFFFFFF))
        except gdb.error:
            pass
except gdb.error as e:
    print("  cannot read demo_module: %s" % e)

print("")
print("  where the module area's pieces ended up:")
_status = u32("(unsigned int)&__module_status_start__")
_image = u32("(unsigned int)&__module_image_start__")
print("    __module_status_start__    = 0x%08X" % _status)
print("    __module_image_start__     = 0x%08X" % _image)
print("    __module_pool_start__      = 0x%08X" % u32("(unsigned int)&__module_pool_start__"))
print("    __module_stage_start__     = 0x%08X" % u32("(unsigned int)&__module_stage_start__"))
print("")
print("  first words of the module image, to confirm the blob is really there.")
print("  Read from the linker's symbol, not from a literal: the module moves")
print("  whenever anything above it in the area changes size, and a stale")
print("  address here prints whatever now lives there as though it were the blob.")
for off in (0x00, 0x04, 0x14, 0x18):
    a = _image + off
    print("    0x%08X = 0x%08X" % (a, u32("*(unsigned int *)0x%x" % a)))
print("")
print("  the shared granules, which is where the module reports progress and")
print("  where granule %d must have stayed zero:" % 2)
for _g in range(6):
    a = _status + _g * 0x40
    print("    granule %d at 0x%08X: word0 = 0x%08X  word1 = 0x%08X"
          % (_g, a, u32("*(unsigned int *)0x%x" % a),
             u32("*(unsigned int *)0x%x" % (a + 4))))
print("")
print("  module_progress itself lives in the data area the manager allocated for")
print("  the pass, at that pass's data base plus its offset in the module's ELF;")
print("  it has no fixed address since the module became relocatable.")
end

echo \n===== LIVE MPU REGIONS (read back from hardware) =====\n
python
import gdb

# Regions 0-15 have direct MCR/MRC encodings at CP15 op1 0; 16 and up have them
# at op1 1 (TRM 8.4, Table 8-9), though only the PRSELR route is proven on this
# part and that is what the manager uses for region 16.  Reading
# them back is the only way to see what the module thread was actually given,
# as opposed to what the manager computed.
print("  (read via the running core; regions 8-15 are the module block, 16 the window)")
try:
    gdb.execute("p $pc")
except gdb.error:
    pass
print("  NOTE: system registers are not exposed over this RSP connection, so the")
print("  region read-back needs an MRC executed on the core.  The manager's own")
print("  copy of what it programmed is in the module instance above; comparing")
print("  that against a hardware read is a job for an on-target routine.")
end
