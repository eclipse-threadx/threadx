/* Copyright (c) 2026 Eclipse ThreadX contributors
 * SPDX-License-Identifier: MIT
 * Portions of this file were generated with AI assistance.
 */

ENTRY(example_reset)

example_exception_stack_size = 4096;
example_boot_stack_size = 8192;
example_core_count = DEFINED(example_secondary_reset) ? 4 : 1;

MEMORY
{
    RAM (rwx) : ORIGIN = 0x40080000, LENGTH = 127M
}

PHDRS
{
    executable PT_LOAD FLAGS(5);
    writable PT_LOAD FLAGS(6);
    stack PT_GNU_STACK FLAGS(6);
}

SECTIONS
{
    .example_text :
    {
        KEEP(*(.example_entry))
        KEEP(*(.example_vectors))
        *(.text .text.*)
        *(.rodata .rodata.*)
    } > RAM :executable

    .example_data ALIGN(4096) :
    {
        *(.data .data.*)
    } > RAM :writable

    .example_zero (NOLOAD) : ALIGN(16)
    {
        example_zero_begin = .;
        *(.bss .bss.*)
        *(COMMON)
        . = ALIGN(16);
        example_zero_end = .;
    } > RAM :writable

    .example_runtime_stack (NOLOAD) : ALIGN(16)
    {
        . += example_exception_stack_size;
        example_exception_stack = .;
        . += (example_core_count - 1) * example_exception_stack_size;
        . += example_boot_stack_size;
        example_boot_stack = .;
        . += (example_core_count - 1) * example_boot_stack_size;
    } > RAM :writable

    /* The GNU port passes this symbol to tx_application_define. */
    __top_of_ram = ALIGN(16);
}
