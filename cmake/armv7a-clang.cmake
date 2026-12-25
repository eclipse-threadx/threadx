# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

set(CMAKE_SYSTEM_NAME Generic)
set(THREADX_TOOLCHAIN gnu)
if(NOT THREADX_ARCH MATCHES "^cortex_a(5|7|8|9|12|15|17)$")
    message(FATAL_ERROR "Select an Armv7-A port with -DTHREADX_ARCH")
endif()
string(REPLACE "_" "-" CMAKE_SYSTEM_PROCESSOR "${THREADX_ARCH}")

find_program(CMAKE_C_COMPILER clang HINTS "${ATFE_TOOLCHAIN_PATH}" REQUIRED)
set(CMAKE_ASM_COMPILER "${CMAKE_C_COMPILER}")
get_filename_component(compiler_bin "${CMAKE_C_COMPILER}" DIRECTORY)
find_program(CMAKE_AR llvm-ar HINTS "${compiler_bin}" REQUIRED)
find_program(CMAKE_RANLIB llvm-ranlib HINTS "${compiler_bin}" REQUIRED)
set(CMAKE_C_COMPILER_TARGET arm-none-eabi)
set(CMAKE_ASM_COMPILER_TARGET arm-none-eabi)
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
list(APPEND CMAKE_TRY_COMPILE_PLATFORM_VARIABLES THREADX_ARCH ATFE_TOOLCHAIN_PATH)

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

set(CMAKE_C_FLAGS_INIT "-marm -mcpu=${CMAKE_SYSTEM_PROCESSOR} -fdata-sections -ffunction-sections")
set(CMAKE_ASM_FLAGS_INIT "-marm -mcpu=${CMAKE_SYSTEM_PROCESSOR}")
set(CMAKE_EXE_LINKER_FLAGS_INIT "-fuse-ld=lld -Wl,--gc-sections")
