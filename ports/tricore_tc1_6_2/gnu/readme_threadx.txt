           Eclipse ThreadX for TriCore TC1.6.2 (Infineon AURIX TC3)

                              Using the AURIX GCC Tools


1.  Prerequisites

The port runs on CPU0 of an AURIX TC3 device and was developed on the AURIX
TC375 Lite Kit (KIT_A2G_TC375_LITE). It requires the AURIX GCC
(tricore-elf-gcc) on PATH and uses no driver library.


2.  Building the ThreadX Run-time Library

With CMake from the repository root, run:

   cmake -S . -B build -DCMAKE_TOOLCHAIN_FILE=cmake/tricore_tc1_6_2.cmake
   cmake --build build

The build produces the library tx.a, which the application links. tx.a does
not contain _tx_initialize_low_level and the timer interrupt, because both
depend on the board; the application provides them (section 4).

inc/tx_port.h holds the definitions for the ThreadX common sources and the
application, including the settings that tx_user.h or the command line may
override. src/tx_port_tricore.h holds the internal definitions of the port.


3.  Demonstration System

In example_build, run:

   ./build_threadx_sample.sh

or, on Windows:

   build_threadx_sample.bat

This builds tx.a and sample_threadx.elf for the TC375 Lite Kit from:

  sample_threadx.c           samples/demo_threadx.c with the event trace
                             start (section 8)
  tx_initialize_low_level.c  low-level initialisation, trap vector table
                             with the ThreadX system call and timer
                             interrupt
  Lcf_Gnuc_Tricore_Tc.lsl    linker script of the TC375

The start-up code is crt0-tc38xx.o of the AURIX GCC. The AURIX GCC has no
TC37x device; -mcpu=tc38xx selects the same TC1.6.2 core and start-up code
that applies to the TC375 unchanged. Lcf_Gnuc_Tricore_Tc.lsl, given with -T,
replaces the default linker script of the compiler. The start-up code is
located at 0xA0000000, at which the boot mode header of the board starts
CPU0, and occupies the first 1 KiB of program flash bank 0. The linker
script therefore places the trap vector table of the example after it, not
at LCF_TRAPVEC0_START. The build produces no boot mode header.

The clock system keeps its reset state: the system runs from the back-up
clock of 100 MHz, and the caches stay disabled. CPU1 and CPU2 stay halted.


4.  System Initialization

main calls tx_kernel_enter. Interrupts stay disabled from reset until
_tx_thread_schedule starts the first thread. The port clears PSW.IS at the
start of _tx_initialize_kernel_enter (TX_PORT_SPECIFIC_PRE_INITIALIZATION),
so traps and interrupts switch to the interrupt stack.

_tx_initialize_low_level:

  - sets the first unused memory to __TX_FREE_MEM, which
    Lcf_Gnuc_Tricore_Tc.lsl defines after the heap; the data RAM of CPU0
    (LCF_DSPR0_SIZE) up to the user stack is free for tx_application_define,
  - loads BTV with _tx_trap_table and BIV with __INTTAB_CPU0, the vector
    table of Lcf_Gnuc_Tricore_Tc.lsl; it clears the CPU0 ENDINIT bit for
    both,
  - sets up the ThreadX timer (section 7),
  - sets up the dispatch interrupt: TX_PORT_TRICORE_DISPATCH_SRC for CPU0
    with TX_PORT_TRICORE_DISPATCH_PRIORITY, enabled (section 5).


5.  Thread Scheduling

ThreadX enters the scheduler through system call
TX_PORT_TRICORE_SYSCALL_ID_SCHEDULE. The class 6 trap entry shall save the
lower context with SVLCX and call _tx_thread_syscall_handler with the trap
identification number. Any other number goes to tx_port_tricore_syscall_hook,
which runs like an interrupt handler; its weak default stops the CPU. The
hook runs on the interrupt stack with ICR.CCPN raised to at least
TX_PORT_TRICORE_DISPATCH_PRIORITY, so the dispatch interrupt cannot switch
the calling thread out of the hook, even if the hook enables interrupts. A
thread that the hook makes ready runs once the hook returns.

An interrupt or trap handler that makes another thread ready requests the
dispatch interrupt _tx_thread_dispatch_isr, a software request on the SRC at
TX_PORT_TRICORE_DISPATCH_SRC_ADDRESS (SRC_GPSR00 of the TC3xx, 0xF0038990, by
default) at TX_PORT_TRICORE_DISPATCH_PRIORITY (1 by default).


6.  Thread Context

A thread's context is its CSA chain; the port keeps the link to it in
tx_thread_csa (TX_THREAD_EXTENSION_0). The thread stack holds only local
data. A new thread starts at its entry function in supervisor mode with
interrupts enabled. The FPU state is part of the CSAs, so threads use the
FPU without setup.

CSA budget: a suspended thread holds one CSA per call level plus two; each
active interrupt or trap holds two plus one per call level. ThreadX stack
checking does not cover the CSAs. The CSA area of CPU0 (LCF_CSA0_SIZE,
16 KiB, in Lcf_Gnuc_Tricore_Tc.lsl) shall hold the chains of all threads
plus the deepest interrupt nesting, up to LCX as set by the start-up code.
If the CSAs for a new thread would reach LCX, tx_thread_create or
tx_thread_reset raises FCD.


