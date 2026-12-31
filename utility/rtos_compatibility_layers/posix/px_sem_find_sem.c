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

#include "tx_api.h"     /* Threadx API */
#include "pthread.h"    /* Posix API */
#include "px_int.h"     /* Posix helper functions */


/**************************************************************************/
/*                                                                        */
/*  FUNCTION                                               RELEASE        */
/*                                                                        */
/*    posix_find_sem                                      PORTABLE C      */
/*                                                           6.1.7        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    William E. Lamie, Microsoft Corporation                             */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This routine returns sem descriptor indicating that name of         */
/*    in the semaphore exists.                                            */
/*                                                                        */
/*  INPUT                                                                 */
/*                                                                        */
/*    const char * name        Name of the semaphore.                     */
/*                                                                        */
/*  OUTPUT                                                                */
/*                                                                        */
/*    sem                      If successful                              */
/*    ERROR                    If fails                                   */
/*                                                                        */
/*  CALLS                                                                 */
/*                                                                        */
/*     None                                                               */
/*                                                                        */
/*  CALLED BY                                                             */
/*                                                                        */
/*    POSIX internal Code                                                 */
/*                                                                        */
/**************************************************************************/
sem_t *posix_find_sem(const CHAR *name)
{

sem_t  *sem;
ULONG   index;

    /* Only linked objects are visible by name.  The caller protects the pool.  */
    for (index = 0, sem = posix_sem_pool; index < SEM_NSEMS_MAX; index++, sem++)
    {
        if ((sem->in_use != TX_FALSE) && (sem->unlink_flag == TX_FALSE) &&
            (strcmp(name, sem->sem_name) == 0))
        {
            break;
        }
    }
    return((index < SEM_NSEMS_MAX) ? sem : TX_NULL);
}
