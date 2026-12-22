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

/* This test verifies the CPU priority under which tx_port_tricore_syscall_hook
   runs, and that the dispatch interrupt does not switch the calling thread
   out of the hook.

   Background: a trap disables interrupts but keeps ICR.CCPN of the calling
   thread. The hook runs on the interrupt stack. If it enabled interrupts at
   CCPN 0, a pending dispatch request would switch the calling thread out in
   the middle of the hook, and the next interrupt taken from a thread would
   overwrite the frame of the hook on the interrupt stack. The handler
   therefore raises CCPN to TX_PORT_TRICORE_DISPATCH_PRIORITY before it calls
   the hook.

   Setup: thread 0 (priority 16) issues the system calls. Thread 1 (priority
   8) waits for semaphore_0 and counts each semaphore that it gets. The
   system call number TEST_SYSCALL_ID differs from
   TX_PORT_TRICORE_SYSCALL_ID_SCHEDULE, so the handler calls the hook.

   Test case 1: system call at CCPN 0

     Action:    Thread 0 issues the system call at CCPN 0 with interrupts
                enabled. The hook records its number and CCPN.
     Expected:  - The hook runs once, with TEST_SYSCALL_ID and at CCPN
                  TX_PORT_TRICORE_DISPATCH_PRIORITY; otherwise ERROR #5.
                - Thread 0 continues at CCPN 0 with interrupts enabled;
                  otherwise ERROR #6.

   Test case 2: system call above the dispatch priority

     Action:    Thread 0 raises CCPN to TEST_RAISED_CCPN, as TX_DISABLE does
                with TX_PORT_USE_CCPN, and issues the system call. The hook
                records its CCPN.
     Expected:  - The handler does not lower CCPN, so the hook runs once at
                  TEST_RAISED_CCPN; otherwise ERROR #7.
                - Thread 0 continues at TEST_RAISED_CCPN; otherwise
                  ERROR #8.

   Test case 3: the hook enables interrupts and makes a thread ready

     Action:    Thread 0 issues the system call at CCPN 0. The hook enables
                interrupts, puts semaphore_0, which makes thread 1 ready and
                requests the dispatch interrupt, and waits for
                TEST_HOOK_TICKS timer ticks.
     Expected:  - The hook runs once at CCPN
                  TX_PORT_TRICORE_DISPATCH_PRIORITY, and the put succeeds;
                  otherwise ERROR #9.
                - The timer interrupt nests in the hook; otherwise
                  ERROR #10.
                - Thread 1 does not run before the hook returns; otherwise
                  ERROR #11.
                - Thread 1 runs once after the hook returns, before thread 0
                  reads the counter of thread 1; otherwise ERROR #12.

   The test prints ERROR #1 to #4 if the setup fails. The numbers are local
   to this test.  */

#include   <stdio.h>
#include   "tx_api.h"


#define TEST_SYSCALL_ID             1

/* Above TX_PORT_TRICORE_DISPATCH_PRIORITY and below TX_PORT_CCPN.  */
#define TEST_RAISED_CCPN            3U

/* Timer ticks that the hook waits for with interrupts enabled, and the
   iteration bound of the wait.  */
#define TEST_HOOK_TICKS             3UL
#define TEST_HOOK_WAIT_LIMIT        10000000UL

#define TEST_HOOK_RECORD            0U
#define TEST_HOOK_PREEMPT           1U


static TX_THREAD        thread_0;
static TX_THREAD        thread_1;
static TX_SEMAPHORE     semaphore_0;

static volatile UINT    hook_mode;
static volatile ULONG   hook_calls;
static volatile UINT    hook_id;
static volatile UINT    hook_ccpn;
static volatile ULONG   hook_ticks;
static volatile ULONG   hook_thread_1_counter;
static volatile UINT    hook_put_status;

static volatile ULONG   thread_1_counter;


/* Define thread prototypes.  */

static void    thread_0_entry(ULONG thread_input);
static void    thread_1_entry(ULONG thread_input);


/* Prototype for test control return.  */

void  test_control_return(UINT status);


/* Replaces the weak default of the port, which stops the CPU.  */

VOID  tx_port_tricore_syscall_hook(UINT id)
{

ULONG   start;
ULONG   i;


    hook_calls++;
    hook_id =    id;
    hook_ccpn =  __get_interrupt_posture() & TX_PORT_TRICORE_ICR_CCPN_MSK;

    if (hook_mode == TEST_HOOK_PREEMPT)
    {

        _enable();

        /* Thread 1 has the higher priority. Its resumption requests the
           dispatch interrupt, which is now pending.  */
        hook_put_status =  tx_semaphore_put(&semaphore_0);

        /* The timer interrupt nests and may request the dispatch interrupt
           as well.  */
        start =  tx_time_get();
        hook_ticks =  0;
        for (i = 0; (i < TEST_HOOK_WAIT_LIMIT) && (hook_ticks < TEST_HOOK_TICKS); i++)
        {
            hook_ticks =  tx_time_get() - start;
        }

        hook_thread_1_counter =  thread_1_counter;

        _disable();
    }
}


