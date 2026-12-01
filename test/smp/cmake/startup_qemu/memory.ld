/* Copyright (c) 2026 Eclipse ThreadX contributors */
/* SPDX-License-Identifier: MIT */

ENTRY(_start)
PHDRS
{
    code PT_LOAD FLAGS(5);
    data PT_LOAD FLAGS(6);
}
SECTIONS
{
    . = 0x40200000;
    .text : { KEEP(*(.text.start)) *(.text .text.*) } :code
    .rodata : { *(.rodata .rodata.*) } :code
    .gcov_info :
    {
        __gcov_info_start = .;
        KEEP(*(.gcov_info))
    } :data
    .data : { *(.data .data.*) } :data
    .bss (NOLOAD) :
    {
        . = ALIGN(16);
        __bss_start = .;
        *(.bss .bss.*) *(COMMON)
        . = ALIGN(16);
        __bss_end = .;
        . += 0x4000;
        __primary_stack = .;
        . += 0x4000;
        __secondary_stack = .;
        __top_of_ram = .;
        PROVIDE(end = .);
    } :data
}
ASSERT(SIZEOF(.gcov_info) == 8, "Expected one instrumented translation unit")
