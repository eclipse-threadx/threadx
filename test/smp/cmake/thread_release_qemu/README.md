# SMP thread release test

The test checks that `tx_thread_delete` and `tx_thread_reset` do not return
while another core still runs the thread. A thread masks interrupts on core 1,
so that core cannot react when core 0 terminates the thread. Core 0 then
deletes the thread, overwrites its stack and control block, and requires both
to stay unchanged. The test repeats the sequence with a reset, and also covers
a completed thread and a delete from the interrupt that suspended the thread.

It runs four Cortex-A53 or Cortex-A7 cores on QEMU `virt`, with the board code
of the port's `example_build` directory. gcov must report every outcome of the
wait and of the condition that selects it.

With the `aarch64-none-elf` GNU toolchain and `qemu-system-aarch64` on `PATH`,
run from the repository root. For Cortex-A7, use `cortex_a7.cmake`, the
`arm-none-eabi` toolchain and `qemu-system-arm`.

```sh
cmake -S test/smp/cmake/thread_release_qemu -B build/smp_thread_release_qemu -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$PWD/cmake/cortex_a53.cmake"
cmake --build build/smp_thread_release_qemu
ctest --test-dir build/smp_thread_release_qemu --verbose --no-tests=error
```

`thread_release.c` deviates from two MISRA C:2023 rules. The gcov callbacks
deviate from Rule 11.5 because GCC passes the file handle through `void *`. The
linker's `--wrap` option requires reserved identifiers, which deviates from
Rule 21.2.
