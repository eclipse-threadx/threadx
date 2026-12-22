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
/*    posix_sem_reset                                     PORTABLE C      */
/*                                                           6.1.7        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    William E. Lamie, Microsoft Corporation                             */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This function releases a POSIX semaphore pool slot.                 */
/*                                                                        */
/*  INPUT                                                                 */
/*                                                                        */
/*    sem                           Semaphore pointer                     */
/*                                                                        */
/*  OUTPUT                                                                */
/*                                                                        */
/*    None                                                                */
/*                                                                        */
/*  CALLS                                                                 */
/*                                                                        */
/*    None                                                                */
/*                                                                        */
/*  CALLED BY                                                             */
/*                                                                        */
/*    POSIX internal Code                                                 */
/*                                                                        */
/**************************************************************************/
VOID posix_sem_reset(sem_t *sem)
{

    sem->count = 0;
    sem->in_use = TX_FALSE;
    sem->psemId = 0;
    sem->refCnt = 0;
    sem->sem_name = "";
    sem->unlink_flag =TX_FALSE;
}


/* Delete the kernel semaphore before releasing its protected pool slot.  */
UINT posix_sem_delete(sem_t *sem)
{

UINT status;
UINT error = EINVAL;

    /* Keep the slot protected until deletion has finished.  */
    _tx_thread_preempt_disable++;
    status = tx_semaphore_delete(&sem->sem);
    _tx_thread_preempt_disable--;

    if (status == TX_SUCCESS)
    {
        posix_sem_reset(sem);
        error = 0;
    }
    return(error);
}
