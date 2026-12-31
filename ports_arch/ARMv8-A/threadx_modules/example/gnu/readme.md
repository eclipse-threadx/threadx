# Cortex-A35 ThreadX Modules on QEMU

The GNU example builds a resident ThreadX module manager and a separately linked
sample module. QEMU uses the Cortex-A35 model on `virt` with GICv3 and
`-smp @CORES@`. Not run on hardware or an FVP.

The manager starts at EL1 or drops from EL2 to EL1. The module also executes at
EL1. There is no isolation between a module and the kernel. Load only trusted
modules.

From the repository root, with CMake, Ninja, QEMU and Arm GNU GCC on PATH:

```sh
cmake -S . -B build/a35-module -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE=cmake/cortex_a35.cmake \
    -DTHREADX_SMP=@SMP@ -DTX_A35_BUILD_MODULE_QEMU_EXAMPLE=ON -DCMAKE_BUILD_TYPE=Release
cmake --build build/a35-module -j 4
ctest --test-dir build/a35-module -j 4 --output-on-failure
```

For Arm Toolchain for Embedded, use `cmake/armv8a-clang.cmake` and set
`-DTHREADX_ARCH=cortex_a35` and `-DATFE_TOOLCHAIN_PATH=/path/to/bin`.

CTest covers both entry levels with and without semihosting. It checks the
ThreadX tick, all eight module threads and the registers of a module thread
preempted by the timer. The manager stops and unloads the module, checks for
leftover threads or objects, then reloads it and verifies data initialization.
The four-core build checks module progress on each core and observes an
inter-core preemption interrupt.
Use `TX_A35_MODULE_EXAMPLE_FP=OFF` to build without the floating-point check, or
set `TX_A35_MODULE_EXAMPLE_FAULT` to `mask_timer`, `corrupt_preamble` or
`skip_start` to check a specific guest failure. Use
`TX_A35_MODULE_EXAMPLE_TESTS=OFF` to build on a host without QEMU.

The images are in `build/a35-module/ports_module/cortex_a35@PORT_SUFFIX@/gnu/example_build/`.
To run from that directory:

```sh
qemu-system-aarch64 -machine virt,gic-version=3 -cpu cortex-a35 -m 128M \
    -smp @CORES@ -nographic -monitor none -nic none \
    -semihosting-config enable=on,target=native \
    -kernel threadx_module_manager_qemu.elf -device loader,file=threadx_sample_module.elf
```

The generic loader puts the module's code and read-only data template in RAM
at `0x42000000` without changing the manager entry address. Module startup copies
the template into writable memory at `0x42100000` and clears its zero-initialized
storage. The manager starts at `0x40080000`, with its module stack pool at
`0x42200000` and module object pool at `0x42300000`. Module entry addresses in the
preamble are 32 bits.
