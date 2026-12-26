/* Copyright (c) 2026 Eclipse ThreadX contributors
 * SPDX-License-Identifier: MIT
 * Portions of this file were generated with AI assistance.
 */

ENTRY(example_boot)

MEMORY
{
    RAM (rwx) : ORIGIN = (example_board == 2 ? 0x70000000 :
                         example_board == 1 ? 0x60000000 : 0x40000000), LENGTH = 16M
}

PHDRS
{
    text PT_LOAD FLAGS(5);
    data PT_LOAD FLAGS(6);
}

SECTIONS
{
    .text :
    {
        KEEP(*(.text.example_boot))
        KEEP(*(.text.example_vectors))
        *(.text .text.*)
        *(.rodata .rodata.*)
    } > RAM :text

    .data : ALIGN(8)
    {
        *(.data .data.*)
    } > RAM :data

    .bss (NOLOAD) : ALIGN(16384)
    {
        __example_bss_start = .;
        *(.bss .bss.* COMMON)
        . = ALIGN(8);
        __example_bss_end = .;
    } > RAM :data

    .example_stacks (NOLOAD) : ALIGN(8)
    {
        . += 4096;
        __example_svc_stack_top = .;
        . += 4096 * example_cores;
        __example_irq_stack_top = .;
        . += (example_cores > 1 ? 4096 * example_cores : 1024);
        __example_fiq_stack_top = .;
        . += (example_cores > 1 ? 4096 * example_cores : 1024);
        __example_abort_stack_top = .;
        . += (example_cores > 1 ? 4096 * example_cores : 1024);
        __example_undefined_stack_top = .;
        . += 4096 * example_cores;
        __example_system_stack_top = .;
        . += 4096 * (example_cores - 1);
        __example_unused_memory = .;
    } > RAM :data

    __example_ram_start = ORIGIN(RAM);
    __example_ram_end = ORIGIN(RAM) + LENGTH(RAM);

    /DISCARD/ : { *(.ARM.exidx* .ARM.extab*) }
}
