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
/*    _tx_thread_schedule                                RISC-V64/GNU SMP     */
/*                                                           6.2.1        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    Scott Larson, Microsoft Corporation                                 */
/*    Eyck-Alexander Jentzsch, MINRES Technologies GmbH                   */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This function waits for a thread control block pointer to appear in */
/*    the _tx_thread_execute_ptr variable.  Once a thread pointer appears */
/*    in the variable, the corresponding thread is resumed.               */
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
/*    _tx_initialize_kernel_enter          ThreadX entry function         */
/*    _tx_thread_system_return             Return to system from thread   */
/*    _tx_thread_context_restore           Restore thread's context       */
/*                                                                        */
/**************************************************************************/
/* VOID   _tx_thread_schedule(VOID)
{  */
#include "tx_port.h"
    .equ    TX_TRAP_FRAME_SIZE, TX_RISCV_TRAP_FRAME_SIZE
    .equ    TX_SOL_FRAME_SIZE, TX_RISCV_SOL_FRAME_SIZE
    .global  _tx_thread_schedule
_tx_thread_schedule:
    csrr    t4, mhartid
    slli    t5, t4, 3
    la      t0, _tx_thread_execute_ptr
    add     t0, t0, t5
    la      a0, _tx_thread_current_ptr
    add     a0, a0, t5

_tx_thread_schedule_loop:
    csrci   mstatus, 0x08
    ld      t1, 0(t0)
    bnez    t1, _tx_thread_schedule_thread
#ifdef TX_ENABLE_WFI
    /* A pending IPI wakes WFI while MIE is clear. Service it afterwards. */
    wfi
#endif
    csrsi   mstatus, 0x08
    j       _tx_thread_schedule_loop

_tx_thread_schedule_thread:
    /* Claim the thread before publishing that it runs on this hart. */
    addi    t2, t1, TX_THREAD_SMP_LOCK_READY_BIT_OFFSET
    amoswap.w.aq t3, zero, (t2)
    beqz    t3, _tx_thread_schedule_retry

scheduler_found_thread:
    sd      t1, 0(a0)
    fence   rw, rw
    ld      t6, 0(t0)
    beq     t1, t6, _tx_thread_execute_unchanged

    /* The execute slot changed while the thread was being claimed. */
    sd      zero, 0(a0)
    li      t3, 1
    amoswap.w.rl zero, t3, (t2)
_tx_thread_schedule_retry:
    csrsi   mstatus, 0x08
    j       _tx_thread_schedule_loop

_tx_thread_execute_unchanged:

    /* Increment the run count for this thread.  */
    /* _tx_thread_current_ptr -> tx_thread_run_count++;  */

    lw      t2, TX_RISCV_TCB_RUN_COUNT(t1)                                   // Pickup run count
    lw      t3, TX_RISCV_TCB_TIME_SLICE(t1)                                  // Pickup time slice value
    addi    t2, t2, 1                                   // Increment run count
    sw      t2, TX_RISCV_TCB_RUN_COUNT(t1)                                   // Store new run count

    /* Setup time-slice, if present.  */
    /* _tx_timer_time_slice =  _tx_thread_current_ptr -> tx_thread_time_slice;  */

    la      t2, _tx_timer_time_slice                    // Pickup time-slice variable address
    slli    t5, t4, 2
    add     t2, t2, t5

    /* Switch to the thread's stack.  */
    /* SP =  _tx_thread_execute_ptr -> tx_thread_stack_ptr;  */

    ld      sp, TX_RISCV_TCB_STACK_PTR(t1)                                  // Switch to thread's stack
    sw      t3, 0(t2)                                  // Store new time-slice

#ifdef TX_ENABLE_EXECUTION_CHANGE_NOTIFY

    call    _tx_execution_thread_enter                  // Call the thread execution enter function
#endif

    /* Determine if an interrupt frame or a synchronous task suspension frame
       is present.  */

    ld      t2, 0(sp)                                   // Pickup stack type
    beqz    t2, _tx_thread_synch_return                 // If 0, solicited thread return

    /* Determine if floating point registers need to be recovered.  This is an
       interrupt frame, so _tx_thread_context_save built it and may have
       skipped the FP stores when mstatus.FS was Off.  Read back the same slot
       it wrote rather than reloading whatever those slots happen to hold.  */
#if (__riscv_flen == 32) || (__riscv_flen == 64)
    ld      t1, 29*8(sp)                                // Pickup saved mstatus
    srli    t1, t1, 13
    andi    t1, t1, 0x3
    beqz    t1, _tx_thread_schedule_skip_fp_restore // Skip if FS was Off
#endif

