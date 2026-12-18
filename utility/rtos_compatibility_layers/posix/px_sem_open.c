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
/*    sem_open                                            PORTABLE C      */
/*                                                           6.2.0        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    William E. Lamie, Microsoft Corporation                             */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This function creates/initialize a semaphore.                       */
/*                                                                        */
/*  INPUT                                                                 */
/*                                                                        */
/*    name                                  Semaphore name                */
/*    oflags                                Flags                         */
/*    mode                                  Optional parameter            */
/*    value                                 Optional parameter            */
/*                                                                        */
/*  OUTPUT                                                                */
/*                                                                        */
/*    sem                                   Semaphore descriptor          */
/*                                                                        */
/*  CALLS                                                                 */
/*                                                                        */
/*    posix_in_thread_context               Make sure caller is thread    */
/*    posix_find_sem                        Finds the required semaphore  */
/*    posix_get_new_sem                     Get new semaphore block       */
/*    posix_internal_error                  Internal posix error          */
/*    posix_sem_reset                       Releases the pool slot        */
/*    tx_semaphore_create                   ThreadX semaphore create      */
/*    posix_set_sem_name                    Sets name for semaphore       */
/*                                                                        */
/*  CALLED BY                                                             */
/*                                                                        */
/*    Application Code                                                    */
/*                                                                        */
/**************************************************************************/
sem_t *sem_open(const CHAR *name, ULONG oflag, ...)
{

TX_INTERRUPT_SAVE_AREA

const ULONG exclusive_create = (ULONG) O_CREAT | (ULONG) O_EXCL;
sem_t      *semid;
UINT        error = EINVAL;
ULONG       creation_flags;
va_list     arguments;
UINT        value;
UINT        status;

    /* Make sure we're calling this routine from a thread context.  */
    if (!posix_in_thread_context())
    {
        /* return POSIX error.  */
        posix_internal_error(444);

        /* return error.  */
        return (( sem_t * )SEM_FAILED);
    }

    if (strlen(name) > SEM_NAME_MAX)
    {
        posix_errno = ENAMETOOLONG;
        posix_set_pthread_errno(ENAMETOOLONG);
        return(SEM_FAILED);
    }

    creation_flags = oflag & exclusive_create;

    /* Protect the lookup, reference count, and slot publication together.  */
    TX_DISABLE
    semid = posix_find_sem(name);
    if (semid != TX_NULL)
    {
        if ((oflag == 0UL) || (oflag == O_CREAT))
        {
            semid->count++;
            error = 0;
        }
        else if ((oflag == O_EXCL) || (creation_flags == exclusive_create))
        {
            error = EEXIST;
        }
        else
        {
            /* Leave the invalid flags error set.  */
        }
    }
    else if ((oflag == O_CREAT) || (creation_flags == exclusive_create))
    {
        va_start(arguments, oflag);
        (void) va_arg(arguments, mode_t);
        value = va_arg(arguments, UINT);
        va_end(arguments);

        if (value <= SEM_VALUE_MAX)
        {
            semid = posix_get_new_sem();
            if (semid == TX_NULL)
            {
                error = ENOSPC;
            }
            else
            {
                posix_set_sem_name(semid, (CHAR *) name);

                _tx_thread_preempt_disable++;
                status = tx_semaphore_create(&semid->sem, semid->sem_name, value);
                _tx_thread_preempt_disable--;

                if (status == TX_SUCCESS)
                {
                    semid->count = 1;
                    semid->refCnt = value;
                    error = 0;
                }
                else
                {
                    posix_sem_reset(semid);
                }
            }
        }
    }
    else if ((oflag == 0UL) || (oflag == O_EXCL))
    {
        error = ENOENT;
    }
    else
    {
        /* Leave the invalid flags error set.  */
    }
    TX_RESTORE
    _tx_thread_system_preempt_check();

    if (error != 0U)
    {
        posix_errno = error;
        posix_set_pthread_errno(error);
        semid = SEM_FAILED;
    }
    return(semid);
}
