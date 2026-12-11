/***************************************************************************
 * Copyright (c) 2026 Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/

/* Regression test for _tx_thread_smp_next_priority_find() range validation.
   Calling _tx_thread_smp_next_priority_find() with priority >= TX_MAX_PRIORITIES
   must return TX_MAX_PRIORITIES without shifting the priority map by an
   out-of-range shift count.  */

#include   <stdio.h>
#include   "tx_api.h"
#define TX_THREAD_SMP_SOURCE_CODE
#include   "tx_thread.h"


void  test_control_return(UINT status);


static TX_THREAD       thread_0;

static void    thread_0_entry(ULONG thread_input);


/* Define what the initial system looks like.  */

#ifdef CTEST
void test_application_define(void *first_unused_memory)
#else
void    threadx_smp_next_priority_find_application_define(void *first_unused_memory)
#endif
{

UINT    status;
CHAR    *pointer;


    /* Setup a pointer.  */
    pointer =  (CHAR *) first_unused_memory;

    status =  tx_thread_create(&thread_0, "thread 0", thread_0_entry, 0,
            pointer, TEST_STACK_SIZE_PRINTF,
            16, 16, TX_NO_TIME_SLICE, TX_AUTO_START);

    if (status != TX_SUCCESS)
    {

        printf("Running SMP Next Priority Find Test................................... ERROR #1\n");
        test_control_return(1);
    }
}


static void    thread_0_entry(ULONG thread_input)
{

TX_INTERRUPT_SAVE_AREA
UINT    found_eq;
UINT    found_gt;
UINT    found_self;
UINT    found_after;


    TX_PARAMETER_NOT_USED(thread_input);

    TX_DISABLE

    /* Out-of-range priorities must return TX_MAX_PRIORITIES without UB.  */
    found_eq =  _tx_thread_smp_next_priority_find((UINT) TX_MAX_PRIORITIES);
    found_gt =  _tx_thread_smp_next_priority_find(((UINT) TX_MAX_PRIORITIES) + ((UINT) 1));

    /* In-range checks: thread 0 is ready at priority 16, and no lower-priority
       user thread is ready at priority > 16.  */
    found_self =   _tx_thread_smp_next_priority_find((UINT) 16);
    found_after =  _tx_thread_smp_next_priority_find((UINT) 17);

    TX_RESTORE

    if (found_eq != ((UINT) TX_MAX_PRIORITIES))
    {

        printf("Running SMP Next Priority Find Test................................... ERROR #2\n");
        test_control_return(1);
    }

    if (found_gt != ((UINT) TX_MAX_PRIORITIES))
    {

        printf("Running SMP Next Priority Find Test................................... ERROR #3\n");
        test_control_return(1);
    }

    if (found_self != ((UINT) 16))
    {

        printf("Running SMP Next Priority Find Test................................... ERROR #4\n");
        test_control_return(1);
    }

    if (found_after != ((UINT) TX_MAX_PRIORITIES))
    {

        printf("Running SMP Next Priority Find Test................................... ERROR #5\n");
        test_control_return(1);
    }

    printf("Running SMP Next Priority Find Test................................... SUCCESS!\n");
    test_control_return(0);
}
