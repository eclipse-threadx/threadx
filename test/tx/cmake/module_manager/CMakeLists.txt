cmake_minimum_required(VERSION 3.13 FATAL_ERROR)
cmake_policy(SET CMP0057 NEW)

project(module_manager_test LANGUAGES C)
enable_testing()

set(REPO_ROOT ${CMAKE_CURRENT_LIST_DIR}/../../../..)
set(SOURCE_DIR ${REPO_ROOT}/test/tx/module_manager)

# The Module Manager is not part of the ThreadX library this test tree builds, and
# its control blocks come from a module port rather than a base port. These tests
# therefore compile the manager sources they exercise directly against one module
# port's headers, and stand stubs behind the kernel services those sources call, so
# that they run on the host like every other test here. It is the same technique the
# thread_transition directory uses, for the same reason: the code under test cannot
# be reached through the library the suite links.
#
# Every module port is an embedded architecture, so the interrupt primitives those
# sources use are inline assembly the host assembler cannot take. The port shim
# header is force-included ahead of every translation unit here and replaces the
# three of them with host equivalents that count.

set(module_manager_dir ${REPO_ROOT}/common_modules/module_manager)
set(cortex_a7_module_dir ${REPO_ROOT}/ports_module/cortex_a7/gnu)
set(cortex_m4_module_dir ${REPO_ROOT}/ports_module/cortex_m4/gnu)

add_executable(
  threadx_module_manager_thread_kernel_stack_test
  ${SOURCE_DIR}/threadx_module_manager_thread_kernel_stack_test.c
  ${module_manager_dir}/src/txm_module_manager_util.c
  ${module_manager_dir}/src/txm_module_manager_object_allocate.c
  ${module_manager_dir}/src/txm_module_manager_object_deallocate.c)

target_include_directories(
  threadx_module_manager_thread_kernel_stack_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_a7_module_dir}/inc)

# The dispatch layer is one header of static functions, one per kernel service. A
# test reaches the dispatcher it exercises by including that header, which defines
# every other dispatcher too, and an unoptimised build emits them all -- so their
# references to services this harness stands behind nothing for would reach the
# linker.
#
# The header guards each dispatcher with its own TXM_<SERVICE>_CALL_NOT_USED macro,
# which is the supported way to trim the dispatch table. Defining every guard except
# the ones a test needs leaves that test's translation unit holding only the
# dispatcher under test. The list is read out of the header rather than written down
# here, so a service added later is excluded without anyone having to remember.
file(STRINGS ${module_manager_dir}/inc/txm_module_manager_dispatch.h
     dispatch_guard_lines REGEX "^#ifndef TXM_[A-Z0-9_]+_CALL_NOT_USED")

set(dispatch_guards "")
foreach(guard_line ${dispatch_guard_lines})
  string(REGEX MATCH "TXM_[A-Z0-9_]+_CALL_NOT_USED" guard "${guard_line}")
  list(APPEND dispatch_guards ${guard})
endforeach()
list(REMOVE_DUPLICATES dispatch_guards)

# The dispatchers this test calls, which therefore must stay in.
set(kernel_stack_dispatchers TXM_THREAD_DELETE_CALL_NOT_USED)

set(kernel_stack_guards ${dispatch_guards})
list(REMOVE_ITEM kernel_stack_guards ${kernel_stack_dispatchers})

target_compile_definitions(threadx_module_manager_thread_kernel_stack_test
                           PRIVATE ${kernel_stack_guards})

# The port shim is force-included ahead of every translation unit, the test included,
# because the manager sources and the dispatch header both reach for the port's
# interrupt primitives.
target_compile_options(
  threadx_module_manager_thread_kernel_stack_test
  PRIVATE -Wall
          -Wextra
          -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_thread_kernel_stack_test
         threadx_module_manager_thread_kernel_stack_test)

# This test drives the manager services directly rather than through a dispatcher,
# so it needs none of the dispatch table and no guard list.
add_executable(
  threadx_module_manager_object_authentication_test
  ${SOURCE_DIR}/threadx_module_manager_object_authentication_test.c
  ${module_manager_dir}/src/txm_module_manager_util.c
  ${module_manager_dir}/src/txm_module_manager_object_allocate.c
  ${module_manager_dir}/src/txm_module_manager_object_deallocate.c
  ${module_manager_dir}/src/txm_module_manager_thread_reset.c)

