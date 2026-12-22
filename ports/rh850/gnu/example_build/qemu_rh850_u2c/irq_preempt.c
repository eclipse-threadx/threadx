/***************************************************************************
 * Copyright (c) 2026 Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/

// Portions of this file were generated with AI assistance.

#include <stdio.h>
#include "tx_api.h"
#include "tx_thread.h"
#include "tx_timer.h"
#include "board.h"
#include "rh850_board.h"
#include "rh850_cpu.h"
#include "rh850_intc.h"
#include "test_common.h"

#define STACK 1024U
#define SLICE 7U

static TX_THREAD high, low;
static ULONG high_stack[STACK / sizeof(ULONG)], low_stack[STACK / sizeof(ULONG)];
static TX_SEMAPHORE sem;
static volatile UINT fired_high, fired_mid, wake, high_runs;

static UINT plmr(void)
{
    return (UINT)RH850_STSR(RH850_CORE_MASK_SR);
}

static void check(int ok, int code, const char *what)
{
    if (!ok) {
        printf("irq_preempt FAIL %d: %s (PLMR 0x%x, high IRQs %u, mid IRQs %u, runs %u)\n",
               code, what, plmr(), fired_high, fired_mid, high_runs);
        board_exit(code);
    }
}

static void isr_high(void *arg)
{
    (void)arg;
    fired_high++;
}

static void isr_mid(void *arg)
{
    (void)arg;
    fired_mid++;
    if (wake != 0U) {
        wake = 0U;
        _tx_timer_interrupt();
        check(tx_semaphore_put(&sem) == TX_SUCCESS, 160, "wake high from priority 8");
    }
}

static void high_thread(ULONG arg)
{
    (void)arg;
    for (;;) {
        check(tx_semaphore_get(&sem, TX_WAIT_FOREVER) == TX_SUCCESS, 161, "wait for IRQ");
        check(_tx_timer_time_slice == 0U, 162, "high must not inherit low's time slice");
        high_runs++;
    }
}

/* Release the preemption guard, then request the interrupt that may switch. */
static void release_and_interrupt(UINT round)
{
#if TX_PORT_MAX_IPL == 4
    TX_INTERRUPT_SAVE_AREA

    TX_DISABLE
    check(plmr() == 4U, 163, "TX_DISABLE sets PLMR to 4");
    _tx_thread_preempt_disable--;

    /* Priority 3 can run under PLMR 4 but must not call ThreadX. */
    rh850_intc_raise(BOARD_SWIRQ1);
    test_spin(200);
    check(fired_high == round + 1U, 164, "priority 3 fires inside TX_DISABLE");
    check(high_runs == round, 165, "masked thread must not be switched out");

    rh850_intc_raise(BOARD_SWIRQ0);
    test_spin(200);
    check(fired_mid == 2U * round + 1U, 166, "priority 8 held inside TX_DISABLE");
    TX_RESTORE
#else
    (void)round;
    _tx_thread_preempt_disable--;
    rh850_intc_raise(BOARD_SWIRQ0);
#endif
    test_spin(200);
}

static void low_thread(ULONG arg)
{
    ULONG old_slice;

    (void)arg;
    /* Only the software IRQs may preempt this thread during the test. */
    rh850_intc_disable(BOARD_TICK_IRQ);
    for (UINT round = 0U; round < 2U; round++) {
        ULONG slice = (round == 0U) ? 0U : SLICE;
        ULONG remaining = (round == 0U) ? 0U : SLICE - 1U;

        check(tx_thread_time_slice_change(&low, slice, &old_slice) == TX_SUCCESS,
              167, "set low's time slice");
        check(_tx_thread_preempt_disable == 0U, 168, "initial preemption guard");

        _tx_thread_preempt_disable++;
        wake = 1U;
        rh850_intc_raise(BOARD_SWIRQ0);
        test_spin(200);
        check(fired_mid == 2U * round + 1U, 169, "first priority 8 IRQ fired");
        check(_tx_thread_execute_ptr == &high && high_runs == round, 170,
              "preemption guard holds a ready high thread");
        check(_tx_timer_time_slice == remaining, 171, "IRQ consumed one tick");

        release_and_interrupt(round);
        check(fired_mid == 2U * round + 2U && high_runs == round + 1U, 172,
              "unguarded IRQ switches to the ready thread");
        check(_tx_timer_time_slice == remaining, 173, "low resumes with the remaining slice");
    }

    test_stack_report();
    printf("irq_preempt pass\n");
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
