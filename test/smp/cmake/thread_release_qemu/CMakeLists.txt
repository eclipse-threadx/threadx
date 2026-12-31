# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT

cmake_minimum_required(VERSION 3.18)
project(threadx_smp_thread_release_qemu LANGUAGES C ASM)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

if(THREADX_ARCH STREQUAL "cortex_a53")
    set(example_option TX_ARMV8A)
    find_program(QEMU NAMES qemu-system-aarch64 REQUIRED)
    find_program(GCOV NAMES aarch64-none-elf-gcov REQUIRED)
    set(machine "virt,gic-version=3")
    # The C library behind the gcov export uses floating-point registers.
    set(TX_ARMV8A_EXAMPLE_FP ON CACHE BOOL "" FORCE)
elseif(THREADX_ARCH STREQUAL "cortex_a7")
    set(example_option TX_ARMV7A)
    find_program(QEMU NAMES qemu-system-arm REQUIRED)
    find_program(GCOV NAMES arm-none-eabi-gcov REQUIRED)
    set(machine "virt,gic-version=2,virtualization=off,secure=off")
else()
    message(FATAL_ERROR "This test supports Cortex-A7 and Cortex-A53")
endif()

# Build the port's QEMU example, which supplies the board code for this test.
get_filename_component(THREADX_SOURCE "${CMAKE_CURRENT_LIST_DIR}/../../../.." ABSOLUTE)
set(THREADX_SMP ON)
set(${example_option}_BUILD_QEMU_EXAMPLE ON CACHE BOOL "" FORCE)
set(${example_option}_EXAMPLE_TESTS OFF CACHE BOOL "" FORCE)
add_subdirectory("${THREADX_SOURCE}" threadx)

set(kernel_units tx_thread_delete tx_thread_reset tx_thread_smp_utilities)
foreach(unit IN LISTS kernel_units)
    set_property(SOURCE "${THREADX_SOURCE}/common_smp/src/${unit}.c"
        TARGET_DIRECTORY threadx APPEND PROPERTY COMPILE_OPTIONS
        -O0 -fprofile-arcs -ftest-coverage -fprofile-info-section=gcov_info)
endforeach()

# Reuse the example's boot, interrupt and fault code, but define this test's threads.
set(board "${THREADX_SOURCE}/ports_smp/${THREADX_ARCH}_smp/gnu/example_build")
get_target_property(board_sources threadx_qemu.elf SOURCES)
list(TRANSFORM board_sources PREPEND "${board}/")
add_executable(thread_release thread_release.c ${board_sources})
set_property(SOURCE "${board}/demo.c" APPEND PROPERTY
    COMPILE_DEFINITIONS tx_application_define=example_application_define)
foreach(property COMPILE_DEFINITIONS COMPILE_OPTIONS LINK_OPTIONS LINK_DEPENDS)
    get_target_property(value threadx_qemu.elf ${property})
    set_property(TARGET thread_release PROPERTY ${property} "${value}")
endforeach()
target_include_directories(thread_release PRIVATE "${board}")
target_link_options(thread_release PRIVATE -Wl,--no-fatal-warnings,--defsym=end=0 -Wl,--wrap=_tx_timer_interrupt)
target_link_libraries(thread_release PRIVATE threadx gcov c nosys gcc)

enable_testing()
add_test(NAME smp_thread_release_qemu COMMAND "${CMAKE_COMMAND}"
    "-DQEMU=${QEMU}" "-DMACHINE=${machine}" "-DCPU=${CMAKE_SYSTEM_PROCESSOR}" "-DGCOV=${GCOV}"
    "-DIMAGE=$<TARGET_FILE:thread_release>"
    "-DGCOV_DIRECTORY=${CMAKE_CURRENT_BINARY_DIR}/threadx/CMakeFiles/threadx.dir/common_smp/src"
    -P "${CMAKE_CURRENT_LIST_DIR}/run.cmake")
set_tests_properties(smp_thread_release_qemu PROPERTIES TIMEOUT 40)