target_include_directories(
  threadx_module_manager_object_authentication_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_a7_module_dir}/inc)

target_compile_options(
  threadx_module_manager_object_authentication_test
  PRIVATE -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_object_authentication_test
         threadx_module_manager_object_authentication_test)

# This test drives the manager services directly rather than through a dispatcher,
# so it needs none of the dispatch table and no guard list.
add_executable(
  threadx_module_manager_delete_ownership_test
  ${SOURCE_DIR}/threadx_module_manager_delete_ownership_test.c
  ${module_manager_dir}/src/txm_module_manager_util.c
  ${module_manager_dir}/src/txm_module_manager_object_allocate.c
  ${module_manager_dir}/src/txm_module_manager_object_deallocate.c)

target_include_directories(
  threadx_module_manager_delete_ownership_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_a7_module_dir}/inc)

target_compile_options(
  threadx_module_manager_delete_ownership_test
  PRIVATE -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_delete_ownership_test
         threadx_module_manager_delete_ownership_test)

# This test drives the allocation and deallocation services directly rather than
# through a dispatcher, so it needs none of the dispatch table and no guard list.
add_executable(
  threadx_module_manager_live_object_deallocation_test
  ${SOURCE_DIR}/threadx_module_manager_live_object_deallocation_test.c
  ${module_manager_dir}/src/txm_module_manager_util.c
  ${module_manager_dir}/src/txm_module_manager_object_allocate.c
  ${module_manager_dir}/src/txm_module_manager_object_deallocate.c)

target_include_directories(
  threadx_module_manager_live_object_deallocation_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_a7_module_dir}/inc)

target_compile_options(
  threadx_module_manager_live_object_deallocation_test
  PRIVATE -Wall
          -Wextra
          -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_live_object_deallocation_test
         threadx_module_manager_live_object_deallocation_test)
add_executable(
  threadx_module_manager_object_allocate_overflow_test
  ${SOURCE_DIR}/threadx_module_manager_object_allocate_overflow_test.c
  ${module_manager_dir}/src/txm_module_manager_util.c
  ${module_manager_dir}/src/txm_module_manager_object_allocate.c
  ${module_manager_dir}/src/txm_module_manager_object_deallocate.c)

target_include_directories(
  threadx_module_manager_object_allocate_overflow_test
  PRIVATE ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_a7_module_dir}/inc)

target_compile_options(
  threadx_module_manager_object_allocate_overflow_test
  PRIVATE -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_object_allocate_overflow_test
         threadx_module_manager_object_allocate_overflow_test)

add_executable(
  threadx_module_manager_block_pool_parameters_test
  ${SOURCE_DIR}/threadx_module_manager_block_pool_parameters_test.c
  ${module_manager_dir}/src/txm_module_manager_util.c)

target_include_directories(
  threadx_module_manager_block_pool_parameters_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_m4_module_dir}/inc)

target_compile_options(
  threadx_module_manager_block_pool_parameters_test
  PRIVATE -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_block_pool_parameters_test
         threadx_module_manager_block_pool_parameters_test)

add_executable(
  threadx_module_manager_object_name_range_test
  ${SOURCE_DIR}/threadx_module_manager_object_name_range_test.c
  ${module_manager_dir}/src/txm_module_manager_object_pointer_get.c
  ${module_manager_dir}/src/txm_module_manager_object_pointer_get_extended.c
  ${module_manager_dir}/src/txm_module_manager_util.c)

target_include_directories(
  threadx_module_manager_object_name_range_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_m4_module_dir}/inc)

target_compile_options(
  threadx_module_manager_object_name_range_test
  PRIVATE -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_object_name_range_test
         threadx_module_manager_object_name_range_test)

add_executable(
  threadx_module_manager_queue_message_range_test
  ${SOURCE_DIR}/threadx_module_manager_queue_message_range_test.c
  ${module_manager_dir}/src/txm_module_manager_util.c)

target_include_directories(
  threadx_module_manager_queue_message_range_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_m4_module_dir}/inc)

