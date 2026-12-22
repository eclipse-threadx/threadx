# AArch64 GNU example build

Builds the ThreadX library for the AArch64 port this directory belongs to.

```sh
./build_threadx.sh          # the ThreadX library, tx.a
```

Set `TOOLCHAIN=atfe` to build with Arm Toolchain for Embedded, which is LLVM
based, instead of the GNU toolchain:

```sh
TOOLCHAIN=atfe ATFE_CLANG=/path/to/clang ./build_threadx.sh
```

The script derives the `-mcpu` value and the kernel source directory from the
port directory it sits in, so one script serves every AArch64 port, SMP included.

There is no sample image. Running ThreadX takes startup code, exception vectors,
an interrupt controller driver, a periodic timer and a linker script for the
target. Those files are specific to the target and are not part of ThreadX. Add
them to your own project and link it with `tx.a`.
