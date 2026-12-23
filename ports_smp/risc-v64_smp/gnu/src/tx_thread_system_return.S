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
/**************************************************************************/
/*                                                                        */
/*  FUNCTION                                               RELEASE        */
/*                                                                        */
/*    _tx_thread_system_return                           RISC-V64/GNU SMP     */
/*                                                           6.2.1        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    Scott Larson, Microsoft Corporation                                 */
/*    Eyck-Alexander Jentzsch, MINRES Technologies GmbH                   */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This function is target processor specific.  It is used to transfer */
/*    control from a thread back to the system.  Only a minimal context   */
/*    is saved since the compiler assumes temp registers are going to get */
/*    slicked by a function call anyway.                                  */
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
/*    _tx_thread_schedule                   Thread scheduling loop        */
/*                                                                        */
/*  CALLED BY                                                             */
/*                                                                        */
/*    ThreadX components                                                  */
/*                                                                        */
/**************************************************************************/
/* VOID   _tx_thread_system_return(VOID)
{  */
#include "tx_port.h"
    .equ    TX_SOL_FRAME_SIZE, TX_RISCV_SOL_FRAME_SIZE
    .global  _tx_thread_system_return
_tx_thread_system_return:

    /* Save minimal context on the stack.  */
    /* sp -= sizeof(stack_frame);  */

    addi    sp, sp, -TX_SOL_FRAME_SIZE                  // Allocate space on the stack

    csrr    t0, mstatus
    sd      t0, 14*8(sp)
#if (__riscv_flen == 32) || (__riscv_flen == 64)
    srli    t1, t0, 13
    andi    t1, t1, 0x3
    beqz    t1, _tx_thread_system_return_skip_fp
#endif

    /* Store floating point preserved registers.  */
#if (__riscv_flen == 32)
    fsw     f8,  15*8(sp)                               // Store fs0
    fsw     f9,  16*8(sp)                               // Store fs1
    fsw     f18, 17*8(sp)                               // Store fs2
    fsw     f19, 18*8(sp)                               // Store fs3
    fsw     f20, 19*8(sp)                               // Store fs4
    fsw     f21, 20*8(sp)                               // Store fs5
    fsw     f22, 21*8(sp)                               // Store fs6
    fsw     f23, 22*8(sp)                               // Store fs7
    fsw     f24, 23*8(sp)                               // Store fs8
    fsw     f25, 24*8(sp)                               // Store fs9
    fsw     f26, 25*8(sp)                               // Store fs10
    fsw     f27, 26*8(sp)                               // Store fs11
    csrr    t0, fcsr
    sd      t0, 27*8(sp)                                // Store fcsr
#elif (__riscv_flen == 64)
    fsd     f8,  15*8(sp)                               // Store fs0
    fsd     f9,  16*8(sp)                               // Store fs1
    fsd     f18, 17*8(sp)                               // Store fs2
    fsd     f19, 18*8(sp)                               // Store fs3
    fsd     f20, 19*8(sp)                               // Store fs4
    fsd     f21, 20*8(sp)                               // Store fs5
    fsd     f22, 21*8(sp)                               // Store fs6
    fsd     f23, 22*8(sp)                               // Store fs7
    fsd     f24, 23*8(sp)                               // Store fs8
    fsd     f25, 24*8(sp)                               // Store fs9
    fsd     f26, 25*8(sp)                               // Store fs10
    fsd     f27, 26*8(sp)                               // Store fs11
    csrr    t0, fcsr
    sd      t0, 27*8(sp)                                // Store fcsr
#endif


_tx_thread_system_return_skip_fp:
    sd      zero,  0(sp)                                // Solicited stack type
    sd      ra,  13*8(sp)                               // Save return address
    sd      s0,  12*8(sp)                               // Save s0
    sd      s1,  11*8(sp)                               // Save s1
    sd      s2,  10*8(sp)                               // Save s2
    sd      s3,   9*8(sp)                               // Save s3
    sd      s4,   8*8(sp)                               // Save s4
    sd      s5,   7*8(sp)                               // Save s5
    sd      s6,   6*8(sp)                               // Save s6
    sd      s7,   5*8(sp)                               // Save s7
    sd      s8,   4*8(sp)                               // Save s8
    sd      s9,   3*8(sp)                               // Save s9
    sd      s10,  2*8(sp)                               // Save s10
    sd      s11,  1*8(sp)                               // Save s11
    /* Lockout interrupts. will be enabled in _tx_thread_schedule  */

    csrci   mstatus, 0x08                               // Disable interrupts (MIE bit 3)

#ifdef TX_ENABLE_EXECUTION_CHANGE_NOTIFY

    call    _tx_execution_thread_exit                   // Call the thread execution exit function
#endif

    csrr    t5, mhartid
    slli    t6, t5, 3
    la      t0, _tx_thread_current_ptr
    add     t0, t0, t6
    ld      t1, 0(t0)
    sd      sp, TX_RISCV_TCB_STACK_PTR(t1)

    la      t2, _tx_thread_system_stack_ptr
    add     t2, t2, t6
    ld      sp, 0(t2)

    slli    t6, t5, 2
    la      t4, _tx_timer_time_slice
    add     t4, t4, t6
    lw      t3, 0(t4)
    beqz    t3, _tx_thread_dont_save_ts
    sw      t3, TX_RISCV_TCB_TIME_SLICE(t1)
    sw      zero, 0(t4)

_tx_thread_dont_save_ts:
    /* Publish the saved context before another hart can claim the thread. */
    sd      zero, 0(t0)
    addi    t3, t1, TX_THREAD_SMP_LOCK_READY_BIT_OFFSET
    li      t4, 1
    amoswap.w.rl zero, t4, (t3)

    /* The kernel enters system return with SMP protection held. */
    la      t3, _tx_thread_preempt_disable
    sw      zero, 0(t3)
    la      t3, _tx_thread_smp_protection
    sw      zero, TX_RISCV_SMP_PROTECT_COUNT(t3)
    li      t4, -1
    sw      t4, TX_RISCV_SMP_PROTECT_CORE(t3)
    amoswap.w.rl zero, zero, (t3)
    j       _tx_thread_schedule

/* } */