target_compile_options(
  threadx_module_manager_queue_message_range_test
  PRIVATE -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_queue_message_range_test
         threadx_module_manager_queue_message_range_test)

add_executable(
  threadx_module_manager_cortex_a7_range_check_test
  ${SOURCE_DIR}/threadx_module_manager_cortex_a7_range_check_test.c
  ${cortex_a7_module_dir}/module_manager/src/txm_module_manager_inside_data_check.c)

target_include_directories(
  threadx_module_manager_cortex_a7_range_check_test
  PRIVATE ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/ports/cortex_a7/gnu/inc
          ${REPO_ROOT}/common_modules/inc
          ${REPO_ROOT}/common_modules/module_manager/inc
          ${cortex_a7_module_dir}/inc)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_cortex_a7_range_check_test
         threadx_module_manager_cortex_a7_range_check_test)

# This test calls one dispatcher, so every other guard in the dispatch table is
# defined and the translation unit holds only the service under test.
add_executable(
  threadx_module_manager_trace_buffer_full_notify_test
  ${SOURCE_DIR}/threadx_module_manager_trace_buffer_full_notify_test.c)

target_include_directories(
  threadx_module_manager_trace_buffer_full_notify_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_m4_module_dir}/inc)

set(trace_buffer_full_notify_guards ${dispatch_guards})
list(REMOVE_ITEM trace_buffer_full_notify_guards TXM_TRACE_BUFFER_FULL_NOTIFY_CALL_NOT_USED)

target_compile_definitions(threadx_module_manager_trace_buffer_full_notify_test
                           PRIVATE ${trace_buffer_full_notify_guards})

target_compile_options(
  threadx_module_manager_trace_buffer_full_notify_test
  PRIVATE -Wall
          -Wextra
          -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_trace_buffer_full_notify_test
         threadx_module_manager_trace_buffer_full_notify_test)

# This test calls the queue dispatchers that act on an existing queue, so every
# other guard in the dispatch table is defined.
add_executable(
  threadx_module_manager_callback_request_queue_test
  ${SOURCE_DIR}/threadx_module_manager_callback_request_queue_test.c
  ${module_manager_dir}/src/txm_module_manager_util.c)

target_include_directories(
  threadx_module_manager_callback_request_queue_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_m4_module_dir}/inc)

set(callback_request_queue_guards ${dispatch_guards})
list(REMOVE_ITEM callback_request_queue_guards
     TXM_QUEUE_SEND_CALL_NOT_USED
     TXM_QUEUE_FRONT_SEND_CALL_NOT_USED
     TXM_QUEUE_RECEIVE_CALL_NOT_USED
     TXM_QUEUE_PEEK_CALL_NOT_USED
     TXM_QUEUE_FLUSH_CALL_NOT_USED
     TXM_QUEUE_PRIORITIZE_CALL_NOT_USED
     TXM_QUEUE_SEND_NOTIFY_CALL_NOT_USED)

target_compile_definitions(threadx_module_manager_callback_request_queue_test
                           PRIVATE ${callback_request_queue_guards})

target_compile_options(
  threadx_module_manager_callback_request_queue_test
  PRIVATE -Wall
          -Wextra
          -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_callback_request_queue_test
         threadx_module_manager_callback_request_queue_test)

# This test drives the eight thread-control dispatchers, so every other guard in the
# dispatch table is defined.
add_executable(
  threadx_module_manager_thread_control_ownership_test
  ${SOURCE_DIR}/threadx_module_manager_thread_control_ownership_test.c
  ${module_manager_dir}/src/txm_module_manager_util.c)

target_include_directories(
  threadx_module_manager_thread_control_ownership_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_a7_module_dir}/inc)

set(thread_control_dispatchers
    TXM_THREAD_SUSPEND_CALL_NOT_USED
    TXM_THREAD_RESUME_CALL_NOT_USED
    TXM_THREAD_TERMINATE_CALL_NOT_USED
    TXM_THREAD_RESET_CALL_NOT_USED
    TXM_THREAD_PRIORITY_CHANGE_CALL_NOT_USED
    TXM_THREAD_PREEMPTION_CHANGE_CALL_NOT_USED
    TXM_THREAD_TIME_SLICE_CHANGE_CALL_NOT_USED
    TXM_THREAD_WAIT_ABORT_CALL_NOT_USED)

