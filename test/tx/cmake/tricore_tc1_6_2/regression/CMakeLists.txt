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

# testcontrol.c runs every test of its table test_control_tests[] in one
# image, so every test file is linked. threadx_initialize_kernel_setup_test.c
# provides its own main() and is not part of the table.
file(GLOB regression_test_cases ${SOURCE_DIR}/threadx_*.c)
list(REMOVE_ITEM regression_test_cases
    ${SOURCE_DIR}/threadx_initialize_kernel_setup_test.c)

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
        ${TESTCONTROL_SOURCE}
        ${ARGN}
        ${WEAK_DEFAULTS_SOURCE}
        ${utility_sources})
    target_include_directories(${name} PRIVATE ${SOURCE_DIR})
    # The BSP overrides write() of libos, so the whole BSP library is linked.
    target_link_libraries(${name} PRIVATE
        -Wl,--whole-archive ${bsp} -Wl,--no-whole-archive
        azrtos::threadx)
    target_link_options(${name} PRIVATE
        "SHELL:-T ${EXAMPLE_DIR}/Lcf_Gnuc_Tricore_Tc.lsl"
        -Wl,-Map=${CMAKE_CURRENT_BINARY_DIR}/${name}.map)
    set_target_properties(${name} PROPERTIES SUFFIX ".elf"
        LINK_DEPENDS ${EXAMPLE_DIR}/Lcf_Gnuc_Tricore_Tc.lsl)
    if(TX_TRICORE_COVERAGE)
        target_link_options(${name} PRIVATE --coverage)
    endif()

    add_custom_command(TARGET ${name} POST_BUILD
        COMMAND ${OBJCOPY} -O ihex
                $<TARGET_FILE:${name}> ${CMAKE_CURRENT_BINARY_DIR}/${name}.hex
        COMMAND ${SIZE} $<TARGET_FILE:${name}>
        VERBATIM)
endfunction()

tricore_test_image(regression aurix_lite_kit_v2_bsp ${regression_test_cases})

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
    tricore_test_image(${port_test_name} aurix_lite_kit_v2_example_bsp ${port_test_case})
    target_compile_definitions(${port_test_name} PRIVATE CTEST)
endforeach()
