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

if(NOT RH850_FLOAT STREQUAL "soft")
    rh850_example(fpu_switch ${RH850_U2C_DIR}/fpu_switch.c)
endif()