set(thread_control_guards ${dispatch_guards})
list(REMOVE_ITEM thread_control_guards ${thread_control_dispatchers})

target_compile_definitions(threadx_module_manager_thread_control_ownership_test
                           PRIVATE ${thread_control_guards})

target_compile_options(
  threadx_module_manager_thread_control_ownership_test
  PRIVATE -Wall
          -Wextra
          -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_thread_control_ownership_test
         threadx_module_manager_thread_control_ownership_test)

# This test drives the loaders directly. It compiles the file loader against a
# stand-in FileX interface, and force-includes a shim that replaces the port's
# system-state read, which is an Arm instruction, with the kernel's system state.
add_executable(
  threadx_module_manager_load_bounds_test
  ${SOURCE_DIR}/threadx_module_manager_load_bounds_test.c
  ${module_manager_dir}/src/txm_module_manager_internal_load.c
  ${module_manager_dir}/src/txm_module_manager_in_place_load.c
  ${module_manager_dir}/src/txm_module_manager_memory_load.c
  ${module_manager_dir}/src/txm_module_manager_file_load.c
  ${module_manager_dir}/src/txm_module_manager_absolute_load.c
  ${module_manager_dir}/src/txm_module_manager_absolute_load_extended.c
  ${module_manager_dir}/src/txm_module_manager_util.c)

target_include_directories(
  threadx_module_manager_load_bounds_test
  PRIVATE ${SOURCE_DIR}/load_bounds_filex
          ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_m4_module_dir}/inc)

target_compile_definitions(threadx_module_manager_load_bounds_test
                           PRIVATE FX_FILEX_PRESENT)

target_compile_options(
  threadx_module_manager_load_bounds_test
  PRIVATE -Wall
          -Wextra
          "SHELL:-include ${SOURCE_DIR}/threadx_module_manager_load_bounds_state.h"
          "SHELL:-include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h")

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_load_bounds_test
         threadx_module_manager_load_bounds_test)

add_executable(
  threadx_module_manager_thread_stack_checking_test
  ${SOURCE_DIR}/threadx_module_manager_thread_stack_checking_test.c
  ${module_manager_dir}/src/txm_module_manager_thread_create.c
  ${module_manager_dir}/src/txm_module_manager_object_allocate.c
  ${module_manager_dir}/src/txm_module_manager_object_deallocate.c
  ${module_manager_dir}/src/txm_module_manager_util.c
  ${REPO_ROOT}/common/src/tx_thread_stack_analyze.c
  ${REPO_ROOT}/common/src/tx_trace_initialize.c
  ${REPO_ROOT}/common/src/tx_trace_object_register.c)

target_include_directories(
  threadx_module_manager_thread_stack_checking_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_a7_module_dir}/inc)

target_compile_definitions(
  threadx_module_manager_thread_stack_checking_test
  PRIVATE TXM_MODULE_MANAGER
          TX_ENABLE_STACK_CHECKING)

target_compile_options(
  threadx_module_manager_thread_stack_checking_test
  PRIVATE -Wall
          -Wextra
          -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_thread_stack_checking_test
         threadx_module_manager_thread_stack_checking_test)

# This test runs thread create and thread reset against the Cortex-A7 module port,
# once as shipped and once with the port's MMU support compiled out, which a second
# force-included header models. Neither calls a dispatcher.
foreach(reset_stack_variant "" "_no_mmu")
  set(reset_stack_test threadx_module_manager_thread_reset_stack${reset_stack_variant}_test)

  add_executable(
    ${reset_stack_test}
    ${SOURCE_DIR}/threadx_module_manager_thread_reset_stack_test.c
    ${module_manager_dir}/src/txm_module_manager_thread_create.c
    ${module_manager_dir}/src/txm_module_manager_thread_reset.c)

  target_include_directories(
    ${reset_stack_test}
    PRIVATE ${SOURCE_DIR}
            ${REPO_ROOT}/common/inc
            ${REPO_ROOT}/common_modules/inc
            ${module_manager_dir}/inc
            ${cortex_a7_module_dir}/inc)

  if(reset_stack_variant STREQUAL "_no_mmu")
    set(reset_stack_port_header threadx_module_manager_cortex_a7_no_mmu_port.h)
  else()
    set(reset_stack_port_header threadx_module_manager_host_test_port.h)
  endif()

  target_compile_options(
    ${reset_stack_test}
    PRIVATE -Wall
            -Wextra
            -include ${SOURCE_DIR}/${reset_stack_port_header})

  add_test(${CMAKE_BUILD_TYPE}::${reset_stack_test} ${reset_stack_test})
