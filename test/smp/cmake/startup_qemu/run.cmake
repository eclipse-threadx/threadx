# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT

file(REMOVE "${GCOV_UNIT}.gcda")
execute_process(
    COMMAND "${QEMU}" -M virt,gic-version=3 -cpu cortex-a53 -smp 2
        -accel tcg,thread=single -icount shift=0,sleep=off -m 128M -nographic -nic none
        -semihosting-config enable=on,target=native -kernel "${IMAGE}"
    RESULT_VARIABLE qemu_status OUTPUT_VARIABLE qemu_output ERROR_VARIABLE qemu_output
    TIMEOUT 20)
if(NOT qemu_status STREQUAL "0" OR NOT EXISTS "${GCOV_UNIT}.gcda")
    message(FATAL_ERROR "SMP startup failed (${qemu_status})\n${qemu_output}")
endif()
message(STATUS "${qemu_output}")

execute_process(
    COMMAND "${GCOV}" -b -c -t "${GCOV_UNIT}.gcno"
    RESULT_VARIABLE gcov_status OUTPUT_VARIABLE coverage ERROR_VARIABLE gcov_error)
if(NOT gcov_status STREQUAL "0")
    message(FATAL_ERROR "Could not read SMP startup coverage\n${gcov_error}")
endif()

string(REGEX MATCH
    "while \\(other_core_status[^\n]*\nbranch +0 taken ([0-9]+)[^\n]*\nbranch +1 taken ([0-9]+)"
    wait_branches "${coverage}")
if(NOT wait_branches OR CMAKE_MATCH_1 LESS 1 OR CMAKE_MATCH_2 LESS 1)
    message(FATAL_ERROR "Expected both SMP startup wait outcomes\n${wait_branches}")
endif()
message(STATUS "SMP startup wait branch counts ${CMAKE_MATCH_1} and ${CMAKE_MATCH_2}")
