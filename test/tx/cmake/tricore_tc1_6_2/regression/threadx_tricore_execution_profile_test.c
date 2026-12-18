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

/* This test verifies the times that the execution profile kit measures when
   interrupts nest. It needs TX_EXECUTION_PROFILE_ENABLE.

   Background: the kit stops the clock of the interrupted thread, or of the
   idle time, when the outermost interrupt starts, and starts it again when
   that interrupt ends. Nested interrupts belong to the time of the outermost
   one. PSW.IS does not show the nesting depth, so the kit counts it
   (TX_EXECUTION_PROFILE_ISR_NEST_COUNT). Otherwise, each nested interrupt
   would restart the interrupt clock and charge interrupt time to the thread
   or to the idle time.

   Setup: compare 1 of STM0 requests the outer interrupt (priority 3), and a
   software request the inner interrupt (priority 4). Both call
   _tx_execution_isr_enter and _tx_execution_isr_exit. The outer interrupt
   requests the inner one twice:

     outer  |-- OUTER --|           |-- OUTER --|           |-- OUTER --|
     inner              |-- INNER --|           |-- INNER --|

   OUTER is TEST_OUTER_TIME and INNER is TEST_INNER_TIME STM ticks long. The
   timer interrupt has a lower priority and does not run in between. The
   outer interrupt reads the times of the kit directly before and after its
   two calls.

   Test case 1: nested interrupts in a thread

     Action:    Thread 0 waits for the outer interrupt in a loop,
                TEST_RUNS times.
     Expected:  - The outer interrupt runs in thread 0; otherwise ERROR #2.
                - The interrupt time grows by TEST_ISR_TIME, and by at most
                  TEST_ISR_TOLERANCE more; otherwise ERROR #3.
                - The thread time and the interrupt time together grow by the
                  elapsed time; otherwise ERROR #4.

   Test case 2: nested interrupts in the idle loop

     Action:    Thread 0 sleeps while the outer interrupt runs, TEST_RUNS
                times.
     Expected:  - The outer interrupt runs while no thread runs; otherwise
                  ERROR #5.
                - The interrupt time grows as in test case 1; otherwise
                  ERROR #6.
                - The idle time and the interrupt time together grow by the
                  elapsed time; otherwise ERROR #7.

   The test prints ERROR #1 if the setup fails. The numbers are local
   to this test. After a success, the test also prints the largest interrupt
   time and the largest difference to the elapsed time of each test case.  */

#include   <stdio.h>
#include   "tx_api.h"
#include   "tx_thread.h"


/* Compare 1 of STM0; the example uses compare 0 for the ThreadX timer.  */
#define TEST_STM0_CMP1              (*(volatile unsigned int *) 0xF0001034UL)
#define TEST_STM0_CMCON             (*(volatile unsigned int *) 0xF0001038UL)
#define TEST_STM0_ICR               (*(volatile unsigned int *) 0xF000103CUL)
#define TEST_STM0_ISCR              (*(volatile unsigned int *) 0xF0001040UL)
#define TEST_CMCON_CMP1_MSK         0x1F1F0000UL    /* MSTART1 and MSIZE1 */
#define TEST_CMCON_CMP1_32_BITS     0x001F0000UL    /* MSTART1 = 0, MSIZE1 = 31 */
#define TEST_ICR_CMP1EN             0x00000010UL
#define TEST_ICR_CMP1OS             0x00000040UL    /* Service request STMIR1 */
#define TEST_ISCR_CMP1IRR           0x00000004UL

/* Service requests STMIR1 of STM0 and SRC_GPSR01.  */
#define TEST_OUTER_SRC              (*(volatile unsigned int *) 0xF0038304UL)
#define TEST_INNER_SRC              (*(volatile unsigned int *) 0xF0038994UL)

/* Above TX_PORT_TRICORE_TIMER_INTERRUPT_PRIORITY.  */
#define TEST_OUTER_PRIORITY         3
#define TEST_INNER_PRIORITY         4

/* Times in STM ticks. A run starts after a timer tick and ends before the
   next one.  */
