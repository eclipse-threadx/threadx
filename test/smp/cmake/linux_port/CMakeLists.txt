# Portions of this file were generated with AI assistance.

cmake_minimum_required(VERSION 3.13 FATAL_ERROR)

project(linux_port_test LANGUAGES C)

set(SOURCE_DIR ${CMAKE_CURRENT_LIST_DIR}/../../../tx/linux_port)

# Port-level tests for the SMP Linux simulator, shared with the single-core tree.
add_executable(tx_linux_errno_preservation
               ${SOURCE_DIR}/threadx_linux_errno_preservation_test.c
               ${CMAKE_CURRENT_LIST_DIR}/../samples/fake.c)
target_link_libraries(tx_linux_errno_preservation PRIVATE azrtos::threadx_smp)
add_test(${CMAKE_BUILD_TYPE}::threadx_linux_errno_preservation_test tx_linux_errno_preservation)
