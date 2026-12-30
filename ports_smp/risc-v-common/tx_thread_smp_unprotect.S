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

    .global _tx_thread_smp_unprotect
    .type   _tx_thread_smp_unprotect, @function
_tx_thread_smp_unprotect:

    /* Lockout interrupts while protection state is updated.  */
    csrci   mstatus, 0x08                             // Lockout interrupts

    /* Pickup the current hart ID.  */
    csrr    t1, mhartid                               // Pickup hart ID

    /* Build address of protection structure.  */
    la      t2, _tx_thread_smp_protection

    /* Only the owning hart may release the protection.  */
    lw    t3, TX_RISCV_SMP_PROTECT_CORE(t2)                        // Pickup owning hart
    bne     t1, t3, _still_protected                  // Not owner, skip release

    /* Pickup and decrement the protection count.  */
    lw    t3, TX_RISCV_SMP_PROTECT_COUNT(t2)                        // Pickup protection count
    beqz    t3, _still_protected                      // Already cleared
    addi    t3, t3, -1                                // Decrement protection count
    sw   t3, TX_RISCV_SMP_PROTECT_COUNT(t2)                        // Store new count
    bnez    t3, _still_protected                      // Still nested, stay protected

    /* If preemption is disabled, keep protection in force.  */
    la      t4, _tx_thread_preempt_disable
    lw     t5, 0(t4)                                 // Pickup preempt disable
    bnez    t5, _still_protected                      // Skip protection release

    /* Release the protection.  */
    li      t3, -1                                    // Invalid owner value
    sw   t3, TX_RISCV_SMP_PROTECT_CORE(t2)                        // Mark owning hart invalid
    amoswap.w.rl x0, x0, (t2)                           // Release protection flag

_still_protected:
    csrs    mstatus, a0                               // Restore interrupt posture
    ret