#define TEST_OUTER_TIME             5000UL
#define TEST_INNER_TIME             2500UL
#define TEST_ISR_TIME               ((3UL * TEST_OUTER_TIME) + (2UL * TEST_INNER_TIME))
#define TEST_ISR_TOLERANCE          2000UL

/* Time from the timer tick to the outer interrupt. Thread 0 has reached the
   idle loop by then.  */
#define TEST_START_DELAY            15000UL

/* The kit reads the timer once more when it starts the idle clock.  */
#define TEST_SUM_TOLERANCE          200L

#define TEST_RUNS                   10UL


/* Times of the kit. start is the time at which the clock of the interrupted
   thread or of the idle time started.  */
typedef struct TEST_PROFILE_STRUCT
{
    TX_THREAD           *thread;
    ULONG               start;
    EXECUTION_TIME      owner_total;
    EXECUTION_TIME      isr_total;
} TEST_PROFILE;


extern EXECUTION_TIME_SOURCE_TYPE   _tx_execution_idle_time_last_start;

static TX_THREAD        thread_0;

static volatile ULONG   outer_count;
static volatile ULONG   inner_count;
static TEST_PROFILE     before;
static TEST_PROFILE     after;

/* Results of the last run, and the largest values of each test case.  */
static ULONG            isr_time;
static LONG             sum_error;
static ULONG            max_isr_time[2];
static LONG             max_sum_error[2];


/* Define thread prototypes.  */

static void    thread_0_entry(ULONG thread_input);


/* Prototype for test control return.  */

void  test_control_return(UINT status);


static void    busy_wait(ULONG ticks)
{

ULONG   begin;


    begin =  TX_PORT_TRICORE_STM0_TIM0;
    while ((TX_PORT_TRICORE_STM0_TIM0 - begin) < ticks)
    {
    }
}


static void    profile_read(TEST_PROFILE *profile)
{

    profile -> thread =  _tx_thread_current_ptr;
    if (profile -> thread != TX_NULL)
    {
        profile -> start =  profile -> thread -> tx_thread_execution_time_last_start;
        (void) _tx_execution_thread_time_get(profile -> thread, &(profile -> owner_total));
    }
    else
    {
        profile -> start =  _tx_execution_idle_time_last_start;
        (void) _tx_execution_idle_time_get(&(profile -> owner_total));
    }
    (void) _tx_execution_isr_time_get(&(profile -> isr_total));
}


TX_PORT_TRICORE_INTERRUPT(test_inner_isr, TEST_INNER_PRIORITY)
{

    _tx_execution_isr_enter();
    busy_wait(TEST_INNER_TIME);
    inner_count++;
    _tx_execution_isr_exit();
}


/* Requests the inner interrupt and waits until it has run.  */

static void    inner_interrupt_run(void)
{

ULONG   count;


    count =  inner_count;
    TEST_INNER_SRC |=  TX_PORT_TRICORE_SRC_SETR_MSK;
    _enable();
    while (inner_count == count)
    {
    }
    _disable();
}


TX_PORT_TRICORE_INTERRUPT(test_outer_isr, TEST_OUTER_PRIORITY)
{

    profile_read(&before);
    _tx_execution_isr_enter();

    TEST_STM0_ICR &=  ~TEST_ICR_CMP1EN;
    TEST_STM0_ISCR =  TEST_ISCR_CMP1IRR;

    busy_wait(TEST_OUTER_TIME);
    inner_interrupt_run();
    busy_wait(TEST_OUTER_TIME);
    inner_interrupt_run();
    busy_wait(TEST_OUTER_TIME);
    outer_count++;

    _tx_execution_isr_exit();
    profile_read(&after);
}


/* Define what the initial system looks like.  */

#ifdef CTEST
void test_application_define(void *first_unused_memory)
#else
void    threadx_tricore_execution_profile_application_define(void *first_unused_memory)
#endif
{

UINT    status;


    status =  tx_thread_create(&thread_0, "thread 0", thread_0_entry, 0,
            first_unused_memory, TEST_STACK_SIZE_PRINTF,
            16, 16, TX_NO_TIME_SLICE, TX_AUTO_START);

    /* Check for status.  */
    if (status != TX_SUCCESS)
    {

        printf("Running TriCore Execution Profile Test.............................. ERROR #1\n");
        test_control_return(1);
    }
}


