/***************************************************************************
 * Copyright (c) 2024 Microsoft Corporation
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/

/*
 * Copyright (c) 2026 Eclipse ThreadX contributors
 * RISC-V SMP contributions by
 * Eyck-Alexander Jentzsch, MINRES Technologies GmbH
 * Portions of this file were generated with AI assistance.
 * SPDX-License-Identifier: MIT
 */

#ifndef TX_PORT_RISCV_SMP_H
#define TX_PORT_RISCV_SMP_H

#ifndef __riscv_atomic
#error "The RISC-V SMP port requires the A extension."
#endif

#define TX_RISCV_TCB_RUN_COUNT                  4
#define TX_RISCV_TCB_STACK_PTR                  8
#define TX_RISCV_SMP_PROTECT_IN_FORCE           0
#define TX_RISCV_SMP_PROTECT_CORE               4
#define TX_RISCV_SMP_PROTECT_COUNT              8

#ifndef __ASSEMBLER__

/************* Define ThreadX SMP constants.  *************/

#define TX_DISABLE_INLINE

/* Define the ThreadX SMP maximum number of cores.  */

#ifndef TX_THREAD_SMP_MAX_CORES
#define TX_THREAD_SMP_MAX_CORES 4
#endif

/* The board starts contiguous harts with IDs from zero to MAX_CORES - 1. */
#if TX_THREAD_SMP_MAX_CORES < 1 || TX_THREAD_SMP_MAX_CORES > 32
#error "TX_THREAD_SMP_MAX_CORES must be between 1 and 32"
#endif

#ifndef TX_THREAD_SMP_CORE_MASK
#define TX_THREAD_SMP_CORE_MASK (0xFFFFFFFFUL >> (32 - TX_THREAD_SMP_MAX_CORES))
#endif

#define INLINE_DECLARE inline

/* The board supplies _tx_thread_smp_core_preempt() to send an IPI. */
#define TX_THREAD_SMP_INTER_CORE_INTERRUPT
#ifndef TX_THREAD_SMP_WAKEUP_LOGIC
#define TX_THREAD_SMP_WAKEUP_LOGIC
#define TX_THREAD_SMP_WAKEUP(i) _tx_thread_smp_core_preempt(i)
#else
#include "tx_thread_smp_core_wakeup.h"
#endif

/* Ensure that the in-line resume/suspend define is not allowed.  */

#ifdef TX_INLINE_THREAD_RESUME_SUSPEND
#undef TX_INLINE_THREAD_RESUME_SUSPEND
#endif

/************* End ThreadX SMP constants.  *************/

/* Define compiler library include files.  */

#include <stdlib.h>
#include <string.h>

/* Define ThreadX basic types for this port.  */

#define VOID void
typedef char CHAR;
typedef unsigned char UCHAR;
typedef int INT;
typedef unsigned int UINT;
#if __riscv_xlen == 64
typedef int LONG;
typedef unsigned int ULONG;
#else
typedef long LONG;
typedef unsigned long ULONG;
#endif
typedef unsigned long long ULONG64;
typedef short SHORT;
typedef unsigned short USHORT;
#define ULONG64_DEFINED

#if __riscv_xlen == 64
typedef unsigned long long ALIGN_TYPE;
#define ALIGN_TYPE_DEFINED

/* Preserve a full thread pointer while the timeout callback takes ULONG. */
#define TX_TIMER_INTERNAL_EXTENSION VOID *tx_timer_internal_extension_ptr;
#define TX_TIMER_EXTENSION_PTR_DEFINED
#define TX_THREAD_CREATE_TIMEOUT_SETUP(t) \
    (t)->tx_thread_timer.tx_timer_internal_timeout_function = &_tx_thread_timeout; \
    (t)->tx_thread_timer.tx_timer_internal_timeout_param = 0; \
    (t)->tx_thread_timer.tx_timer_internal_extension_ptr = (VOID *) (t);
#define TX_THREAD_TIMEOUT_POINTER_SETUP(t) \
    TX_PARAMETER_NOT_USED(timeout_input); \
    (t) = (TX_THREAD *) _tx_timer_expired_timer_ptr->tx_timer_internal_extension_ptr;
#endif

/* Define the priority levels for ThreadX.  Legal values range
   from 32 to 1024 and MUST be evenly divisible by 32.  */

