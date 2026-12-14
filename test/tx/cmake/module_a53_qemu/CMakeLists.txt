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

function(add_a53_lifecycle_target image scenario base)
  set(script "${CMAKE_CURRENT_LIST_DIR}/lifecycle.ld")
  add_executable(${image} lifecycle_boot.S lifecycle_module.S test_a53_lifecycle.c)
  target_link_libraries(${image} PRIVATE threadx_a53_el0)
  target_compile_definitions(${image} PRIVATE A53_TEST_CASE=${scenario})
  target_compile_options(${image} PRIVATE -Wall -Wextra -Werror)
  target_link_options(${image} PRIVATE
    -nostartfiles -Wl,--build-id=none -Wl,--defsym,image_base=${base} -T${script})
  set_target_properties(${image} PROPERTIES LINK_DEPENDS ${script})
endfunction()

function(add_a53_lifecycle_case test_name scenario)
  set(image ${test_name}.elf)
  add_a53_lifecycle_target(${image} ${scenario} 0x40080000)
  add_test(NAME cortex_a53::${test_name}
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_LIST_DIR}/../module_qemu/run_qemu_test.py
            --qemu ${QEMU_SYSTEM_AARCH64} --machine virt,gic-version=2 --cpu cortex-a53 --timeout 10
            --elf $<TARGET_FILE:${image}>)
endfunction()

function(add_a53_pi3_tests)
  set(qemu_elf test_module_lifecycle_pi3_qemu.elf)
  set(board_elf test_module_lifecycle_pi3_board.elf)
  foreach(image IN ITEMS ${qemu_elf} ${board_elf})
    add_a53_lifecycle_target(${image} TEST_LIFECYCLE 0x00080000)
    target_sources(${image} PRIVATE lifecycle_pi3.c)
    target_compile_definitions(${image} PRIVATE A53_BOARD_PI3)
  endforeach()
  target_compile_definitions(${qemu_elf} PRIVATE A53_PI3_QEMU_EXIT)

  set(qemu_raw "${CMAKE_CURRENT_BINARY_DIR}/threadx-a53-qemu.img")
  set(board_raw "${CMAKE_CURRENT_BINARY_DIR}/pi3-firmware/threadx-a53.img")
  configure_file(pi3_config.txt pi3-firmware/config.txt COPYONLY)
  add_custom_command(OUTPUT "${qemu_raw}"
    COMMAND ${CMAKE_OBJCOPY} -O binary $<TARGET_FILE:${qemu_elf}> "${qemu_raw}"
    DEPENDS ${qemu_elf} VERBATIM)
  add_custom_command(OUTPUT "${board_raw}"
    COMMAND ${CMAKE_OBJCOPY} -O binary $<TARGET_FILE:${board_elf}> "${board_raw}"
    DEPENDS ${board_elf} VERBATIM)
  add_custom_target(a53_pi3_images ALL DEPENDS "${qemu_raw}" "${board_raw}")

  add_test(NAME cortex_a53::test_module_lifecycle_raspi3b
    COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_LIST_DIR}/../module_qemu/run_qemu_test.py
            --qemu ${QEMU_SYSTEM_AARCH64} --machine raspi3b --uart --timeout 10 --elf "${qemu_raw}")
endfunction()

function(add_a53_lifecycle_image)
  get_filename_component(repo "${CMAKE_CURRENT_LIST_DIR}/../../../.." ABSOLUTE)
  set(el0 "${mmu_dir}/../el0")
  set(base_port "${repo}/ports/cortex_a53/gnu/src")
  set(PROJECT_NAME threadx_a53_el0)
  add_library(${PROJECT_NAME} STATIC
    ${el0}/txm_a53_context.S
    ${el0}/txm_a53_roots.c
    ${el0}/txm_a53_scheduler.c
    ${mmu_dir}/txm_a53_mmu.c
    ${base_port}/tx_thread_interrupt_control.S
    ${base_port}/tx_thread_interrupt_disable.S
    ${base_port}/tx_thread_interrupt_restore.S
    ${base_port}/tx_timer_interrupt.S)
  add_library(azrtos::threadx ALIAS ${PROJECT_NAME})
  target_include_directories(${PROJECT_NAME} PUBLIC ${el0} ${mmu_dir})
  target_compile_options(${PROJECT_NAME} PUBLIC -O2 -ffreestanding -mgeneral-regs-only)
  target_compile_definitions(${PROJECT_NAME} PUBLIC TX_TIMER_PROCESS_IN_ISR)
  add_subdirectory("${repo}/common" lifecycle_kernel)
  add_subdirectory("${repo}/common_modules/module_manager" lifecycle_manager)

  add_a53_lifecycle_case(test_module_lifecycle_virt TEST_LIFECYCLE)
  add_a53_lifecycle_case(test_module_table_pressure TEST_TABLE_PRESSURE)
  add_a53_lifecycle_case(test_schedule_without_thread TEST_NO_CURRENT_THREAD)
  add_a53_lifecycle_case(test_module_call_from_el1 TEST_RESIDENT_SVC)
  add_a53_lifecycle_case(test_el0_without_module TEST_UNOWNED_EL0)
  add_a53_lifecycle_case(test_dispatch_without_module_root TEST_UNMAPPED_MODULE)
  add_a53_lifecycle_case(test_unload_without_module_root TEST_UNOWNED_ROOT)
  add_a53_pi3_tests()
endfunction()

add_a53_lifecycle_image()
