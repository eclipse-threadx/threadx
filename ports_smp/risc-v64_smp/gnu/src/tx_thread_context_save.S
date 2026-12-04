/***************************************************************************
 * Copyright (c) 2024 Microsoft Corporation
 * Copyright (c) 2026 Eclipse ThreadX contributors
 * Copyright (c) 2026-present Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT

 **************************************************************************/
/* Portions of this file were generated with AI assistance. */

// Portions of this file were generated with AI assistance.

/**************************************************************************/
/**************************************************************************/
/**                                                                       */
/** ThreadX Component                                                     */
/**                                                                       */
/**   Thread                                                              */
/**                                                                       */
/**************************************************************************/
/**************************************************************************/

    .section .text
#include "tx_port.h"
    .equ    TX_TRAP_FRAME_SIZE, TX_RISCV_TRAP_FRAME_SIZE
/**************************************************************************/
/*                                                                        */
/*  FUNCTION                                               RELEASE        */
/*                                                                        */
/*    _tx_thread_context_save                            RISC-V64/GNU SMP     */
/*                                                           6.2.1        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    Scott Larson, Microsoft Corporation                                 */
/*    Wei-Chen Lai, National Cheng Kung University                        */
/*    Eyck-Alexander Jentzsch, MINRES Technologies GmbH                   */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This function saves the context of an executing thread in the       */
/*    beginning of interrupt processing.  The function also ensures that  */
/*    the system stack is used upon return to the calling ISR.            */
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
/*    ISRs                                                                */
/*                                                                        */
/**************************************************************************/
/* VOID   _tx_thread_context_save(VOID)
{  */
    .global      _tx_thread_context_save
_tx_thread_context_save:

    /* Upon entry to this routine, it is assumed that interrupts are locked
       out and the interrupt stack frame has been allocated and ra has
       been saved on the stack. */

    sd      t0, 19*8(sp)                                // First store t0 and t1
    sd      t1, 18*8(sp)

    la      t0, _tx_thread_system_state                 // Pickup address of system state
    csrr    t1, mhartid
    slli    t1, t1, 2
    add     t0, t0, t1
    lw      t1, 0(t0)                                   // Pickup system state

    /* Check for a nested interrupt condition.  */
    /* if (_tx_thread_system_state++)
    {  */
    beqz    t1, _tx_thread_not_nested_save              // If 0, first interrupt condition
    addi    t1, t1, 1                                   // Increment the interrupt counter
    sw      t1, 0(t0)                                   // Store the interrupt counter

    /* Nested interrupt condition.
       Save the rest of the scratch registers on the stack and return to the
       calling ISR.  */

    sd      t2,  17*8(sp)                               // Store t2
    sd      s0,  12*8(sp)                               // Store s0
    sd      a0, 27*8(sp)                                // Store a0
    sd      a1, 26*8(sp)                                // Store a1
    sd      a2, 25*8(sp)                                // Store a2
    sd      a3, 24*8(sp)                                // Store a3
    sd      a4, 23*8(sp)                                // Store a4
    sd      a5, 22*8(sp)                                // Store a5
    sd      a6, 21*8(sp)                                // Store a6
    sd      a7, 20*8(sp)                                // Store a7
    sd      t3, 16*8(sp)                                // Store t3
    sd      t4, 15*8(sp)                                // Store t4
    sd      t5, 14*8(sp)                                // Store t5
    sd      t6, 13*8(sp)                                // Store t6
    csrr    t0, mepc                                    // Load exception program counter
    sd      t0, 30*8(sp)                                // Save it on the stack

    /* Save mstatus and skip FP state if FS is Off.  */
    csrr    t0, mstatus
    sd      t0, 29*8(sp)                                // Save mstatus
#if defined(__riscv_float_abi_single) || defined(__riscv_float_abi_double)
    srli    t1, t0, 13
    andi    t1, t1, 0x3
    beqz    t1, _tx_thread_skip_nested_fpu_save         // Skip if FS was Off
#endif

    /* Save floating point scratch registers if floating point is enabled.  */
