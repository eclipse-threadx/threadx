# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

set(semihosting -semihosting-config enable=on,target=native)
set(run_limit 12)
set(expected_status 0)
set(expected_line "PASS: ThreadX tick, eight threads and preemption")
if(MASK_TIMER)
    set(expected_status 1)
    set(expected_line "FAIL: timer did not preempt the register test")
endif()
if(NO_SEMIHOSTING)
    set(semihosting -semihosting-config enable=off)
    set(run_limit 5)
endif()

execute_process(COMMAND "${QEMU}" -accel tcg -machine "${MACHINE}"
    -cpu "${CPU}" -m 128M -smp "${CORES}" -nographic -monitor none -nic none -audio none
    ${semihosting} -kernel "${IMAGE}"
    RESULT_VARIABLE status OUTPUT_VARIABLE output ERROR_VARIABLE errors TIMEOUT "${run_limit}")
message("${output}${errors}")

string(REGEX REPLACE "[\r\n]+$" "" final_output "${output}")
string(REGEX MATCHALL "(^|[\r\n])(PASS|FAIL):" outcomes "${output}")
list(LENGTH outcomes outcome_count)
if(NOT outcome_count EQUAL 1 OR NOT final_output MATCHES "(^|[\r\n])${expected_line}$")
    message(FATAL_ERROR "Expected one final guest outcome: ${expected_line}")
endif()
if(NO_SEMIHOSTING)
    if(NOT status MATCHES "timeout")
        message(FATAL_ERROR "Expected the guest to park until QEMU times out, got ${status}")
    endif()
elseif(NOT status STREQUAL expected_status)
    message(FATAL_ERROR "Expected QEMU to exit with ${expected_status}, got ${status}")
endif()

if(NOT MASK_TIMER)
    if(CORES GREATER 1 AND NOT output MATCHES "All four cores ran threads and a preemption SGI was taken")
        message(FATAL_ERROR "The guest did not report the SMP checks")
    endif()
    if(CHECK_FP AND NOT output MATCHES "Floating-point context survived preemption")
        message(FATAL_ERROR "The guest did not report the floating-point check")
    endif()
endif()
