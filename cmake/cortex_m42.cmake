# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.
#
# Toolchain file for Arm Cortex-M42 using GNU tools.
#
# This configuration requires Helium with floating-point support.
# Compile and link the application and BSP with the same CPU and ABI
# flags as the library: -mthumb -mcpu=cortex-m52 -mfloat-abi=hard.

# Name of the target
set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR cortex-m42)

set(THREADX_ARCH "cortex_m42")
set(THREADX_TOOLCHAIN "gnu")

# The reference GCC 14 toolchain does not recognize Cortex-M42. Use the
# compatible Armv8.1-M instruction set selected by -mcpu=cortex-m52.
# TODO: Replace the -mcpu=cortex-m52 option with -mcpu=cortex-m42 when GCC
# supports it.
set(MCPU_FLAGS "-mthumb -mcpu=cortex-m52")
set(VFP_FLAGS "-mfloat-abi=hard")
set(SPEC_FLAGS "--specs=nosys.specs")

include(${CMAKE_CURRENT_LIST_DIR}/arm-none-eabi.cmake)

# Pin the reference cross toolchain, as cmake/cortex_r52.cmake does.  This core
# needs it rather than merely preferring it: arm-none-eabi-gcc only learned
# -mcpu=cortex-m52 in GCC 14, so a distribution compiler on PATH is likely to
# reject the port outright.  Override with -DARM_TOOLCHAIN_PATH=<dir containing
# arm-none-eabi-gcc> to build with a different compiler.  The check leaves PATH
# alone when the pinned directory is absent.
#
# As in cortex_r52.cmake, the default below serves local builds and nothing
# else -- no CI job has that directory, so on a runner the EXISTS check falls
# through and the compiler comes from PATH.  See the longer note there.
# TODO: Update corresponding GCC version in the path below, when GCC supports
# Cortex-M42.
if(NOT DEFINED ARM_TOOLCHAIN_PATH)
    set(ARM_TOOLCHAIN_PATH
        "$ENV{HOME}/toolchains/arm-gnu-toolchain-14.3.rel1-x86_64-arm-none-eabi/bin")
endif()
if(EXISTS "${ARM_TOOLCHAIN_PATH}/arm-none-eabi-gcc")
    set(CMAKE_C_COMPILER   "${ARM_TOOLCHAIN_PATH}/arm-none-eabi-gcc")
    set(CMAKE_CXX_COMPILER "${ARM_TOOLCHAIN_PATH}/arm-none-eabi-g++")
    set(CMAKE_ASM_COMPILER "${ARM_TOOLCHAIN_PATH}/arm-none-eabi-gcc")
endif()
