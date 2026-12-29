# Cortex-A53 SMP startup test

The test boots two Cortex-A53 cores on QEMU `virt`. Core 1 waits five virtual
milliseconds after release, then enters the port's secondary startup routine
and clears its own system state. The test requires both cores to run a thread
and gcov to report both outcomes of `_tx_initialize_kernel_enter`'s core-ready
wait condition.

With `aarch64-none-elf-gcc`, `aarch64-none-elf-gcov`, and `qemu-system-aarch64`
on `PATH`, run from the repository root.

```sh
cmake -S test/smp/cmake/startup_qemu -B build/smp_startup_qemu -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$PWD/cmake/cortex_a53.cmake"
cmake --build build/smp_startup_qemu
ctest --test-dir build/smp_startup_qemu --verbose --no-tests=error
```

`startup.c` deviates from MISRA C:2023 Rule 11.5 in the gcov callbacks. The GCC
callback interface passes the file handle through `void *`. The callbacks
recover the pointer to the original `long` object.
