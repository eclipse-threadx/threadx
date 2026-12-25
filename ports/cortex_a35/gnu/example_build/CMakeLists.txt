# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

option(TX_ARMV8A_EXAMPLE_FP "Verify floating-point context across preemption" OFF)
option(TX_ARMV8A_EXAMPLE_MASK_TIMER "Mask the timer interrupt to verify the failure path" OFF)
option(TX_ARMV8A_EXAMPLE_TESTS "Register QEMU tests with CTest" ON)

add_executable(threadx_qemu.elf boot.S vectors.S registers.S
    mmu.c gic.c timer.c uart.c demo.c)
set_target_properties(threadx_qemu.elf PROPERTIES
    C_STANDARD 99 C_STANDARD_REQUIRED YES C_EXTENSIONS NO)
target_compile_definitions(threadx_qemu.elf PRIVATE EL1)
target_compile_options(threadx_qemu.elf PRIVATE
    $<$<COMPILE_LANGUAGE:C>:-ffreestanding;-mgeneral-regs-only;-mno-outline-atomics;-Wall;-Wextra;-Werror>)
target_link_libraries(threadx_qemu.elf PRIVATE azrtos::threadx)
target_link_options(threadx_qemu.elf PRIVATE -nostdlib
    -Wl,--fatal-warnings,--build-id=none "-T${CMAKE_CURRENT_SOURCE_DIR}/example.ld")
set_property(TARGET threadx_qemu.elf APPEND PROPERTY
    LINK_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/example.ld")

set(example_cores 1)
if(THREADX_SMP)
    set(example_cores 4)
    target_sources(threadx_qemu.elf PRIVATE smp_boot.S)
    target_compile_definitions(threadx_qemu.elf PRIVATE EXAMPLE_SMP)
endif()

if(TX_ARMV8A_EXAMPLE_FP)
    target_compile_definitions(threadx_qemu.elf PRIVATE ENABLE_ARM_FP)
    target_compile_definitions(threadx PRIVATE ENABLE_ARM_FP)
endif()
if(TX_ARMV8A_EXAMPLE_MASK_TIMER)
    target_compile_definitions(threadx_qemu.elf PRIVATE EXAMPLE_MASK_TIMER)
endif()

if(TX_ARMV8A_EXAMPLE_TESTS)
    find_program(QEMU_AARCH64 qemu-system-aarch64)
    if(NOT QEMU_AARCH64)
        message(FATAL_ERROR "qemu-system-aarch64 is required to run the example tests")
    endif()
    set(qemu_cpu ${CMAKE_SYSTEM_PROCESSOR})
    set(test_core ${THREADX_ARCH})
    if(THREADX_ARCH STREQUAL "cortex_a34")
        set(qemu_cpu cortex-a35)
    elseif(THREADX_ARCH STREQUAL "cortex_a73")
        set(qemu_cpu cortex-a72)
    elseif(THREADX_ARCH MATCHES "^cortex_a(65|65ae|75|76ae|77|78)$")
        set(qemu_cpu cortex-a76)
    endif()
    if(THREADX_SMP)
        string(APPEND test_core "_smp")
    endif()
    if(NOT qemu_cpu STREQUAL CMAKE_SYSTEM_PROCESSOR)
        string(REPLACE "-" "_" substitute "${qemu_cpu}")
        string(APPEND test_core "_on_${substitute}")
    endif()
    if(TX_ARMV8A_EXAMPLE_FP)
        string(APPEND test_core "_fp")
    endif()

    set(entry_levels 1)
    if(THREADX_ARCH STREQUAL "cortex_a53" AND NOT TX_ARMV8A_EXAMPLE_MASK_TIMER)
        list(APPEND entry_levels 2)
    endif()
    set(run_example "${CMAKE_COMMAND}" "-DQEMU=${QEMU_AARCH64}" "-DCPU=${qemu_cpu}"
        "-DCORES=${example_cores}" "-DIMAGE=$<TARGET_FILE:threadx_qemu.elf>"
        "-DMASK_TIMER=${TX_ARMV8A_EXAMPLE_MASK_TIMER}" "-DCHECK_FP=${TX_ARMV8A_EXAMPLE_FP}")
    foreach(entry IN LISTS entry_levels)
        set(test_name "${test_core}_qemu_el${entry}")
        if(TX_ARMV8A_EXAMPLE_MASK_TIMER)
            string(APPEND test_name "_masked_timer")
        endif()
        add_test(NAME "${test_name}"
            COMMAND ${run_example} "-DENTRY_EL=${entry}"
                -P "${CMAKE_CURRENT_SOURCE_DIR}/run.cmake")
        set_tests_properties("${test_name}" PROPERTIES TIMEOUT 15)
    endforeach()
    if(THREADX_ARCH STREQUAL "cortex_a53" AND
       NOT TX_ARMV8A_EXAMPLE_FP AND NOT TX_ARMV8A_EXAMPLE_MASK_TIMER)
        add_test(NAME "${test_core}_qemu_el1_no_semihosting"
            COMMAND ${run_example} -DENTRY_EL=1 -DNO_SEMIHOSTING=ON
                -P "${CMAKE_CURRENT_SOURCE_DIR}/run.cmake")
        set_tests_properties("${test_core}_qemu_el1_no_semihosting" PROPERTIES TIMEOUT 8)
    endif()
endif()
