# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

cmake_minimum_required(VERSION 3.13)
project(riscv_smp_smoke LANGUAGES C ASM)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

if(NOT THREADX_ARCH MATCHES "^risc-v(32|64)$")
    message(FATAL_ERROR "Select the RV32 or RV64 GNU CMake toolchain.")
endif()
set(RISCV_XLEN "${CMAKE_MATCH_1}")
find_program(QEMU_SYSTEM_RISCV "qemu-system-riscv${RISCV_XLEN}")
if(NOT QEMU_SYSTEM_RISCV)
    message(FATAL_ERROR "qemu-system-riscv${RISCV_XLEN} not found")
endif()

set(THREADX_ROOT "${CMAKE_CURRENT_LIST_DIR}/../../../..")
set(RISCV_BSP "${THREADX_ROOT}/test/tx/cmake/riscv/bsp")
set(THREADX_SMP ON CACHE BOOL "Build the SMP kernel" FORCE)
enable_testing()
add_subdirectory("${THREADX_ROOT}" threadx)
target_compile_definitions(threadx PUBLIC TX_THREAD_SMP_MAX_CORES=2 TX_ENABLE_WFI)

add_executable(riscv_smp_smoke
    start.S
    smoke.c
    "${RISCV_BSP}/hwtimer.c"
    "${RISCV_BSP}/syscalls.c"
    "${RISCV_BSP}/tx_initialize_low_level.S")
target_include_directories(riscv_smp_smoke PRIVATE "${RISCV_BSP}")
target_compile_options(riscv_smp_smoke PRIVATE
    -Wall -Wextra -Werror -ffunction-sections -fdata-sections)
target_link_options(riscv_smp_smoke PRIVATE
    -nostartfiles -Wl,--gc-sections "-T${RISCV_BSP}/link.lds")
set_property(TARGET riscv_smp_smoke APPEND PROPERTY LINK_DEPENDS "${RISCV_BSP}/link.lds")
target_link_libraries(riscv_smp_smoke PRIVATE threadx)

add_test(NAME riscv_smp::rv${RISCV_XLEN}
    COMMAND "${QEMU_SYSTEM_RISCV}" -machine virt -smp 2 -bios none
        -display none -serial stdio -monitor none -kernel $<TARGET_FILE:riscv_smp_smoke>)
set_tests_properties(riscv_smp::rv${RISCV_XLEN} PROPERTIES TIMEOUT 20)
