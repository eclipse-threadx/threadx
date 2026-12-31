# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.
#
# ThreadX SMP port sources for the AArch64 cores, GNU tools.
# Copied into every AArch64 gnu SMP port by update.sh, so edit it here.

target_sources(${PROJECT_NAME}
    PRIVATE
    # {{BEGIN_TARGET_SOURCES}}
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_initialize_low_level.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_context_restore.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_context_save.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_fp_disable.c
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_fp_enable.c
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_interrupt_control.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_interrupt_disable.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_interrupt_restore.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_schedule.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_smp_core_get.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_smp_core_preempt.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_smp_current_state_get.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_smp_current_thread_get.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_smp_initialize_wait.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_smp_low_level_initialize.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_smp_protect.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_smp_time_get.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_smp_unprotect.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_stack_build.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_system_return.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_timer_interrupt.S
    # {{END_TARGET_SOURCES}}
)

target_include_directories(${PROJECT_NAME}
    SYSTEM
    PUBLIC
    ${CMAKE_CURRENT_LIST_DIR}/inc
)

option(TX_ARMV8A_BUILD_QEMU_EXAMPLE "Build the Armv8-A QEMU virt example" OFF)
if(TX_ARMV8A_BUILD_QEMU_EXAMPLE)
    # The example runs every core at EL1 and uses the QEMU Aff0 topology.
    target_compile_definitions(${PROJECT_NAME} PRIVATE EL1)
    target_compile_options(${PROJECT_NAME} PRIVATE
        $<$<COMPILE_LANGUAGE:C>:-mgeneral-regs-only>)
    add_subdirectory(example_build)
endif()
