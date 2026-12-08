/***************************************************************************
 * Copyright (c) 2026 Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/

/*
 * With TX_PORT_MAX_IPL 4, priority 3 fires inside TX_DISABLE and priority 8
 * waits; a masked thread is never switched out.
 */

#include <stdio.h>
#include "tx_api.h"
#include "board.h"
#include "rh850_board.h"
#include "rh850_cpu.h"
#include "rh850_intc.h"
#include "test_common.h"

#define STACK 1024U

static TX_THREAD high, low;
static ULONG high_stack[STACK / sizeof(ULONG)], low_stack[STACK / sizeof(ULONG)];
static TX_SEMAPHORE sem;
static volatile UINT fired_high, fired_mid, wake, high_ran;

static UINT plmr(void)
{
    return (UINT)RH850_STSR(RH850_CORE_MASK_SR);
}

static void check(int ok, int code, const char *what)
{
    if (!ok) {
        printf("max_ipl FAIL %d: %s (PLMR 0x%x, high %u, mid %u)\n", code, what, plmr(),
               fired_high, fired_mid);
        board_exit(code);
    }
}

static void isr_high(void *arg)
{
    (void)arg;
    fired_high++;
    if (wake) {
        tx_semaphore_put(&sem);
    }
}

static void isr_mid(void *arg)
{
    (void)arg;
    fired_mid++;
}

static void high_thread(ULONG arg)
{
    (void)arg;
    tx_semaphore_get(&sem, TX_WAIT_FOREVER);
    high_ran = 1;
}

static void low_thread(ULONG arg)
{
    TX_INTERRUPT_SAVE_AREA

    (void)arg;
    TX_DISABLE
    check(plmr() == 4U, 160, "TX_DISABLE sets PLMR to 4");
    rh850_intc_raise(BOARD_SWIRQ1);
    test_spin(200);
    check(fired_high == 1U, 161, "priority 3 fires inside TX_DISABLE");
    rh850_intc_raise(BOARD_SWIRQ0);
    test_spin(200);
    check(fired_mid == 0U, 162, "priority 8 held inside TX_DISABLE");
    TX_RESTORE
    test_spin(200);
    check(fired_mid == 1U, 163, "priority 8 taken after TX_RESTORE");

    TX_DISABLE
    wake = 1;
    rh850_intc_raise(BOARD_SWIRQ1);
    test_spin(2000);
    check(fired_high == 2U, 164, "priority 3 fired again");
    check(high_ran == 0U, 165, "masked thread not switched out");
    TX_RESTORE
    /* The next interrupt exit (the tick) switches */
    ULONG t = tx_time_get();

    while (!high_ran && tx_time_get() - t < 3U) {
    }
    check(high_ran == 1U, 166, "switch after TX_RESTORE");

    printf("max_ipl: priority 3 unmasked, 8 held; no switch while masked\n");
    test_stack_report();
    printf("max_ipl pass\n");
    board_exit(0);
}

void tx_application_define(void *first_unused_memory)
{
    (void)first_unused_memory;
    test_stack_init();
    rh850_intc_connect(BOARD_SWIRQ1, isr_high, NULL);
    rh850_intc_set_priority(BOARD_SWIRQ1, TEST_PRIO_HIGH);
    rh850_intc_enable(BOARD_SWIRQ1);
    rh850_intc_connect(BOARD_SWIRQ0, isr_mid, NULL);
    rh850_intc_set_priority(BOARD_SWIRQ0, TEST_PRIO_MID);
    rh850_intc_enable(BOARD_SWIRQ0);
    tx_semaphore_create(&sem, "sem", 0);
    tx_thread_create(&high, "high", high_thread, 0, high_stack, STACK, 5, 5, TX_NO_TIME_SLICE,
                     TX_AUTO_START);
    tx_thread_create(&low, "low", low_thread, 0, low_stack, STACK, 10, 10, TX_NO_TIME_SLICE,
                     TX_AUTO_START);
}

int main(void)
{
    board_init();
    tx_kernel_enter();
    return 1;
}
