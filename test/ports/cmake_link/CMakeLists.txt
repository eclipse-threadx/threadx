# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.
#
# Links a minimal application against the ThreadX library that CMake builds for
# a port. Building the library alone cannot show that a source file is missing
# from its list: the undefined symbol only appears at link time.
# scripts/check_gcc.sh runs this for the Armv8-M ports.

cmake_minimum_required(VERSION 3.13)
project(threadx_link_check LANGUAGES C ASM)

get_filename_component(threadx_root "${CMAKE_CURRENT_LIST_DIR}/../../.." ABSOLUTE)
add_subdirectory("${threadx_root}" threadx)

add_executable(threadx_link_check.elf main.c)
target_link_libraries(threadx_link_check.elf PRIVATE threadx)
target_link_options(threadx_link_check.elf PRIVATE -nostartfiles -Wl,--entry=main)
