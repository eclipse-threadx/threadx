##############################################################################
# Copyright (c) 2026 safecubed GmbH
# Copyright (c) 2026 Eclipse ThreadX contributors
#
# This program and the accompanying materials are made available under the
# terms of the MIT License which is available at
# https://opensource.org/licenses/MIT.
#
# SPDX-License-Identifier: MIT
##############################################################################

# Portions of this file were generated with AI assistance.

cmake_minimum_required(VERSION 3.13 FATAL_ERROR)
cmake_policy(SET CMP0054 NEW)
cmake_policy(SET CMP0057 NEW)

# ThreadX regression test for the TriCore TC1.6.2 port on the TC375 Lite Kit.
# The tests in the table of testcontrol.c run in one image, regression.elf.
# Every other test of the suite, <name>.elf, and each test of the port,
# tricore_<name>.elf, is an image of its own. A debugger programs
# the image into the board. The test output goes to the UART of the board.
# See README.md.

project(threadx_tricore_tc1_6_2_test LANGUAGES C)

# Set build configurations
set(BUILD_CONFIGURATIONS default_build disable_notify_callbacks_build
                         stack_checking_build stack_checking_rand_fill_build
                         trace_build misra_build misra_trace_build
                         disable_inline_build port_use_ccpn_build
                         timer_process_in_isr_build not_interruptable_build
                         execution_profile_build
                         release_build release_no_gc_build
                         minsizerel_build o3_build)
set(CMAKE_CONFIGURATION_TYPES
    ${BUILD_CONFIGURATIONS}
    CACHE STRING "list of supported configuration types" FORCE)
set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
                                             ${CMAKE_CONFIGURATION_TYPES})
list(GET CMAKE_CONFIGURATION_TYPES 0 BUILD_TYPE)
if((NOT CMAKE_BUILD_TYPE) OR (NOT ("${CMAKE_BUILD_TYPE}" IN_LIST
                                   CMAKE_CONFIGURATION_TYPES)))
    set(CMAKE_BUILD_TYPE
        "${BUILD_TYPE}"
        CACHE STRING "Build Type of the project" FORCE)
endif()

message(STATUS "Build type: ${CMAKE_BUILD_TYPE}")
message(STATUS "Using toolchain file: ${CMAKE_TOOLCHAIN_FILE}.")
message(STATUS "THREADX_ARCH: ${THREADX_ARCH}")

# The configurations of test/tx/cmake/CMakeLists.txt.
set(default_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32)
set(disable_notify_callbacks_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_DISABLE_NOTIFY_CALLBACKS)
set(stack_checking_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_ENABLE_STACK_CHECKING)
set(stack_checking_rand_fill_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_ENABLE_STACK_CHECKING -DTX_ENABLE_RANDOM_NUMBER_STACK_FILLING)
set(trace_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_ENABLE_EVENT_TRACE)
set(misra_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_MISRA_ENABLE)
set(misra_trace_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_MISRA_ENABLE -DTX_ENABLE_EVENT_TRACE)

# Options with code of their own in the port.
set(disable_inline_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_DISABLE_INLINE)
set(port_use_ccpn_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_PORT_USE_CCPN)
set(timer_process_in_isr_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_TIMER_PROCESS_IN_ISR)
set(not_interruptable_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_NOT_INTERRUPTABLE)
set(execution_profile_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32 -DTX_EXECUTION_PROFILE_ENABLE)

# The configurations with the optimisation of the Release and MinSizeRel build
# types of the toolchain file, and with -O3. All other configurations compile
# with -O0. release_no_gc_build is release_build without --gc-sections.
set(release_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32)
set(release_no_gc_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32)
set(minsizerel_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32)
set(o3_build -DTX_QUEUE_MESSAGE_MAX_SIZE=32)
if(CMAKE_BUILD_TYPE MATCHES "^release_(no_gc_)?build$")
    separate_arguments(REGRESSION_OPTIMIZATION UNIX_COMMAND "${CMAKE_C_FLAGS_RELEASE}")
