/***************************************************************************
 * Copyright (c) 2026 safecubed GmbH
 * Copyright (c) 2026 Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/

/* Portions of this file were generated with AI assistance. */

/* This test verifies that the ThreadX timer keeps running when the timer
   interrupt of the example runs late.

   Background: the timer interrupt sets the next compare of STM0 one period
   after the previous one, the regular compare. If the timer passes the new
   compare before the write takes effect, the compare matches only after the
   32-bit timer wraps, and the ThreadX timer stands still for about 86 s at
   50 MHz. The interrupt therefore sets the compare one period from now, a
   recovery, if the timer has passed the regular compare or is about to reach
   it.

   Setup: thread 0 measures the period as the distance of two compares. To
   delay the timer interrupt, it disables interrupts (ICR.IE = 0) directly
   after a timer tick and enables them once the timer has reached a given
   time after the next compare. The image links tx_initialize_low_level.c of
   the example, whose regular compares are exactly one period apart. The test
   thus derives the time at which the interrupt read the timer from the
   compare that the interrupt set.

   Test case 1: delay of about one period

     Action:    Thread 0 delays the timer interrupt repeatedly. The first
                delay ends TEST_SWEEP_START STM ticks before the regular
                compare, and each further delay ends TEST_SWEEP_STEP STM
                ticks later, up to the regular compare. The time at which the
                interrupt reads the timer thus moves across the regular
                compare.
     Expected:  - Two timer ticks follow each delay; otherwise ERROR #3.
                - At least one interrupt sets the regular compare; otherwise
                  ERROR #4.
                - At least one interrupt recovers before the timer reaches
                  the regular compare; otherwise ERROR #5.
                - At least one interrupt recovers after the timer has passed
                  the regular compare; otherwise ERROR #6.

   Test case 2: delay of several periods, as after a debugger halt

     Action:    Thread 0 delays the timer interrupt by
                TEST_LONG_DELAY_PERIODS periods.
     Expected:  - Two timer ticks follow the delay; otherwise ERROR #7.
                - The interrupt sets the compare one period from now;
                  otherwise ERROR #8.
                - The ticks of the delay are lost, so the ThreadX time
                  advances by exactly two ticks; otherwise ERROR #9.

   The test prints ERROR #1 or #2 if the setup fails. The numbers are local
   to this test. After a success, the test also prints the period and the
   number of regular compares and recoveries of test case 1.  */

#include   <stdio.h>
#include   "tx_api.h"


/* Compare 0 of STM0, which the example uses for the ThreadX timer.  */
#define TEST_STM0_CMP0              (*(volatile unsigned int *) 0xF0001030UL)

/* The sweep starts this many STM ticks before the regular next compare. The
   value exceeds the time from the interrupt enable to the timer read in the
   interrupt.  */
#define TEST_SWEEP_START            4096UL
#define TEST_SWEEP_STEP             8UL

/* Periods between the delayed compare and the interrupt enable.  */
#define TEST_LONG_DELAY_PERIODS     4UL


static TX_THREAD        thread_0;

/* STM ticks per ThreadX timer tick.  */
static ULONG            period;

/* Results of the last call of delay_timer_interrupt.  */
static ULONG            compare_step;
static ULONG            tick_count;

/* Steps of the sweep with the regular compare, with a recovery before the
   regular compare and with a recovery after it.  */
static ULONG            regular_steps;
static ULONG            early_steps;
static ULONG            passed_steps;


/* Define thread prototypes.  */

static void    thread_0_entry(ULONG thread_input);


/* Prototype for test control return.  */

void  test_control_return(UINT status);


/* Define what the initial system looks like.  */

#ifdef CTEST
void test_application_define(void *first_unused_memory)
#else
void    threadx_tricore_timer_compare_application_define(void *first_unused_memory)
#endif
{

UINT    status;


    status =  tx_thread_create(&thread_0, "thread 0", thread_0_entry, 0,
            first_unused_memory, TEST_STACK_SIZE_PRINTF,
            16, 16, TX_NO_TIME_SLICE, TX_AUTO_START);

    /* Check for status.  */
    if (status != TX_SUCCESS)
    {

        printf("Running TriCore Timer Compare Test.................................. ERROR #1\n");
        test_control_return(1);
    }
}


/* Waits until the ThreadX time has advanced by the given number of ticks
   since start, for at most timeout STM ticks. Returns the ticks since
   start.  */

static ULONG   wait_for_ticks(ULONG start, ULONG ticks, ULONG timeout)
{

ULONG   begin;
ULONG   elapsed_ticks;


    begin =  TX_PORT_TRICORE_STM0_TIM0;
    do
    {
        elapsed_ticks =  tx_time_get() - start;
    } while ((elapsed_ticks < ticks) && ((TX_PORT_TRICORE_STM0_TIM0 - begin) < timeout));

    return(elapsed_ticks);
}


