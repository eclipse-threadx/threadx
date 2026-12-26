# Cortex-A5 GNU SMP example

Build the ThreadX SMP library and the four-core example from the repository
root. Put the Arm GNU toolchain and `qemu-system-arm` on PATH.

```sh
cmake -S . -B build/cortex-a5-smp -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE=cmake/cortex_a5.cmake -DTHREADX_SMP=ON \
  -DCMAKE_BUILD_TYPE=Release -DTX_ARMV7A_BUILD_QEMU_EXAMPLE=ON
cmake --build build/cortex-a5-smp -j 4
ctest --test-dir build/cortex-a5-smp -j 4 -V
```

For Arm Toolchain for Embedded 22.1, use
`-DCMAKE_TOOLCHAIN_FILE=cmake/armv7a-clang.cmake`,
`-DTHREADX_ARCH=cortex_a5` and
`-DATFE_TOOLCHAIN_PATH=<toolchain-bin-directory>` in a fresh build directory.
Use `-DTX_ARMV7A_EXAMPLE_TESTS=OFF` to build without a QEMU dependency.

The image runs on QEMU's `vexpress-a9` machine. QEMU uses Cortex-A9 as a stand-in for Cortex-A5.
It enters in AArch32 Supervisor (SVC) mode. All four cores start at the ELF entry point, and core 0 releases them after initializing shared memory.

CTest checks that the timer advances the ThreadX clock, all eight demo threads
make progress, each core runs a thread, a core takes a scheduling SGI, and the
preempted thread recovers its registers. The tests check the semihosting exit
status and the final console result. With semihosting disabled, the guest
parks after reporting the result and CTest stops QEMU.

Build with `-DTX_ARMV7A_EXAMPLE_FP=ON` to check VFP registers and FPSCR.
Build with `-DTX_ARMV7A_EXAMPLE_MASK_TIMER=ON` to verify that a missing timer
interrupt produces a failure result.

Not run on hardware.
