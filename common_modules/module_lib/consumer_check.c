/***************************************************************************
 * Copyright (c) 2026 Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/

#define TXM_MODULE

#include "tx_api.h"
#include "txm_module.h"

static TX_THREAD *module_thread;
static TX_QUEUE *module_queue;
static TX_SEMAPHORE *module_semaphore;
static TX_BYTE_POOL *module_byte_pool;
static UCHAR pool_memory[4096];

static VOID test_thread_entry(ULONG input)
{
    ULONG msg = 0x12345678;
    (VOID) input;

    tx_queue_send(module_queue, &msg, TX_WAIT_FOREVER);
    tx_semaphore_put(module_semaphore);
    tx_thread_sleep(10);
}

VOID test_module_start(ULONG id)
{
    VOID *stack_ptr;
    (VOID) id;

    txm_module_object_allocate((VOID **) &module_thread, sizeof(TX_THREAD));
    txm_module_object_allocate((VOID **) &module_queue, sizeof(TX_QUEUE));
    txm_module_object_allocate((VOID **) &module_semaphore, sizeof(TX_SEMAPHORE));
    txm_module_object_allocate((VOID **) &module_byte_pool, sizeof(TX_BYTE_POOL));

    tx_byte_pool_create(module_byte_pool, "module byte pool", pool_memory, sizeof(pool_memory));
    tx_byte_allocate(module_byte_pool, &stack_ptr, 1024, TX_NO_WAIT);

    tx_queue_create(module_queue, "module queue", 1, pool_memory, 64);
    tx_semaphore_create(module_semaphore, "module semaphore", 0);

    tx_thread_create(module_thread, "module thread",
                     test_thread_entry, 0,
                     stack_ptr, 1024,
                     1, 1, TX_NO_TIME_SLICE, TX_AUTO_START);
}
