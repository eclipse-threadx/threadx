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
 * An ISR raises an FPI with PSW.ID = 1, so it stays pending while the exit
 * holds back the switch to the woken thread. FPI_NESTED raises it in a nested
 * ISR instead. FPI_SWITCH raises it in the low thread, which then wakes the
 * high thread, so the scheduler switches with the FPI pending and the high
 * thread takes it. The fault must see the FPEPC of that divf.s and its FPSR
 * cause bit Z.
 */

#include <stdint.h>
#include <stdio.h>
#include "tx_api.h"
#include "board.h"
#include "rh850_board.h"
#include "rh850_cpu.h"
#include "rh850_intc.h"
#include "test_common.h"

#define STACK     1024U
#define FPSR_XE_Z 0x00000100U
#define FPSR_XC_Z 0x00002000U

static TX_THREAD high, low;
static ULONG high_stack[STACK / sizeof(ULONG)], low_stack[STACK / sizeof(ULONG)];
static TX_SEMAPHORE sem;
static volatile float one = 1.0f, zero = 0.0f, sink;
static volatile uint32_t divf_pc, high_ran;

void __real_rh850_fault(uint32_t fe, uint32_t cause, uint32_t pc);

void __wrap_rh850_fault(uint32_t fe, uint32_t cause, uint32_t pc)
{
    uint32_t fpepc = RH850_STSR(RH850_SR_FPEPC);
    uint32_t fpsr = RH850_STSR(RH850_SR_FPSR);
    TX_THREAD *t = tx_thread_identify();
#ifdef FPI_SWITCH
    TX_THREAD *want = &high;
#else
    TX_THREAD *want = &low;
#endif

    printf("fpu_fpi: cause 0x%08lx fpepc 0x%08lx divf.s 0x%08lx fpsr 0x%08lx thread %s\n",
           (unsigned long)cause, (unsigned long)fpepc, (unsigned long)divf_pc,
           (unsigned long)fpsr, t != NULL ? t->tx_thread_name : "-");
    if (fe == 0U && cause == 0x72U && fpepc == divf_pc && (fpsr & FPSR_XC_Z) != 0U &&
        t == want && high_ran == 0U) {
        printf("fpu_fpi pass\n");
    }
    __real_rh850_fault(fe, cause, pc);
}

static void raise_fpi(void)
{
    uint32_t pc;
    float r;

    RH850_LDSR(RH850_STSR(RH850_SR_FPSR) | FPSR_XE_Z, RH850_SR_FPSR);
    __asm__ volatile("di\n\t"
                     "mov hilo(1f), %1\n"
                     "1:\tdivf.s %3, %2, %0"
                     : "=r"(r), "=&r"(pc)
                     : "r"(one), "r"(zero)
                     : "memory");
    divf_pc = pc;
    sink = r;
}

static void isr_fpi(void *arg)
{
    (void)arg;
    tx_semaphore_put(&sem);
    raise_fpi();
}

static void isr_outer(void *arg)
{
    (void)arg;
    rh850_intc_raise(BOARD_SWIRQ0);
    for (;;) {
    }
}

static void high_thread(ULONG arg)
{
    (void)arg;
    tx_semaphore_get(&sem, TX_WAIT_FOREVER);
    high_ran = 1;
    printf("fpu_fpi FAIL: high thread ran\n");
    board_exit(1);
}

static void low_thread(ULONG arg)
{
    (void)arg;
#if defined(FPI_SWITCH)
    raise_fpi();
    tx_semaphore_put(&sem);
#elif defined(FPI_NESTED)
    rh850_intc_raise(BOARD_SWIRQ1);
#else
    rh850_intc_raise(BOARD_SWIRQ0);
#endif
    for (;;) {
    }
}

void tx_application_define(void *first_unused_memory)
{
    (void)first_unused_memory;
    test_stack_init();
    tx_semaphore_create(&sem, "sem", 0);
    rh850_intc_connect(BOARD_SWIRQ0, isr_fpi, NULL);
    rh850_intc_set_priority(BOARD_SWIRQ0, TEST_PRIO_MID);
    rh850_intc_enable(BOARD_SWIRQ0);
    rh850_intc_connect(BOARD_SWIRQ1, isr_outer, NULL);
    rh850_intc_set_priority(BOARD_SWIRQ1, 12);
    rh850_intc_enable(BOARD_SWIRQ1);
    tx_thread_create(&high, "high", high_thread, 0, high_stack, STACK, 5, 5, TX_NO_TIME_SLICE,
                     TX_AUTO_START);
    tx_thread_create(&low, "low", low_thread, 0, low_stack, STACK, 15, 15, TX_NO_TIME_SLICE,
                     TX_AUTO_START);
}

int main(void)
{
    board_init();
    tx_kernel_enter();
    return 1;
}
