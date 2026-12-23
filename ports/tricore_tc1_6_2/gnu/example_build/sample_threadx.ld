/***************************************************************************
 * Copyright (c) 2026 safecubed GmbH
 * Copyright (c) 2026 Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/

/* Portions of this file were generated with AI assistance. */

/* TC375 Lite Kit layout for the AURIX GCC default script and crt0-tc38xx.o.
   Link with --nmagic so the ELF headers are not mapped ahead of the first
   loadable section in the board's address space.
   The board layout was informed by Infineon's public AURIX_code_examples
   for the TC375 Lite Kit and AP32381 (AURIX TC3xx startup and initialisation). */

__USTACK_SIZE = 2K;
__ISTACK_SIZE = 1K;
__HEAP_SIZE = 4K;
__CSA_SIZE = 16K;

MEMORY
{
    /* Both flash regions address PFLASH0. Exclude the reset block from
       the cached region so neither code nor data initializers overlap it. */
    RESET (rx!p)   : ORIGIN = 0xA0000000, LENGTH = 1K
    PFLASH0 (rx!p) : ORIGIN = 0x80000400, LENGTH = 3M - 1K
    DSPR0 (w!xp)   : ORIGIN = 0x70000000, LENGTH = 240K
    DSPR1 (w!xp)   : ORIGIN = 0x60000000, LENGTH = 240K
}

REGION_ALIAS("CODE_MEM", PFLASH0)
REGION_ALIAS("DATA_MEM", DSPR0)
REGION_ALIAS("SDATA_MEM", DSPR0)
REGION_ALIAS("BSS_MEM", DSPR0)
REGION_ALIAS("ZDATA_MEM", DSPR0)
REGION_ALIAS("CSA_MEM", DSPR0)

SECTIONS
{
    .tx_reset :
    {
        KEEP (*(.startup_code))
    } > RESET
    ASSERT(_start == ORIGIN(RESET), "TC375 startup must begin at the reset address")
}
INSERT BEFORE .startup

SECTIONS
{
    .tx_traps : ALIGN(256)
    {
        KEEP (*(.traptab))
    } > CODE_MEM
}
INSERT BEFORE .traptab

/* BIV selects a table of 256 slots, 32 bytes per priority. Advancing
   the location counter to the next slot makes an oversized entry fail
   to link, including in the final slot. Free slots are filled with
   DEBUG and a jump back to it, so an interrupt without a handler stops
   the CPU in its slot. */
