# Portions of this file were generated with AI assistance.

cmake_minimum_required(VERSION 3.13 FATAL_ERROR)

project(linux_port_test LANGUAGES C)

set(SOURCE_DIR ${CMAKE_CURRENT_LIST_DIR}/../../linux_port)

# Port-level tests for the Linux simulator. They link the library the regression
# suite builds, and fake.c supplies the test hooks that TX_REGRESSION_TEST compiles
# into it.
add_executable(tx_linux_errno_preservation
               ${SOURCE_DIR}/threadx_linux_errno_preservation_test.c
               ${CMAKE_CURRENT_LIST_DIR}/../samples/fake.c)
target_link_libraries(tx_linux_errno_preservation PRIVATE azrtos::threadx)
add_test(${CMAKE_BUILD_TYPE}::threadx_linux_errno_preservation_test tx_linux_errno_preservation)
