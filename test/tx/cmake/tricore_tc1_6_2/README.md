# ThreadX regression test on the TriCore TC1.6.2 port

This directory builds the ThreadX regression suite in `test/tx/regression` for
the AURIX TC375 Lite Kit. 103 of the 107 tests of the suite run in one image:
`testcontrol.c` is built without `CTEST`, so its control thread runs every test
in `test_control_tests[]` one after the other. Three tests of the suite (see
[Separate tests](#separate-tests)) and the tests of the port (see
[Port tests](#port-tests)) run in images of their own.
`threadx_pointer_callback_test.c` is not built, because no configuration sets
`TX_ENABLE_POINTER_CONTEXT`. The test output goes to the UART of the Lite Kit.

## Requirements

- AURIX TC375 Lite Kit (TC375TP)
- AURIX GCC with `tricore-elf-gcc` on `PATH` (see [Compiler](#compiler))
- CMake 3.13 or later and Ninja; the coverage build needs CMake 3.18 or later
- A terminal on the virtual COM port of the Lite Kit: 115200 baud

## Compiler

The tests ran with the following AURIX GCC for Linux x86-64:

| Item         | Version                                                    |
|--------------|------------------------------------------------------------|
| Package      | AURIX GCC 03_2026 (`aurixgcc_03-2026_Linux_x86-x64`)       |
| GCC          | 11.3.1 20221230 (AURIX(tm) GCC - Built 2026-03-19 10:12:22) |
| Binutils     | 2.40.50.20230607                                           |
| C library    | newlib 4.2.0                                               |
| Start-up code| `lib/gcc/tricore-elf/11.3.1/crt0-tc38xx.o`                 |

Infineon provides the AURIX GCC for download at
<https://softwaretools.infineon.com/assets/com.ifx.tb.tool.aurixgcc>.
`tricore-elf-gcc --version` prints the GCC version and the build date of the
installed package. The download also offers a Windows package; `run.bat`
builds with it, but the tests ran only with the Linux package.

## Build

```bash
./run.sh build                      # default_build
./run.sh build trace_build          # one or more configurations
./run.sh build all                  # every configuration
```

On Windows, `run.bat` takes the same arguments:

```bat
run.bat build
run.bat build trace_build
run.bat build all
```

The configurations are those of `test/tx/cmake/CMakeLists.txt`:
`default_build`, `disable_notify_callbacks_build`, `stack_checking_build`,
`stack_checking_rand_fill_build`, `trace_build`, `misra_build` and
`misra_trace_build`. Five more configurations each set an option that has
code of its own in the port: `disable_inline_build` (`TX_DISABLE_INLINE`),
`port_use_ccpn_build` (`TX_PORT_USE_CCPN`), `timer_process_in_isr_build`
(`TX_TIMER_PROCESS_IN_ISR`), `not_interruptable_build`
(`TX_NOT_INTERRUPTABLE`) and `execution_profile_build`
(`TX_EXECUTION_PROFILE_ENABLE`, with `utility/execution_profile_kit`). Each
one builds into `build/<configuration>/regression/`:
`regression.elf`, `regression.map` and `regression.hex`.

`release_build`, `minsizerel_build` and `o3_build` set no option. The first
two compile with the flags of the build types Release (`-O2`) and MinSizeRel
(`-Os`) of `cmake/tricore_tc1_6_2.cmake`, `o3_build` compiles with `-O3`; all
other configurations compile with `-O0`. With `-O3`, the compiler inlines
`_tx_thread_csa_release` into `_tx_thread_stack_build`, so the check of the
first free CSA against `LCX` is tested. Of the other configurations, only
`release_no_gc_build` tests this check, because it calls the function with
`FCALL`.

`release_no_gc_build` is `release_build` linked without `--gc-sections`. The
linker may then use `FCALL`, which saves no upper context, instead of `CALL`
in the system call trap entry. The configuration tests this case only if the
following command shows `fcall`:

```bash
tricore-elf-objdump -d build/release_no_gc_build/regression/regression.elf \
    | grep 'call.*<_tx_thread_syscall_handler>'
```

In `execution_profile_build`, the scheduler calls
`_tx_execution_thread_enter()` and `_tx_execution_thread_exit()`, and the
timer interrupt calls `_tx_execution_isr_enter()` and
`_tx_execution_isr_exit()`. The regression suite does not read the measured
times; `threadx_tricore_execution_profile_test.c` does (see
[Port tests](#port-tests)).

The port does not support `TX_LOW_POWER` (section 9 of the port's
`readme_threadx.txt`), so no configuration sets it.

## Separate tests

Three tests of the suite are not in `test_control_tests[]`. Each one builds
into an image of its own in the same directory, with a `.elf`, a `.map` and a
`.hex` file:

| Image | Test | Build |
|-------|------|-------|
| `thread_misaligned_stack` | `threadx_thread_misaligned_stack_test.c` | `testcontrol.c` with `CTEST`, as for the port tests |
| `trace_entry_update` | `threadx_trace_entry_update_test.c` | `testcontrol.c` with `CTEST`, as for the port tests |
| `initialize_kernel_setup` | `threadx_initialize_kernel_setup_test.c` | Without `testcontrol.c`, whose variables the test defines itself; `main` is renamed to `tx_regression_main` and `exit` to `external_exit` |

`trace_entry_update` reaches the trace code that it tests only in
`trace_build` and `misra_trace_build`.

`thread_misaligned_stack` and `trace_entry_update` end with the same lines as
a port test image. `initialize_kernel_setup` prints no summary:

```
Running Initialize Kernel Setup Test................................ SUCCESS!
**** REGRESSION EXIT CODE 0 ****
```

## Port tests

Each test of the port, `regression/threadx_tricore_<name>_test.c`, builds into
an image of its own in the same directory: `tricore_<name>.elf`,
`tricore_<name>.map` and `tricore_<name>.hex`. `testcontrol.c` is built with
`CTEST` for these images and runs only the entry `test_application_define`
of the test. A port test may replace a weak function of the port, which the
regression image keeps. The images link `tx_initialize_low_level.c` of the
example, not the copy in `bsp/`.

| Test | Checks |
|------|--------|
| `threadx_tricore_syscall_hook_test.c` | `tx_port_tricore_syscall_hook` runs at a CCPN of at least `TX_PORT_TRICORE_DISPATCH_PRIORITY` and never lowers the CCPN of the calling thread; a hook that enables interrupts and makes a thread ready is not switched out before it returns |
| `threadx_tricore_timer_compare_test.c` | The ThreadX timer keeps running when the timer interrupt is so late that STM0 has passed the next compare or is about to reach it |
| `threadx_tricore_execution_profile_test.c` | The times of the execution profile kit are correct when interrupts nest, in a thread and in the idle loop; built only in `execution_profile_build` |
| `threadx_tricore_csa_depletion_test.c` | The setup of a thread succeeds with two CSAs left before `LCX`; with fewer, it raises the context list depletion trap (FCD) and does not return, even if the trap handler does |
| `threadx_tricore_interrupt_dispatch_test.c` | The dispatch interrupt and the end of a time slice do not switch out a thread that has disabled preemption; `_tx_thread_context_save` and `_tx_thread_context_restore` have no effect |
| `threadx_tricore_syscall_hook_default_test.c` | The weak default of `tx_port_tricore_syscall_hook` stops the CPU with interrupts disabled (checked by the debugger) |
| `threadx_tricore_csa_list_end_test.c` | The setup of a thread raises the free context list underflow trap (FCU, class 3, TIN 4) when the free context list ends after one CSA (checked by the debugger) |
| `threadx_tricore_csa_list_empty_test.c` | The setup of a thread raises FCU when the free context list is empty (checked by the debugger) |
| `threadx_tricore_undefined_interrupt_test.c` | An interrupt without a handler stops the CPU in its slot of the interrupt vector table (checked by the debugger) |

A port test image prints its result and ends with:

```
**** Testing Complete ****
**** Test Summary:  Tests Passed:  1   Tests Failed:  0    System Errors:   0
**** REGRESSION EXIT CODE 0 ****
```

Four port tests end with the CPU stopped instead, and the debugger checks the
result after the line `Running TriCore ... Test`. `tricore_syscall_hook_default.elf`
passes if the CPU stays in `tx_port_tricore_syscall_hook` with `ICR.IE` = 0
and `test_stop_id` is 1. `tricore_csa_list_end.elf` and
`tricore_csa_list_empty.elf` pass if the CPU stays in `tx_trap_error_hook`
with `ICR.IE` = 0, `test_trap_count` is 1, `test_trap_class` is 3 and
`test_trap_tin` is 4.
`tricore_undefined_interrupt.elf` passes if the CPU stays between
`__INTTAB_CPU0` + 0xC80 and `__INTTAB_CPU0` + 0xC9F with `ICR.IE` = 0 and
`ICR.CCPN` = 100. All four execute `DEBUG` in their loop, so a debugger with
debug events enabled halts there; resume once before saving the coverage
counters. `tricore_csa_depletion.elf` executes the `DEBUG` of
`_tx_thread_stack_build` several times; resume it until the test ends.

## Board support

The test runs on the example of the port in
`ports/tricore_tc1_6_2/gnu/example_build`, without a driver library. The
start-up code is `crt0-tc38xx.o` of the compiler, and the system runs from
the back-up clock of 100 MHz. `bsp/` adds:

- `tx_initialize_low_level.c`, a copy of the example's file whose timer
  interrupt calls `test_interrupt_dispatch()` before
  `_tx_timer_interrupt()`, as `test/tx/cmake` does for the Linux port. It
  also offsets each timer compare by a pseudo-random 0 to 255 STM ticks.
  Without the offset, the timer can stay in phase with a test loop that
  waits for the interrupt, and the test never ends.
- `main.c` replaces `main()` of the example's `sample_threadx.c`, which the
  test does not build. It initialises ASCLIN0 (P14.0, 115200 baud from the
  fast ASCLIN clock of 100 MHz), sends `printf` output to it through
  `write()`, provides `external_exit()` and starts the test control. It also
  replaces `_gettimeofday_r()`, because the `gettimeofday()` of the toolchain's
  libos always reports zero, so that `time()` counts seconds from reset on STM0
  and wall clock budgets in the regression tests expire.

The test links with the example's linker script `sample_threadx.ld`.
It places the section `.bss_cpu1` in DSPR1, and the start-up code clears it.

The build further changes the regression suite:

- `testcontrol.c` is compiled with `EXTERNAL_EXIT` and with `main` renamed to
  `tx_regression_main`. `regression/CMakeLists.txt` sets
  `TEST_CONTROL_MEMORY_SIZE` to 0x6000 bytes and `TESTS_MEMORY_SIZE` to
  0x1C000 bytes, and `TEST_MEMORY_PLACEMENT` places both arrays in DSPR1
  (`.bss_cpu1`). The default of 0x60000 bytes each does not fit the RAM of
  the TC375. The largest test uses about 94 KiB.

The CSA area of CPU0 (`__CSA_SIZE`, 16 KiB, in `sample_threadx.ld`)
holds the CSA chains of the 25 threads of the multi-level preemption
threshold test. With 8 KiB, that test runs out of free CSAs (FCX 0); 12 KiB
suffice.

## Expected output

The run takes about 5 seconds. Each test prints one line, and the run ends
with:

```
**** Testing Complete ****
**** Test Summary:  Tests Passed:  103   Tests Failed:  0    System Errors:   0
**** REGRESSION EXIT CODE 0 ****
```

`test_control_return()` prints `Running Queue Max Message Size Test (32)`
after every test. The line belongs to the test control, not to a failure.

## Coverage

`COVERAGE=1 ./run.sh build all` (on Windows `set COVERAGE=1` before
`run.bat`) builds every configuration with `TX_TRICORE_COVERAGE` into
`build/coverage/<configuration>/`. The ThreadX library and the utility
sources are compiled with `--coverage`, the test sources and the BSP are not.
`TX_TRICORE_COVERAGE_SKIP`, a regular expression, leaves library sources out.
The instrumented system timer thread needs a stack of 4096 bytes
(`TX_TIMER_THREAD_STACK_SIZE`). `o3_build` raises the inlining limit of the
compiler, so that it inlines `_tx_thread_csa_release` in spite of the
counters.

The `libgcov.a` of the AURIX GCC does not support a target without a file
system. `bsp/tx_gcov.c` replaces `__gcov_init`, `__gcov_merge_add` and
`__gcov_exit`; it only records the `gcov_info` records in `tx_gcov_info`, and
the counters stay in DSPR0. A run is evaluated with a debugger:

1. Run `regression.elf`, and each of the other images, to a breakpoint on
   `external_exit`.
   `test_control_failed_tests` and `test_control_system_errors` shall be 0.
   The four port tests that stop the CPU do not reach `external_exit`; they
   end in their loop (see [Port tests](#port-tests)).
2. Save DSPR0, for example with TRACE32:
   `Data.SAVE.Binary dspr0.bin D:0x70000000++0x3BFFF`.
3. Write the `.gcda` files from the dump and the ELF file with a host tool
   that reads the `tx_gcov_count` records of `tx_gcov_info` (GCC 11 layout).
   The counters of several images are summed.
4. Report with gcovr and `--gcov-executable tricore-elf-gcov`; the host gcov
   cannot read the notes of GCC 11.3:

   ```bash
   gcovr --root ../../../.. build/coverage/default_build \
         --gcov-executable tricore-elf-gcov \
         --filter 'common/src/' --filter 'ports/tricore_tc1_6_2/' --filter 'utility/' \
         --gcov-ignore-parse-errors=negative_hits.warn \
         --html-details build/coverage/report/coverage.html
   ```

The counters are not updated atomically. An interrupt between the read and
the write of a counter loses a count, so gcovr can warn about negative counts.