elseif(CMAKE_BUILD_TYPE STREQUAL "minsizerel_build")
    separate_arguments(REGRESSION_OPTIMIZATION UNIX_COMMAND "${CMAKE_C_FLAGS_MINSIZEREL}")
elseif(CMAKE_BUILD_TYPE STREQUAL "o3_build")
    set(REGRESSION_OPTIMIZATION -O3)
else()
    set(REGRESSION_OPTIMIZATION -O0)
endif()

add_compile_options(
    ${REGRESSION_OPTIMIZATION}
    -g3
    -fdiagnostics-color
    -DTX_REGRESSION_TEST
    -DTEST_STACK_SIZE_PRINTF=4096
    -DEXTERNAL_EXIT
    ${${CMAKE_BUILD_TYPE}}
)

# Coverage of the kernel, the port and the utilities. These are instrumented
# with --coverage; the test sources and the BSP are not. bsp/tx_gcov.c
# provides the gcov runtime that the AURIX GCC lacks. The counters remain in
# RAM; a debugger saves the RAM after the run, and the .gcda files are
# written from it on the host. See README.md.
option(TX_TRICORE_COVERAGE "Instrument the ThreadX library for gcov coverage" OFF)
if(TX_TRICORE_COVERAGE)
    # The instrumented functions have larger stack frames. With
    # 1024 bytes, the system timer thread overflows its stack into its own
    # control block.
    add_compile_options(-DTX_TIMER_THREAD_STACK_SIZE=4096)
endif()

add_subdirectory(${CMAKE_CURRENT_LIST_DIR}/../../../.. threadx)
add_subdirectory(bsp)
add_subdirectory(regression)

target_compile_options(
    threadx
    PRIVATE -Werror
            -Wall
            -Wextra
            -fmessage-length=0
)

# tx_api.h includes tx_execution_profile.h when the option is set.
if("-DTX_EXECUTION_PROFILE_ENABLE" IN_LIST ${CMAKE_BUILD_TYPE})
    target_include_directories(threadx PUBLIC
        ${CMAKE_CURRENT_LIST_DIR}/../../../../utility/execution_profile_kit)
endif()

if(TX_TRICORE_COVERAGE)
    # Per source file, so that TX_TRICORE_COVERAGE_SKIP, a regular expression,
    # can leave sources out. -fno-profile-arcs cannot undo --coverage.
    # Before CMake 3.18, set_source_files_properties() reads TARGET_DIRECTORY
    # and the target name as file names and leaves the library uninstrumented.
    if(CMAKE_VERSION VERSION_LESS 3.18)
        message(FATAL_ERROR "TX_TRICORE_COVERAGE requires CMake 3.18 or later")
    endif()
    get_target_property(_tx_sources threadx SOURCES)
    list(FILTER _tx_sources INCLUDE REGEX "\\.c$")
    if(TX_TRICORE_COVERAGE_SKIP)
        list(FILTER _tx_sources EXCLUDE REGEX "${TX_TRICORE_COVERAGE_SKIP}")
    endif()
    set(_tx_coverage_options --coverage)
    # The counters make _tx_thread_csa_release too large for -O3 to inline it.
    # Only the inlined copy reaches the check of the first free CSA against LCX.
    if(CMAKE_BUILD_TYPE STREQUAL "o3_build")
        list(APPEND _tx_coverage_options --param=max-inline-insns-auto=100)
    endif()
    set_source_files_properties(${_tx_sources} TARGET_DIRECTORY threadx
        PROPERTIES COMPILE_OPTIONS "${_tx_coverage_options}")
endif()

# With TX_NOT_INTERRUPTABLE, the cleanup functions of the common sources do
# not use their suspension_sequence parameter.
if("-DTX_NOT_INTERRUPTABLE" IN_LIST ${CMAKE_BUILD_TYPE})
    target_compile_options(threadx PRIVATE -Wno-unused-parameter)
endif()
