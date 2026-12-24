# ThreadX Cortex-A76AE QEMU example

This single-core example uses QEMU's `virt` machine, GICv3 and the architectural
physical timer. QEMU uses Cortex-A76 as a stand-in for Cortex-A76AE.
The image is compiled for `cortex-a76ae`. Not run on hardware.

## Build and run

Use CMake 3.18 or later, Ninja, QEMU 8.2.2 or later and the AArch64 Arm GNU Toolchain
14.3.Rel1. Put `aarch64-none-elf-gcc` on PATH and run from the repository
root:

```sh
cmake -S . -B build/cortex_a76ae -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE=cmake/cortex_a76ae.cmake \
    -DCMAKE_BUILD_TYPE=Release -DTX_ARMV8A_BUILD_QEMU_EXAMPLE=ON
cmake --build build/cortex_a76ae
ctest --test-dir build/cortex_a76ae --output-on-failure --no-tests=error
```

For Arm Toolchain for Embedded 22.1, put `clang` on PATH and configure a
separate build directory with `-DCMAKE_TOOLCHAIN_FILE=cmake/armv8a-clang.cmake
-DTHREADX_ARCH=cortex_a76ae`.

CTest launches `threadx_qemu.elf` on the QEMU `cortex-a76` model.
The example starts at EL1 or drops from EL2 to EL1. The Cortex-A53
configuration exercises both entry levels. The guest exits through
semihosting after checking the timer tick, progress from eight threads,
queue order, semaphore and mutex contention, event flags and register
preservation across timer preemption.

Without semihosting the guest prints a final PASS or FAIL line and halts
until QEMU is stopped. The Cortex-A53 default build also tests this behavior.

Configure with `-DTX_ARMV8A_EXAMPLE_FP=ON` to also verify SIMD registers.
Use `-DTX_ARMV8A_EXAMPLE_MASK_TIMER=ON` in a separate build to test that a
masked timer makes the guest exit with failure. Set
`-DTX_ARMV8A_EXAMPLE_TESTS=OFF` to build without an installed emulator.
