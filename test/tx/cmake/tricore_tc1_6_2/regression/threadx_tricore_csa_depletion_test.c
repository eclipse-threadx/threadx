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

/* This test verifies the setup of a thread when only two, one or no context
   save areas (CSAs) are left.

   Background: _tx_thread_stack_build takes two CSAs from the free context
   list for the initial context of a thread. The CSA that LCX points to, and
   the CSAs after it, are the reserve of the free context list depletion trap
   (FCD, class 3, TIN 1). A context save that takes the CSA of LCX completes
   and then raises FCD. If fewer than two CSAs are left before LCX,
   _tx_thread_stack_build raises FCD with two SVLCX instructions. If the trap
   handler returns, the CPU stays in an endless loop.

   Setup: thread 2 is suspended and holds no CSA. Thread 1 (priority 20)
   disables interrupts, moves LCX so that the given number of CSAs is left
   inside _tx_thread_stack_build, and calls this function for thread 2, as
   tx_thread_reset does. The free context list itself keeps its length, so
   the trap handler has enough CSAs. Thread 0 (priority 16) sleeps meanwhile
   and then evaluates the result.

   tx_trap_error_hook of this test replaces the weak default of the example,
   which stops the CPU. It restores LCX and returns from the trap with
   interrupts enabled, so that thread 0 can preempt thread 1 and read the
   address at which thread 1 was interrupted.

   The handler returns to the setup only to reach the endless loop in test
   case 2. The weak default never returns. The handler of an application shall
   also stop or reset the system, because the setup does not continue after
   the trap.

   Test case 1: two CSAs left

     Action:    Thread 1 sets up thread 2. Thread 0 resumes thread 2. With
                TX_DISABLE_INLINE or TX_MISRA_ENABLE, the setup calls
                functions after it has taken the two CSAs, so the CSAs for
                these calls are left as well (TEST_CSAS_NEEDED).
     Expected:  - The setup raises no trap and returns; otherwise ERROR #3.
                - Thread 2 runs; otherwise ERROR #4.

   Test case 2: one CSA left

     Action:    Thread 1 sets up thread 2. The trap handler returns to
                _tx_thread_stack_build.
     Expected:  - The setup raises FCD once, in _tx_thread_stack_build;
                  otherwise ERROR #5.
                - Thread 1 stays in _tx_thread_stack_build, and thread 2
                  receives no context; otherwise ERROR #6.

   Test case 3: no CSA left

     Action:    Thread 1 sets up thread 2. The trap handler does not return to
                the setup; thread 1 continues in test_parked.
     Expected:  - The first call in _tx_thread_stack_build, of
                  _tx_thread_csa_release, raises FCD; otherwise ERROR #7.
                - Thread 2 receives no context; otherwise ERROR #8.

   After each test case, the free context list shall have its initial length;
   otherwise ERROR #9. The test prints ERROR #1 or #2 if the setup fails. The
   numbers are local to this test.  */

#include   <stdio.h>
#include   "tx_api.h"
#include   "tx_thread.h"


/* Core special function registers.  */
#define TEST_CSFR_PCXI              0xFE00
#define TEST_CSFR_FCX               0xFE38
#define TEST_CSFR_LCX               0xFE3C
#define TEST_LINK_MASK              0x000FFFFFUL    /* Segment and offset of a CSA */
#define TEST_PCXI_PIE               0x00200000UL    /* Previous interrupt enable */
#define TEST_PCXI_PCPN_MSK          0x3FC00000UL    /* Previous CPU priority number */

/* Words of a CSA.  */
#define TEST_CSA_LINK               0
#define TEST_LOWER_CONTEXT_A11      1

/* Free context list depletion.  */
#define TEST_TRAP_CLASS             3U
#define TEST_TRAP_TIN_FCD           1U

/* CSAs that _tx_thread_stack_build needs: two for the thread and one for each
   level of the calls after it has taken them. TX_RESTORE is a function with
   TX_DISABLE_INLINE. TX_MEMSET is a function that calls memset with
   TX_MISRA_ENABLE.  */
#if defined(TX_MISRA_ENABLE)
#define TEST_CSAS_NEEDED            4UL
#elif defined(TX_DISABLE_INLINE)
#define TEST_CSAS_NEEDED            3UL
#else
#define TEST_CSAS_NEEDED            2UL
#endif

/* Ticks in which thread 1 reaches its final state.  */
#define TEST_WAIT_TICKS             5UL


UINT * _tx_thread_decode_link_word(UINT link_word);

/* First address after _tx_thread_stack_build, defined by the compiler.  */
extern UCHAR            _tx_thread_stack_build_end[];

static TX_THREAD        thread_0;
static TX_THREAD        thread_1;
static TX_THREAD        thread_2;

static UCHAR            *thread_1_stack;
static UCHAR            *thread_2_stack;

