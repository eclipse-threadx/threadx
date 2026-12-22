#!/usr/bin/env python3
#
# Copyright (c) 2026 Eclipse ThreadX contributors
#
# This program and the accompanying materials are made available under the
# terms of the MIT License which is available at
# https://opensource.org/licenses/MIT.
#
# SPDX-License-Identifier: MIT
#
"""Exercise the module conversion tools through the files consumed by a C build."""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class ModuleConversionTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="threadx module ")
        self.addCleanup(temp.cleanup)
        self.directory = Path(temp.name)
        self.binary = self.directory / "module.bin"
        self.array = self.directory / "module.c"

    def invoke(self, *args, status=0):
        result = subprocess.run(args, cwd=self.directory, capture_output=True,
                                timeout=30, check=False)
        self.assertEqual(result.returncode, status,
                         msg=f"{args}: {result.stdout!r} {result.stderr!r}")
        return result.stdout

    def compiled_bytes(self):
        # sizeof must come from the C compiler: parsing the initializer would
        # miss invalid C and changes to the element type or array extent.
        consumer = self.directory / "consumer.c"
        consumer.write_text(
            '#include <stdio.h>\n#include "module.c"\n'
            'int main(void) {\n'
            '    return fwrite(module_code, 1, sizeof module_code, stdout)\n'
            '           != sizeof module_code;\n'
            '}\n', encoding="ascii")
        exe = self.directory / "consumer"
        self.invoke(CC, "-m64", "-std=c99", "-pedantic-errors", consumer, "-o", exe)
        return self.invoke(exe)

    def test_binary_round_trip(self):
        # Exercise EOF on either side of an output row as well as binary I/O
        # across several rows. Include bytes that text mode can reinterpret.
        for magic in (b"MODU", b"UDOM"):
            for length in (4, 5, 15, 16, 17, 31, 32, 33, 260, 4097):
                with self.subTest(magic=magic, length=length):
                    contents = magic + (bytes(range(256)) * 16)[:length - 4]
                    self.binary.write_bytes(contents)
                    self.invoke(BINARY_TO_ARRAY, self.binary, self.array)
                    self.assertEqual(self.compiled_bytes(), contents)

    def test_rejected_inputs_preserve_existing_output(self):
        sentinel = b"previous output\n"
        for source in (b"", b"M", b"MO", b"MOD", b"?ODU", b"M?DU",
                       b"MO?U", b"MOD?", b"\x7fELF"):
            with self.subTest(source=source):
                self.binary.write_bytes(source)
                self.array.write_bytes(sentinel)
                self.invoke(BINARY_TO_ARRAY, self.binary, self.array, status=3)
                self.assertEqual(self.array.read_bytes(), sentinel)

    def test_missing_input(self):
        self.invoke(BINARY_TO_ARRAY, self.binary, self.array, status=2)
        self.assertFalse(self.array.exists())

    def test_unwritable_destination(self):
        self.binary.write_bytes(b"MODU")
        self.invoke(BINARY_TO_ARRAY, self.binary, self.directory, status=4)
        self.assertEqual(self.binary.read_bytes(), b"MODU")

    def test_argument_count(self):
        for args in ((), (self.binary,), (self.binary, self.array, "extra")):
            with self.subTest(args=args):
                self.invoke(BINARY_TO_ARRAY, *args, status=1)
                self.assertFalse(self.array.exists())

    def linked_elf(self, magic, base, alignment):
        # Link 32-bit input without a target libc or startup code. The bytes
        # are module image data; the only program executed is the host consumer.
        asm = self.directory / "image.S"
        asm.write_text(
            '.section .preamble,"a",@progbits\n'
            f'.ascii "{magic.decode("ascii")}"\n'
            '.section .text,"ax",@progbits\n.byte 0, 127, 128, 255\n'
            '.section .rodata,"a",@progbits\n.byte 17, 26, 10\n'
            '.section .data,"aw",@progbits\n.byte 13, 254\n'
            '.section .bss,"aw",@nobits\n.space 32\n'
            '.section .note.GNU-stack,"",@progbits\n'
            '.section .extra,"",@progbits\n.ascii "not loaded"\n',
            encoding="ascii")
        script = self.directory / "module.ld"
        script.write_text(
            f'SECTIONS {{ . = {base};\n'
            '  .preamble : { *(.preamble) }\n'
            '  .text : { *(.text) }\n'
            f'  . = ALIGN({alignment});\n'
            '  .rodata : { *(.rodata) }\n'
            '  .data : { *(.data) }\n'
            '  .bss : { *(.bss) }\n'
            '  .extra 0 : { *(.extra) }\n'
            '}\n', encoding="ascii")
        obj = self.directory / "image.o"
        elf = self.directory / "linked module.elf"
        self.invoke(CC, "-m32", "-c", asm, "-o", obj)
        self.invoke(CC, "-m32", "-nostdlib", "-no-pie", "-Wl,--build-id=none",
                    "-Wl,-T," + str(script), obj, "-o", elf)
        return elf

    def test_direct_and_two_stage_conversions(self):
        for magic in (b"MODU", b"UDOM"):
            for base, alignment in ((0x1000, 1), (0x2000, 16), (0x8010, 64)):
                with self.subTest(magic=magic, base=base, alignment=alignment):
                    elf = self.linked_elf(magic, base, alignment)
                    prefix = magic + bytes((0, 127, 128, 255))
                    padding = bytes(-(base + len(prefix)) % alignment)
                    expected = prefix + padding + bytes((17, 26, 10, 13, 254))

                    self.invoke(ELF_TO_BINARY, elf, self.binary)
                    self.assertEqual(self.binary.read_bytes(), expected)
                    self.invoke(BINARY_TO_ARRAY, self.binary, self.array)
                    self.assertEqual(self.compiled_bytes(), expected)
                    self.array.unlink()
                    self.invoke(ELF_TO_ARRAY, elf, self.array)
                    self.assertEqual(self.compiled_bytes(), expected)


if __name__ == "__main__":
    CC, ELF_TO_BINARY, ELF_TO_ARRAY, BINARY_TO_ARRAY = sys.argv[1:5]
    del sys.argv[1:5]
    unittest.main(verbosity=2)