endforeach()

# This test checks the module options the Cortex-A35 module ports accept, so it is
# compiled once against each of their four headers rather than against a stand-in
# port. The SMP ports take the SMP kernel's headers. These ports are AArch64, whose
# ALIGN_TYPE is as wide as a pointer only at 64 bits, so these targets build at
# native 64-bit width rather than the suite's -m32. The port's alignment macro
# assigns the code and data alignments in place, including into the loaders' and
# utility's discarded copies, which -Wall reports as set but not used.
foreach(a35_port cortex_a35/gnu cortex_a35/ac6 cortex_a35_smp/gnu cortex_a35_smp/ac6)
  string(REPLACE "/" "_" a35_name ${a35_port})
  set(a35_target threadx_module_manager_${a35_name}_properties_test)

  if(a35_port MATCHES "_smp/")
    set(a35_common_inc ${REPO_ROOT}/common_smp/inc)
  else()
    set(a35_common_inc ${REPO_ROOT}/common/inc)
  endif()

  add_executable(
    ${a35_target}
    ${SOURCE_DIR}/threadx_module_manager_cortex_a35_properties_test.c
    ${module_manager_dir}/src/txm_module_manager_initialize.c
    ${module_manager_dir}/src/txm_module_manager_internal_load.c
    ${module_manager_dir}/src/txm_module_manager_in_place_load.c
    ${module_manager_dir}/src/txm_module_manager_absolute_load_extended.c
    ${module_manager_dir}/src/txm_module_manager_util.c)

  target_include_directories(
    ${a35_target}
    PRIVATE ${SOURCE_DIR}
            ${a35_common_inc}
            ${REPO_ROOT}/common_modules/inc
            ${module_manager_dir}/inc
            ${REPO_ROOT}/ports_module/${a35_port}/inc)

  target_compile_options(
    ${a35_target}
    PRIVATE -m64
            -Wall
            -Wextra
            -Wno-unused-but-set-variable
            -include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h)

  target_link_options(${a35_target} PRIVATE -m64)

  add_test(${CMAKE_BUILD_TYPE}::${a35_target} ${a35_target})
endforeach()

# Exercise Secure stack guard paths with simulated registers and CMSE results.
if(CMAKE_SYSTEM_NAME STREQUAL "Linux" AND CMAKE_C_COMPILER_ID STREQUAL "GNU")
  function(add_secure_stack_guard_test target port)
    set(module_port_dir ${REPO_ROOT}/ports_module/${port}/gnu)
    set(secure_stack_source ${module_port_dir}/module_manager/src/tx_thread_secure_stack.c)
    add_executable(${target}
                   ${SOURCE_DIR}/threadx_module_manager_secure_stack_guard_test.c
                   ${secure_stack_source})
    target_include_directories(${target}
                               PRIVATE ${SOURCE_DIR}/secure_stack
                                       ${REPO_ROOT}/common/inc
                                       ${module_port_dir}/inc)
    target_compile_definitions(${target} PRIVATE TX_DISABLE_INLINE __ARM_FEATURE_CMSE=3)
    target_compile_options(${target} PRIVATE -Wall -Wextra -Wno-attributes -UNDEBUG)
    target_link_options(${target} PRIVATE -Wl,--wrap=malloc)
    if(TX_COVERAGE OR CMAKE_BUILD_TYPE MATCHES ".*_coverage")
      set_source_files_properties(${secure_stack_source} PROPERTIES
                                  COMPILE_OPTIONS "-fprofile-arcs;-ftest-coverage")
      target_link_options(${target} PRIVATE -fprofile-arcs -ftest-coverage)
    endif()
    add_test(${CMAKE_BUILD_TYPE}::${target} ${target})
  endfunction()

  add_secure_stack_guard_test(threadx_module_manager_secure_stack_guard_test cortex_m55)
  add_secure_stack_guard_test(threadx_module_manager_cortex_m85_secure_stack_guard_test cortex_m85)
