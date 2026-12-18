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

    .global _tx_thread_smp_core_get
    .type   _tx_thread_smp_core_get, @function
_tx_thread_smp_core_get:
    csrr    a0, mhartid                               // Pickup the current hart ID
    ret
