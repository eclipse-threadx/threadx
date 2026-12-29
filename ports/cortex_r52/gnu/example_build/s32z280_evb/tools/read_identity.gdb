# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.
#
# Load s32z280_boot.elf onto the S32Z280-594EVB, run it, and report what the
# core said about itself.
#
# Usage:
#   S32Z280_ELF=<path to s32z280_boot.elf> \
#   S32DS_DIR=<S32 Design Studio installation, the folder holding S32DS/> \
#   S32DBG_PROBE_IP=<IP address of the S32 Debug Probe> \
#       arm-none-eabi-gdb-py -batch -x tools/read_identity.gdb
#
# Requires, and does not do for you:
#   * a CCS listening on 41475 -- use the *Windows* CCS ("ccs.exe -noportquit"),
#     whose code pushes to the probe complete; the Linux CCS's push stalls.
#     Under WSL2 mirrored networking both share one port namespace, so kill any
#     Linux CCS first ("pkill -x ccs", not -f: it runs as ./ccs).
#   * GTA on 45000: Server/gta/gta -p 45000 -k
#   * PYTHONHOME pointing at a source-built Python 3.10.11, which is what
#     arm-none-eabi-gdb-py's embedded interpreter needs.
#
# Two silicon quirks are handled below rather than assumed away: the debugger
# holds every RTU core in debug state through MDM_AP CONTROL2, and the core
# resets in Thumb state.

py _SOC_NAME = "S32Z280"
py _CORE_NAME = "R52_0_0"
py _GDB_SERVER_PORT = 45000

# NXP's script reads _PROBE_IP and the three names above as globals.
python
import gdb, os

for _name in ("S32DS_DIR", "S32DBG_PROBE_IP"):
    if not os.environ.get(_name):
        raise gdb.GdbError("Set %s first; see the usage notes in this script" % _name)

_PROBE_IP = "s32dbg:" + os.environ["S32DBG_PROBE_IP"]
_NXP_SCRIPT = os.path.join(os.environ["S32DS_DIR"],
                           "S32DS/tools/S32Debugger/Debugger/scripts/s32z2e2",
                           "s32z2e2_generic_bareboard_all_cores.py")
if not os.path.isfile(_NXP_SCRIPT):
    raise gdb.GdbError("S32DS_DIR does not hold " + _NXP_SCRIPT)
gdb.execute("source " + _NXP_SCRIPT)
end

py board_init()
py s32z2e2_cores.init(_CORE_NAME)
py s32z2e2_cores.start_debug_by_core_name(_CORE_NAME)

# Select the core context before asking about core state.  NXP's core_init()
# omits this and then stop_core() reads the mode of the SoC context, which has
# none, and reports "Core can't be stopped. State is undefined/unknown".
py gta_lib.set_context(context.CORE_CTX[_SOC_NAME + "_" + _CORE_NAME]).unwrap()
py gta_lib.stop_core().unwrap()
py gta_lib.attach().unwrap()

python
import gdb, os

# ---------------------------------------------------------------------------
# Release the core from the debugger's external debug request.
#
# _reset_to_first_instruction() asserts MDM_AP CONTROL2[19:16] =
# CR52_RTU0_{3,2,1,0}_EDBGREQ (0x000F0000) and nothing clears them, so every
# RTU0 core is pinned in debug state and executes nothing -- registers and
# memory still respond, which is what makes it look like working hardware.
# ---------------------------------------------------------------------------
CONTROL2 = 0x4DC11044
EDBGREQ_CORE0 = 0x00010000

def rd(addr):
    return int(gdb.parse_and_eval("*(unsigned int *)0x%x" % addr)) & 0xFFFFFFFF

c2 = rd(CONTROL2)
gdb.execute("set *(unsigned int *)0x%x = 0x%x" % (CONTROL2, c2 & ~EDBGREQ_CORE0))
if rd(CONTROL2) & EDBGREQ_CORE0:
    raise gdb.GdbError("CR52_RTU0_0_EDBGREQ is still set; the core will not run")
print("EDBGREQ cleared: CONTROL2 0x%08X -> 0x%08X" % (c2, rd(CONTROL2)))

elf = os.environ.get("S32Z280_ELF", "s32z280_boot.elf")
gdb.execute("file %s" % elf)
gdb.execute("load")

# The core resets in Thumb state and CPSR cannot be written through this
# connection, so entry must be the T32 _start.  Mask bit 0: GDB reports a Thumb
# function's address with it set, but PC itself must be even.
start = int(gdb.parse_and_eval("(unsigned int)&_start")) & ~1
gdb.execute("set $pc = 0x%x" % start)
print("PC set to 0x%08X" % start)