SECTIONS
{
    .inttab_tc0 : ALIGN(8K)
    {
        __INTTAB_CPU0 = .;
        . = 32 * 0;   KEEP (*(.intvec_tc0_0))
        . = 32 * 1;   KEEP (*(.intvec_tc0_1))
        . = 32 * 2;   KEEP (*(.intvec_tc0_2))
        . = 32 * 3;   KEEP (*(.intvec_tc0_3))
        . = 32 * 4;   KEEP (*(.intvec_tc0_4))
        . = 32 * 5;   KEEP (*(.intvec_tc0_5))
        . = 32 * 6;   KEEP (*(.intvec_tc0_6))
        . = 32 * 7;   KEEP (*(.intvec_tc0_7))
        . = 32 * 8;   KEEP (*(.intvec_tc0_8))
        . = 32 * 9;   KEEP (*(.intvec_tc0_9))
        . = 32 * 10;  KEEP (*(.intvec_tc0_10))
        . = 32 * 11;  KEEP (*(.intvec_tc0_11))
        . = 32 * 12;  KEEP (*(.intvec_tc0_12))
        . = 32 * 13;  KEEP (*(.intvec_tc0_13))
        . = 32 * 14;  KEEP (*(.intvec_tc0_14))
        . = 32 * 15;  KEEP (*(.intvec_tc0_15))
        . = 32 * 16;  KEEP (*(.intvec_tc0_16))
        . = 32 * 17;  KEEP (*(.intvec_tc0_17))
        . = 32 * 18;  KEEP (*(.intvec_tc0_18))
        . = 32 * 19;  KEEP (*(.intvec_tc0_19))
        . = 32 * 20;  KEEP (*(.intvec_tc0_20))
        . = 32 * 21;  KEEP (*(.intvec_tc0_21))
        . = 32 * 22;  KEEP (*(.intvec_tc0_22))
        . = 32 * 23;  KEEP (*(.intvec_tc0_23))
        . = 32 * 24;  KEEP (*(.intvec_tc0_24))
        . = 32 * 25;  KEEP (*(.intvec_tc0_25))
        . = 32 * 26;  KEEP (*(.intvec_tc0_26))
        . = 32 * 27;  KEEP (*(.intvec_tc0_27))
        . = 32 * 28;  KEEP (*(.intvec_tc0_28))
        . = 32 * 29;  KEEP (*(.intvec_tc0_29))
        . = 32 * 30;  KEEP (*(.intvec_tc0_30))
        . = 32 * 31;  KEEP (*(.intvec_tc0_31))
        . = 32 * 32;  KEEP (*(.intvec_tc0_32))
        . = 32 * 33;  KEEP (*(.intvec_tc0_33))
        . = 32 * 34;  KEEP (*(.intvec_tc0_34))
        . = 32 * 35;  KEEP (*(.intvec_tc0_35))
        . = 32 * 36;  KEEP (*(.intvec_tc0_36))
        . = 32 * 37;  KEEP (*(.intvec_tc0_37))
        . = 32 * 38;  KEEP (*(.intvec_tc0_38))
        . = 32 * 39;  KEEP (*(.intvec_tc0_39))
        . = 32 * 40;  KEEP (*(.intvec_tc0_40))
        . = 32 * 41;  KEEP (*(.intvec_tc0_41))
        . = 32 * 42;  KEEP (*(.intvec_tc0_42))
        . = 32 * 43;  KEEP (*(.intvec_tc0_43))
        . = 32 * 44;  KEEP (*(.intvec_tc0_44))
        . = 32 * 45;  KEEP (*(.intvec_tc0_45))
        . = 32 * 46;  KEEP (*(.intvec_tc0_46))
        . = 32 * 47;  KEEP (*(.intvec_tc0_47))
        . = 32 * 48;  KEEP (*(.intvec_tc0_48))
        . = 32 * 49;  KEEP (*(.intvec_tc0_49))
        . = 32 * 50;  KEEP (*(.intvec_tc0_50))
        . = 32 * 51;  KEEP (*(.intvec_tc0_51))
        . = 32 * 52;  KEEP (*(.intvec_tc0_52))
        . = 32 * 53;  KEEP (*(.intvec_tc0_53))
        . = 32 * 54;  KEEP (*(.intvec_tc0_54))
        . = 32 * 55;  KEEP (*(.intvec_tc0_55))
        . = 32 * 56;  KEEP (*(.intvec_tc0_56))
        . = 32 * 57;  KEEP (*(.intvec_tc0_57))
        . = 32 * 58;  KEEP (*(.intvec_tc0_58))
        . = 32 * 59;  KEEP (*(.intvec_tc0_59))
        . = 32 * 60;  KEEP (*(.intvec_tc0_60))
        . = 32 * 61;  KEEP (*(.intvec_tc0_61))
        . = 32 * 62;  KEEP (*(.intvec_tc0_62))
        . = 32 * 63;  KEEP (*(.intvec_tc0_63))
        . = 32 * 64;  KEEP (*(.intvec_tc0_64))
        . = 32 * 65;  KEEP (*(.intvec_tc0_65))
        . = 32 * 66;  KEEP (*(.intvec_tc0_66))
        . = 32 * 67;  KEEP (*(.intvec_tc0_67))
        . = 32 * 68;  KEEP (*(.intvec_tc0_68))
        . = 32 * 69;  KEEP (*(.intvec_tc0_69))
        . = 32 * 70;  KEEP (*(.intvec_tc0_70))
        . = 32 * 71;  KEEP (*(.intvec_tc0_71))
        . = 32 * 72;  KEEP (*(.intvec_tc0_72))
        . = 32 * 73;  KEEP (*(.intvec_tc0_73))
        . = 32 * 74;  KEEP (*(.intvec_tc0_74))
        . = 32 * 75;  KEEP (*(.intvec_tc0_75))
        . = 32 * 76;  KEEP (*(.intvec_tc0_76))
        . = 32 * 77;  KEEP (*(.intvec_tc0_77))
        . = 32 * 78;  KEEP (*(.intvec_tc0_78))
        . = 32 * 79;  KEEP (*(.intvec_tc0_79))
        . = 32 * 80;  KEEP (*(.intvec_tc0_80))
        . = 32 * 81;  KEEP (*(.intvec_tc0_81))
        . = 32 * 82;  KEEP (*(.intvec_tc0_82))
        . = 32 * 83;  KEEP (*(.intvec_tc0_83))
        . = 32 * 84;  KEEP (*(.intvec_tc0_84))
        . = 32 * 85;  KEEP (*(.intvec_tc0_85))
        . = 32 * 86;  KEEP (*(.intvec_tc0_86))
        . = 32 * 87;  KEEP (*(.intvec_tc0_87))
        . = 32 * 88;  KEEP (*(.intvec_tc0_88))
        . = 32 * 89;  KEEP (*(.intvec_tc0_89))
        . = 32 * 90;  KEEP (*(.intvec_tc0_90))
        . = 32 * 91;  KEEP (*(.intvec_tc0_91))
        . = 32 * 92;  KEEP (*(.intvec_tc0_92))
        . = 32 * 93;  KEEP (*(.intvec_tc0_93))
        . = 32 * 94;  KEEP (*(.intvec_tc0_94))
        . = 32 * 95;  KEEP (*(.intvec_tc0_95))
        . = 32 * 96;  KEEP (*(.intvec_tc0_96))
        . = 32 * 97;  KEEP (*(.intvec_tc0_97))
        . = 32 * 98;  KEEP (*(.intvec_tc0_98))
        . = 32 * 99;  KEEP (*(.intvec_tc0_99))
        . = 32 * 100; KEEP (*(.intvec_tc0_100))
        . = 32 * 101; KEEP (*(.intvec_tc0_101))
        . = 32 * 102; KEEP (*(.intvec_tc0_102))
        . = 32 * 103; KEEP (*(.intvec_tc0_103))
        . = 32 * 104; KEEP (*(.intvec_tc0_104))
        . = 32 * 105; KEEP (*(.intvec_tc0_105))
        . = 32 * 106; KEEP (*(.intvec_tc0_106))
        . = 32 * 107; KEEP (*(.intvec_tc0_107))
        . = 32 * 108; KEEP (*(.intvec_tc0_108))
        . = 32 * 109; KEEP (*(.intvec_tc0_109))
        . = 32 * 110; KEEP (*(.intvec_tc0_110))
        . = 32 * 111; KEEP (*(.intvec_tc0_111))
        . = 32 * 112; KEEP (*(.intvec_tc0_112))
        . = 32 * 113; KEEP (*(.intvec_tc0_113))
        . = 32 * 114; KEEP (*(.intvec_tc0_114))
        . = 32 * 115; KEEP (*(.intvec_tc0_115))
        . = 32 * 116; KEEP (*(.intvec_tc0_116))
        . = 32 * 117; KEEP (*(.intvec_tc0_117))
        . = 32 * 118; KEEP (*(.intvec_tc0_118))
        . = 32 * 119; KEEP (*(.intvec_tc0_119))
        . = 32 * 120; KEEP (*(.intvec_tc0_120))
        . = 32 * 121; KEEP (*(.intvec_tc0_121))
        . = 32 * 122; KEEP (*(.intvec_tc0_122))
        . = 32 * 123; KEEP (*(.intvec_tc0_123))
        . = 32 * 124; KEEP (*(.intvec_tc0_124))
        . = 32 * 125; KEEP (*(.intvec_tc0_125))
        . = 32 * 126; KEEP (*(.intvec_tc0_126))
        . = 32 * 127; KEEP (*(.intvec_tc0_127))
        . = 32 * 128; KEEP (*(.intvec_tc0_128))
        . = 32 * 129; KEEP (*(.intvec_tc0_129))
        . = 32 * 130; KEEP (*(.intvec_tc0_130))
        . = 32 * 131; KEEP (*(.intvec_tc0_131))
        . = 32 * 132; KEEP (*(.intvec_tc0_132))
        . = 32 * 133; KEEP (*(.intvec_tc0_133))
        . = 32 * 134; KEEP (*(.intvec_tc0_134))
        . = 32 * 135; KEEP (*(.intvec_tc0_135))
        . = 32 * 136; KEEP (*(.intvec_tc0_136))
        . = 32 * 137; KEEP (*(.intvec_tc0_137))
        . = 32 * 138; KEEP (*(.intvec_tc0_138))
        . = 32 * 139; KEEP (*(.intvec_tc0_139))
        . = 32 * 140; KEEP (*(.intvec_tc0_140))
        . = 32 * 141; KEEP (*(.intvec_tc0_141))
        . = 32 * 142; KEEP (*(.intvec_tc0_142))
        . = 32 * 143; KEEP (*(.intvec_tc0_143))
        . = 32 * 144; KEEP (*(.intvec_tc0_144))
        . = 32 * 145; KEEP (*(.intvec_tc0_145))
        . = 32 * 146; KEEP (*(.intvec_tc0_146))
        . = 32 * 147; KEEP (*(.intvec_tc0_147))
        . = 32 * 148; KEEP (*(.intvec_tc0_148))
        . = 32 * 149; KEEP (*(.intvec_tc0_149))
        . = 32 * 150; KEEP (*(.intvec_tc0_150))
        . = 32 * 151; KEEP (*(.intvec_tc0_151))
        . = 32 * 152; KEEP (*(.intvec_tc0_152))
        . = 32 * 153; KEEP (*(.intvec_tc0_153))
        . = 32 * 154; KEEP (*(.intvec_tc0_154))
        . = 32 * 155; KEEP (*(.intvec_tc0_155))
        . = 32 * 156; KEEP (*(.intvec_tc0_156))
        . = 32 * 157; KEEP (*(.intvec_tc0_157))
        . = 32 * 158; KEEP (*(.intvec_tc0_158))
        . = 32 * 159; KEEP (*(.intvec_tc0_159))
        . = 32 * 160; KEEP (*(.intvec_tc0_160))
        . = 32 * 161; KEEP (*(.intvec_tc0_161))
        . = 32 * 162; KEEP (*(.intvec_tc0_162))
        . = 32 * 163; KEEP (*(.intvec_tc0_163))
        . = 32 * 164; KEEP (*(.intvec_tc0_164))
        . = 32 * 165; KEEP (*(.intvec_tc0_165))
        . = 32 * 166; KEEP (*(.intvec_tc0_166))
        . = 32 * 167; KEEP (*(.intvec_tc0_167))
        . = 32 * 168; KEEP (*(.intvec_tc0_168))
        . = 32 * 169; KEEP (*(.intvec_tc0_169))
        . = 32 * 170; KEEP (*(.intvec_tc0_170))
        . = 32 * 171; KEEP (*(.intvec_tc0_171))
        . = 32 * 172; KEEP (*(.intvec_tc0_172))
        . = 32 * 173; KEEP (*(.intvec_tc0_173))
        . = 32 * 174; KEEP (*(.intvec_tc0_174))
        . = 32 * 175; KEEP (*(.intvec_tc0_175))
        . = 32 * 176; KEEP (*(.intvec_tc0_176))
        . = 32 * 177; KEEP (*(.intvec_tc0_177))
        . = 32 * 178; KEEP (*(.intvec_tc0_178))
        . = 32 * 179; KEEP (*(.intvec_tc0_179))
        . = 32 * 180; KEEP (*(.intvec_tc0_180))
        . = 32 * 181; KEEP (*(.intvec_tc0_181))
        . = 32 * 182; KEEP (*(.intvec_tc0_182))
        . = 32 * 183; KEEP (*(.intvec_tc0_183))
        . = 32 * 184; KEEP (*(.intvec_tc0_184))
        . = 32 * 185; KEEP (*(.intvec_tc0_185))
        . = 32 * 186; KEEP (*(.intvec_tc0_186))
        . = 32 * 187; KEEP (*(.intvec_tc0_187))
        . = 32 * 188; KEEP (*(.intvec_tc0_188))
        . = 32 * 189; KEEP (*(.intvec_tc0_189))
        . = 32 * 190; KEEP (*(.intvec_tc0_190))
        . = 32 * 191; KEEP (*(.intvec_tc0_191))
        . = 32 * 192; KEEP (*(.intvec_tc0_192))
        . = 32 * 193; KEEP (*(.intvec_tc0_193))
        . = 32 * 194; KEEP (*(.intvec_tc0_194))
        . = 32 * 195; KEEP (*(.intvec_tc0_195))
        . = 32 * 196; KEEP (*(.intvec_tc0_196))
        . = 32 * 197; KEEP (*(.intvec_tc0_197))
        . = 32 * 198; KEEP (*(.intvec_tc0_198))
        . = 32 * 199; KEEP (*(.intvec_tc0_199))
        . = 32 * 200; KEEP (*(.intvec_tc0_200))
        . = 32 * 201; KEEP (*(.intvec_tc0_201))
        . = 32 * 202; KEEP (*(.intvec_tc0_202))
        . = 32 * 203; KEEP (*(.intvec_tc0_203))
        . = 32 * 204; KEEP (*(.intvec_tc0_204))
        . = 32 * 205; KEEP (*(.intvec_tc0_205))
        . = 32 * 206; KEEP (*(.intvec_tc0_206))
        . = 32 * 207; KEEP (*(.intvec_tc0_207))
        . = 32 * 208; KEEP (*(.intvec_tc0_208))
        . = 32 * 209; KEEP (*(.intvec_tc0_209))
        . = 32 * 210; KEEP (*(.intvec_tc0_210))
        . = 32 * 211; KEEP (*(.intvec_tc0_211))
        . = 32 * 212; KEEP (*(.intvec_tc0_212))
        . = 32 * 213; KEEP (*(.intvec_tc0_213))
        . = 32 * 214; KEEP (*(.intvec_tc0_214))
        . = 32 * 215; KEEP (*(.intvec_tc0_215))
        . = 32 * 216; KEEP (*(.intvec_tc0_216))
        . = 32 * 217; KEEP (*(.intvec_tc0_217))
        . = 32 * 218; KEEP (*(.intvec_tc0_218))
        . = 32 * 219; KEEP (*(.intvec_tc0_219))
        . = 32 * 220; KEEP (*(.intvec_tc0_220))
        . = 32 * 221; KEEP (*(.intvec_tc0_221))
        . = 32 * 222; KEEP (*(.intvec_tc0_222))
        . = 32 * 223; KEEP (*(.intvec_tc0_223))
        . = 32 * 224; KEEP (*(.intvec_tc0_224))
        . = 32 * 225; KEEP (*(.intvec_tc0_225))
        . = 32 * 226; KEEP (*(.intvec_tc0_226))
        . = 32 * 227; KEEP (*(.intvec_tc0_227))
        . = 32 * 228; KEEP (*(.intvec_tc0_228))
        . = 32 * 229; KEEP (*(.intvec_tc0_229))
        . = 32 * 230; KEEP (*(.intvec_tc0_230))
        . = 32 * 231; KEEP (*(.intvec_tc0_231))
        . = 32 * 232; KEEP (*(.intvec_tc0_232))
        . = 32 * 233; KEEP (*(.intvec_tc0_233))
        . = 32 * 234; KEEP (*(.intvec_tc0_234))
        . = 32 * 235; KEEP (*(.intvec_tc0_235))
        . = 32 * 236; KEEP (*(.intvec_tc0_236))
        . = 32 * 237; KEEP (*(.intvec_tc0_237))
        . = 32 * 238; KEEP (*(.intvec_tc0_238))
        . = 32 * 239; KEEP (*(.intvec_tc0_239))
        . = 32 * 240; KEEP (*(.intvec_tc0_240))
        . = 32 * 241; KEEP (*(.intvec_tc0_241))
        . = 32 * 242; KEEP (*(.intvec_tc0_242))
        . = 32 * 243; KEEP (*(.intvec_tc0_243))
        . = 32 * 244; KEEP (*(.intvec_tc0_244))
        . = 32 * 245; KEEP (*(.intvec_tc0_245))
        . = 32 * 246; KEEP (*(.intvec_tc0_246))
        . = 32 * 247; KEEP (*(.intvec_tc0_247))
        . = 32 * 248; KEEP (*(.intvec_tc0_248))
        . = 32 * 249; KEEP (*(.intvec_tc0_249))
        . = 32 * 250; KEEP (*(.intvec_tc0_250))
        . = 32 * 251; KEEP (*(.intvec_tc0_251))
        . = 32 * 252; KEEP (*(.intvec_tc0_252))
        . = 32 * 253; KEEP (*(.intvec_tc0_253))
        . = 32 * 254; KEEP (*(.intvec_tc0_254))
        . = 32 * 255; KEEP (*(.intvec_tc0_255))
        . = 8K;
    } > CODE_MEM =0x00a03cff

    .invalid_intvec :
    {
        KEEP (*(.intvec_tc0_*))
    } > CODE_MEM
    ASSERT(SIZEOF(.invalid_intvec) == 0, "TC375 interrupt priority must be decimal 0 to 255")
}
INSERT AFTER .inttab

SECTIONS
{
    /* crt0 clears each address/size pair before main. Prefix the GNU
       linker's table so its .bss, .sbss and .zbss entries still follow.
       Leave a gap before the tables so --nmagic does not put them and
       the preceding code in the same writable/executable load segment. */
    .tx_clear_cpu1 ALIGN(. + 1, 8) :
    {
        __clear_table = .;
        LONG(ADDR(.bss_cpu1))
        LONG(SIZEOF(.bss_cpu1))
    } > CODE_MEM

    .bss_cpu1 (NOLOAD) : ALIGN(8)
    {
        *(.bss_cpu1 .bss_cpu1.*)
        . = ALIGN(8);
    } > DSPR1

    ASSERT(ADDR(.clear_sec) == ADDR(.tx_clear_cpu1) + SIZEOF(.tx_clear_cpu1),
           "TC375 clear table must precede the GNU clear table")
}
INSERT BEFORE .clear_sec

SECTIONS
{
    .tx_free_memory (NOLOAD) : ALIGN(8)
    {
        __TX_FREE_MEM = .;
    } > DATA_MEM
}
INSERT AFTER .csa
