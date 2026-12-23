# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

set(virtualization off)
if(ENTRY_EL EQUAL 2)
    set(virtualization on)
endif()

execute_process(COMMAND "${QEMU}" -accel tcg -machine "virt,gic-version=3,virtualization=${virtualization}"
    -cpu "${CPU}" -m 128M -smp 1 -nographic -monitor none -nic none
    -semihosting-config enable=on,target=native -kernel "${IMAGE}"
    RESULT_VARIABLE status OUTPUT_VARIABLE output ERROR_VARIABLE errors TIMEOUT 12)
message("${output}${errors}")

if(MASK_TIMER)
    if(NOT status STREQUAL "1" OR NOT output MATCHES "FAIL: timer did not preempt the register test")
        message(FATAL_ERROR "Expected a guest timer failure with status 1, got ${status}")
    endif()
elseif(NOT status STREQUAL "0" OR NOT output MATCHES "Entered at EL${ENTRY_EL}" OR
       NOT output MATCHES "PASS: ThreadX tick, eight threads and preemption")
    message(FATAL_ERROR "Expected the EL${ENTRY_EL} ThreadX self-check to pass, got ${status}")
elseif(CHECK_FP AND NOT output MATCHES "Floating-point context survived preemption")
    message(FATAL_ERROR "The guest did not report the floating-point check")
endif()
