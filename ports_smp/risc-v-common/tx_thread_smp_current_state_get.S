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
    csrr    t0, mhartid                               // Pickup current hart ID
    la      t1, _tx_thread_system_state               // Base of per-hart system-state array
    slli    t0, t0, 2                      // Build offset into array
    add     t1, t1, t0                                // Select this hart's slot
    lw    a0, 0(t1)                                 // Return current system state
    ret
