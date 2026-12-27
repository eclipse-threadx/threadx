# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

set(virtualization off)
if(ENTRY_EL EQUAL 2)
    set(virtualization on)
endif()

set(semihosting)
set(run_limit 5)
if(SEMIHOSTING)
    set(semihosting -semihosting-config enable=on,target=native)
    set(run_limit 12)
endif()

set(expected "PASS: ThreadX tick, eight module threads, preemption and reload")
set(exit_status 0)
if(FAULT)
    set(exit_status 1)
    if(FAULT STREQUAL "mask_timer")
        set(expected "FAIL: timer did not preempt the register test")
    elseif(FAULT STREQUAL "corrupt_preamble")
        set(expected "FAIL: absolute module load")
    elseif(FAULT STREQUAL "skip_start")
        set(expected "FAIL: module never started")
    endif()
endif()

execute_process(COMMAND "${QEMU}" -accel tcg -machine "virt,gic-version=3,virtualization=${virtualization}"
    -cpu cortex-a35 -m 128M -smp "${CORES}" -nographic -monitor none -nic none
    ${semihosting} -kernel "${MANAGER}" -device "loader,file=${MODULE}"
    RESULT_VARIABLE status OUTPUT_VARIABLE output ERROR_VARIABLE errors TIMEOUT "${run_limit}")
message("${output}${errors}")

string(REGEX REPLACE "[\r\n]+$" "" final_output "${output}")
string(REGEX MATCHALL "(^|[\r\n])(PASS|FAIL):" outcomes "${output}")
list(LENGTH outcomes outcome_count)

if(NOT outcome_count EQUAL 1 OR NOT final_output MATCHES "(^|[\r\n])${expected}$" OR
   NOT output MATCHES "(^|[\r\n])Entered at EL${ENTRY_EL}([\r\n]|$)")
    message(FATAL_ERROR "Expected a single final guest outcome (${expected}), got status ${status}")
elseif(SEMIHOSTING AND NOT status STREQUAL "${exit_status}")
    message(FATAL_ERROR "Expected status ${exit_status}, got ${status}")
elseif(NOT SEMIHOSTING AND NOT status MATCHES "timeout")
    message(FATAL_ERROR "Expected QEMU to park after the final outcome, got ${status}")
elseif(NOT FAULT AND CHECK_FP AND NOT output MATCHES "Floating-point context survived module preemption")
    message(FATAL_ERROR "The module did not report its floating-point check")
elseif(NOT FAULT AND CORES GREATER 1 AND
       NOT output MATCHES "Module threads ran on all four cores and a preemption SGI was taken")
    message(FATAL_ERROR "The module did not report its SMP progress check")
endif()