#ifndef TX_MAX_PRIORITIES
#define TX_MAX_PRIORITIES 32
#endif

/* Define the minimum stack for a ThreadX thread on this processor. If the size supplied during
   thread creation is less than this value, the thread create call will return an error.  */

#ifndef TX_MINIMUM_STACK
#define TX_MINIMUM_STACK 1024 /* Minimum stack size for this port  */
#endif

/* Define the system timer thread's default stack size and priority.  These are only applicable
   if TX_TIMER_PROCESS_IN_ISR is not defined.  */

#ifndef TX_TIMER_THREAD_STACK_SIZE
#define TX_TIMER_THREAD_STACK_SIZE 1024 /* Default timer thread stack size  */
#endif

#ifndef TX_TIMER_THREAD_PRIORITY
#define TX_TIMER_THREAD_PRIORITY 0 /* Default timer thread priority    */
#endif

/* Define various constants for the ThreadX RISC-V port.  */

#define TX_INT_DISABLE 0x00000000 /* Disable interrupts value */
#define TX_INT_ENABLE  0x00000008 /* Enable interrupt value   */

/* Define the clock source for trace event entry time stamp. The following two item are port specific.
   For example, if the time source is at the address 0x0a800024 and is 16-bits in size, the clock
   source constants would be:

#define TX_TRACE_TIME_SOURCE                    *((ULONG *) 0x0a800024)
#define TX_TRACE_TIME_MASK                      0x0000FFFFUL

*/

#ifndef TX_TRACE_TIME_SOURCE
#define TX_TRACE_TIME_SOURCE ++_tx_trace_simulated_time
#endif
#ifndef TX_TRACE_TIME_MASK
#define TX_TRACE_TIME_MASK 0xFFFFFFFFUL
#endif

/* Define the port specific options for the _tx_build_options variable. This variable indicates
   how the ThreadX library was built.  */

#define TX_PORT_SPECIFIC_BUILD_OPTIONS 0

/* Define the in-line initialization constant so that modules with in-line
   initialization capabilities can prevent their initialization from being
   a function call.  */

#define TX_INLINE_INITIALIZATION

/* Publish kernel and application initialization before both startup stores.
   The final store is control-dependent on the secondary acknowledgements.
   Board overrides of this hook must preserve the release ordering. */
#ifndef TX_PORT_SPECIFIC_PRE_SCHEDULER_INITIALIZATION
#define TX_PORT_SPECIFIC_PRE_SCHEDULER_INITIALIZATION __asm__ volatile ("fence rw, w" ::: "memory");
#endif

/* Determine whether or not stack checking is enabled. By default, ThreadX stack checking is
   disabled. When the following is defined, ThreadX thread stack checking is enabled.  If stack
   checking is enabled (TX_ENABLE_STACK_CHECKING is defined), the TX_DISABLE_STACK_FILLING
   define is negated, thereby forcing the stack fill which is necessary for the stack checking
   logic.  */

#ifdef TX_ENABLE_STACK_CHECKING
#undef TX_DISABLE_STACK_FILLING
#endif

/* Define the TX_THREAD control block extensions for this port. The main reason
   for the multiple macros is so that backward compatibility can be maintained with
   existing ThreadX kernel awareness modules.  */

#define TX_THREAD_EXTENSION_0
#define TX_THREAD_EXTENSION_1
#define TX_THREAD_EXTENSION_2
#define TX_THREAD_EXTENSION_3

/* Define the port extensions of the remaining ThreadX objects.  */

#define TX_BLOCK_POOL_EXTENSION
#define TX_BYTE_POOL_EXTENSION
#define TX_EVENT_FLAGS_GROUP_EXTENSION
#define TX_MUTEX_EXTENSION
#define TX_QUEUE_EXTENSION
#define TX_SEMAPHORE_EXTENSION
#define TX_TIMER_EXTENSION

/* Define the user extension field of the thread control block.  Nothing
   additional is needed for this port so it is defined as white space.  */

#ifndef TX_THREAD_USER_EXTENSION
#define TX_THREAD_USER_EXTENSION
#endif

/* Define the macros for processing extensions in tx_thread_create, tx_thread_delete,
   tx_thread_shell_entry, and tx_thread_terminate.  */

