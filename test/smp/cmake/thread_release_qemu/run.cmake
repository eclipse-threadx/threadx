# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT

file(GLOB stale_counters "${GCOV_DIRECTORY}/*.gcda")
if(stale_counters)
    file(REMOVE ${stale_counters})
endif()
execute_process(
    COMMAND "${QEMU}" -accel tcg,thread=multi -machine "${MACHINE}" -cpu "${CPU}" -smp 4
        -m 128M -nographic -monitor none -nic none
        -semihosting-config enable=on,target=native -kernel "${IMAGE}"
    RESULT_VARIABLE qemu_status OUTPUT_VARIABLE qemu_output ERROR_VARIABLE qemu_output
    TIMEOUT 30)
message(STATUS "${qemu_output}")
if(NOT qemu_status STREQUAL "0" OR
   NOT qemu_output MATCHES "PASS: delete and reset waited for the other core")
    message(FATAL_ERROR "The SMP thread release test failed (${qemu_status})")
endif()

# Require both outcomes of each new decision in the kernel.
function(check_branches unit pattern count)
    execute_process(
        COMMAND "${GCOV}" -b -c -t "${GCOV_DIRECTORY}/${unit}.c.gcno"
        RESULT_VARIABLE gcov_status OUTPUT_VARIABLE coverage ERROR_VARIABLE gcov_error)
    if(NOT gcov_status STREQUAL "0")
        message(FATAL_ERROR "Could not read the coverage of ${unit}\n${gcov_error}")
    endif()
    string(REGEX MATCH "${pattern}[^\n]*\n((branch|call) [^\n]*\n)+" branches "${coverage}")
    string(REGEX MATCHALL "branch +[0-9]+ taken [1-9]" taken "${branches}")
    list(LENGTH taken taken_count)
    if(NOT taken_count EQUAL count)
        message(FATAL_ERROR "Expected ${count} branch outcomes in ${unit}\n${branches}")
    endif()
    string(REGEX MATCH "^[^\n]*" decision "${branches}")
    message(STATUS "${unit}: ${taken_count} branch outcomes in ${decision}")
endfunction()

check_branches(tx_thread_delete "TX_THREAD_DELETE_PORT_COMPLETION" 4)
check_branches(tx_thread_reset "TX_THREAD_RESET_PORT_COMPLETION" 3)
check_branches(tx_thread_smp_utilities "while \\(\\*ready_ptr" 2)
check_branches(tx_thread_smp_utilities "if \\(core_found" 2)
check_branches(tx_thread_smp_utilities "for \\(core = [^\n]*TX_THREAD_SMP_MAX_CORES" 2)
check_branches(tx_thread_smp_utilities "if \\(current_ptr\\[core\\]" 2)
