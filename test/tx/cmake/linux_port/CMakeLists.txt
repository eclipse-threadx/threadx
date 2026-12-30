# Portions of this file were generated with AI assistance.

cmake_minimum_required(VERSION 3.13 FATAL_ERROR)

project(linux_port_test LANGUAGES C)

set(SOURCE_DIR ${CMAKE_CURRENT_LIST_DIR}/../../linux_port)
set(REPO_ROOT ${CMAKE_CURRENT_LIST_DIR}/../../../..)

# Port-level tests for the Linux simulator. They link the library the regression
# suite builds, and fake.c supplies the test hooks that TX_REGRESSION_TEST compiles
# into it.
add_executable(tx_linux_errno_preservation
               ${SOURCE_DIR}/threadx_linux_errno_preservation_test.c
               ${CMAKE_CURRENT_LIST_DIR}/../samples/fake.c)
target_link_libraries(tx_linux_errno_preservation PRIVATE azrtos::threadx)
add_test(${CMAKE_BUILD_TYPE}::threadx_linux_errno_preservation_test tx_linux_errno_preservation)

# Stops a timer at the points where the kernel enables interrupts while moving it. The
# timer thread is compiled into the test, so that the linker can replace its call to
# enable interrupts.
add_executable(tx_linux_timer_move_window
               ${SOURCE_DIR}/threadx_linux_timer_move_window_test.c
               ${REPO_ROOT}/common/src/tx_timer_thread_entry.c
               ${CMAKE_CURRENT_LIST_DIR}/../samples/fake.c)
target_link_libraries(tx_linux_timer_move_window PRIVATE azrtos::threadx)
target_link_options(tx_linux_timer_move_window PRIVATE -Wl,--wrap=_tx_thread_interrupt_restore)
add_test(${CMAKE_BUILD_TYPE}::threadx_linux_timer_move_window_test tx_linux_timer_move_window)

# The same test with timers processed in the interrupt. No configuration of the library
# does that, so this one compiles the kernel, once for all configurations.
if(CMAKE_BUILD_TYPE STREQUAL "default_build_coverage")
  file(GLOB TIMER_ISR_KERNEL_SOURCES ${REPO_ROOT}/common/src/*.c
                                     ${REPO_ROOT}/ports/linux/gnu/src/*.c)
  add_executable(tx_linux_timer_move_window_isr
                 ${SOURCE_DIR}/threadx_linux_timer_move_window_test.c
                 ${TIMER_ISR_KERNEL_SOURCES}
                 ${CMAKE_CURRENT_LIST_DIR}/../samples/fake.c)
  target_include_directories(tx_linux_timer_move_window_isr
                             PRIVATE ${REPO_ROOT}/common/inc ${REPO_ROOT}/ports/linux/gnu/inc)
  target_compile_definitions(tx_linux_timer_move_window_isr PRIVATE _GNU_SOURCE TX_TIMER_PROCESS_IN_ISR)
  target_link_options(tx_linux_timer_move_window_isr PRIVATE -Wl,--wrap=_tx_thread_interrupt_restore)
  target_link_libraries(tx_linux_timer_move_window_isr PRIVATE pthread)
  add_test(${CMAKE_BUILD_TYPE}::threadx_linux_timer_move_window_isr_test tx_linux_timer_move_window_isr)
endif()