/* Keeps interrupts disabled until the timer is delay STM ticks past the next
   compare, then lets the timer interrupt run. Sets compare_step to the
   distance between this compare and the one that the interrupt set, and
   tick_count to the ThreadX ticks counted since the interrupts were disabled.
   Returns TX_FALSE if fewer than two ticks follow within three periods.  */

static UINT    delay_timer_interrupt(ULONG delay)
{

ULONG   start;
ULONG   compare;


    /* Start directly after a timer tick, so the next compare is almost one
       period ahead.  */
    start =  tx_time_get();
    if (wait_for_ticks(start, 1UL, 2UL * period) == 0UL)
    {
        return(TX_FALSE);
    }

    _disable();
    start =    tx_time_get();
    compare =  TEST_STM0_CMP0;
    while (((LONG) (TX_PORT_TRICORE_STM0_TIM0 - (compare + delay))) < 0)
    {
    }
    _enable();

    /* The first tick is the delayed one. After it, the compare register
       holds the value that the interrupt set.  */
    tick_count =    wait_for_ticks(start, 1UL, period);
    compare_step =  TEST_STM0_CMP0 - compare;

    /* The second tick comes from that compare.  */
    tick_count =    wait_for_ticks(start, 2UL, 2UL * period);

    return((tick_count >= 2UL) ? TX_TRUE : TX_FALSE);
}


/* Define the test threads.  */

static void    thread_0_entry(ULONG thread_input)
{

ULONG   start;
ULONG   compare;
ULONG   before;
LONG    distance;


    (void) thread_input;

    /* Inform user.  */
    printf("Running TriCore Timer Compare Test.................................. ");

    /* Two compares without a delay are one period apart. The timeout of one
       timer wrap does not limit the wait in practice.  */
    start =    tx_time_get();
    (void) wait_for_ticks(start, 1UL, 0xFFFFFFFFUL);
    compare =  TEST_STM0_CMP0;
    start =    tx_time_get();
    (void) wait_for_ticks(start, 1UL, 0xFFFFFFFFUL);
    period =   TEST_STM0_CMP0 - compare;

    /* The sweep needs a period well above its start.  */
    if ((period < (4UL * TEST_SWEEP_START)) || (period > 0x08000000UL))
    {

        printf("ERROR #2\n");
        test_control_return(1);
    }

    /* Test case 1: delay of about one period.  */
    for (before = TEST_SWEEP_START; before > 0UL; before -= TEST_SWEEP_STEP)
    {

        if (delay_timer_interrupt(period - before) == TX_FALSE)
        {

            printf("ERROR #3: no tick, %lu STM ticks before the compare\n", before);
            test_control_return(1);
        }

        /* The regular compare can be so near that its interrupt runs before
           the thread reads the compare register. The register is then
           exactly two periods ahead.  */
        if ((compare_step == period) || (compare_step == (2UL * period)))
        {
            regular_steps++;
        }
        else
        {

            /* After a recovery, the compare is one period after the time at
               which the interrupt read the timer. distance is the time from
               there to the regular compare.  */
            distance =  (LONG) ((2UL * period) - compare_step);
            if (distance > 0)
            {
                early_steps++;
            }
            else
            {
                passed_steps++;
            }
        }
    }

    /* The sweep starts before the recovery range.  */
    if (regular_steps == 0UL)
    {

        printf("ERROR #4\n");
        test_control_return(1);
    }

    /* The interrupt recovers before the timer reaches the regular compare.  */
    if (early_steps == 0UL)
    {

        printf("ERROR #5\n");
        test_control_return(1);
    }

    /* The sweep ends after the regular compare.  */
    if (passed_steps == 0UL)
    {

        printf("ERROR #6\n");
        test_control_return(1);
    }

    /* Test case 2: delay of several periods.  */
    if (delay_timer_interrupt(TEST_LONG_DELAY_PERIODS * period) == TX_FALSE)
    {

        printf("ERROR #7\n");
        test_control_return(1);
    }

    if ((compare_step <= ((TEST_LONG_DELAY_PERIODS + 1UL) * period)) ||
        (compare_step > (((TEST_LONG_DELAY_PERIODS + 1UL) * period) + TEST_SWEEP_START)))
    {

        printf("ERROR #8\n");
        test_control_return(1);
    }

    /* The delayed tick and the one after it; the others are lost.  */
    if (tick_count != 2UL)
    {

        printf("ERROR #9\n");
        test_control_return(1);
    }

    /* Successful test.  */
    printf("SUCCESS!\n");
    printf("    period %lu STM ticks; steps: %lu regular, %lu recovered before the compare, %lu after\n",
           period, regular_steps, early_steps, passed_steps);
    test_control_return(0);
}
