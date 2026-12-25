# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

set(virtualization off)
if(ENTRY_EL EQUAL 2)
    set(virtualization on)
endif()

set(semihosting -semihosting-config enable=on,target=native)
set(run_limit 12)
if(NO_SEMIHOSTING)
    set(semihosting)
    set(run_limit 5)
endif()

execute_process(COMMAND "${QEMU}" -accel tcg -machine "virt,gic-version=3,virtualization=${virtualization}"
    -cpu "${CPU}" -m 128M -smp "${CORES}" -nographic -monitor none -nic none
    ${semihosting} -kernel "${IMAGE}"
    RESULT_VARIABLE status OUTPUT_VARIABLE output ERROR_VARIABLE errors TIMEOUT "${run_limit}")
message("${output}${errors}")

if(NO_SEMIHOSTING)
    string(REGEX REPLACE "[\r\n]+$" "" final_output "${output}")
    string(REGEX MATCHALL "(^|[\r\n])(PASS|FAIL):" outcomes "${output}")
    list(LENGTH outcomes outcome_count)
    if(NOT status MATCHES "timeout" OR NOT outcome_count EQUAL 1 OR
       NOT final_output MATCHES "(^|[\r\n])PASS: ThreadX tick, eight threads and preemption$")
        message(FATAL_ERROR "Expected a single final guest PASS before the QEMU timeout, got ${status}")
    endif()
elseif(MASK_TIMER)
    if(NOT status STREQUAL "1" OR NOT output MATCHES "FAIL: timer did not preempt the register test")
        message(FATAL_ERROR "Expected a guest timer failure with status 1, got ${status}")
    endif()
elseif(NOT status STREQUAL "0" OR NOT output MATCHES "Entered at EL${ENTRY_EL}" OR
       NOT output MATCHES "PASS: ThreadX tick, eight threads and preemption")
    message(FATAL_ERROR "Expected the EL${ENTRY_EL} ThreadX self-check to pass, got ${status}")
elseif(CHECK_FP AND NOT output MATCHES "Floating-point context survived preemption")
    message(FATAL_ERROR "The guest did not report the floating-point check")
elseif(CORES GREATER 1 AND NOT output MATCHES "All four cores ran threads and a preemption SGI was taken")
    message(FATAL_ERROR "The guest did not report per-core progress and an inter-core interrupt")
endif()