static UINT             initial_lcx;
static volatile UINT    trap_returns;
static volatile ULONG   trap_count;
static volatile UINT    trap_class_taken;
static volatile UINT    trap_tin_taken;
static volatile ULONG   trap_address;
static volatile UINT    setup_returned;
static volatile ULONG   thread_2_counter;

/* Addresses at which thread 0 has preempted thread 1 in test case 2, and the
   length of the free context list.  */
static ULONG            loop_address[2];
static ULONG            initial_csas;
static ULONG            final_csas;


/* Define thread prototypes.  */

static void    thread_0_entry(ULONG thread_input);
static void    thread_1_entry(ULONG thread_input);
static void    thread_2_entry(ULONG thread_input);


/* Prototype for test control return.  */

void  test_control_return(UINT status);


/* Thread 1 continues here if the trap handler does not return to the
   setup.  */

static void    test_parked(void)
{

    while (1)
    {
    }
}


/* Replaces the weak default of the example, which stops the CPU. The trap
   vector jumps to this function, so A11 holds the return address of the
   trap and PCXI links to the saved upper context.  */

VOID  tx_trap_error_hook(UINT trap_class, UINT tin)
{

UINT    pcxi;
ULONG   return_address;


    pcxi =            __mfcr(TEST_CSFR_PCXI);
    return_address =  (ULONG) __builtin_return_address(0);

    trap_count++;
    trap_class_taken =  trap_class;
    trap_tin_taken =    tin;
    trap_address =      return_address;

    /* Only the first trap of a test case is expected.  */
    while ((trap_count != 1UL) || (trap_class != TEST_TRAP_CLASS))
    {
        _debug();
    }

    __mtcr(TEST_CSFR_LCX, initial_lcx);

    if (trap_returns == TX_FALSE)
    {
        return_address =  (ULONG) test_parked;
    }

    /* Return with interrupts enabled at CPU priority 0.  */
    pcxi =  (pcxi & ~TEST_PCXI_PCPN_MSK) | TEST_PCXI_PIE;
    __asm__ volatile ("mtcr    $pcxi, %0\n\t"
                      "isync\n\t"
                      "mov.a   %%a11, %1\n\t"
                      "rfe" : : "d" (pcxi), "d" (return_address));
    while (1)
    {
    }
}


/* Returns the length of the free context list. Each call level holds a CSA,
   so the functions that compare two lengths are not inlined.  */

static ULONG __attribute__((noinline)) free_csas(void)
{

UINT    link;
ULONG   count;


    count =  0UL;
    _disable();
    link =  __mfcr(TEST_CSFR_FCX) & TEST_LINK_MASK;
    while (link != 0U)
    {
        count++;
        link =  _tx_thread_decode_link_word(link)[TEST_CSA_LINK] & TEST_LINK_MASK;
    }
    _enable();

    return(count);
}


/* Define what the initial system looks like.  */

#ifdef CTEST
void test_application_define(void *first_unused_memory)
#else
void    threadx_tricore_csa_depletion_application_define(void *first_unused_memory)
#endif
{

UINT    status;
UCHAR   *pointer;


    /* Put first available memory address into a character pointer.  */
    pointer =  (UCHAR *) first_unused_memory;

    status =  tx_thread_create(&thread_0, "thread 0", thread_0_entry, 0,
            pointer, TEST_STACK_SIZE_PRINTF,
            16, 16, TX_NO_TIME_SLICE, TX_AUTO_START);
    thread_1_stack =  pointer + TEST_STACK_SIZE_PRINTF;
    thread_2_stack =  thread_1_stack + TEST_STACK_SIZE_PRINTF;

    /* Check for status.  */
    if (status != TX_SUCCESS)
    {

        printf("Running TriCore CSA Depletion Test.................................. ERROR #1\n");
        test_control_return(1);
    }
}


/* Lets thread 1 set up thread 2 with the given number of CSAs left.  */

static void __attribute__((noinline)) setup_run(ULONG csas_left, UINT handler_returns)
{

UINT    status;


    trap_returns =      handler_returns;
    trap_count =        0UL;
    trap_class_taken =  0U;
    trap_tin_taken =    0U;
    setup_returned =    TX_FALSE;
    initial_csas =      free_csas();

    /* tx_thread_create has given thread 2 its two CSAs. Release them, so the
       setup starts without CSAs.  */
    status =   tx_thread_create(&thread_2, "thread 2", thread_2_entry, 0,
            thread_2_stack, TEST_STACK_SIZE_PRINTF,
            18, 18, TX_NO_TIME_SLICE, TX_DONT_START);
    _tx_thread_csa_release(&thread_2);
    status +=  tx_thread_create(&thread_1, "thread 1", thread_1_entry, csas_left,
            thread_1_stack, TEST_STACK_SIZE_PRINTF,
            20, 20, TX_NO_TIME_SLICE, TX_AUTO_START);

    if ((status != TX_SUCCESS) || (thread_2.tx_thread_csa != 0U))
    {

        printf("ERROR #2\n");
        test_control_return(1);
    }

    tx_thread_sleep(TEST_WAIT_TICKS);
}


