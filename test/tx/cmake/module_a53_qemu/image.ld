/* Copyright (c) 2026 Eclipse ThreadX contributors
 * SPDX-License-Identifier: MIT
 * Portions of this file were generated with AI assistance.
 */

ENTRY(_start)

PHDRS
{
    kernel_code PT_LOAD FLAGS(5);
    module_code PT_LOAD FLAGS(5);
    module_data PT_LOAD FLAGS(6);
    kernel_data PT_LOAD FLAGS(6);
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
        kernel_code_end = .;
    } :kernel_code

    .module_code :
    {
        module_code_start = .;
        *(.a53_user_code)
        . = ALIGN(4096);
    } :module_code

    .module_data :
    {
        module_data_start = .;
        QUAD(41)
        . = ALIGN(4096);
        module_stack_top = .;
        module_ro_start = .;
        QUAD(0)
        . = ALIGN(4096);
    } :module_data

    .data :
    {
        kernel_data_start = .;
        *(.data .data.*)
    } :kernel_data

    .bss (NOLOAD) : ALIGN(8)
    {
        *(.bss .bss.* COMMON)
        . = ALIGN(4096);
        table_pool = .;
        . += 32768;
        alternate_table_pool = .;
        . += 32768;
        . += 16384;
        kernel_stack_top = .;
        kernel_data_end = .;
    } :kernel_data

    /DISCARD/ : { *(.comment .eh_frame .note*) }
}
