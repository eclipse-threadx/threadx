# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

option(TX_ARMV7A_EXAMPLE_FP "Verify VFP context across preemption" OFF)
option(TX_ARMV7A_EXAMPLE_MASK_TIMER "Mask timer IRQs to verify the failure path" OFF)
option(TX_ARMV7A_EXAMPLE_TESTS "Register QEMU tests with CTest" ON)

set(example_machine "virt,gic-version=2,virtualization=off,secure=off")
set(example_cpu "${CMAKE_SYSTEM_PROCESSOR}")
set(example_board 0)
if(THREADX_ARCH MATCHES "^cortex_a(12|17)$")
    set(example_cpu cortex-a15)
elseif(THREADX_ARCH MATCHES "^cortex_a(5|9)$")
    set(example_machine "vexpress-a9,secure=off")
    set(example_cpu cortex-a9)
    set(example_board 1)
elseif(THREADX_ARCH STREQUAL "cortex_a8")
    set(example_machine realview-pb-a8)
    set(example_board 2)
endif()

add_executable(threadx_qemu.elf boot.S vectors.S tx_initialize_low_level.S
    registers.S mmu.c gic.c timer.c uart.c demo.c)
set_target_properties(threadx_qemu.elf PROPERTIES
    C_STANDARD 99 C_STANDARD_REQUIRED YES C_EXTENSIONS NO)
target_compile_definitions(threadx_qemu.elf PRIVATE EXAMPLE_BOARD=${example_board})
target_compile_options(threadx_qemu.elf PRIVATE
    $<$<COMPILE_LANGUAGE:C>:-ffreestanding;-mfloat-abi=soft;-Wall;-Wextra;-Werror>)
target_compile_options(threadx PRIVATE $<$<COMPILE_LANGUAGE:C>:-ffreestanding;-mfloat-abi=soft>)
# Some Armv7-A CPUs need a toolchain helper for unsigned integer division.
if(CMAKE_C_COMPILER_ID STREQUAL "GNU")
    target_link_libraries(threadx_qemu.elf PRIVATE azrtos::threadx gcc)
else()
    target_link_libraries(threadx_qemu.elf PRIVATE azrtos::threadx clang_rt.builtins)
endif()
set(example_linker_script "${CMAKE_CURRENT_SOURCE_DIR}/example.ld")
target_link_options(threadx_qemu.elf PRIVATE -nostdlib -mfloat-abi=soft
    -Wl,--fatal-warnings,--build-id=none,-z,noexecstack
    "-Wl,--defsym=example_board=${example_board}" "-T${example_linker_script}")
set_property(TARGET threadx_qemu.elf APPEND PROPERTY LINK_DEPENDS "${example_linker_script}")

if(TX_ARMV7A_EXAMPLE_FP)
    target_compile_definitions(threadx PRIVATE TX_ENABLE_VFP_SUPPORT)
    target_compile_definitions(threadx_qemu.elf PRIVATE TX_ENABLE_VFP_SUPPORT)
    foreach(target IN ITEMS threadx threadx_qemu.elf)
        target_compile_options(${target} PRIVATE
            $<$<COMPILE_LANGUAGE:ASM>:-mfpu=neon;-mfloat-abi=softfp>)
    endforeach()
endif()
if(TX_ARMV7A_EXAMPLE_MASK_TIMER)
    target_compile_definitions(threadx_qemu.elf PRIVATE EXAMPLE_MASK_TIMER)
endif()

if(TX_ARMV7A_EXAMPLE_TESTS)
    find_program(QEMU_ARM qemu-system-arm)
    if(NOT QEMU_ARM)
        message(FATAL_ERROR "qemu-system-arm is required to run the example tests")
    endif()
    set(test_name "${THREADX_ARCH}_qemu")
    if(NOT example_cpu STREQUAL CMAKE_SYSTEM_PROCESSOR)
        string(REPLACE "-" "_" substitute "${example_cpu}")
        string(APPEND test_name "_on_${substitute}")
    endif()
    if(TX_ARMV7A_EXAMPLE_FP)
        string(APPEND test_name "_fp")
    endif()
    if(TX_ARMV7A_EXAMPLE_MASK_TIMER)
        string(APPEND test_name "_masked_timer")
    endif()
    add_test(NAME "${test_name}"
        COMMAND "${CMAKE_COMMAND}"
            "-DQEMU=${QEMU_ARM}" "-DMACHINE=${example_machine}" "-DCPU=${example_cpu}"
            "-DIMAGE=$<TARGET_FILE:threadx_qemu.elf>"
            "-DMASK_TIMER=${TX_ARMV7A_EXAMPLE_MASK_TIMER}" "-DCHECK_FP=${TX_ARMV7A_EXAMPLE_FP}"
            -P "${CMAKE_CURRENT_SOURCE_DIR}/run.cmake")
    set_tests_properties("${test_name}" PROPERTIES TIMEOUT 15)
endif()