#if (__riscv_flen == 32)
    fsw     f0, 31*8(sp)                                // Store ft0
    fsw     f1, 32*8(sp)                                // Store ft1
    fsw     f2, 33*8(sp)                                // Store ft2
    fsw     f3, 34*8(sp)                                // Store ft3
    fsw     f4, 35*8(sp)                                // Store ft4
    fsw     f5, 36*8(sp)                                // Store ft5
    fsw     f6, 37*8(sp)                                // Store ft6
    fsw     f7, 38*8(sp)                                // Store ft7
    fsw     f10,41*8(sp)                                // Store fa0
    fsw     f11,42*8(sp)                                // Store fa1
    fsw     f12,43*8(sp)                                // Store fa2
    fsw     f13,44*8(sp)                                // Store fa3
    fsw     f14,45*8(sp)                                // Store fa4
    fsw     f15,46*8(sp)                                // Store fa5
    fsw     f16,47*8(sp)                                // Store fa6
    fsw     f17,48*8(sp)                                // Store fa7
    fsw     f28,59*8(sp)                                // Store ft8
    fsw     f29,60*8(sp)                                // Store ft9
    fsw     f30,61*8(sp)                                // Store ft10
    fsw     f31,62*8(sp)                                // Store ft11
    csrr    t0, fcsr
    sd      t0, 63*8(sp)                                // Store fcsr
#elif (__riscv_flen == 64)
    fsd     f0, 31*8(sp)                                // Store ft0
    fsd     f1, 32*8(sp)                                // Store ft1
    fsd     f2, 33*8(sp)                                // Store ft2
    fsd     f3, 34*8(sp)                                // Store ft3
    fsd     f4, 35*8(sp)                                // Store ft4
    fsd     f5, 36*8(sp)                                // Store ft5
    fsd     f6, 37*8(sp)                                // Store ft6
    fsd     f7, 38*8(sp)                                // Store ft7
#if defined(__riscv_float_abi_single)
    fsd     f8,  39*8(sp)                               // Store fs0
    fsd     f9,  40*8(sp)                               // Store fs1
    fsd     f18, 49*8(sp)                               // Store fs2
    fsd     f19, 50*8(sp)                               // Store fs3
    fsd     f20, 51*8(sp)                               // Store fs4
    fsd     f21, 52*8(sp)                               // Store fs5
    fsd     f22, 53*8(sp)                               // Store fs6
    fsd     f23, 54*8(sp)                               // Store fs7
    fsd     f24, 55*8(sp)                               // Store fs8
    fsd     f25, 56*8(sp)                               // Store fs9
    fsd     f26, 57*8(sp)                               // Store fs10
    fsd     f27, 58*8(sp)                               // Store fs11
#endif
    fsd     f10,41*8(sp)                                // Store fa0
    fsd     f11,42*8(sp)                                // Store fa1
    fsd     f12,43*8(sp)                                // Store fa2
    fsd     f13,44*8(sp)                                // Store fa3
    fsd     f14,45*8(sp)                                // Store fa4
    fsd     f15,46*8(sp)                                // Store fa5
    fsd     f16,47*8(sp)                                // Store fa6
    fsd     f17,48*8(sp)                                // Store fa7
    fsd     f28,59*8(sp)                                // Store ft8
    fsd     f29,60*8(sp)                                // Store ft9
    fsd     f30,61*8(sp)                                // Store ft10
    fsd     f31,62*8(sp)                                // Store ft11
    csrr    t0, fcsr
    sd      t0, 63*8(sp)                                // Store fcsr
#endif
_tx_thread_skip_nested_fpu_save:


#ifdef TX_ENABLE_EXECUTION_CHANGE_NOTIFY
    addi    sp, sp, -16                                 // Reserve space to save the return address
    sd      ra, 0(sp)                                   // Save the return address
    call    _tx_execution_isr_enter                     // Call the ISR execution enter function
    ld      ra, 0(sp)                                   // Recover the return address
    addi    sp, sp, 16                                  // Recover the reserved stack space
