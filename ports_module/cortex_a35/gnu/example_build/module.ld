/* Copyright (c) 2026 Eclipse ThreadX contributors
 * SPDX-License-Identifier: MIT
 * Portions of this file were generated with AI assistance.
 */

INCLUDE layout.ld
ENTRY(__txm_module_preamble)

MEMORY
{
    IMAGE (rx) : ORIGIN = module_board_code, LENGTH = module_board_window
    DATA (rw) : ORIGIN = module_board_data, LENGTH = module_board_window
}

PHDRS
{
    executable PT_LOAD FLAGS(5);
    initializer PT_LOAD FLAGS(4);
    stack PT_GNU_STACK FLAGS(6);
}

SECTIONS
{
    .module_image :
    {
        KEEP(*(.txm_module_preamble))
        *(.text .text.*)
        *(.rodata .rodata.*)
    } > IMAGE :executable

    /* QEMU loads the initial contents at their physical address in IMAGE. */
    .module_initialized : ALIGN(16)
    {
        module_init_begin = .;
        LONG(0)
        . = ALIGN(16);
        *(.data .data.*)
        *(.got .got.*)
        module_init_end = .;
    } > DATA AT> IMAGE :initializer

    .module_zero (NOLOAD) : ALIGN(16)
    {
        module_zero_begin = .;
        *(.bss .bss.*)
        *(COMMON)
        . = ALIGN(32);
        module_zero_end = .;
    } > DATA :NONE

    /* The manager and the register test share this word at the start of DATA. */
    example_preemption_state = ORIGIN(DATA);
    module_init_offset = LOADADDR(.module_initialized) - ORIGIN(IMAGE);
    __code_size__ = module_init_offset + SIZEOF(.module_initialized);
    __data_size__ = module_zero_end - ORIGIN(DATA);
    ASSERT(module_init_begin == ORIGIN(DATA), "unexpected module data base")
    ASSERT(__txm_module_preamble == ORIGIN(IMAGE), "module preamble must be first")
}
