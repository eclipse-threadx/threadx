# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.
#
# ThreadX port sources for the ARMv7-A cores, GNU tools.
# Copied into every ARMv7-A gnu port by update.sh, so edit it here.

target_sources(${PROJECT_NAME}
    PRIVATE
    # {{BEGIN_TARGET_SOURCES}}
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_context_restore.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_context_save.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_fiq_context_restore.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_fiq_context_save.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_fiq_nesting_end.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_fiq_nesting_start.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_interrupt_control.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_interrupt_disable.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_interrupt_restore.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_irq_nesting_end.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_irq_nesting_start.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_schedule.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_stack_build.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_system_return.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_thread_vectored_context_save.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_timer_interrupt.S
    ${CMAKE_CURRENT_LIST_DIR}/src/tx_port_offset_check.c
    # {{END_TARGET_SOURCES}}
)

target_include_directories(${PROJECT_NAME}
    SYSTEM
    PUBLIC
    ${CMAKE_CURRENT_LIST_DIR}/inc
)

option(TX_ARMV7A_BUILD_QEMU_EXAMPLE "Build the Armv7-A QEMU example" OFF)
if(TX_ARMV7A_BUILD_QEMU_EXAMPLE)
    add_subdirectory(example_build)
endif()
