# ThreadX Cortex-A76AE SMP QEMU example

This four-core example uses QEMU's `virt` machine, GICv3 and the architectural
physical timer. QEMU uses Cortex-A76 as a stand-in for Cortex-A76AE.
The image is compiled for `cortex-a76ae`. Not run on hardware.

## Build and run

Use CMake 3.18 or later, Ninja, QEMU 8.2.2 or later and the AArch64 Arm GNU Toolchain
14.3.Rel1. Put `aarch64-none-elf-gcc` on PATH and run from the repository root.

```sh
cmake -S . -B build/cortex_a76ae_smp -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE=cmake/cortex_a76ae.cmake \
    -DCMAKE_BUILD_TYPE=Release -DTHREADX_SMP=ON -DTX_ARMV8A_BUILD_QEMU_EXAMPLE=ON
cmake --build build/cortex_a76ae_smp
ctest --test-dir build/cortex_a76ae_smp --output-on-failure --no-tests=error
```

For Arm Toolchain for Embedded 22.1, put `clang` on PATH. In a separate build
directory use `-DCMAKE_TOOLCHAIN_FILE=cmake/armv8a-clang.cmake` and
`-DTHREADX_ARCH=cortex_a76ae`, keeping `-DTHREADX_SMP=ON`.

CTest launches `threadx_qemu.elf` on four QEMU `cortex-a76` CPUs.
CPU 0 starts the secondary CPUs through PSCI. All four run at EL1. The
Cortex-A53 SMP configuration tests entry at EL1 and at EL2, using the HVC and
SMC conduits respectively. The example uses Aff0 for the core ID as provided
by QEMU `virt`.

The guest exits through semihosting after checking that all four cores execute
threads and receive at least one ThreadX preemption interrupt between them.
It also checks the timer tick, progress from eight threads, queue order,
semaphore and mutex contention, event flags, and register preservation across
timer preemption on CPU 0.

Without semihosting one CPU prints the final PASS or FAIL line and halts.
The guest stays quiescent on the console until QEMU is stopped. The Cortex-A53
SMP default build also tests this behavior.

Configure with `-DTX_ARMV8A_EXAMPLE_FP=ON` to also verify SIMD registers.
Use `-DTX_ARMV8A_EXAMPLE_MASK_TIMER=ON` in a separate build to verify that a
masked timer makes the guest exit with failure. Set
`-DTX_ARMV8A_EXAMPLE_TESTS=OFF` to build without an installed emulator.
