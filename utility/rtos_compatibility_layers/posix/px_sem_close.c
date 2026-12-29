/***************************************************************************
 * Copyright (c) 2024 Microsoft Corporation
 * Copyright (c) 2026-present Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/
// Portions of this file were generated with AI assistance.


/**************************************************************************/
/**************************************************************************/
/**                                                                       */
/** POSIX wrapper for THREADX                                             */
/**                                                                       */
/**                                                                       */
/**                                                                       */
/**************************************************************************/
/**************************************************************************/

/* Include necessary system files.  */

#include "tx_api.h"    /* Threadx API */
#include "tx_thread.h"
#include "pthread.h"  /* Posix API */
#include "px_int.h"    /* Posix helper functions */


/**************************************************************************/
/*                                                                        */
/*  FUNCTION                                               RELEASE        */
/*                                                                        */
/*    sem_close                                           PORTABLE C      */
/*                                                           6.1.7        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    William E. Lamie, Microsoft Corporation                             */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This routine is called to indicate that the calling thread is       */
/*    finished with the specified named semaphore, sem.                   */
/*                                                                        */
/*  INPUT                                                                 */
/*                                                                        */
/*    sem                           type of semaphore                     */
/*                                                                        */
/*  OUTPUT                                                                */
/*                                                                        */
/*    OK                            If successful                         */
/*    ERROR                         If error occurs                       */
/*                                                                        */
/*  CALLS                                                                 */
/*                                                                        */
/*    posix_internal_error          Generic error handler                 */
/*    posix_sem_delete              Deletes a named semaphore             */
/*    tx_thread_identify            Returns currently running thread      */
/*                                                                        */
/*  CALLED BY                                                             */
/*                                                                        */
/*    Application Code                                                    */
/*                                                                        */
/**************************************************************************/
INT sem_close(sem_t *sem)
{

TX_INTERRUPT_SAVE_AREA

TX_THREAD *Thethread;
UINT       error = 0U;

    /* Make sure we're calling this routine from a thread context.  */
    Thethread = tx_thread_identify();

    if (!Thethread)
    {
        /* Return appropriate error.  */
        posix_internal_error(240);

        /* there is no error defined for this in POSIX, hence give default.  */
        return(ERROR);
    }

    /* Preserve the final reference until kernel deletion succeeds.  */
    TX_DISABLE
    if ((sem == TX_NULL) || (sem->sem.tx_semaphore_id != TX_SEMAPHORE_ID) ||
        (sem->count == 0UL))
    {
        error = EINVAL;
    }
    else if ((sem->count == 1UL) && (sem->unlink_flag == TX_TRUE))
    {
        error = posix_sem_delete(sem);
    }
    else
    {
        sem->count--;
    }
    TX_RESTORE
    _tx_thread_system_preempt_check();

    if (error != 0U)
    {
        posix_errno = error;
        posix_set_pthread_errno(error);
        return(ERROR);
    }
    return(OK);
}