gdb.execute("hbreak bsp_done")
gdb.execute("continue")
end

echo \n===== boot progress =====\n
python
import gdb

def rd(addr):
    return int(gdb.parse_and_eval("*(unsigned int *)0x%x" % addr)) & 0xFFFFFFFF

STAGES = {1: "switched out of Thumb", 2: "EL2 configured", 3: "running at EL1",
          4: "entered bsp_main", 5: "bsp_main returned (unexpected)",
          0xFF: "A FAULT HANDLER RAN"}

stage = int(gdb.parse_and_eval("*(unsigned int *)&boot_stage")) & 0xFFFFFFFF
print("  boot_stage = %d (%s)" % (stage, STAGES.get(stage, "unknown")))

ident = None

if stage == 0xFF:
    print("  fault_vector    = 0x%02X" % (int(gdb.parse_and_eval("*(unsigned int *)&fault_vector")) & 0xFFFFFFFF))
    print("  fault_syndrome  = 0x%08X" % (int(gdb.parse_and_eval("*(unsigned int *)&fault_syndrome")) & 0xFFFFFFFF))
    print("  fault_address   = 0x%08X" % (int(gdb.parse_and_eval("*(unsigned int *)&fault_address")) & 0xFFFFFFFF))
else:
    # r52_identity belongs to the boot image, which is what this script is for.
    # The kernel demo shares the same breakpoint and progress marker but carries
    # no identity structure, so against that image the lookup raised and gdb
    # exited 1 -- a failure report for a run that had already passed, which is
    # worse than printing nothing.
    try:
        ident = gdb.parse_and_eval("r52_identity")
    except gdb.error:
        print("\n  This image has no r52_identity structure, so there is no "
              "identity report to print.")
        print("  Expected for the kernel demo, which reports its own result "
              "over the console.")

if ident is not None:
    def f(name):
        return int(ident[name]) & 0xFFFFFFFF

    magic = f("magic")
    if magic != 0x52520001:
        print("  magic = 0x%08X -- structure INCOMPLETE, values below are not "
              "trustworthy" % magic)
    else:
        print("  magic = 0x%08X (complete)" % magic)

    print("\n===== S32Z280 R52_0_0, reported by the core itself =====")
    midr = f("midr")
    part = (midr >> 4) & 0xFFF
    print("  MIDR      = 0x%08X  implementer 0x%02X  variant 0x%X  part 0x%03X  rev 0x%X"
          % (midr, (midr >> 24) & 0xFF, (midr >> 20) & 0xF, part, midr & 0xF))
    print("              part 0x%03X -> %s" % (part,
          {0xD13: "Cortex-R52", 0xD16: "Cortex-R52+"}.get(part, "UNRECOGNISED")))
    print("  MPUIR     = 0x%08X  EL1 MPU regions = %d"
          % (f("mpuir"), f("mpu_regions_el1")))
    print("  HMPUIR    = 0x%08X  (EL2; count field position still to be confirmed)"
          % f("hmpuir_el2"))
    print("  CTR       = 0x%08X" % f("ctr"))
    print("  MPIDR     = 0x%08X" % f("mpidr"))
    print("  ID_PFR0   = 0x%08X" % f("id_pfr0"))
    pfr1 = f("id_pfr1")
    print("  ID_PFR1   = 0x%08X  virtualisation field 0x%X -> EL2 %s"
          % (pfr1, (pfr1 >> 12) & 0xF,
             "implemented" if ((pfr1 >> 12) & 0xF) != 0 else "ABSENT"))
    sctlr = f("sctlr_el1")
    print("  SCTLR     = 0x%08X  M(MPU)=%d C(dcache)=%d I(icache)=%d"
          % (sctlr, sctlr & 1, (sctlr >> 2) & 1, (sctlr >> 12) & 1))
    print("  CNTFRQ    = 0x%08X  (%s)" % (f("cntfrq_el2"),
          "zero as on the FVP; a tick interval derived from it would divide by zero"
          if f("cntfrq_el2") == 0 else "non-zero, programmed before we got here"))

    print("\n===== exception levels traversed =====")
    for label, field, want, wname in (("at EL2 ", "cpsr_el2", 0x1A, "Hyp"),
                                      ("at EL1 ", "cpsr_el1", 0x13, "Supervisor")):
        v = f(field)
        mode = v & 0x1F
        print("  CPSR %s = 0x%08X  mode 0x%02X (%s)  %s"
              % (label, v, mode,
                 {0x1A: "Hyp", 0x13: "Supervisor", 0x1F: "System"}.get(mode, "?"),
                 "as expected" if mode == want else "EXPECTED %s (0x%02X)" % (wname, want)))
end