#endif

    ret                                                 // Return to calling ISR

_tx_thread_not_nested_save:
    /* }  */

    /* Otherwise, not nested, check to see if a thread was running.  */
    /* else if (_tx_thread_current_ptr)
    {  */
    addi    t1, t1, 1                                   // Increment the interrupt counter
    sw      t1, 0(t0)                                   // Store the interrupt counter

    /* Not nested: Find the user thread that was running and load our SP */

    la      t0, _tx_thread_current_ptr                  // Pickup current thread pointer address
    csrr    t1, mhartid
    slli    t1, t1, 3
    add     t0, t0, t1
    ld      t0, 0(t0)                                   // Pickup current thread pointer
    beqz    t0, _tx_thread_idle_system_save             // If NULL, idle system was interrupted

    /* Save the standard scratch registers.  */

    sd      t2,  17*8(sp)                               // Store t2
    sd      s0,  12*8(sp)                               // Store s0
    sd      a0, 27*8(sp)                                // Store a0
    sd      a1, 26*8(sp)                                // Store a1
    sd      a2, 25*8(sp)                                // Store a2
    sd      a3, 24*8(sp)                                // Store a3
    sd      a4, 23*8(sp)                                // Store a4
    sd      a5, 22*8(sp)                                // Store a5
    sd      a6, 21*8(sp)                                // Store a6
    sd      a7, 20*8(sp)                                // Store a7
    sd      t3, 16*8(sp)                                // Store t3
    sd      t4, 15*8(sp)                                // Store t4
    sd      t5, 14*8(sp)                                // Store t5
    sd      t6, 13*8(sp)                                // Store t6

    csrr    t1, mepc                                    // Load exception program counter
    sd      t1, 30*8(sp)                                // Save it on the stack

    /* Save mstatus and skip FP state if FS is Off.  */
    csrr    t1, mstatus
    sd      t1, 29*8(sp)                                // Save mstatus
#if defined(__riscv_float_abi_single) || defined(__riscv_float_abi_double)
    srli    t2, t1, 13
    andi    t2, t2, 0x3
    beqz    t2, _tx_thread_skip_fpu_save                // Skip if FS was Off
#endif

    /* Save floating point scratch registers if floating point is enabled.  */
#if (__riscv_flen == 32)
    fsw     f0, 31*8(sp)                                // Store ft0
    fsw     f1, 32*8(sp)                                // Store ft1
    fsw     f2, 33*8(sp)                                // Store ft2
    fsw     f3, 34*8(sp)                                // Store ft3
    fsw     f4, 35*8(sp)                                // Store ft4
    fsw     f5, 36*8(sp)                                // Store ft5
    fsw     f6, 37*8(sp)                                // Store ft6
    fsw     f7, 38*8(sp)                                // Store ft7
    fsw     f10,41*8(sp)                                // Store fa0
    fsw     f11,42*8(sp)                                // Store fa1
    fsw     f12,43*8(sp)                                // Store fa2
    fsw     f13,44*8(sp)                                // Store fa3
    fsw     f14,45*8(sp)                                // Store fa4
    fsw     f15,46*8(sp)                                // Store fa5
    fsw     f16,47*8(sp)                                // Store fa6
    fsw     f17,48*8(sp)                                // Store fa7
    fsw     f28,59*8(sp)                                // Store ft8
    fsw     f29,60*8(sp)                                // Store ft9
    fsw     f30,61*8(sp)                                // Store ft10
    fsw     f31,62*8(sp)                                // Store ft11
    csrr    t0, fcsr
    sd      t0, 63*8(sp)                                // Store fcsr
#elif (__riscv_flen == 64)
    fsd     f0, 31*8(sp)                                // Store ft0
    fsd     f1, 32*8(sp)                                // Store ft1
    fsd     f2, 33*8(sp)                                // Store ft2
    fsd     f3, 34*8(sp)                                // Store ft3
    fsd     f4, 35*8(sp)                                // Store ft4
    fsd     f5, 36*8(sp)                                // Store ft5
    fsd     f6, 37*8(sp)                                // Store ft6
    fsd     f7, 38*8(sp)                                // Store ft7
