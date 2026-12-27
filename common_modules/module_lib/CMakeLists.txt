# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT

if(NOT THREADX_TOOLCHAIN STREQUAL "gnu" OR
   NOT (CMAKE_C_COMPILER_ID STREQUAL "GNU" OR
        (CMAKE_C_COMPILER_ID STREQUAL "Clang" AND
         THREADX_ARCH MATCHES "^cortex_a35(_smp)?$" AND
         CMAKE_C_COMPILER_TARGET STREQUAL "aarch64-none-elf")))
    message(FATAL_ERROR
        "ThreadX module library requires Arm GNU GCC or Clang for AArch64 Cortex-A35 "
        "(architecture '${THREADX_ARCH}', "
        "toolchain '${THREADX_TOOLCHAIN}', compiler '${CMAKE_C_COMPILER_ID}').")
endif()

add_library(threadx_module_lib STATIC
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_block_allocate.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_block_pool_create.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_block_pool_delete.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_block_pool_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_block_pool_performance_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_block_pool_performance_system_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_block_pool_prioritize.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_block_release.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_byte_allocate.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_byte_pool_create.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_byte_pool_delete.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_byte_pool_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_byte_pool_performance_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_byte_pool_performance_system_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_byte_pool_prioritize.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_byte_release.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_event_flags_create.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_event_flags_delete.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_event_flags_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_event_flags_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_event_flags_performance_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_event_flags_performance_system_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_event_flags_set.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_event_flags_set_notify.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_module_application_request.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_module_callback_request_thread_entry.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_module_object_allocate.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_module_object_deallocate.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_module_object_pointer_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_module_object_pointer_get_extended.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_module_thread_system_suspend.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_mutex_create.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_mutex_delete.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_mutex_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_mutex_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_mutex_performance_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_mutex_performance_system_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_mutex_prioritize.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_mutex_put.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_create.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_delete.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_flush.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_front_send.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_peek.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_performance_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_performance_system_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_prioritize.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_receive.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_send.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_queue_send_notify.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_ceiling_put.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_create.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_delete.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_performance_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_performance_system_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_prioritize.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_put.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_semaphore_put_notify.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_create.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_delete.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_entry_exit_notify.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_identify.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_interrupt_control.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_performance_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_performance_system_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_preemption_change.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_priority_change.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_relinquish.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_reset.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_resume.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_sleep.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_stack_error_notify.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_suspend.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_terminate.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_time_slice_change.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_thread_wait_abort.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_timer_activate.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_timer_change.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_timer_create.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_timer_deactivate.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_timer_delete.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_timer_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_timer_performance_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_timer_performance_system_info_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_time_get.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_time_set.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_trace_buffer_full_notify.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_trace_disable.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_trace_enable.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_trace_event_filter.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_trace_event_unfilter.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_trace_interrupt_control.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_trace_isr_enter_insert.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_trace_isr_exit_insert.c
    ${CMAKE_CURRENT_LIST_DIR}/src/txm_trace_user_event_insert.c
)

add_library("azrtos::threadx_module_lib" ALIAS threadx_module_lib)

# Port-specific module library sources (.c, .S, .s)
file(GLOB TX_PORT_MODULE_LIB_SOURCES
    "${TX_PORT_PATH}/module_lib/src/*.c"
    "${TX_PORT_PATH}/module_lib/src/*.S"
    "${TX_PORT_PATH}/module_lib/src/*.s"
)
target_sources(threadx_module_lib PRIVATE ${TX_PORT_MODULE_LIB_SOURCES})

target_include_directories(threadx_module_lib
    SYSTEM
    PUBLIC
    ${TX_PORT_PATH}/inc
    ${CMAKE_CURRENT_LIST_DIR}/../../${TX_COMMON_DIR}/inc
    ${CMAKE_CURRENT_LIST_DIR}/../inc
    ${CUSTOM_INC_DIR}
)

if(IS_DIRECTORY "${CMAKE_CURRENT_LIST_DIR}/inc")
    target_include_directories(threadx_module_lib SYSTEM PUBLIC ${CMAKE_CURRENT_LIST_DIR}/inc)
endif()

target_compile_definitions(threadx_module_lib PUBLIC "TX_INCLUDE_USER_DEFINE_FILE")
if(THREADX_SMP)
    target_compile_definitions(threadx_module_lib PUBLIC "TX_MPCORE")
endif()

if(CMAKE_SIZEOF_VOID_P EQUAL 4)
    # The thread shell calls _gcc_setup before the r9-based GOT is usable.
    target_compile_options(threadx_module_lib
        PRIVATE -fpic
        INTERFACE -fpie
        PUBLIC -fno-plt -mno-pic-data-is-text-relative -msingle-pic-base -mno-long-calls)
else()
    target_compile_options(threadx_module_lib PUBLIC -fpic)
endif()

# Define consumer check demonstrating compilation against the module library API
add_library(threadx-module-lib-consumer-check OBJECT EXCLUDE_FROM_ALL
    ${CMAKE_CURRENT_LIST_DIR}/consumer_check.c
)
target_link_libraries(threadx-module-lib-consumer-check PRIVATE azrtos::threadx_module_lib)