#define TX_THREAD_CREATE_EXTENSION(thread_ptr)
#define TX_THREAD_DELETE_EXTENSION(thread_ptr)
#define TX_THREAD_COMPLETED_EXTENSION(thread_ptr)
#define TX_THREAD_TERMINATED_EXTENSION(thread_ptr)

/* Define automated regression test extensions.  These are required for the
   ThreadX regression tests.  */

typedef unsigned int TEST_FLAG;
extern TEST_FLAG threadx_byte_allocate_loop_test;
extern TEST_FLAG threadx_byte_release_loop_test;
extern TEST_FLAG threadx_mutex_suspension_put_test;
extern TEST_FLAG threadx_mutex_suspension_priority_test;
#ifndef TX_TIMER_PROCESS_IN_ISR
extern TEST_FLAG threadx_delete_timer_thread;
#endif

extern void abort_and_resume_byte_allocating_thread(void);
extern void abort_all_threads_suspended_on_mutex(void);
extern void suspend_lowest_priority(void);
#ifndef TX_TIMER_PROCESS_IN_ISR
extern void delete_timer_thread(void);
#endif
extern TEST_FLAG test_stack_analyze_flag;
extern TEST_FLAG test_initialize_flag;
extern TEST_FLAG test_forced_mutex_timeout;

#ifdef TX_REGRESSION_TEST

/* Define extension macros for automated coverage tests.  */

#define TX_BYTE_ALLOCATE_EXTENSION                                                                                     \
    if (threadx_byte_allocate_loop_test == ((TEST_FLAG)1))                                                             \
    {                                                                                                                  \
        pool_ptr->tx_byte_pool_owner    = TX_NULL;                                                                     \
        threadx_byte_allocate_loop_test = ((TEST_FLAG)0);                                                              \
    }

#define TX_BYTE_RELEASE_EXTENSION                                                                                      \
    if (threadx_byte_release_loop_test == ((TEST_FLAG)1))                                                              \
    {                                                                                                                  \
        threadx_byte_release_loop_test = ((TEST_FLAG)0);                                                               \
        abort_and_resume_byte_allocating_thread();                                                                     \
    }

#define TX_MUTEX_PUT_EXTENSION_1                                                                                       \
    if (threadx_mutex_suspension_put_test == ((TEST_FLAG)1))                                                           \
    {                                                                                                                  \
        threadx_mutex_suspension_put_test = ((TEST_FLAG)0);                                                            \
        abort_all_threads_suspended_on_mutex();                                                                        \
    }

#define TX_MUTEX_PUT_EXTENSION_2                                                                                       \
    if (test_forced_mutex_timeout == ((TEST_FLAG)1))                                                                   \
    {                                                                                                                  \
        test_forced_mutex_timeout = ((TEST_FLAG)0);                                                                    \
        _tx_thread_wait_abort(mutex_ptr->tx_mutex_suspension_list);                                                    \
    }

#define TX_MUTEX_PRIORITY_CHANGE_EXTENSION                                                                             \
    if (threadx_mutex_suspension_priority_test == ((TEST_FLAG)1))                                                      \
    {                                                                                                                  \
        threadx_mutex_suspension_priority_test = ((TEST_FLAG)0);                                                       \
        suspend_lowest_priority();                                                                                     \
    }

#ifndef TX_TIMER_PROCESS_IN_ISR

#define TX_TIMER_INITIALIZE_EXTENSION(a)                                                                               \
    if (threadx_delete_timer_thread == ((TEST_FLAG)1))                                                                 \
    {                                                                                                                  \
        threadx_delete_timer_thread = ((TEST_FLAG)0);                                                                  \
        delete_timer_thread();                                                                                         \
        (a) = ((UINT)1);                                                                                               \
    }

#endif

#define TX_THREAD_STACK_ANALYZE_EXTENSION                                                                              \
    if (test_stack_analyze_flag == ((TEST_FLAG)1))                                                                     \
    {                                                                                                                  \
        thread_ptr->tx_thread_id = ((TEST_FLAG)0);                                                                     \
        test_stack_analyze_flag  = ((TEST_FLAG)0);                                                                     \
    }                                                                                                                  \
    else if (test_stack_analyze_flag == ((TEST_FLAG)2))                                                                \
    {                                                                                                                  \
        stack_ptr               = thread_ptr->tx_thread_stack_start;                                                   \
        test_stack_analyze_flag = ((TEST_FLAG)0);                                                                      \
    }                                                                                                                  \
    else if (test_stack_analyze_flag == ((TEST_FLAG)3))                                                                \
    {                                                                                                                  \
        *stack_ptr              = TX_STACK_FILL;                                                                       \
        test_stack_analyze_flag = ((TEST_FLAG)0);                                                                      \
    }                                                                                                                  \
    else                                                                                                               \
    {                                                                                                                  \
        test_stack_analyze_flag = ((TEST_FLAG)0);                                                                      \
    }

