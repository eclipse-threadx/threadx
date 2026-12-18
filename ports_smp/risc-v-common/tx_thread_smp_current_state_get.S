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

    .global _tx_thread_smp_current_state_get
    .type   _tx_thread_smp_current_state_get, @function
_tx_thread_smp_current_state_get:
    /* A preempted thread can resume on a different hart. */
    csrrci  t2, mstatus, 0x08
    csrr    t0, mhartid
    la      t1, _tx_thread_system_state
    slli    t0, t0, 2
    add     t1, t1, t0
    lw      a0, 0(t1)
    andi    t2, t2, 0x08
    csrs    mstatus, t2
    ret
