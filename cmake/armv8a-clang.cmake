# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

# Arm Toolchain for Embedded for the GNU Armv8-A ports.
set(CMAKE_SYSTEM_NAME Generic)
set(THREADX_TOOLCHAIN gnu)

set(armv8a_cores cortex_a34 cortex_a35 cortex_a53 cortex_a55 cortex_a57
    cortex_a65 cortex_a65ae cortex_a72 cortex_a73 cortex_a75 cortex_a76
    cortex_a76ae cortex_a77)
if(THREADX_SMP)
    list(APPEND armv8a_cores cortex_a78)
endif()
if(NOT THREADX_ARCH IN_LIST armv8a_cores)
    message(FATAL_ERROR "Select an Armv8-A port with -DTHREADX_ARCH (cortex_a78 requires THREADX_SMP=ON)")
endif()
string(REPLACE "_" "-" CMAKE_SYSTEM_PROCESSOR "${THREADX_ARCH}")

find_program(CMAKE_C_COMPILER clang HINTS "${ATFE_TOOLCHAIN_PATH}" REQUIRED)
set(CMAKE_ASM_COMPILER "${CMAKE_C_COMPILER}")
get_filename_component(compiler_bin "${CMAKE_C_COMPILER}" DIRECTORY)
find_program(CMAKE_AR llvm-ar HINTS "${compiler_bin}" REQUIRED)
find_program(CMAKE_RANLIB llvm-ranlib HINTS "${compiler_bin}" REQUIRED)
set(CMAKE_C_COMPILER_TARGET aarch64-none-elf)
set(CMAKE_ASM_COMPILER_TARGET aarch64-none-elf)
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
list(APPEND CMAKE_TRY_COMPILE_PLATFORM_VARIABLES THREADX_ARCH THREADX_SMP ATFE_TOOLCHAIN_PATH)

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

set(CMAKE_C_FLAGS_INIT "-mcpu=${CMAKE_SYSTEM_PROCESSOR} -fdata-sections -ffunction-sections")
set(CMAKE_ASM_FLAGS_INIT "-mcpu=${CMAKE_SYSTEM_PROCESSOR}")
set(CMAKE_EXE_LINKER_FLAGS_INIT "-fuse-ld=lld -Wl,--gc-sections")
