/*
 * Copyright (c) 2026 Eclipse ThreadX contributors
 * RISC-V SMP contributions by
 * Eyck-Alexander Jentzsch, MINRES Technologies GmbH
 * Portions of this file were generated with AI assistance.
 * SPDX-License-Identifier: MIT
 */

#include "tx_api.h"

#ifdef TX_THREAD_SMP_DEBUG_ENABLE
ULONG _tx_thread_smp_time_get(VOID)
{
ULONG timestamp;

    __asm__ volatile ("rdtime %0" : "=r" (timestamp));
    return timestamp;
}
#endif