/* Requests the outer interrupt and evaluates its times. idle selects whether
   thread 0 sleeps meanwhile. Returns 0 for a success, otherwise the number of
   the failed check of the test case.  */

static UINT    profile_run(UINT idle)
{

ULONG   start;
ULONG   count;
ULONG   counted;


    count =  outer_count;

    /* Start directly after a timer tick.  */
    start =  tx_time_get();
    while (tx_time_get() == start)
    {
    }

    TEST_STM0_ISCR =  TEST_ISCR_CMP1IRR;
    TEST_STM0_CMP1 =  TX_PORT_TRICORE_STM0_TIM0 + TEST_START_DELAY;
    TEST_STM0_ICR |=  TEST_ICR_CMP1EN;

    if (idle != TX_FALSE)
    {
        tx_thread_sleep(3);
    }
    else
    {
        busy_wait(TEST_START_DELAY + TEST_ISR_TIME + TEST_ISR_TOLERANCE);
    }

    if ((outer_count != (count + 1UL)) ||
        (before.thread != ((idle != TX_FALSE) ? TX_NULL : &thread_0)) ||
        (after.thread != before.thread))
    {
        return(1);
    }

    isr_time =   (ULONG) (after.isr_total - before.isr_total);
    counted =    isr_time + (ULONG) (after.owner_total - before.owner_total);
    sum_error =  (LONG) ((after.start - before.start) - counted);

    if (isr_time > max_isr_time[idle])
    {
        max_isr_time[idle] =  isr_time;
    }
    if (((sum_error < 0) ? -sum_error : sum_error) > max_sum_error[idle])
    {
        max_sum_error[idle] =  (sum_error < 0) ? -sum_error : sum_error;
    }

    if ((isr_time < TEST_ISR_TIME) || (isr_time > (TEST_ISR_TIME + TEST_ISR_TOLERANCE)))
    {
        return(2);
    }

    if (max_sum_error[idle] > TEST_SUM_TOLERANCE)
    {
        return(3);
    }

    return(0);
}


/* Define the test threads.  */

static void    thread_0_entry(ULONG thread_input)
{

ULONG   run;
UINT    idle;
UINT    failed_check;


    (void) thread_input;

    /* Inform user.  */
    printf("Running TriCore Execution Profile Test.............................. ");

    TEST_STM0_CMCON =  (TEST_STM0_CMCON & ~TEST_CMCON_CMP1_MSK) | TEST_CMCON_CMP1_32_BITS;
    TEST_STM0_ICR |=   TEST_ICR_CMP1OS;
    TEST_OUTER_SRC =   TX_PORT_TRICORE_SRC_CLRR_MSK | TX_PORT_TRICORE_SRC_SRE_MSK |
                       (0UL << TX_PORT_TRICORE_SRC_TOS_OFF) | TEST_OUTER_PRIORITY;
    TEST_INNER_SRC =   TX_PORT_TRICORE_SRC_CLRR_MSK | TX_PORT_TRICORE_SRC_SRE_MSK |
                       (0UL << TX_PORT_TRICORE_SRC_TOS_OFF) | TEST_INNER_PRIORITY;

    /* Test case 1: nested interrupts in a thread.
       Test case 2: nested interrupts in the idle loop.  */
    for (idle = TX_FALSE; idle <= TX_TRUE; idle++)
    {
        for (run = 0UL; run < TEST_RUNS; run++)
        {

            failed_check =  profile_run(idle);
            if (failed_check != 0U)
            {

                printf("ERROR #%u: interrupt time %lu, difference to the elapsed time %ld\n",
                       1U + failed_check + (3U * idle), isr_time, sum_error);
                test_control_return(1);
            }
        }
    }

    /* Successful test.  */
    printf("SUCCESS!\n");
    printf("    thread: interrupt time %lu, difference %ld; idle: interrupt time %lu, difference %ld\n",
           max_isr_time[0], max_sum_error[0], max_isr_time[1], max_sum_error[1]);
    test_control_return(0);
}
