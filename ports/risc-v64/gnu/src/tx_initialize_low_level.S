/***************************************************************************
 * Copyright (c) 2024 Microsoft Corporation
 * Copyright (c) 2026-present Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/

// Portions of this file were generated with AI assistance.


/**************************************************************************/
/**************************************************************************/
/**                                                                       */
/** ThreadX Component                                                     */
/**                                                                       */
/**   Initialize                                                          */
/**                                                                       */
/**************************************************************************/
/**************************************************************************/

    .section .text
/**************************************************************************/
/*                                                                        */
/*  FUNCTION                                               RELEASE        */
/*                                                                        */
/*    _tx_initialize_low_level                           RISC-V64/GNU     */
/*                                                           6.2.1        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    Scott Larson, Microsoft Corporation                                 */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This function is responsible for any low-level processor            */
/*    initialization, including setting up interrupt vectors, setting     */
/*    up a periodic timer interrupt source, saving the system stack       */
/*    pointer for use in ISR processing later, and finding the first      */
/*    available RAM memory address for tx_application_define.             */
/*                                                                        */
/*  INPUT                                                                 */
/*                                                                        */
/*    None                                                                */
/*                                                                        */
/*  OUTPUT                                                                */
/*                                                                        */
/*    None                                                                */
/*                                                                        */
/*  CALLS                                                                 */
/*                                                                        */
/*    None                                                                */
/*                                                                        */
/*  CALLED BY                                                             */
/*                                                                        */
/*    _tx_initialize_kernel_enter           ThreadX entry function        */
/*                                                                        */
/**************************************************************************/
/* VOID   _tx_initialize_low_level(VOID)
{  */
    .global  _tx_initialize_low_level
    .weak    _tx_initialize_low_level
    .weak    _end
_tx_initialize_low_level:
    /* Save the system stack pointer.  */
    /* _tx_thread_system_stack_ptr = sp;  */
    la      t0, _tx_thread_system_stack_ptr
    sd      sp, 0(t0)                                   // Save system stack pointer

    /* Pickup first free address.  */
    /* _tx_initialize_unused_memory = _end;  */
    /* The linker script must define _end after all the memory the program uses.
       The reference is weak: without _end, the address is TX_NULL.  */
    la      t0, _end                                    // Pickup first free address
    la      t1, _tx_initialize_unused_memory
    sd      t0, 0(t1)                                   // Save unused memory address

    /* Initialize floating point control/status register if floating point is enabled.  */
#ifdef __riscv_flen
#ifdef TX_RISCV_SMODE
    li      t0, 0x2000                                  // Set sstatus.FS to Initial (bits 14:13 = 01) so the fcsr write cannot trap
    csrrs   zero, sstatus, t0
#else
    li      t0, 0x2000                                  // Set mstatus.FS to Initial (bits 14:13 = 01) so the fcsr write cannot trap
    csrrs   zero, mstatus, t0
#endif
    li      t0, 0
    csrw    fcsr, t0                                    // Clear FP control/status register
#endif

#ifdef __riscv_vector
    li      t0, 0x200                                   // Set VS=Initial before a vector restore
#ifdef TX_RISCV_SMODE
    csrrs   zero, sstatus, t0
#else
    csrrs   zero, mstatus, t0
#endif
#endif

    ret

/* Timer Interrupt Handler Note:
   Platform-specific implementations must provide their own timer ISR.
   The timer interrupt handler should follow this execution flow:

   1. Disable interrupts (if not done by hardware exception entry)
   2. Allocate interrupt stack frame (65*8 bytes with FP, 32*8 bytes without)
   3. Save RA (x1) on the stack at offset 28*8
   4. Call _tx_thread_context_save to save thread context
   5. Call _tx_timer_interrupt to process the timer tick
   6. Call _tx_thread_context_restore to resume execution (does not return)

   Example (for CLINT timer):

       _tx_timer_interrupt_handler:
           addi    sp, sp, -32*8
           sd      ra, 28*8(sp)
           call    _tx_thread_context_save
           call    _tx_timer_interrupt
           j       _tx_thread_context_restore

   The port assumes Machine mode (M-mode) execution.
   For Supervisor mode (S-mode), use sstatus and SIE/SPIE instead of mstatus.
   See the RISC-V Privileged Specification for more details. */