/* Define what the initial system looks like.  */

#ifdef CTEST
void test_application_define(void *first_unused_memory)
#else
void    threadx_tricore_syscall_hook_application_define(void *first_unused_memory)
#endif
{

UINT    status;
CHAR    *pointer;


    /* Put first available memory address into a character pointer.  */
    pointer =  (CHAR *) first_unused_memory;

    status =  tx_thread_create(&thread_0, "thread 0", thread_0_entry, 0,
            pointer, TEST_STACK_SIZE_PRINTF,
            16, 16, TX_NO_TIME_SLICE, TX_AUTO_START);
    pointer =  pointer + TEST_STACK_SIZE_PRINTF;

    /* Check for status.  */
    if (status != TX_SUCCESS)
    {

        printf("Running TriCore Syscall Hook Test................................... ERROR #1\n");
        test_control_return(1);
    }

    status =  tx_thread_create(&thread_1, "thread 1", thread_1_entry, 0,
            pointer, TEST_STACK_SIZE_PRINTF,
            8, 8, TX_NO_TIME_SLICE, TX_AUTO_START);
    pointer =  pointer + TEST_STACK_SIZE_PRINTF;

    /* Check for status.  */
    if (status != TX_SUCCESS)
    {

        printf("Running TriCore Syscall Hook Test................................... ERROR #2\n");
        test_control_return(1);
    }

    status =  tx_semaphore_create(&semaphore_0, "semaphore 0", 0);

    /* Check for status.  */
    if (status != TX_SUCCESS)
    {

        printf("Running TriCore Syscall Hook Test................................... ERROR #3\n");
        test_control_return(1);
    }
}


/* Define the test threads.  */

static void    thread_0_entry(ULONG thread_input)
{

UINT    posture;
ULONG   thread_1_counter_after;


    /* Inform user.  */
    printf("Running TriCore Syscall Hook Test................................... ");

    /* Thread 1 has run and waits for the semaphore.  */
    if ((thread_1_counter != 0) || (thread_1.tx_thread_state != TX_SEMAPHORE_SUSP))
    {

        printf("ERROR #4\n");
        test_control_return(1);
    }

    /* Test case 1: system call at CCPN 0.  */
    hook_mode =  TEST_HOOK_RECORD;
    __syscall(TEST_SYSCALL_ID);
    posture =  __get_interrupt_posture();

    if ((hook_calls != 1) || (hook_id != TEST_SYSCALL_ID) ||
        (hook_ccpn != TX_PORT_TRICORE_DISPATCH_PRIORITY))
    {

        printf("ERROR #5\n");
        test_control_return(1);
    }

    /* RFE restores the CCPN and the interrupt enable of the thread.  */
    if (((posture & TX_PORT_TRICORE_ICR_CCPN_MSK) != 0U) ||
        ((posture & TX_PORT_TRICORE_ICR_IE_MSK) == 0U))
    {

        printf("ERROR #6\n");
        test_control_return(1);
    }

    /* Test case 2: system call above the dispatch priority.  */
    __set_ccpn_value(TEST_RAISED_CCPN);
    __syscall(TEST_SYSCALL_ID);
    posture =  __get_interrupt_posture();
    __set_ccpn_value(0U);

    if ((hook_calls != 2) || (hook_ccpn != TEST_RAISED_CCPN))
    {

        printf("ERROR #7\n");
        test_control_return(1);
    }

    if ((posture & TX_PORT_TRICORE_ICR_CCPN_MSK) != TEST_RAISED_CCPN)
    {

        printf("ERROR #8\n");
        test_control_return(1);
    }

    /* Test case 3: the hook enables interrupts and makes thread 1 ready.  */
    hook_mode =  TEST_HOOK_PREEMPT;
    __syscall(TEST_SYSCALL_ID);
    thread_1_counter_after =  thread_1_counter;
    hook_mode =  TEST_HOOK_RECORD;

    if ((hook_calls != 3) || (hook_ccpn != TX_PORT_TRICORE_DISPATCH_PRIORITY) ||
        (hook_put_status != TX_SUCCESS))
    {

        printf("ERROR #9\n");
        test_control_return(1);
    }

    /* The timer interrupt has nested in the hook.  */
    if (hook_ticks < TEST_HOOK_TICKS)
    {

        printf("ERROR #10\n");
        test_control_return(1);
    }

    /* Thread 1 has not run in the hook.  */
    if (hook_thread_1_counter != 0)
    {

        printf("ERROR #11\n");
        test_control_return(1);
    }

    /* Thread 1 has run once the hook returned, before thread 0.  */
    if (thread_1_counter_after != 1)
    {

        printf("ERROR #12\n");
        test_control_return(1);
    }

    /* Successful test.  */
    printf("SUCCESS!\n");
    test_control_return(0);
}


static void    thread_1_entry(ULONG thread_input)
{

    while (1)
    {

        tx_semaphore_get(&semaphore_0, TX_WAIT_FOREVER);
        thread_1_counter++;
    }
}