#if defined(__riscv_float_abi_single)
    fsd     f8,  39*8(sp)                               // Store fs0
    fsd     f9,  40*8(sp)                               // Store fs1
    fsd     f18, 49*8(sp)                               // Store fs2
    fsd     f19, 50*8(sp)                               // Store fs3
    fsd     f20, 51*8(sp)                               // Store fs4
    fsd     f21, 52*8(sp)                               // Store fs5
    fsd     f22, 53*8(sp)                               // Store fs6
    fsd     f23, 54*8(sp)                               // Store fs7
    fsd     f24, 55*8(sp)                               // Store fs8
    fsd     f25, 56*8(sp)                               // Store fs9
    fsd     f26, 57*8(sp)                               // Store fs10
    fsd     f27, 58*8(sp)                               // Store fs11
#endif
    fsd     f10,41*8(sp)                                // Store fa0
    fsd     f11,42*8(sp)                                // Store fa1
    fsd     f12,43*8(sp)                                // Store fa2
    fsd     f13,44*8(sp)                                // Store fa3
    fsd     f14,45*8(sp)                                // Store fa4
    fsd     f15,46*8(sp)                                // Store fa5
    fsd     f16,47*8(sp)                                // Store fa6
    fsd     f17,48*8(sp)                                // Store fa7
    fsd     f28,59*8(sp)                                // Store ft8
    fsd     f29,60*8(sp)                                // Store ft9
    fsd     f30,61*8(sp)                                // Store ft10
    fsd     f31,62*8(sp)                                // Store ft11
    csrr    t0, fcsr
    sd      t0, 63*8(sp)                                // Store fcsr
#endif
_tx_thread_skip_fpu_save:


    /* Save the current stack pointer in the thread's control block.  */
    /* _tx_thread_current_ptr -> tx_thread_stack_ptr =  sp;  */

    /* Switch to the system stack.  */
    /* sp =  _tx_thread_system_stack_ptr;  */

    la      t1, _tx_thread_current_ptr                  // Pickup current thread pointer address
    csrr    t0, mhartid
    slli    t0, t0, 3
    add     t1, t1, t0
    ld      t1, 0(t1)                                   // Pickup current thread pointer
    sd      sp, TX_RISCV_TCB_STACK_PTR(t1)                                   // Save stack pointer

#ifdef TX_ENABLE_EXECUTION_CHANGE_NOTIFY
    /* _tx_execution_isr_enter is called with thread stack pointer */
    addi    sp, sp, -16                                 // Reserve space to save the return address
    sd      ra, 0(sp)                                   // Save the return address
    call    _tx_execution_isr_enter                     // Call the ISR execution enter function
    ld      ra, 0(sp)                                   // Recover the return address
    addi    sp, sp, 16                                  // Recover the reserved stack space
#endif

    la      t0, _tx_thread_system_stack_ptr             // Pickup system stack pointer address
    csrr    t1, mhartid
    slli    t1, t1, 3
    add     t0, t0, t1
    ld      sp, 0(t0)                                   // Switch to system stack
    ret                                                 // Return to calling ISR

    /* }
    else
    {  */

_tx_thread_idle_system_save:


#ifdef TX_ENABLE_EXECUTION_CHANGE_NOTIFY
    addi    sp, sp, -16                                 // Reserve space to save the return address
    sd      ra, 0(sp)                                   // Save the return address
    call    _tx_execution_isr_enter                     // Call the ISR execution enter function
    ld      ra, 0(sp)                                   // Recover the return address
    addi    sp, sp, 16                                  // Recover the reserved stack space
#endif

    /* Interrupt occurred in the scheduling loop.  */

    /* }
}  */
    addi    sp, sp, TX_TRAP_FRAME_SIZE                  // Recover stack frame - with floating point enabled (65*8 data + 8 pad)

    ret                                                 // Return to calling ISR