#if (__riscv_flen == 32)
    flw     f0, 31*8(sp)                                // Recover ft0
    flw     f1, 32*8(sp)                                // Recover ft1
    flw     f2, 33*8(sp)                                // Recover ft2
    flw     f3, 34*8(sp)                                // Recover ft3
    flw     f4, 35*8(sp)                                // Recover ft4
    flw     f5, 36*8(sp)                                // Recover ft5
    flw     f6, 37*8(sp)                                // Recover ft6
    flw     f7, 38*8(sp)                                // Recover ft7
    flw     f8, 39*8(sp)                                // Recover fs0
    flw     f9, 40*8(sp)                                // Recover fs1
    flw     f10,41*8(sp)                                // Recover fa0
    flw     f11,42*8(sp)                                // Recover fa1
    flw     f12,43*8(sp)                                // Recover fa2
    flw     f13,44*8(sp)                                // Recover fa3
    flw     f14,45*8(sp)                                // Recover fa4
    flw     f15,46*8(sp)                                // Recover fa5
    flw     f16,47*8(sp)                                // Recover fa6
    flw     f17,48*8(sp)                                // Recover fa7
    flw     f18,49*8(sp)                                // Recover fs2
    flw     f19,50*8(sp)                                // Recover fs3
    flw     f20,51*8(sp)                                // Recover fs4
    flw     f21,52*8(sp)                                // Recover fs5
    flw     f22,53*8(sp)                                // Recover fs6
    flw     f23,54*8(sp)                                // Recover fs7
    flw     f24,55*8(sp)                                // Recover fs8
    flw     f25,56*8(sp)                                // Recover fs9
    flw     f26,57*8(sp)                                // Recover fs10
    flw     f27,58*8(sp)                                // Recover fs11
    flw     f28,59*8(sp)                                // Recover ft8
    flw     f29,60*8(sp)                                // Recover ft9
    flw     f30,61*8(sp)                                // Recover ft10
    flw     f31,62*8(sp)                                // Recover ft11
    ld      t0, 63*8(sp)                                // Recover fcsr
    csrw    fcsr, t0                                    // Restore fcsr
#elif (__riscv_flen == 64)
    fld     f0, 31*8(sp)                                // Recover ft0
    fld     f1, 32*8(sp)                                // Recover ft1
    fld     f2, 33*8(sp)                                // Recover ft2
    fld     f3, 34*8(sp)                                // Recover ft3
    fld     f4, 35*8(sp)                                // Recover ft4
    fld     f5, 36*8(sp)                                // Recover ft5
    fld     f6, 37*8(sp)                                // Recover ft6
    fld     f7, 38*8(sp)                                // Recover ft7
    fld     f8, 39*8(sp)                                // Recover fs0
    fld     f9, 40*8(sp)                                // Recover fs1
    fld     f10,41*8(sp)                                // Recover fa0
    fld     f11,42*8(sp)                                // Recover fa1
    fld     f12,43*8(sp)                                // Recover fa2
    fld     f13,44*8(sp)                                // Recover fa3
    fld     f14,45*8(sp)                                // Recover fa4
    fld     f15,46*8(sp)                                // Recover fa5
    fld     f16,47*8(sp)                                // Recover fa6
    fld     f17,48*8(sp)                                // Recover fa7
    fld     f18,49*8(sp)                                // Recover fs2
    fld     f19,50*8(sp)                                // Recover fs3
    fld     f20,51*8(sp)                                // Recover fs4
    fld     f21,52*8(sp)                                // Recover fs5
    fld     f22,53*8(sp)                                // Recover fs6
    fld     f23,54*8(sp)                                // Recover fs7
    fld     f24,55*8(sp)                                // Recover fs8
    fld     f25,56*8(sp)                                // Recover fs9
    fld     f26,57*8(sp)                                // Recover fs10
    fld     f27,58*8(sp)                                // Recover fs11
    fld     f28,59*8(sp)                                // Recover ft8
    fld     f29,60*8(sp)                                // Recover ft9
    fld     f30,61*8(sp)                                // Recover ft10
    fld     f31,62*8(sp)                                // Recover ft11
    ld      t0, 63*8(sp)                                // Recover fcsr
    csrw    fcsr, t0                                    // Restore fcsr
#endif
_tx_thread_schedule_skip_fp_restore:


    /* Recover standard registers.  */

    ld      t0, 30*8(sp)                                // Recover mepc/sepc
    csrw    mepc, t0                                    // Store mepc

    /* Read/modify/write mstatus — same principle as S-mode path. */
    csrr    t0, mstatus
    li      t1, ~0x1888                                 // Clear mask: MIE(3) | MPIE(7) | MPP(11:12)
    and     t0, t0, t1
    li      t1, 0x1880                                  // Set MPP=Machine(0x1800) | MPIE(0x80)
    or      t0, t0, t1
#if defined(__riscv_float_abi_single) || defined(__riscv_float_abi_double)
    li      t1, 0x6000                                  // Set FS=Dirty (bits 14:13)
    or      t0, t0, t1
