##############################################################################
# Copyright (c) 2026 safecubed GmbH
# Copyright (c) 2026 Eclipse ThreadX contributors
#
# This program and the accompanying materials are made available under the
# terms of the MIT License which is available at
# https://opensource.org/licenses/MIT.
#
# SPDX-License-Identifier: MIT
##############################################################################

# Portions of this file were generated with AI assistance.

cmake_minimum_required(VERSION 3.13 FATAL_ERROR)

project(tricore_tc1_6_2_regression_test LANGUAGES C)

set(SOURCE_DIR ${CMAKE_CURRENT_LIST_DIR}/../../../regression)
set(BSP_DIR ${CMAKE_CURRENT_LIST_DIR}/../bsp)
set(EXAMPLE_DIR ${CMAKE_CURRENT_LIST_DIR}/../../../../../ports/tricore_tc1_6_2/gnu/example_build)
set(PORT_SOURCE_DIR ${CMAKE_CURRENT_LIST_DIR}/../../../../../ports/tricore_tc1_6_2/gnu/src)
set(LINKER_SCRIPT ${EXAMPLE_DIR}/sample_threadx.ld)

# Tests that are not in the table test_control_tests[] of testcontrol.c.
set(separate_test_cases
    ${SOURCE_DIR}/threadx_thread_misaligned_stack_test.c
    ${SOURCE_DIR}/threadx_trace_entry_update_test.c)

# Defines main() and the variables of testcontrol.c.
set(standalone_test_case ${SOURCE_DIR}/threadx_initialize_kernel_setup_test.c)

# Defines main() and requires TX_ENABLE_POINTER_CONTEXT, which no configuration
# sets.
set(excluded_test_case ${SOURCE_DIR}/threadx_pointer_callback_test.c)

# testcontrol.c runs every test of its table test_control_tests[] in one
# image, so all other test files are linked.
file(GLOB regression_test_cases ${SOURCE_DIR}/threadx_*.c)
list(REMOVE_ITEM regression_test_cases
    ${separate_test_cases}
    ${standalone_test_case}
    ${excluded_test_case})

# The default test memories do not fit the RAM of the TC375.
set(TESTCONTROL_SOURCE ${SOURCE_DIR}/testcontrol.c)
set_source_files_properties(${TESTCONTROL_SOURCE} PROPERTIES
    COMPILE_DEFINITIONS
        "main=tx_regression_main;TEST_CONTROL_MEMORY_SIZE=0x6000;TESTS_MEMORY_SIZE=0x1C000;TEST_MEMORY_PLACEMENT=__attribute__((section(\".bss_cpu1\")))")

set(WEAK_DEFAULTS_SOURCE ${CMAKE_CURRENT_LIST_DIR}/../../../../shared/regression/testcontrol_weak_defaults.c)

# The kernel and the port call into these utilities when the option is set.
set(UTILITY_DIR ${CMAKE_CURRENT_LIST_DIR}/../../../../../utility)
set(utility_sources)
if("-DTX_EXECUTION_PROFILE_ENABLE" IN_LIST ${CMAKE_BUILD_TYPE})
    list(APPEND utility_sources ${UTILITY_DIR}/execution_profile_kit/tx_execution_profile.c)
endif()

if(TX_TRICORE_COVERAGE AND utility_sources)
    set_source_files_properties(${utility_sources} PROPERTIES COMPILE_OPTIONS --coverage)
endif()

# Links an image of the given BSP library, the ThreadX library and the given
# sources, and writes <name>.elf, <name>.hex and <name>.map.
function(tricore_test_image name bsp)
    add_executable(${name}
        ${ARGN}
        ${WEAK_DEFAULTS_SOURCE}
        ${utility_sources})
    target_include_directories(${name} PRIVATE ${SOURCE_DIR})
    # The BSP overrides write() of libos, so the whole BSP library is linked.
    target_link_libraries(${name} PRIVATE
        -Wl,--whole-archive ${bsp} -Wl,--no-whole-archive
        azrtos::threadx)
    target_link_options(${name} PRIVATE
        "SHELL:-T \"${LINKER_SCRIPT}\""
        -Wl,--nmagic
        -Wl,-Map=${CMAKE_CURRENT_BINARY_DIR}/${name}.map)
    set_target_properties(${name} PROPERTIES SUFFIX ".elf"
        LINK_DEPENDS "${LINKER_SCRIPT}")
    # The linker may then use FCALL instead of CALL in the system call trap entry.
    if(CMAKE_BUILD_TYPE STREQUAL "release_no_gc_build")
        target_link_options(${name} PRIVATE -Wl,--no-gc-sections)
    endif()
    if(TX_TRICORE_COVERAGE)
        target_link_options(${name} PRIVATE --coverage)
    endif()

    add_custom_command(TARGET ${name} POST_BUILD
        COMMAND ${OBJCOPY} -O ihex
                $<TARGET_FILE:${name}> ${CMAKE_CURRENT_BINARY_DIR}/${name}.hex
        COMMAND ${SIZE} $<TARGET_FILE:${name}>
        VERBATIM)
endfunction()

tricore_test_image(regression aurix_lite_kit_v2_bsp
    ${TESTCONTROL_SOURCE} ${regression_test_cases})

# Each separate test is an image of its own, named after its file. With CTEST,
# testcontrol.c runs only the test entry test_application_define.
foreach(separate_test_case ${separate_test_cases})
    get_filename_component(separate_test_name ${separate_test_case} NAME_WE)
    string(REGEX REPLACE "^threadx_(.*)_test$" "\\1" separate_test_name ${separate_test_name})
    tricore_test_image(${separate_test_name} aurix_lite_kit_v2_bsp
        ${TESTCONTROL_SOURCE} ${separate_test_case})
    target_compile_definitions(${separate_test_name} PRIVATE CTEST)
endforeach()

# The BSP provides main() and calls tx_regression_main(). external_exit()
# prints the exit code. The timer interrupt of aurix_lite_kit_v2_bsp requires
# test_interrupt_dispatch() of testcontrol.c, so the image links the BSP with
# the low-level initialisation of the example.
tricore_test_image(initialize_kernel_setup aurix_lite_kit_v2_example_bsp
    ${standalone_test_case})
target_compile_definitions(initialize_kernel_setup PRIVATE
    main=tx_regression_main
    exit=external_exit)

# Each test of the port, threadx_tricore_<name>_test.c, is an image of its
# own, tricore_<name>.elf. With CTEST, testcontrol.c runs only the test
# entry test_application_define. A port test may replace weak functions of
# the port, which the regression image shall keep. The images link the
# low-level initialisation of the example.
file(GLOB port_test_cases ${CMAKE_CURRENT_LIST_DIR}/threadx_tricore_*_test.c)
if(NOT "-DTX_EXECUTION_PROFILE_ENABLE" IN_LIST ${CMAKE_BUILD_TYPE})
    list(FILTER port_test_cases EXCLUDE REGEX "threadx_tricore_execution_profile_test")
endif()
foreach(port_test_case ${port_test_cases})
    get_filename_component(port_test_name ${port_test_case} NAME_WE)
    string(REGEX REPLACE "^threadx_(.*)_test$" "\\1" port_test_name ${port_test_name})
    tricore_test_image(${port_test_name} aurix_lite_kit_v2_example_bsp
        ${TESTCONTROL_SOURCE} ${port_test_case})
    target_compile_definitions(${port_test_name} PRIVATE CTEST)
    # tx_port_tricore.h of the port.
    target_include_directories(${port_test_name} PRIVATE ${PORT_SOURCE_DIR})
endforeach()
