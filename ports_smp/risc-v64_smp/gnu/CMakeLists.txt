# Copyright (c) 2026 Eclipse ThreadX contributors
# RISC-V SMP contributions by
# Eyck-Alexander Jentzsch, MINRES Technologies GmbH
# Portions of this file were generated with AI assistance.
# SPDX-License-Identifier: MIT

set(TX_RISCV_SMP_COMMON ${CMAKE_CURRENT_LIST_DIR}/../../risc-v-common)

target_sources(${PROJECT_NAME} PRIVATE
    src/tx_thread_context_restore.S
    src/tx_thread_context_save.S
    src/tx_thread_interrupt_control.S
    src/tx_thread_schedule.S
    src/tx_thread_smp_current_thread_get.S
    src/tx_thread_smp_initialize_wait.S
    src/tx_thread_stack_build.S
    src/tx_thread_system_return.S
    ${TX_RISCV_SMP_COMMON}/tx_port_offset_check.c
    ${TX_RISCV_SMP_COMMON}/tx_thread_smp_core_get.S
    ${TX_RISCV_SMP_COMMON}/tx_thread_smp_current_state_get.S
    ${TX_RISCV_SMP_COMMON}/tx_thread_smp_low_level_initialize.S
    ${TX_RISCV_SMP_COMMON}/tx_thread_smp_protect.S
    ${TX_RISCV_SMP_COMMON}/tx_thread_smp_time_get.c
    ${TX_RISCV_SMP_COMMON}/tx_thread_smp_unprotect.S
    ${TX_RISCV_SMP_COMMON}/tx_timer_interrupt.c
)
target_include_directories(${PROJECT_NAME} PUBLIC ${CMAKE_CURRENT_LIST_DIR}/inc)
