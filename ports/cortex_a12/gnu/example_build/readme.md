# Cortex-A12 GNU example

Build the ThreadX library and the self-checking, single-core example from the
repository root. Put the Arm GNU toolchain and `qemu-system-arm` on PATH.

```sh
cmake -S . -B build/cortex-a12 -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE=cmake/cortex_a12.cmake \
  -DCMAKE_BUILD_TYPE=Release -DTX_ARMV7A_BUILD_QEMU_EXAMPLE=ON
cmake --build build/cortex-a12 -j 4
ctest --test-dir build/cortex-a12 -j 4 -V
```

For Arm Toolchain for Embedded 22.1, use
`-DCMAKE_TOOLCHAIN_FILE=cmake/armv7a-clang.cmake`,
`-DTHREADX_ARCH=cortex_a12` and
`-DATFE_TOOLCHAIN_PATH=<toolchain-bin-directory>` in a fresh build directory.
Use `-DTX_ARMV7A_EXAMPLE_TESTS=OFF` to build without a QEMU dependency.

The image runs on QEMU's `virt` machine. QEMU uses Cortex-A15 as a stand-in for Cortex-A12.
It requires AArch32 Supervisor (SVC) mode at entry and runs eight ThreadX
demo threads. On `virt`, set `virtualization=off` to enter in SVC mode.
CTest checks the guest's semihosting exit status and console output. The demo
verifies that the timer advances the ThreadX clock, all eight counters make
progress, and registers survive a timer-driven context switch.

Configure a fresh build with `-DTX_ARMV7A_EXAMPLE_FP=ON` to also check VFP
registers and FPSCR across that switch. Configure another with
`-DTX_ARMV7A_EXAMPLE_MASK_TIMER=ON` to check that the guest reports the missing
interrupt and exits with failure.

Not run on hardware.
