# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT

cmake_minimum_required(VERSION 3.18)
project(threadx_smp_startup_qemu LANGUAGES C ASM)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

find_program(QEMU NAMES qemu-system-aarch64 REQUIRED)
find_program(GCOV NAMES aarch64-none-elf-gcov REQUIRED)

get_filename_component(THREADX_SOURCE "${CMAKE_CURRENT_LIST_DIR}/../../../.." ABSOLUTE)
set(THREADX_SMP ON)
add_subdirectory("${THREADX_SOURCE}" threadx)
target_compile_definitions(threadx PUBLIC TX_THREAD_SMP_MAX_CORES=2 TX_THREAD_SMP_CORE_MASK=3 EL1)
set_property(SOURCE "${THREADX_SOURCE}/common_smp/src/tx_initialize_kernel_enter.c"
    TARGET_DIRECTORY threadx APPEND PROPERTY COMPILE_OPTIONS
    -O0 -fprofile-arcs -ftest-coverage -fprofile-info-section)

add_executable(smp_startup startup.S startup.c)
target_link_options(smp_startup PRIVATE -nostartfiles "-T${CMAKE_CURRENT_LIST_DIR}/memory.ld")
set_property(TARGET smp_startup APPEND PROPERTY LINK_DEPENDS "${CMAKE_CURRENT_LIST_DIR}/memory.ld")
target_link_libraries(smp_startup PRIVATE threadx gcov)

enable_testing()
add_test(NAME smp_startup_qemu COMMAND "${CMAKE_COMMAND}"
    "-DQEMU=${QEMU}" "-DGCOV=${GCOV}" "-DIMAGE=$<TARGET_FILE:smp_startup>"
    "-DGCOV_UNIT=${CMAKE_CURRENT_BINARY_DIR}/threadx/CMakeFiles/threadx.dir/common_smp/src/tx_initialize_kernel_enter.c"
    -P "${CMAKE_CURRENT_LIST_DIR}/run.cmake")
set_tests_properties(smp_startup_qemu PROPERTIES TIMEOUT 30)
