# ARMv7-A architecture ports

The ThreadX, ThreadX SMP, ThreadX Modules and ThreadX SMP Modules ports for ARMv7 share many files in common.
To make work more efficient these files are internally tracked only once and copied over to specific ports for users.

The GNU SMP examples for Cortex-A5, Cortex-A7 and Cortex-A9 use the files in
`threadx/example/gnu` and the SMP boot and readme in `threadx_smp/example/gnu`.
The generators apply only the example copy to `tx_smp`. The SMP library
sources and headers are maintained in their port directories.

