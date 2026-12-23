/*
 * Copyright (c) 2026 Eclipse ThreadX contributors
 * RISC-V SMP contributions by
 * Eyck-Alexander Jentzsch, MINRES Technologies GmbH
 * Portions of this file were generated with AI assistance.
 * SPDX-License-Identifier: MIT
 */

#include <stddef.h>

#include "tx_api.h"

/* Keep hard-coded assembly displacements tied to the actual target C layout. */
typedef char tx_port_assert_ready_token_offset[
    offsetof(TX_THREAD, tx_thread_smp_core_control) == TX_THREAD_SMP_LOCK_READY_BIT_OFFSET ? 1 : -1];
typedef char tx_port_assert_ready_token_atomic_width_and_alignment[
    sizeof(((TX_THREAD *) 0)->tx_thread_smp_core_control) == 4 &&
    TX_THREAD_SMP_LOCK_READY_BIT_OFFSET % 4 == 0 ? 1 : -1];
typedef char tx_port_assert_stack_ptr_offset[
    offsetof(TX_THREAD, tx_thread_stack_ptr) == TX_RISCV_TCB_STACK_PTR ? 1 : -1];
typedef char tx_port_assert_stack_end_offset[
    offsetof(TX_THREAD, tx_thread_stack_end) == TX_RISCV_TCB_STACK_END ? 1 : -1];
typedef char tx_port_assert_run_count_offset[
    offsetof(TX_THREAD, tx_thread_run_count) == TX_RISCV_TCB_RUN_COUNT ? 1 : -1];
typedef char tx_port_assert_time_slice_offset[
    offsetof(TX_THREAD, tx_thread_time_slice) == TX_RISCV_TCB_TIME_SLICE ? 1 : -1];
typedef char tx_port_assert_smp_protection_layout[
    offsetof(TX_THREAD_SMP_PROTECT, tx_thread_smp_protect_in_force) == TX_RISCV_SMP_PROTECT_IN_FORCE &&
    offsetof(TX_THREAD_SMP_PROTECT, tx_thread_smp_protect_core) == TX_RISCV_SMP_PROTECT_CORE &&
    offsetof(TX_THREAD_SMP_PROTECT, tx_thread_smp_protect_count) == TX_RISCV_SMP_PROTECT_COUNT ? 1 : -1];
typedef char tx_port_assert_array_strides[
    sizeof(ULONG) == 4 && sizeof(UINT) == 4 && sizeof(VOID *) == __riscv_xlen / 8 ? 1 : -1];
