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

    .global _tx_thread_smp_protect
    .type   _tx_thread_smp_protect, @function
_tx_thread_smp_protect:

    /* Disable interrupts so we don't get preempted.  */
    csrrci  a0, mstatus, 0x08                         // Save and disable MIE
    andi    a0, a0, 0x08                              // Return only the interrupt posture

    /* Pickup the hart ID.  */
    csrr    t2, mhartid                               // Pickup the current hart ID

    /* Build address to protection structure.  */
    la      t1, _tx_thread_smp_protection

    /* If this hart already owns protection, just nest the count.  */
    lw    t3, TX_RISCV_SMP_PROTECT_CORE(t1)                        // Pickup owning hart
    beq     t3, t2, _owned                            // Already owned by this hart

    /* Try to get the protection.  */
    lw    t4, 0(t1)                                 // Pickup protection flag
    bnez    t4, _protection_busy                      // If set, protection is busy
    li      t4, 1                                     // Build lock value
    amoswap.w.aq t5, t4, (t1)                           // Attempt to get protection
    bnez    t5, _protection_busy                      // If old value != 0, retry

    fence   rw, rw                                    // Ensure lock acquisition is visible
    sw   t2, TX_RISCV_SMP_PROTECT_CORE(t1)                        // Save owning hart

_owned:
    lw    t5, TX_RISCV_SMP_PROTECT_COUNT(t1)                        // Pickup ownership count
    addi    t5, t5, 1                                 // Increment ownership count
    sw   t5, TX_RISCV_SMP_PROTECT_COUNT(t1)                        // Store ownership count
    fence   rw, rw                                    // Publish owner/count before return
    ret

_protection_busy:
    csrs    mstatus, a0                               // Restore interrupts
    j       _tx_thread_smp_protect                    // Restart the protection attempt
