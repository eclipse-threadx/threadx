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
#include "pthread.h"  /* Posix API */
#include "px_int.h"    /* Posix helper functions */


/**************************************************************************/
/*                                                                        */
/*  FUNCTION                                               RELEASE        */
/*                                                                        */
/*    posix_memory_release                                PORTABLE C      */
/*                                                           6.1.7        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    William E. Lamie, Microsoft Corporation                             */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This function attempts to return the specified memory region back   */
/*    into the POSIX heap.                                                */
/*                                                                        */
/*  INPUT                                                                 */
/*                                                                        */
/*    memory_ptr                            POSIX heap allocation         */
/*                                                                        */
/*  OUTPUT                                                                */
/*                                                                        */
/*    None                                                                */
/*                                                                        */
/*  CALLS                                                                 */
/*                                                                        */
/*    tx_byte_release                       Release the memory            */
/*                                                                        */
/*  CALLED BY                                                             */
/*                                                                        */
/*    POSIX internal code                                                 */
/*                                                                        */
/**************************************************************************/
VOID posix_memory_release(VOID * memory_ptr)
{

const ALIGN_TYPE pool_start = (ALIGN_TYPE) posix_heap_byte_pool.tx_byte_pool_start;
const ALIGN_TYPE address = (ALIGN_TYPE) memory_ptr;
const ALIGN_TYPE header_size = (ALIGN_TYPE) (sizeof(UCHAR *) + sizeof(ALIGN_TYPE));
ALIGN_TYPE offset;

    if (address >= pool_start)
    {
        offset = address - pool_start;

        /* The allocator reads a block header immediately before the payload.  */
        if ((offset >= header_size) &&
            (offset < (ALIGN_TYPE) posix_heap_byte_pool.tx_byte_pool_size))
        {
            (void) tx_byte_release(memory_ptr);
        }
    }

    /* Return to caller.  */
    return;
}
