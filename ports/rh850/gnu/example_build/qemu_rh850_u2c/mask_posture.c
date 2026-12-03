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
 * A thread masks every priority with PLMR 0 and calls ThreadX services. With
 * TX_PORT_MAX_IPL 4, a pending priority 3 interrupt must stay held.
 */

#include <stdio.h>
#include "tx_api.h"
#include "board.h"
#include "rh850_board.h"
#include "rh850_cpu.h"
#include "rh850_intc.h"
#include "test_common.h"

#define STACK 1024U

static TX_THREAD main_thread;
static ULONG main_stack[STACK / sizeof(ULONG)];
static TX_SEMAPHORE sem;
static volatile UINT fired;

static UINT plmr(void)
{
    return (UINT)RH850_STSR(RH850_CORE_MASK_SR);
}

static void check(int ok, int code, const char *what)
{
    if (!ok) {
        printf("mask_posture FAIL %d: %s (PLMR 0x%x, fired %u)\n", code, what, plmr(),
               fired);
        board_exit(code);
    }
}

static void isr_high(void *arg)
{
    (void)arg;
    fired++;
}

static void services(void)
{
    ULONG count = 0;

    tx_semaphore_put(&sem);
    tx_semaphore_get(&sem, TX_NO_WAIT);
    (void)tx_time_get();
    tx_semaphore_info_get(&sem, TX_NULL, &count, TX_NULL, TX_NULL, TX_NULL);
    check(count == 0U, 170, "semaphore count");
}

static void main_entry(ULONG arg)
{
    TX_INTERRUPT_SAVE_AREA

    (void)arg;
    RH850_LDSR(RH850_CORE_MASK(0), RH850_CORE_MASK_SR);
    rh850_intc_raise(BOARD_SWIRQ1);
    test_spin(200);
    check(fired == 0U, 171, "priority 3 held with PLMR 0");
    services();
    test_spin(200);
    check(plmr() == RH850_CORE_MASK(0), 172, "PLMR 0 after the services");
    check(fired == 0U, 173, "priority 3 held through the services");
    RH850_LDSR(RH850_CORE_MASK_NONE, RH850_CORE_MASK_SR);
    test_spin(200);
    check(fired == 1U, 174, "priority 3 taken after PLMR is opened");

    TX_DISABLE
    check(plmr() == TX_INT_DISABLE, 175, "TX_DISABLE from an open PLMR");
    TX_RESTORE
    check(plmr() == TX_INT_ENABLE, 176, "TX_RESTORE");

    printf("mask_posture: TX_PORT_MAX_IPL %u, PLMR 0 kept through the services\n",
           (UINT)TX_PORT_MAX_IPL);
    test_stack_report();
    printf("mask_posture pass\n");
    board_exit(0);
}

void tx_application_define(void *first_unused_memory)
{
    (void)first_unused_memory;
    test_stack_init();
    rh850_intc_connect(BOARD_SWIRQ1, isr_high, NULL);
    rh850_intc_set_priority(BOARD_SWIRQ1, TEST_PRIO_HIGH);
    rh850_intc_enable(BOARD_SWIRQ1);
    tx_semaphore_create(&sem, "sem", 0);
    tx_thread_create(&main_thread, "main", main_entry, 0, main_stack, STACK, 10, 10,
                     TX_NO_TIME_SLICE, TX_AUTO_START);
}

int main(void)
{
    board_init();
    tx_kernel_enter();
    return 1;
}
