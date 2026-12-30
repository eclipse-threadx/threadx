# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

option(TX_A35_MODULE_EXAMPLE_FP "Verify module floating-point preemption" ON)
option(TX_A35_MODULE_EXAMPLE_TESTS "Register the module example with CTest" ON)
set(TX_A35_MODULE_EXAMPLE_FAULT "" CACHE STRING "Select mask_timer, corrupt_preamble or skip_start")
set_property(CACHE TX_A35_MODULE_EXAMPLE_FAULT PROPERTY STRINGS "" mask_timer corrupt_preamble skip_start)

add_executable(threadx_module_manager_qemu.elf
    boot.S vectors.S low_level.S registers.S mmu.c gic.c timer.c uart.c manager.c)
target_link_libraries(threadx_module_manager_qemu.elf PRIVATE azrtos::threadx)

add_executable(threadx_sample_module.elf module.c module_init.S txm_module_preamble.S registers.S)
target_link_libraries(threadx_sample_module.elf PRIVATE azrtos::threadx_module_lib)

set(example_cores 1)
set(example_test_prefix cortex_a35_module)
if(THREADX_SMP)
    set(example_cores 4)
    set(example_test_prefix cortex_a35_smp_module)
    target_sources(threadx_module_manager_qemu.elf PRIVATE smp_boot.S)
    target_compile_definitions(threadx_module_manager_qemu.elf PRIVATE EXAMPLE_SMP)
    target_compile_definitions(threadx_sample_module.elf PRIVATE EXAMPLE_SMP)
endif()

foreach(image IN ITEMS threadx_module_manager_qemu.elf threadx_sample_module.elf)
    set_target_properties(${image} PROPERTIES C_STANDARD 99 C_STANDARD_REQUIRED YES C_EXTENSIONS NO)
    target_compile_options(${image} PRIVATE
        $<$<COMPILE_LANGUAGE:C>:-ffreestanding;-mgeneral-regs-only;-mno-outline-atomics;-Wall;-Wextra;-Werror>)
endforeach()

foreach(library IN ITEMS threadx threadx_module_lib)
    target_compile_definitions(${library} PRIVATE EL1 TXM_MODULE_OBJECT_DEALLOCATE_CALL_NOT_USED
        TXM_MODULE_OBJECT_POINTER_GET_CALL_NOT_USED)
    target_compile_options(${library} PRIVATE $<$<COMPILE_LANGUAGE:C>:-mgeneral-regs-only;-mno-outline-atomics>)
endforeach()
target_compile_definitions(threadx PRIVATE TXM_MODULE_MANAGER_ABSOLUTE_LOAD_CALL_NOT_USED)
if(TX_A35_MODULE_EXAMPLE_FP)
    foreach(target IN ITEMS threadx threadx_module_lib threadx_module_manager_qemu.elf threadx_sample_module.elf)
        target_compile_definitions(${target} PRIVATE ENABLE_ARM_FP)
    endforeach()
endif()

function(link_module_example image script)
    target_link_options(${image} PRIVATE -nostdlib -Wl,--fatal-warnings,--build-id=none
        "-L${CMAKE_CURRENT_SOURCE_DIR}" "-T${CMAKE_CURRENT_SOURCE_DIR}/${script}")
    set_property(TARGET ${image} APPEND PROPERTY LINK_DEPENDS
        "${CMAKE_CURRENT_SOURCE_DIR}/${script}" "${CMAKE_CURRENT_SOURCE_DIR}/layout.ld")
endfunction()
link_module_example(threadx_module_manager_qemu.elf manager.ld)
link_module_example(threadx_sample_module.elf module.ld)

if(TX_A35_MODULE_EXAMPLE_FAULT)
    if(NOT TX_A35_MODULE_EXAMPLE_FAULT MATCHES "^(mask_timer|corrupt_preamble|skip_start)$")
        message(FATAL_ERROR "Unsupported Cortex-A35 module example fault: ${TX_A35_MODULE_EXAMPLE_FAULT}")
    endif()
    string(TOUPPER "${TX_A35_MODULE_EXAMPLE_FAULT}" fault)
    target_compile_definitions(threadx_module_manager_qemu.elf PRIVATE "EXAMPLE_${fault}")
endif()

if(TX_A35_MODULE_EXAMPLE_TESTS)
    find_program(QEMU_AARCH64 qemu-system-aarch64)
    if(NOT QEMU_AARCH64)
        message(FATAL_ERROR "qemu-system-aarch64 is required to run the module example tests")
    endif()
    set(run_example "${CMAKE_COMMAND}" "-DQEMU=${QEMU_AARCH64}"
        "-DMANAGER=$<TARGET_FILE:threadx_module_manager_qemu.elf>"
        "-DMODULE=$<TARGET_FILE:threadx_sample_module.elf>"
        "-DCORES=${example_cores}" "-DFAULT=${TX_A35_MODULE_EXAMPLE_FAULT}"
        "-DCHECK_FP=${TX_A35_MODULE_EXAMPLE_FP}")
    foreach(entry IN ITEMS 1 2)
        foreach(semihosting IN ITEMS ON OFF)
            set(test_name "${example_test_prefix}_el${entry}_semihosting_${semihosting}")
            add_test(NAME "${test_name}" COMMAND ${run_example}
                "-DENTRY_EL=${entry}" "-DSEMIHOSTING=${semihosting}"
                -P "${CMAKE_CURRENT_SOURCE_DIR}/run.cmake")
            set_tests_properties("${test_name}" PROPERTIES TIMEOUT 16)
        endforeach()
    endforeach()
endif()
