/* Copyright (c) 2026 Eclipse ThreadX contributors
 * SPDX-License-Identifier: MIT
 * Portions of this file were generated with AI assistance.
 */

ENTRY(_start)

PHDRS
{
    code PT_LOAD FLAGS(5);
    data PT_LOAD FLAGS(6);
}

SECTIONS
{
    . = image_base;
    .text :
    {
        kernel_code_start = .;
        KEEP(*(.text.start))
        *(.text .text.*)
        *(.rodata .rodata.*)
        . = ALIGN(4096);
        KEEP(*(.a53_gateway))
        kernel_code_end = .;
    } :code

    .data :
    {
        kernel_data_start = .;
        *(.data .data.*)
    } :data

    .bss (NOLOAD) : ALIGN(16)
    {
        kernel_bss_start = .;
        *(.bss .bss.* COMMON)
        . = ALIGN(16);
        . += 8192;
        system_stack_top = .;
        /* A separate L2 block lets the table-pressure fixture force a split. */
        . = ALIGN(0x200000);
        *(.module_pool)
        . = ALIGN(16);
        kernel_bss_end = .;
        . = ALIGN(0x200000) + 4096;
        kernel_data_end = .;
    } :data

    /DISCARD/ : { *(.comment .eh_frame .note*) }
}
