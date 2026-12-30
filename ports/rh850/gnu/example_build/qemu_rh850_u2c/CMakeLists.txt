# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT

include(${CMAKE_CURRENT_LIST_DIR}/board_sources.cmake)
set(U2C_THREADX_DIR ${CMAKE_CURRENT_LIST_DIR}/../../../../..)

find_program(RH850_QEMU NAMES qemu-system-rh850)
if(NOT RH850_QEMU)
    message(STATUS "qemu-system-rh850 not found; the rh850:: tests are not added")
endif()

function(rh850_example name)
    add_executable(${name}.elf
        ${RH850_U2C_SOURCES}
        ${RH850_U2C_DIR}/libc_locks.c
        ${RH850_U2C_DIR}/test_common.c
        ${ARGN}
    )
    target_include_directories(${name}.elf PRIVATE ${RH850_U2C_DIR})
    target_compile_definitions(${name}.elf PRIVATE ${RH850_U2C_DEFINITIONS})
    target_compile_options(${name}.elf PRIVATE
        -Wall -Wextra -Werror -ffunction-sections -fdata-sections -fno-common)
    target_link_libraries(${name}.elf PRIVATE threadx)
    target_link_options(${name}.elf PRIVATE ${RH850_U2C_LINK_OPTIONS}
        -Wl,-Map=${name}.map)
    if(RH850_QEMU)
        add_test(NAME rh850::${name}
            COMMAND ${RH850_QEMU} ${RH850_U2C_QEMU_ARGS} -kernel $<TARGET_FILE:${name}.elf>)
        set_tests_properties(rh850::${name} PROPERTIES
            TIMEOUT 60 PASS_REGULAR_EXPRESSION "${name} pass"
            FAIL_REGULAR_EXPRESSION "FAIL")
    endif()
endfunction()

rh850_example(demo_threadx
    ${RH850_U2C_DIR}/demo_monitor.c
    ${U2C_THREADX_DIR}/samples/demo_threadx.c
)
set_source_files_properties(${U2C_THREADX_DIR}/samples/demo_threadx.c PROPERTIES
    COMPILE_DEFINITIONS "main=demo_main;tx_application_define=demo_application_define"
    COMPILE_OPTIONS "-Wno-unused-parameter;-Wno-return-type")

# Build with -DTX_RH850_MAX_IPL=4 to test a PLMR stricter than TX_DISABLE
rh850_example(mask_posture ${RH850_U2C_DIR}/mask_posture.c)
rh850_example(nesting ${RH850_U2C_DIR}/nesting.c)
rh850_example(idle_nest ${RH850_U2C_DIR}/idle_nest.c)
if(NOT TX_RH850_LOW_POWER)
    target_sources(idle_nest.elf PRIVATE ${RH850_U2C_DIR}/idle_wake_entry.S)
    target_compile_definitions(idle_nest.elf PRIVATE IDLE_NEST_DIRECT_WAKE
        RH850_EIINT_VECTOR=rh850_idle_wake_entry)
endif()
rh850_example(irq_preempt ${RH850_U2C_DIR}/irq_preempt.c)

if(NOT RH850_FLOAT STREQUAL "soft")
    rh850_example(fpu_switch ${RH850_U2C_DIR}/fpu_switch.c)
    rh850_example(fpu_fpi ${RH850_U2C_DIR}/fpu_fpi.c)
    rh850_example(fpu_fpi_nest ${RH850_U2C_DIR}/fpu_fpi.c)
    target_compile_definitions(fpu_fpi_nest.elf PRIVATE FPI_NESTED)
    rh850_example(fpu_fpi_switch ${RH850_U2C_DIR}/fpu_fpi.c)
    target_compile_definitions(fpu_fpi_switch.elf PRIVATE FPI_SWITCH)
    foreach(t fpu_fpi fpu_fpi_nest fpu_fpi_switch)
        target_link_options(${t}.elf PRIVATE -Wl,--wrap=rh850_fault)
    endforeach()
    if(RH850_QEMU)
        set_tests_properties(rh850::fpu_fpi_nest rh850::fpu_fpi_switch PROPERTIES
            PASS_REGULAR_EXPRESSION "fpu_fpi pass")
    endif()
endif()