7.  Timer and Interrupt Handling

The ThreadX timer uses STM0 compare 0 with TX_TIMER_TICKS_PER_SECOND (1000
by default) ticks per second. The timer interrupt has the priority
TX_PORT_TRICORE_TIMER_INTERRUPT_PRIORITY (2 by default). If STM has passed
the next compare value or is within STM_CMP0_MARGIN of it, the ticks in
between are lost.

TX_DISABLE clears ICR.IE by default. With TX_PORT_USE_CCPN defined, it
raises ICR.CCPN to TX_PORT_CCPN (31 by default) instead and never lowers it;
interrupts above TX_PORT_CCPN stay enabled in ThreadX critical sections and
shall not call ThreadX services. TX_RESTORE restores the previous ICR.

An ISR that calls ThreadX services is a plain interrupt handler on CPU0 with
a priority above TX_PORT_TRICORE_DISPATCH_PRIORITY and, with
TX_PORT_USE_CCPN, not above TX_PORT_CCPN. _tx_thread_context_save and
_tx_thread_context_restore have no effect on this port.
TX_PORT_TRICORE_INTERRUPT(isr, priority) in tx_port.h defines such a handler
and places its vector table entry in the section .intvec_tc0_<priority>.
The linker script shall locate this section at BIV + 32 * priority;
Lcf_Gnuc_Tricore_Tc.lsl does so for the priorities 0 to 255.

Interrupts and traps taken from a thread switch to the CPU0 interrupt stack
(LCF_ISTACK0_SIZE, 1 KiB, in Lcf_Gnuc_Tricore_Tc.lsl). It holds the local
data of all nested handlers, including the scheduler's idle wait, so thread
stacks need no interrupt reserve.


8.  Event Trace

With TX_ENABLE_EVENT_TRACE, the application calls tx_trace_enable with its
trace buffer, at the earliest at the start of tx_application_define, because
kernel initialisation resets the trace. The time stamp is the lower word of
STM0 (TX_TRACE_TIME_SOURCE in tx_port.h).


9.  Execution Profile and Low Power

With TX_EXECUTION_PROFILE_ENABLE, an application ISR that shall be measured
calls _tx_execution_isr_enter first and _tx_execution_isr_exit last, both
with interrupts disabled. The time of a nested ISR counts for the outermost
one. Without these calls, the time of an ISR counts for the interrupted
thread or as idle time.

Limitation: the port does not support TX_LOW_POWER. The idle loop of the
scheduler calls neither tx_low_power_enter nor tx_low_power_exit and keeps
the CPU running. A wait in the idle loop would run with interrupts enabled:
an interrupt that makes a thread ready between the check of
_tx_thread_execute_ptr and the wait would not end the wait, and the thread
would not run before the next interrupt.


10. Improving Performance

The example build scripts compile with -O0 -g3 for debugging.
cmake/tricore_tc1_6_2.cmake compiles with -O0 -g3 for the build type Debug,
-O2 for Release, -O2 -g3 for RelWithDebInfo and -Os for MinSizeRel. The
regression test passes with -O0, -O2 and -Os. TX_DISABLE_ERROR_CHECKING
removes the ThreadX API error checking.


11. Validation

The ThreadX regression test runs on the TC375 Lite Kit in every
configuration of test/tx/cmake/tricore_tc1_6_2 (see its README.md). The
coverage build of the test measures the line and branch coverage of the
common sources, the port and the utilities.

The tests do not execute the following code of the port:

  - The loop at the end of _tx_thread_schedule. The system call
    TX_PORT_TRICORE_SYSCALL_ID_SCHEDULE returns to the first thread, never
    to _tx_thread_schedule. The loop only stops the CPU if it returns.

  - The weak default of tx_port_tricore_syscall_hook. ThreadX issues only
    the system call TX_PORT_TRICORE_SYSCALL_ID_SCHEDULE; another number is
    an application error unless the application provides the hook
    (section 5). The weak default stops the CPU and does not return. The
    port test threadx_tricore_syscall_hook_test.c provides the hook and
    executes the default case of _tx_thread_syscall_handler.

  - The branch of _tx_thread_stack_build for a free context list without
    two CSAs, and its loop. The branch is reached only if the CSA area is
    too small (section 6). The two SVLCX instructions then raise FCU or FCD,
    whose trap handler stops the CPU. The loop is reached only if an FCD
    handler returns.

  - _tx_thread_context_save and _tx_thread_context_restore. Both functions
    are empty and exist for interrupt handlers written for other ports
    (section 7); nothing in the port calls them.

With TX_PORT_USE_CCPN, gcov counts the branches of each inlined copy of
__disable_interrupts in tx_port.h separately. Each outcome of the CCPN
comparison is taken in at least one copy, but not in every copy.


12. Revision History

For generic code revision information, refer to readme_threadx_generic.txt.
The following details the revision information of this port:

Initial ThreadX version 6.5.2 for TriCore TC1.6.2 using AURIX GCC tools.
