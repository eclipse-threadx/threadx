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

/* gcov runtime of the coverage build of the regression test
   (TX_TRICORE_COVERAGE).

   Code compiled with --coverage counts its arcs in RAM. Each instrumented
   translation unit has a constructor that calls __gcov_init() with its
   gcov_info record and a destructor that calls __gcov_exit(). Each gcov_info
   names __gcov_merge_add as the merge function of its arc counters. The
   libgcov.a of the AURIX GCC provides empty __gcov_init and __gcov_merge_add
   and no __gcov_exit, so an instrumented image does not link against it.

   This file supplies the three functions. __gcov_init records each gcov_info
   in tx_gcov_info; nothing is serialised on the target. After the run, the
   debugger halts the core in external_exit() and saves the RAM that holds the
   records and the counters. A host tool writes the .gcda files from that
   image and the ELF file. README.md describes the procedure.  */

#include <stddef.h>

/* Capacity of the record table: one entry per instrumented translation unit.
   The host tool rejects an image with a non-zero tx_gcov_dropped.  */
#ifndef TX_GCOV_MAX_UNITS
#define TX_GCOV_MAX_UNITS 512u
#endif

/* Read by the debugger after the run.  */
const void *volatile   tx_gcov_info[TX_GCOV_MAX_UNITS];
volatile unsigned long tx_gcov_count   = 0uL;
volatile unsigned long tx_gcov_dropped = 0uL;

/* The names and signatures are fixed by the instrumentation of the compiler.
   The gcov_info record is opaque to this file.  */
void __gcov_init(const void *info);
void __gcov_exit(void);
void __gcov_merge_add(void *counters, unsigned int n_counters);


void __gcov_init(const void *info)
{
    if (info == NULL)
    {
        return;
    }
    if (tx_gcov_count < TX_GCOV_MAX_UNITS)
    {
        tx_gcov_info[tx_gcov_count] = info;
        tx_gcov_count++;
    }
    else
    {
        tx_gcov_dropped++;
    }
}


/* The debugger reads the counters in external_exit(). Nothing is written
   here.  */
void __gcov_exit(void)
{
}


/* Only a gcov dump calls the merge function. No dump runs on the target.  */
void __gcov_merge_add(void *counters, unsigned int n_counters)
{
    (void) counters;
    (void) n_counters;
}
