Eclipse ThreadX SMP on RISC-V GNU

Use THREADX_SMP=ON with THREADX_ARCH=risc-v32 or risc-v64 and
THREADX_TOOLCHAIN=gnu. The ports run in machine mode and require the A and
Zicsr extensions. RV32 supports ILP32 without hardware FP and ILP32D. RV64
supports LP64 without hardware FP, LP64F, and LP64D. The ports use a 32-bit
ULONG on both architectures and preserve native-width pointers.

The context sources derive from the corresponding single-core GNU ports at
227586c72edba83c9c876528ef0b2ecc9afdfa37. SMP adds per-hart kernel state,
context publication and claiming, and software interrupt wakeups.

Board integration

Start TX_THREAD_SMP_MAX_CORES contiguous machine-mode harts beginning at
hart 0. Provide a 16-byte aligned system stack for every hart. Hart 0 enters
ThreadX normally. Secondary harts call _tx_thread_smp_initialize_wait after
initializing their stacks. The port calls _tx_riscv_smp_hart_initialize on
each secondary hart after synchronization, with interrupts disabled. Supply
this board routine to install the local trap vector and configure the local
interrupt controller.

Supply _tx_initialize_low_level for hart 0. Set _tx_initialize_unused_memory
and its _tx_thread_system_stack_ptr slot, initialize the board, and install
the trap vector. Make one hart-0 hardware tick call _tx_timer_interrupt per
configured ThreadX tick. Supply _tx_thread_smp_core_preempt(UINT core) to
trigger an IPI and clear the IPI in the target hart's handler.

The trap entry reserves TX_RISCV_TRAP_FRAME_SIZE bytes and saves the
interrupted ra in slot 28 at the native register width. It calls
_tx_thread_context_save, runs the board handler, then transfers control to
_tx_thread_context_restore. Keep the stack 16-byte aligned at each call.

The ready-token offset in each tx_port.h is a byte displacement for an
assembly atomic operation. After changing the control block, preceding
members, or thread and timer extensions, remeasure with the target compiler.
The port's C99 offset checks are built with the kernel and reject a mismatch.
