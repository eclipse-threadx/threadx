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
 * Interrupts nest to depth 3 on the system stack, and the stack of the
 * interrupted thread does not grow.
 */

#include <stdio.h>
#include "tx_api.h"
#include "tx_thread.h"
#include "board.h"
#include "rh850_board.h"
#include "rh850_intc.h"
#include "rh850_ostm.h"
#include "test_common.h"

#define ROUNDS 100U
#define STACK 1024U

static TX_THREAD busy;
static ULONG stack[STACK / sizeof(ULONG)];
static volatile ULONG count[4], base, max_depth, bad_sp;
static volatile uintptr_t min_sp = UINTPTR_MAX;

static void note(ULONG level)
{
    uintptr_t sp = test_sp();
    ULONG depth;

    /* The outer level may itself be nested in a tick ISR */
    if (level == 1U) {
        base = _tx_thread_system_state - 1U;
    }
    depth = _tx_thread_system_state - base;

    count[level]++;
    if (sp < min_sp) {
        min_sp = sp;
    }
    if (depth > max_depth) {
        max_depth = depth;
    }
    if (depth != level || sp < test_sys_stack_bottom() || sp >= test_sys_stack_top()) {
        bad_sp++;
    }
}

static void isr_high(void *arg)
{
    (void)arg;
    note(3);
}

static void isr_mid(void *arg)
{
    (void)arg;
    note(2);
    rh850_intc_raise(BOARD_SWIRQ1);
    /* Nested at once: the priority 3 IRQ is above this level */
    while (count[3] < count[2]) {
    }
}

static void isr_low(void *arg)
{
    (void)arg;
    note(1);
    rh850_intc_raise(BOARD_SWIRQ0);
    while (count[2] < count[1]) {
    }
}

static ULONG used_stack(void)
{
    const ULONG *p = busy.tx_thread_stack_start;

    while (*p == 0xefefefefUL) {
        p++;
    }
    return (ULONG)((const UCHAR *)busy.tx_thread_stack_end - (const UCHAR *)p + 1);
}

static void wait_ticks(ULONG n)
{
    ULONG t = tx_time_get();

    while (tx_time_get() - t < n) {
    }
}

static void busy_thread(ULONG arg)
{
    (void)arg;
    /* Plain ticks first: the frame of the outermost level only */
    wait_ticks(20);
    ULONG before = used_stack();

    rh850_ostm_start_interval(BOARD_TIMER2_OSTM_BASE, BOARD_TIMER_CLK_HZ / 3000U - 1U, true);
    while (count[1] < ROUNDS) {
    }
    rh850_ostm_stop(BOARD_TIMER2_OSTM_BASE);
    wait_ticks(2);
    ULONG after = used_stack();

    printf("nesting: %lu x depth 1, %lu x 2, %lu x 3; max depth %lu\n", count[1], count[2],
           count[3], max_depth);
    printf("nesting: thread stack used %lu bytes before, %lu after\n", before, after);
    printf("nesting: deepest ISR sp %lu bytes below the system stack top\n",
           (unsigned long)(test_sys_stack_top() - min_sp));
    if (count[1] < ROUNDS || count[3] != count[1] || max_depth != 3U) {
        printf("nesting FAIL: depth\n");
        board_exit(140);
    }
    if (bad_sp != 0U) {
        printf("nesting FAIL: %lu ISRs off the system stack\n", bad_sp);
        board_exit(141);
    }
    if (after != before) {
        printf("nesting FAIL: thread stack grew\n");
        board_exit(142);
    }
    test_stack_report();
    printf("nesting pass\n");
    board_exit(0);
}

void tx_application_define(void *first_unused_memory)
{
    (void)first_unused_memory;
    test_stack_init();
    rh850_intc_connect(BOARD_TIMER2_IRQ, isr_low, NULL);
    rh850_intc_set_priority(BOARD_TIMER2_IRQ, 12);
    rh850_intc_enable(BOARD_TIMER2_IRQ);
    rh850_intc_connect(BOARD_SWIRQ0, isr_mid, NULL);
    rh850_intc_set_priority(BOARD_SWIRQ0, TEST_PRIO_MID);
    rh850_intc_enable(BOARD_SWIRQ0);
    rh850_intc_connect(BOARD_SWIRQ1, isr_high, NULL);
    rh850_intc_set_priority(BOARD_SWIRQ1, TEST_PRIO_HIGH);
    rh850_intc_enable(BOARD_SWIRQ1);
    tx_thread_create(&busy, "busy", busy_thread, 0, stack, STACK, 10, 10, TX_NO_TIME_SLICE,
                     TX_AUTO_START);
}

int main(void)
{
    board_init();
    tx_kernel_enter();
    return 1;
}