/* Deletes both threads and checks that no CSA is lost.  */

static void __attribute__((noinline)) setup_cleanup(void)
{

    tx_thread_terminate(&thread_1);
    tx_thread_delete(&thread_1);
    tx_thread_terminate(&thread_2);
    tx_thread_delete(&thread_2);

    final_csas =  free_csas();
    if (final_csas != initial_csas)
    {

        printf("ERROR #9\n");
        test_control_return(1);
    }
}


/* Returns TX_TRUE if the address lies in _tx_thread_stack_build.  */

static UINT    in_stack_build(ULONG address)
{

    return(((address >= (ULONG) _tx_thread_stack_build) &&
            (address < (ULONG) _tx_thread_stack_build_end)) ? TX_TRUE : TX_FALSE);
}


/* Define the test threads.  */

static void    thread_0_entry(ULONG thread_input)
{

UINT    i;


    (void) thread_input;

    /* Inform user.  */
    printf("Running TriCore CSA Depletion Test.................................. ");

    /* The system timer thread holds more CSAs once it has run for the first
       time.  */
    tx_thread_sleep(TEST_WAIT_TICKS);

    initial_lcx =  __mfcr(TEST_CSFR_LCX);

    /* Test case 1: two CSAs left.  */
    setup_run(TEST_CSAS_NEEDED, TX_FALSE);
    if ((trap_count != 0UL) || (setup_returned != TX_TRUE))
    {

        printf("ERROR #3\n");
        test_control_return(1);
    }

    tx_thread_resume(&thread_2);
    tx_thread_sleep(TEST_WAIT_TICKS);
    if (thread_2_counter != 1UL)
    {

        printf("ERROR #4\n");
        test_control_return(1);
    }
    setup_cleanup();

    /* Test case 2: one CSA left.  */
    setup_run(1UL, TX_TRUE);
    if ((trap_count != 1UL) || (trap_class_taken != TEST_TRAP_CLASS) ||
        (trap_tin_taken != TEST_TRAP_TIN_FCD) || (in_stack_build(trap_address) == TX_FALSE))
    {

        printf("ERROR #5\n");
        test_control_return(1);
    }

    /* The lower context of a preempted thread holds the address at which it
       continues.  */
    for (i = 0U; i < 2U; i++)
    {
        loop_address[i] =  _tx_thread_decode_link_word(thread_1.tx_thread_csa)[TEST_LOWER_CONTEXT_A11];
        tx_thread_sleep(TEST_WAIT_TICKS);
    }
    if ((in_stack_build(loop_address[0]) == TX_FALSE) || (in_stack_build(loop_address[1]) == TX_FALSE) ||
        (setup_returned != TX_FALSE) || (thread_2.tx_thread_csa != 0U))
    {

        printf("ERROR #6\n");
        test_control_return(1);
    }
    setup_cleanup();

    /* Test case 3: no CSA left.  */
    setup_run(0UL, TX_FALSE);
    if ((trap_count != 1UL) || (trap_class_taken != TEST_TRAP_CLASS) ||
        (trap_tin_taken != TEST_TRAP_TIN_FCD) || (trap_address != (ULONG) _tx_thread_csa_release))
    {

        printf("ERROR #7\n");
        test_control_return(1);
    }
    if ((setup_returned != TX_FALSE) || (thread_2.tx_thread_csa != 0U))
    {

        printf("ERROR #8\n");
        test_control_return(1);
    }
    setup_cleanup();

    /* Successful test.  */
    printf("SUCCESS!\n");
    test_control_return(0);
}


static void    thread_1_entry(ULONG thread_input)
{

UINT    link;
ULONG   i;


    /* An interrupt would take CSAs as well.  */
    _disable();

    /* The call of _tx_thread_stack_build takes the first free CSA. LCX points
       to the CSA after the ones that are left.  */
    link =  __mfcr(TEST_CSFR_FCX) & TEST_LINK_MASK;
    for (i = 0UL; i <= thread_input; i++)
    {
        link =  _tx_thread_decode_link_word(link)[TEST_CSA_LINK] & TEST_LINK_MASK;
    }
    __mtcr(TEST_CSFR_LCX, link);
    _isync();

    _tx_thread_stack_build(&thread_2, _tx_thread_shell_entry);

    __mtcr(TEST_CSFR_LCX, initial_lcx);
    _isync();
    setup_returned =  TX_TRUE;
    _enable();

    tx_thread_suspend(&thread_1);
}


static void    thread_2_entry(ULONG thread_input)
{

    (void) thread_input;

    thread_2_counter++;
}
