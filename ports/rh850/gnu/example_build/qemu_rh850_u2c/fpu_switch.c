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
 * Two threads with their own FPSR rounding mode and FPEPC divide in turn,
 * switched by time slice, relinquish and an FPU using ISR. Each checks its
 * result, FPSR.RM and FPEPC after every resumption.
 */

#include <stdio.h>
#include "tx_api.h"
#include "board.h"
#include "rh850_board.h"
#include "rh850_cpu.h"
#include "rh850_intc.h"
#include "rh850_ostm.h"
#include "test_common.h"

#define ROUNDS 100000U
#define STACK  1024U

static TX_THREAD thread[2];
static ULONG stack[2][STACK / sizeof(ULONG)];
static const ULONG rm[2] = { RH850_FPSR_RM_RM, RH850_FPSR_RM_RP };
static const ULONG fpepc[2] = { 0x00001000UL, 0x00002000UL };
static volatile float num = 1.0f, den = 3.0f;
static volatile float isr_result;
static volatile ULONG isr_runs, switches, last_runner = 2U, finished;
static volatile ULONG result[2];

static void set_rm(ULONG v)
{
    ULONG fpsr = RH850_STSR(RH850_SR_FPSR);

    RH850_LDSR((fpsr & ~RH850_FPSR_RM_MASK) | (v << RH850_FPSR_RM_SHIFT), RH850_SR_FPSR);
}

static ULONG get_rm(void)
{
    return (RH850_STSR(RH850_SR_FPSR) & RH850_FPSR_RM_MASK) >> RH850_FPSR_RM_SHIFT;
}

static void isr8(void *arg)
{
    (void)arg;
    set_rm(RH850_FPSR_RM_RZ);
    RH850_LDSR(0x00003000UL, RH850_SR_FPEPC);
    isr_result = num / den;
    isr_runs++;
}

static void finish(void)
{
    union { float f; ULONG u; } down = { .f = 0.0f }, up = { .f = 0.0f };

    rh850_ostm_stop(BOARD_TIMER2_OSTM_BASE);
    down.u = result[0];
    up.u = result[1];
    printf("fpu_switch: RM -inf 0x%08lx, RM +inf 0x%08lx, %lu switches, %lu ISRs\n", down.u,
           up.u, switches, isr_runs);
    if (up.u != down.u + 1U) {
        board_exit(222);
    }
    if (switches < 1000U || isr_runs < 100U) {
        board_exit(223);
    }
    test_stack_report();
    printf("fpu_switch pass\n");
    board_exit(0);
}

static void fpu_thread(ULONG i)
{
    TX_INTERRUPT_SAVE_AREA

    set_rm(rm[i]);
    RH850_LDSR(fpepc[i], RH850_SR_FPEPC);
    const float want = num / den;

    for (ULONG n = 0; n < ROUNDS; n++) {
        float r = num / den;

        if (r != want || get_rm() != rm[i] || RH850_STSR(RH850_SR_FPEPC) != fpepc[i]) {
            printf("fpu_switch FAIL: thread %lu round %lu rm %lu fpepc 0x%08lx\n", i, n,
                   get_rm(), (ULONG)RH850_STSR(RH850_SR_FPEPC));
            board_exit(220 + (int)i);
        }
        if (last_runner != i) {
            last_runner = i;
            switches++;
        }
        if ((n & 63U) == 0U) {
            tx_thread_relinquish();
        }
    }

    union { float f; ULONG u; } w = { .f = want };

    result[i] = w.u;
    TX_DISABLE
    finished++;
    TX_RESTORE
    if (finished == 2U) {
        finish();
    }
}

void tx_application_define(void *first_unused_memory)
{
    (void)first_unused_memory;
    test_stack_init();
    rh850_intc_connect(BOARD_TIMER2_IRQ, isr8, NULL);
    rh850_intc_set_priority(BOARD_TIMER2_IRQ, TEST_PRIO_MID);
    rh850_intc_enable(BOARD_TIMER2_IRQ);
    /* OSTM1 every 50 us */
    rh850_ostm_start_interval(BOARD_TIMER2_OSTM_BASE, BOARD_TIMER_CLK_HZ / 20000U - 1U, true);
    for (ULONG i = 0; i < 2U; i++) {
        tx_thread_create(&thread[i], "fpu", fpu_thread, i, stack[i], STACK, 10, 10, 1,
                         TX_AUTO_START);
    }
}

int main(void)
{
    board_init();
    tx_kernel_enter();
    return 1;
}
