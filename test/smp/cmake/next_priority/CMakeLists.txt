# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT

get_filename_component(THREADX_SOURCE "${CMAKE_CURRENT_LIST_DIR}/../../../.." ABSOLUTE)

foreach(implementation inline out_of_line)
    set(test_target smp_next_priority_${implementation})
    add_executable(${test_target} next_priority.c)
    target_include_directories(${test_target} PRIVATE
        "${THREADX_SOURCE}/common_smp/inc"
        "${THREADX_SOURCE}/ports_smp/linux/gnu/inc")
    target_compile_definitions(${test_target} PRIVATE _GNU_SOURCE)

    # Use a 32-bit priority map. Trap mode avoids a multilib libubsan dependency.
    target_compile_options(${test_target} PRIVATE -UTX_MAX_PRIORITIES -DTX_MAX_PRIORITIES=32
        -fsanitize=shift -fsanitize-undefined-trap-on-error -ffunction-sections -fdata-sections)
    target_link_options(${test_target} PRIVATE -Wl,--gc-sections)

    if(implementation STREQUAL "inline")
        target_compile_definitions(${test_target} PRIVATE TX_TEST_INLINE_PRIORITY_FIND)
    else()
        target_sources(${test_target} PRIVATE
            "${THREADX_SOURCE}/common_smp/src/tx_thread_smp_utilities.c")
    endif()
    add_test(NAME ${test_target} COMMAND ${test_target})
endforeach()