#endif
    csrw    mstatus, t0                                 // Set mstatus

    ld      ra,  28*8(sp)                               // Recover return address
    ld      t0,  19*8(sp)                               // Recover t0
    ld      t1,  18*8(sp)                               // Recover t1
    ld      t2,  17*8(sp)                               // Recover t2
    ld      s0,  12*8(sp)                               // Recover s0
    ld      s1,  11*8(sp)                               // Recover s1
    ld      a0, 27*8(sp)                                // Recover a0
    ld      a1, 26*8(sp)                                // Recover a1
    ld      a2, 25*8(sp)                                // Recover a2
    ld      a3, 24*8(sp)                                // Recover a3
    ld      a4, 23*8(sp)                                // Recover a4
    ld      a5, 22*8(sp)                                // Recover a5
    ld      a6, 21*8(sp)                                // Recover a6
    ld      a7, 20*8(sp)                                // Recover a7
    ld      s2, 10*8(sp)                                // Recover s2
    ld      s3,  9*8(sp)                                // Recover s3
    ld      s4,  8*8(sp)                                // Recover s4
    ld      s5,  7*8(sp)                                // Recover s5
    ld      s6,  6*8(sp)                                // Recover s6
    ld      s7,  5*8(sp)                                // Recover s7
    ld      s8,  4*8(sp)                                // Recover s8
    ld      s9,  3*8(sp)                                // Recover s9
    ld      s10,  2*8(sp)                               // Recover s10
    ld      s11,  1*8(sp)                               // Recover s11
    ld      t3, 16*8(sp)                                // Recover t3
    ld      t4, 15*8(sp)                                // Recover t4
    ld      t5, 14*8(sp)                                // Recover t5
    ld      t6, 13*8(sp)                                // Recover t6

    addi    sp, sp, TX_TRAP_FRAME_SIZE                  // Recover stack frame - with floating point registers (65*8 data + 8 pad)
    mret                                                // Return to point of interrupt

_tx_thread_synch_return:

#if (__riscv_flen == 32) || (__riscv_flen == 64)
    ld      t0, 14*8(sp)
    srli    t0, t0, 13
    andi    t0, t0, 0x3
    beqz    t0, _tx_thread_solicited_skip_fp_restore
#endif
#if (__riscv_flen == 32)
    flw     f8, 15*8(sp)                                // Recover fs0
    flw     f9, 16*8(sp)                                // Recover fs1
    flw     f18,17*8(sp)                                // Recover fs2
    flw     f19,18*8(sp)                                // Recover fs3
    flw     f20,19*8(sp)                                // Recover fs4
    flw     f21,20*8(sp)                                // Recover fs5
    flw     f22,21*8(sp)                                // Recover fs6
    flw     f23,22*8(sp)                                // Recover fs7
    flw     f24,23*8(sp)                                // Recover fs8
    flw     f25,24*8(sp)                                // Recover fs9
    flw     f26,25*8(sp)                                // Recover fs10
    flw     f27,26*8(sp)                                // Recover fs11
    ld      t0, 27*8(sp)                                // Recover fcsr
    csrw    fcsr, t0                                    //
#elif (__riscv_flen == 64)
    fld     f8, 15*8(sp)                                // Recover fs0
    fld     f9, 16*8(sp)                                // Recover fs1
    fld     f18,17*8(sp)                                // Recover fs2
    fld     f19,18*8(sp)                                // Recover fs3
    fld     f20,19*8(sp)                                // Recover fs4
    fld     f21,20*8(sp)                                // Recover fs5
    fld     f22,21*8(sp)                                // Recover fs6
    fld     f23,22*8(sp)                                // Recover fs7
    fld     f24,23*8(sp)                                // Recover fs8
    fld     f25,24*8(sp)                                // Recover fs9
    fld     f26,25*8(sp)                                // Recover fs10
    fld     f27,26*8(sp)                                // Recover fs11
    ld      t0, 27*8(sp)                                // Recover fcsr
    csrw    fcsr, t0                                    //
#endif


    /* Recover standard preserved registers.  */
    /* Recover standard registers.  */

_tx_thread_solicited_skip_fp_restore:
    ld      ra,  13*8(sp)                               // Recover RA
    ld      s0,  12*8(sp)                               // Recover s0
    ld      s1,  11*8(sp)                               // Recover s1
    ld      s2, 10*8(sp)                                // Recover s2
    ld      s3,  9*8(sp)                                // Recover s3
    ld      s4,  8*8(sp)                                // Recover s4
    ld      s5,  7*8(sp)                                // Recover s5
    ld      s6,  6*8(sp)                                // Recover s6
    ld      s7,  5*8(sp)                                // Recover s7
    ld      s8,  4*8(sp)                                // Recover s8
    ld      s9,  3*8(sp)                                // Recover s9
    ld      s10,  2*8(sp)                               // Recover s10
    ld      s11,  1*8(sp)                               // Recover s11
    ld      t0,  14*8(sp)                               // Recover status register
    csrw    mstatus, t0                                 // Store mstatus, enables interrupt
    addi    sp, sp, TX_SOL_FRAME_SIZE                   // Recover stack frame (29*8 data + 8 pad)
    ret                                                 // Return to thread

/* }  */
