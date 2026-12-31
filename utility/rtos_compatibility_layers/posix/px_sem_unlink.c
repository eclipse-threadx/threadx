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
/*    sem_unlink                                         PORTABLE C       */
/*                                                           6.2.0        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    William E. Lamie, Microsoft Corporation                             */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This routine removes the string from the semaphore name table ,and  */
/*    marks the corresponding semaphore for destruction.                  */
/*                                                                        */
/*  INPUT                                                                 */
/*                                                                        */
/*    name                   Semaphore name.                              */
/*                                                                        */
/*  OUTPUT                                                                */
/*                                                                        */
/*    OK                     If successful                                */
/*    ERROR                  IF fails                                     */
/*                                                                        */
/*  CALLS                                                                 */
/*                                                                        */
/*    posix_find_sem         checks the name of semaphore with the names  */
/*                            of the already created semaphore.           */
/*    posix_sem_delete       Deletes a named semaphore                     */
/*                                                                        */
/*  CALLED BY                                                             */
/*                                                                        */
/*    Application Code                                                    */
/*                                                                        */
/**************************************************************************/
INT sem_unlink(const CHAR *name)
{

TX_INTERRUPT_SAVE_AREA

sem_t  *sem;
UINT    error = 0U;

    if (strlen(name) > SEM_NAME_MAX)
    {
        posix_errno = ENAMETOOLONG;
        posix_set_pthread_errno(ENAMETOOLONG);
        return(ERROR);
    }

    /* Remove the name while retaining the object for any open references.  */
    TX_DISABLE
    sem = posix_find_sem(name);
    if (sem == TX_NULL)
    {
        error = ENOENT;
    }
    else if (sem->count == 0UL)
    {
        error = posix_sem_delete(sem);
    }
    else
    {
        sem->unlink_flag = TX_TRUE;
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