endif()

if(NOT ("TX_DISABLE_NOTIFY_CALLBACKS" IN_LIST ${CMAKE_BUILD_TYPE}))
  add_executable(
    threadx_module_manager_callback_trampolines_test
    ${SOURCE_DIR}/threadx_module_manager_callback_trampolines_test.c
    ${module_manager_dir}/src/txm_module_manager_callback_request.c
    ${module_manager_dir}/src/txm_module_manager_event_flags_notify_trampoline.c
    ${module_manager_dir}/src/txm_module_manager_kernel_dispatch.c
    ${module_manager_dir}/src/txm_module_manager_queue_notify_trampoline.c
    ${module_manager_dir}/src/txm_module_manager_semaphore_notify_trampoline.c
    ${module_manager_dir}/src/txm_module_manager_thread_notify_trampoline.c
    ${module_manager_dir}/src/txm_module_manager_timer_notify_trampoline.c
    ${module_manager_dir}/src/txm_module_manager_util.c)

  target_include_directories(
    threadx_module_manager_callback_trampolines_test
    PRIVATE ${SOURCE_DIR}
            ${REPO_ROOT}/common/inc
            ${REPO_ROOT}/common_modules/inc
            ${module_manager_dir}/inc
            ${cortex_m4_module_dir}/inc)

  set(trampoline_dispatchers
      TXM_EVENT_FLAGS_SET_NOTIFY_CALL_NOT_USED
      TXM_QUEUE_SEND_NOTIFY_CALL_NOT_USED
      TXM_SEMAPHORE_PUT_NOTIFY_CALL_NOT_USED
      TXM_THREAD_ENTRY_EXIT_NOTIFY_CALL_NOT_USED)

  set(trampoline_guards ${dispatch_guards})
  list(REMOVE_ITEM trampoline_guards ${trampoline_dispatchers})

  target_compile_definitions(threadx_module_manager_callback_trampolines_test
                             PRIVATE ${trampoline_guards})

  target_compile_options(
    threadx_module_manager_callback_trampolines_test
    PRIVATE -Wall
            -Wextra
            "SHELL:-include ${SOURCE_DIR}/threadx_module_manager_load_bounds_state.h"
            "SHELL:-include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h")

  add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_callback_trampolines_test
           threadx_module_manager_callback_trampolines_test)
endif()

add_executable(
  threadx_module_manager_lifecycle_test
  ${SOURCE_DIR}/threadx_module_manager_lifecycle_test.c
  ${module_manager_dir}/src/txm_module_manager_initialize.c
  ${module_manager_dir}/src/txm_module_manager_internal_load.c
  ${module_manager_dir}/src/txm_module_manager_maximum_module_priority_set.c
  ${module_manager_dir}/src/txm_module_manager_object_allocate.c
  ${module_manager_dir}/src/txm_module_manager_object_deallocate.c
  ${module_manager_dir}/src/txm_module_manager_object_pool_create.c
  ${module_manager_dir}/src/txm_module_manager_properties_get.c
  ${module_manager_dir}/src/txm_module_manager_start.c
  ${module_manager_dir}/src/txm_module_manager_stop.c
  ${module_manager_dir}/src/txm_module_manager_thread_create.c
  ${module_manager_dir}/src/txm_module_manager_thread_reset.c
  ${module_manager_dir}/src/txm_module_manager_unload.c
  ${module_manager_dir}/src/txm_module_manager_util.c)

target_include_directories(
  threadx_module_manager_lifecycle_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_m4_module_dir}/inc)

target_compile_options(
  threadx_module_manager_lifecycle_test
  PRIVATE -Wall
          -Wextra
          "SHELL:-include ${SOURCE_DIR}/threadx_module_manager_load_bounds_state.h"
          "SHELL:-include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h")

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_lifecycle_test
         threadx_module_manager_lifecycle_test)