#define TX_INITIALIZE_KERNEL_ENTER_EXTENSION                                                                           \
    if (test_initialize_flag == ((TEST_FLAG)1))                                                                        \
    {                                                                                                                  \
        test_initialize_flag = ((TEST_FLAG)0);                                                                         \
        return;                                                                                                        \
    }

#endif

/* Define the ThreadX object creation extensions for the remaining objects.  */

#define TX_BLOCK_POOL_CREATE_EXTENSION(pool_ptr)
#define TX_BYTE_POOL_CREATE_EXTENSION(pool_ptr)
#define TX_EVENT_FLAGS_GROUP_CREATE_EXTENSION(group_ptr)
#define TX_MUTEX_CREATE_EXTENSION(mutex_ptr)
#define TX_QUEUE_CREATE_EXTENSION(queue_ptr)
#define TX_SEMAPHORE_CREATE_EXTENSION(semaphore_ptr)
#define TX_TIMER_CREATE_EXTENSION(timer_ptr)

/* Define the ThreadX object deletion extensions for the remaining objects.  */

#define TX_BLOCK_POOL_DELETE_EXTENSION(pool_ptr)
#define TX_BYTE_POOL_DELETE_EXTENSION(pool_ptr)
#define TX_EVENT_FLAGS_GROUP_DELETE_EXTENSION(group_ptr)
#define TX_MUTEX_DELETE_EXTENSION(mutex_ptr)
#define TX_QUEUE_DELETE_EXTENSION(queue_ptr)
#define TX_SEMAPHORE_DELETE_EXTENSION(semaphore_ptr)
#define TX_TIMER_DELETE_EXTENSION(timer_ptr)

/************* Define ThreadX SMP data types and function prototypes.  *************/

struct TX_THREAD_STRUCT;

/* Define the ThreadX SMP protection structure.   */

typedef struct TX_THREAD_SMP_PROTECT_STRUCT
{
    ULONG tx_thread_smp_protect_in_force;
    ULONG tx_thread_smp_protect_core;
    ULONG tx_thread_smp_protect_count;
    ULONG tx_thread_smp_protect_pad_0;
    ULONG tx_thread_smp_protect_pad_1;
    ULONG tx_thread_smp_protect_pad_2;
    ULONG tx_thread_smp_protect_pad_3;
} TX_THREAD_SMP_PROTECT;

/* Define ThreadX interrupt lockout and restore macros for protection on
   access of critical kernel information.  The restore interrupt macro must
   restore the interrupt posture of the running thread prior to the value
   present prior to the disable macro.  In most cases, the save area macro
   is used to define a local function save area for the disable and restore
   macros.  */

#define TX_INTERRUPT_SAVE_AREA ULONG tx_saved_posture;

#define TX_DISABLE tx_saved_posture = _tx_thread_smp_protect();
#define TX_RESTORE _tx_thread_smp_unprotect(tx_saved_posture);

/************* End ThreadX SMP data type and function prototype definitions.  *************/

/* Define the interrupt lockout macros for each ThreadX object.  */

#define TX_BLOCK_POOL_DISABLE        TX_DISABLE
#define TX_BYTE_POOL_DISABLE         TX_DISABLE
#define TX_EVENT_FLAGS_GROUP_DISABLE TX_DISABLE
#define TX_MUTEX_DISABLE             TX_DISABLE
#define TX_QUEUE_DISABLE             TX_DISABLE
#define TX_SEMAPHORE_DISABLE         TX_DISABLE

#ifdef TX_THREAD_INIT
CHAR _tx_version_id[] = "Eclipse ThreadX RISC-V/GNU SMP";
#else
extern CHAR _tx_version_id[];
#endif

#endif /* __ASSEMBLER__ */
#endif /* TX_PORT_RISCV_SMP_H */
