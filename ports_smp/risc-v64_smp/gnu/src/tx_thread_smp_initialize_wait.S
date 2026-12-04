/*
 * Copyright (c) 2026 Eclipse ThreadX contributors
 * RISC-V SMP contributions by
 * Eyck-Alexander Jentzsch, MINRES Technologies GmbH
 * Portions of this file were generated with AI assistance.
 * SPDX-License-Identifier: MIT
 */

#include "tx_port.h"

    .section .text
    .align  2
    .global _tx_thread_smp_initialize_wait
    .type   _tx_thread_smp_initialize_wait, @function
_tx_thread_smp_initialize_wait:
    csrci   mstatus, 0x08
    csrr    t0, mhartid
    beqz    t0, .Linitialize_done

    /* Wait until primary initialization has recorded this hart. */
    slli    t1, t0, 2
    la      t4, _tx_thread_system_state
    add     t5, t4, t1
    li      t3, 0xF0F0F0F0
.Lwait_for_initialize:
    lwu     t6, 0(t5)
    bne     t6, t3, .Lwait_for_initialize

    slli    t2, t0, 3
    la      t3, _tx_thread_system_stack_ptr
    add     t3, t3, t2
    sd      sp, 0(t3)

    la      t3, _tx_thread_smp_release_cores_flag
.Lwait_for_release:
    lw      t6, 0(t3)
    beqz    t6, .Lwait_for_release
    fence   r, rw

    fence   rw, w
    sw      zero, 0(t5)

.Lwait_for_primary:
    lw      t6, 0(t4)
    bnez    t6, .Lwait_for_primary
    fence   r, rw

    call    _tx_riscv_smp_hart_initialize
    j       _tx_thread_schedule

.Linitialize_done:
    ret
