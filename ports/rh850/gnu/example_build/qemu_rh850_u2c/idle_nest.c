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

/*
 * A nested interrupt in the idle scheduler wakes a thread, which must run
 * only after the outer level ends.
 */

#include <stdio.h>
#include "tx_api.h"
#include "tx_thread.h"
#include "board.h"
#include "rh850_board.h"
#include "rh850_cpu.h"
#include "rh850_intc.h"
#include "rh850_ostm.h"
#include "test_common.h"

#define ROUNDS 100U
#define STACK  1024U

static TX_THREAD waiter;
static ULONG stack[STACK / sizeof(ULONG)];
static TX_SEMAPHORE sem;
static volatile ULONG seq, idle_hits, nested, outer_depth;
#ifdef IDLE_NEST_DIRECT_WAKE
volatile ULONG idle_wake_pc;
#endif

static void fail(int code, ULONG i)
{
    printf("idle_nest FAIL %d at round %lu, seq %lu\n", code, i, seq);
    board_exit(code);
}

static void isr_put(void *arg)
{
    (void)arg;
    /* The outer level may itself be nested in a tick ISR */
    if (_tx_thread_system_state == outer_depth + 1U) {
        nested++;
    }
    seq = 1;
    tx_semaphore_put(&sem);
}

static void isr_outer(void *arg)
{
    (void)arg;
    rh850_ostm_stop(BOARD_TIMER2_OSTM_BASE);
#ifdef IDLE_NEST_DIRECT_WAKE
    /* The first timer IRQ returned directly. This one must find the
       scheduler back at the same idle instruction with no runnable thread. */
    if (idle_wake_pc == 0U || idle_wake_pc != RH850_STSR(RH850_SR_EIPC) ||
        _tx_thread_execute_ptr != TX_NULL) {
        fail(223, idle_hits);
    }
#endif
    outer_depth = _tx_thread_system_state;
    if (_tx_thread_current_ptr == TX_NULL) {
        idle_hits++;
    }
    rh850_intc_raise(BOARD_SWIRQ0);
    while (seq == 0U) {
    }
    /* The nested exit must not switch */
    if (seq != 1U) {
        fail(220, 0);
    }
    seq = 2;
}

static void waiter_thread(ULONG arg)
{
    (void)arg;
    for (ULONG i = 0; i < ROUNDS; i++) {
        seq = 0;
#ifdef IDLE_NEST_DIRECT_WAKE
        idle_wake_pc = 0U;
#endif
        /* Start the timer so it expires while the scheduler is idle. */
        rh850_ostm_start_interval(BOARD_TIMER2_OSTM_BASE, BOARD_TIMER_CLK_HZ / 1000U - 1U,
                                  true);
        tx_semaphore_get(&sem, TX_WAIT_FOREVER);
        if (seq != 2U) {
            fail(221, i);
        }
    }
    printf("idle_nest: %lu of %u outer IRQs in the idle scheduler, %lu nested\n", idle_hits,
           ROUNDS, nested);
    if (idle_hits != ROUNDS || nested != ROUNDS) {
        fail(222, ROUNDS);
    }
    test_stack_report();
    printf("idle_nest pass\n");
    board_exit(0);
}

void tx_application_define(void *first_unused_memory)
{
    (void)first_unused_memory;
    test_stack_init();
#ifdef IDLE_NEST_DIRECT_WAKE
    /* Keep the periodic tick from interrupting the two-expiry sequence. */
    rh850_intc_disable(BOARD_TICK_IRQ);
#endif
    rh850_intc_connect(BOARD_TIMER2_IRQ, isr_outer, NULL);
    rh850_intc_set_priority(BOARD_TIMER2_IRQ, 12);
    rh850_intc_enable(BOARD_TIMER2_IRQ);
    rh850_intc_connect(BOARD_SWIRQ0, isr_put, NULL);
    rh850_intc_set_priority(BOARD_SWIRQ0, TEST_PRIO_MID);
    rh850_intc_enable(BOARD_SWIRQ0);
    tx_semaphore_create(&sem, "sem", 0);
    tx_thread_create(&waiter, "waiter", waiter_thread, 0, stack, STACK, 5, 5, TX_NO_TIME_SLICE,
                     TX_AUTO_START);
}

int main(void)
{
    board_init();
    tx_kernel_enter();
    return 1;
}