add_executable(
  threadx_module_manager_dispatch_security_test
  ${SOURCE_DIR}/threadx_module_manager_dispatch_security_test.c
  ${module_manager_dir}/src/txm_module_manager_kernel_dispatch.c
  ${module_manager_dir}/src/txm_module_manager_object_allocate.c
  ${module_manager_dir}/src/txm_module_manager_object_deallocate.c
  ${module_manager_dir}/src/txm_module_manager_object_pointer_get.c
  ${module_manager_dir}/src/txm_module_manager_object_pointer_get_extended.c
  ${module_manager_dir}/src/txm_module_manager_timer_notify_trampoline.c
  ${module_manager_dir}/src/txm_module_manager_util.c)

target_include_directories(
  threadx_module_manager_dispatch_security_test
  PRIVATE ${SOURCE_DIR}
          ${REPO_ROOT}/common/inc
          ${REPO_ROOT}/common_modules/inc
          ${module_manager_dir}/inc
          ${cortex_m4_module_dir}/inc)

set(sec_dispatchers
    TXM_BYTE_POOL_CREATE_CALL_NOT_USED
    TXM_BYTE_POOL_DELETE_CALL_NOT_USED
    TXM_BYTE_RELEASE_CALL_NOT_USED
    TXM_EVENT_FLAGS_CREATE_CALL_NOT_USED
    TXM_EVENT_FLAGS_DELETE_CALL_NOT_USED
    TXM_EVENT_FLAGS_GET_CALL_NOT_USED
    TXM_EVENT_FLAGS_SET_CALL_NOT_USED
    TXM_MODULE_OBJECT_ALLOCATE_CALL_NOT_USED
    TXM_MODULE_OBJECT_POINTER_GET_CALL_NOT_USED
    TXM_MODULE_OBJECT_POINTER_GET_EXTENDED_CALL_NOT_USED
    TXM_MUTEX_CREATE_CALL_NOT_USED
    TXM_MUTEX_DELETE_CALL_NOT_USED
    TXM_MUTEX_GET_CALL_NOT_USED
    TXM_MUTEX_PRIORITIZE_CALL_NOT_USED
    TXM_MUTEX_PUT_CALL_NOT_USED
    TXM_SEMAPHORE_CEILING_PUT_CALL_NOT_USED
    TXM_SEMAPHORE_CREATE_CALL_NOT_USED
    TXM_SEMAPHORE_DELETE_CALL_NOT_USED
    TXM_SEMAPHORE_GET_CALL_NOT_USED
    TXM_SEMAPHORE_PUT_CALL_NOT_USED
    TXM_THREAD_INTERRUPT_CONTROL_CALL_NOT_USED
    TXM_THREAD_STACK_ERROR_NOTIFY_CALL_NOT_USED
    TXM_TIMER_ACTIVATE_CALL_NOT_USED
    TXM_TIMER_CHANGE_CALL_NOT_USED
    TXM_TIMER_CREATE_CALL_NOT_USED
    TXM_TIMER_DEACTIVATE_CALL_NOT_USED
    TXM_TIMER_DELETE_CALL_NOT_USED
    TXM_TRACE_ENABLE_CALL_NOT_USED
    TXM_TRACE_INTERRUPT_CONTROL_CALL_NOT_USED
    TXM_TRACE_ISR_ENTER_INSERT_CALL_NOT_USED
    TXM_TRACE_ISR_EXIT_INSERT_CALL_NOT_USED
    TXM_TRACE_USER_EVENT_INSERT_CALL_NOT_USED)

set(sec_guards ${dispatch_guards})
list(REMOVE_ITEM sec_guards ${sec_dispatchers})

target_compile_definitions(threadx_module_manager_dispatch_security_test
                           PRIVATE ${sec_guards})

target_compile_options(
  threadx_module_manager_dispatch_security_test
  PRIVATE -Wall
          -Wextra
          "SHELL:-include ${SOURCE_DIR}/threadx_module_manager_load_bounds_state.h"
          "SHELL:-include ${SOURCE_DIR}/threadx_module_manager_host_test_port.h")

