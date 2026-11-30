# Copyright (c) 2026 Eclipse ThreadX contributors
# SPDX-License-Identifier: MIT
# Portions of this file were generated with AI assistance.

set(repository ${CMAKE_CURRENT_LIST_DIR}/../../../..)
set(common_includes ${repository}/common/inc ${repository}/ports/linux/gnu/inc)
set(common_smp_includes ${repository}/common_smp/inc ${repository}/ports_smp/linux/gnu/inc)

# Each target supplies its own safety options and uses the normal timer creation path.
add_compile_options(-UTX_REGRESSION_TEST
                    -UTX_SAFETY_CRITICAL
                    -UTX_SAFETY_CRITICAL_BUILD_CHECK
                    -UTX_SAFETY_CRITICAL_EXCEPTION_ENABLE)

function(add_safety_critical_configuration name option build_check exceptions)
  if(build_check)
    set(profile_options -DTX_ENABLE_STACK_CHECKING
                        -DTX_ENABLE_EVENT_TRACE
                        -DTX_DISABLE_NOTIFY_CALLBACKS)
  else()
    set(profile_options -DTX_DISABLE_ERROR_CHECKING)
  endif()

  # Compile the real kernel entry point, including its default handler where enabled.
  foreach(kernel IN ITEMS common common_smp)
    set(target safety_critical_${name}_${kernel})
    add_library(${target} OBJECT
                configuration.c
                ${repository}/${kernel}/src/tx_initialize_kernel_enter.c)
    target_include_directories(${target} PRIVATE ${${kernel}_includes})
    target_compile_options(${target} PRIVATE -D${option} ${profile_options}
                                               -ffunction-sections -Werror=unused-parameter)
    target_compile_definitions(${target} PRIVATE EXPECT_BUILD_CHECK=${build_check}
                                                EXPECT_EXCEPTIONS=${exceptions})
  endforeach()

  # The single-core timer initializer has an error return to check and can retry
  # if the application-supplied handler returns.
  set(target safety_critical_${name}_timer)
  add_executable(${target} timer_initialize.c ${repository}/common/src/tx_timer_initialize.c)
  target_include_directories(${target} PRIVATE ${common_includes})
  target_compile_options(${target} PRIVATE -D${option})
  target_compile_definitions(${target} PRIVATE EXPECT_EXCEPTIONS=${exceptions})
  add_test(NAME ${target} COMMAND ${target})
  set_tests_properties(${target} PROPERTIES TIMEOUT 5)
endfunction()

add_safety_critical_configuration(checks_only TX_SAFETY_CRITICAL_BUILD_CHECK 1 0)
add_safety_critical_configuration(exceptions_only TX_SAFETY_CRITICAL_EXCEPTION_ENABLE 0 1)
add_safety_critical_configuration(legacy TX_SAFETY_CRITICAL 1 1)

# Link and exercise the default handler compiled from each kernel's entry point.
find_package(Threads REQUIRED)
foreach(kernel IN ITEMS common common_smp)
  set(target safety_critical_default_${kernel})
  add_executable(${target} default_exception.c $<TARGET_OBJECTS:safety_critical_exceptions_only_${kernel}>)
  target_include_directories(${target} PRIVATE ${${kernel}_includes})
  target_compile_options(${target} PRIVATE -DTX_SAFETY_CRITICAL_EXCEPTION_ENABLE -DTX_DISABLE_ERROR_CHECKING)
  target_link_libraries(${target} PRIVATE Threads::Threads)
  target_link_options(${target} PRIVATE -Wl,--gc-sections)
  add_test(NAME ${target} COMMAND ${target})
  set_tests_properties(${target} PROPERTIES TIMEOUT 5)
endforeach()

# Check that the header rejects disabled error checking for each guarded configuration.
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
foreach(kernel IN ITEMS common common_smp)
  foreach(option IN ITEMS TX_SAFETY_CRITICAL_BUILD_CHECK TX_SAFETY_CRITICAL)
    try_compile(accepted "${CMAKE_CURRENT_BINARY_DIR}/${kernel}-${option}"
                "${CMAKE_CURRENT_LIST_DIR}/configuration.c"
                CMAKE_FLAGS "-DINCLUDE_DIRECTORIES:STRING=${${kernel}_includes}"
                COMPILE_DEFINITIONS -D${option} -DTX_DISABLE_ERROR_CHECKING
                OUTPUT_VARIABLE diagnostic)
    if(accepted OR NOT diagnostic MATCHES "TX_DISABLE_ERROR_CHECKING must not be defined")
      message(FATAL_ERROR "${kernel}: ${option} must reject TX_DISABLE_ERROR_CHECKING\n${diagnostic}")
    endif()
    unset(accepted CACHE)
  endforeach()
endforeach()
