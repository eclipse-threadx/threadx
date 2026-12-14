# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

cmake_minimum_required(VERSION 3.13)
project(threadx_a53_module_mmu LANGUAGES C ASM)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

set(mmu_dir ${CMAKE_CURRENT_LIST_DIR}/../../../../ports_module/cortex_a53/gnu/mmu)
set(image_linker_script ${CMAKE_CURRENT_LIST_DIR}/image.ld)

find_package(Python3 REQUIRED COMPONENTS Interpreter)
find_program(QEMU_SYSTEM_AARCH64 qemu-system-aarch64)
if(NOT QEMU_SYSTEM_AARCH64)
  message(FATAL_ERROR "qemu-system-aarch64 is required to run the Cortex-A53 EL0 test")
endif()

enable_testing()

function(add_a53_mmu_image machine base)
  set(image test_a53_module_mmu_${machine}.elf)
  add_executable(${image} test_a53_module_mmu.c start.S ${mmu_dir}/txm_a53_mmu.c)
  target_include_directories(${image} PRIVATE ${mmu_dir})
  target_compile_options(${image} PRIVATE -O2 -ffreestanding -mgeneral-regs-only -Wall -Wextra -Werror)
  target_link_options(${image} PRIVATE
    -nostdlib -Wl,--build-id=none -Wl,--defsym,image_base=${base} -T${image_linker_script})
  set_target_properties(${image} PROPERTIES LINK_DEPENDS ${image_linker_script})
  add_test(NAME cortex_a53::test_module_mmu_${machine}
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_LIST_DIR}/../module_qemu/run_qemu_test.py
            --qemu ${QEMU_SYSTEM_AARCH64} --machine ${machine} ${ARGN} --timeout 10
            --elf $<TARGET_FILE:${image}>)
endfunction()

add_a53_mmu_image(virt 0x40080000 --cpu cortex-a53)
add_a53_mmu_image(raspi3b 0x00080000)