add_test(${CMAKE_BUILD_TYPE}::threadx_module_manager_dispatch_security_test
         threadx_module_manager_dispatch_security_test)

if(CMAKE_SYSTEM_NAME STREQUAL "Linux" AND CMAKE_C_COMPILER_ID STREQUAL "GNU")
  set(a53_mmu_dir ${REPO_ROOT}/ports_module/cortex_a53/gnu/mmu)
  set(a53_mmu_source ${a53_mmu_dir}/txm_a53_mmu.c)
  set(a53_mmu_test threadx_module_manager_a53_mmu_test)
  add_executable(${a53_mmu_test} ${SOURCE_DIR}/${a53_mmu_test}.c ${a53_mmu_source})
  target_include_directories(${a53_mmu_test} PRIVATE ${a53_mmu_dir})
  target_compile_options(${a53_mmu_test} PRIVATE -Wall -Wextra -UNDEBUG)
  if(TX_COVERAGE OR CMAKE_BUILD_TYPE MATCHES ".*_coverage")
    set_source_files_properties(${a53_mmu_source} PROPERTIES
                                COMPILE_OPTIONS "-fprofile-arcs;-ftest-coverage")
    target_link_options(${a53_mmu_test} PRIVATE -fprofile-arcs -ftest-coverage)
  endif()
  add_test(${CMAKE_BUILD_TYPE}::${a53_mmu_test} ${a53_mmu_test})
endif()

# Use native LP64 targets to exercise ELF32 conversion with a 64-bit long.
# The linker wrappers let the same instrumented executables exercise I/O failures.
find_package(Python3 QUIET COMPONENTS Interpreter)
if(Python3_Interpreter_FOUND AND CMAKE_SYSTEM_NAME STREQUAL "Linux" AND
   CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|amd64|AMD64)$")
  set(module_converter_utility_dir ${module_manager_dir}/utilities)

  foreach(converter IN ITEMS module_to_binary module_to_c_array)
    set(target threadx_${converter}_elf32_test)
    add_executable(${target}
                   ${module_converter_utility_dir}/${converter}.c
                   ${SOURCE_DIR}/module_converter_faults.c)
    target_compile_options(${target} PRIVATE -m64)
    target_link_options(${target} PRIVATE -m64
                        -Wl,--wrap=malloc,--wrap=fseek,--wrap=ftell,--wrap=fgetc)
    if(TX_COVERAGE OR CMAKE_BUILD_TYPE MATCHES "_coverage$")
      target_compile_options(${target} PRIVATE --coverage)
      target_link_options(${target} PRIVATE --coverage)
    endif()
  endforeach()

  add_test(
    NAME ${CMAKE_BUILD_TYPE}::threadx_module_converter_elf32_test
    COMMAND ${Python3_EXECUTABLE}
            ${SOURCE_DIR}/module_converter_elf32_test.py
            $<TARGET_FILE:threadx_module_to_binary_elf32_test>
            $<TARGET_FILE:threadx_module_to_c_array_elf32_test>)

  add_executable(threadx_module_binary_to_c_array_test
                 ${module_converter_utility_dir}/module_binary_to_c_array.c)
  target_compile_options(threadx_module_binary_to_c_array_test PRIVATE -m64)
  if(TX_COVERAGE OR CMAKE_BUILD_TYPE MATCHES "_coverage$")
    target_compile_options(threadx_module_binary_to_c_array_test PRIVATE --coverage)
    target_link_options(threadx_module_binary_to_c_array_test PRIVATE --coverage)
  endif()
  target_link_options(threadx_module_binary_to_c_array_test PRIVATE -m64)

  add_test(
    NAME ${CMAKE_BUILD_TYPE}::threadx_module_conversion_pipeline_test
    COMMAND ${Python3_EXECUTABLE}
            ${SOURCE_DIR}/module_conversion_pipeline_test.py
            ${CMAKE_C_COMPILER}
            $<TARGET_FILE:threadx_module_to_binary_elf32_test>
            $<TARGET_FILE:threadx_module_to_c_array_elf32_test>
            $<TARGET_FILE:threadx_module_binary_to_c_array_test>)
endif()
