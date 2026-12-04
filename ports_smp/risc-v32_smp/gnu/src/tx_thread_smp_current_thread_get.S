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

    .global _tx_thread_smp_current_thread_get
    .type   _tx_thread_smp_current_thread_get, @function
_tx_thread_smp_current_thread_get:
    csrr    t0, mstatus                               // Pickup current interrupt posture
    csrci   mstatus, 0x08                             // Lockout interrupts

    csrr    t1, mhartid                               // Pickup current hart ID
    la      t2, _tx_thread_current_ptr                // Base of current-thread pointer array
    slli    t1, t1, 2                      // Build per-hart byte offset
    add     t2, t2, t1                                // Select this hart's slot
    lw    a0, 0(t2)                                 // Pickup current thread pointer

    csrw    mstatus, t0                               // Restore interrupt posture
    ret
