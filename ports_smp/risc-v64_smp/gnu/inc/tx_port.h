/***************************************************************************
 * Copyright (c) 2024 Microsoft Corporation
 * Copyright (c) 2026-present Eclipse ThreadX contributors
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/

// Portions of this file were generated with AI assistance.


/**************************************************************************/
/**************************************************************************/
/**                                                                       */
/** ThreadX Component                                                     */
/**                                                                       */
/**   Port Specific                                                       */
/**                                                                       */
/**************************************************************************/
/**************************************************************************/


/**************************************************************************/
/*                                                                        */
/*  PORT SPECIFIC C INFORMATION                            RELEASE        */
/*                                                                        */
/*    tx_port.h                                          RISC-V64/GNU     */
/*                                                       6.5.1.202602a    */
/*                                                                        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    Scott Larson, Microsoft Corporation                                 */
/*    Eyck-Alexander Jentzsch, MINRES Technologies GmbH                   */
/*                                                                        */
/*  DESCRIPTION                                                           */
/*                                                                        */
/*    This file contains data type definitions that make the ThreadX      */
/*    real-time kernel function identically on a variety of different     */
/*    processor architectures.  For example, the size or number of bits   */
/*    in an "int" data type vary between microprocessor architectures and */
/*    even C compilers for the same microprocessor.  ThreadX does not     */
/*    directly use native C data types.  Instead, ThreadX creates its     */
/*    own special types that can be mapped to actual data types by this   */
/*    file to guarantee consistency in the interface and functionality.   */
/*                                                                        */
/**************************************************************************/

// Portions of this file were generated with AI assistance.
#ifndef TX_PORT_H
#define TX_PORT_H

#ifdef __riscv_vector
#error "The RISC-V SMP port supports integer and floating-point context."
#endif

#ifdef __riscv_float_abi_quad
#error "The ThreadX RISC-V64 port does not support the LP64Q ABI."
#endif

#if defined(__riscv_flen) && !defined(__riscv_float_abi_single) && !defined(__riscv_float_abi_double)
#error "The ThreadX RISC-V64 port does not preserve FP state for a soft-float ABI. Remove F and D ISA extensions or use LP64F or LP64D."
#endif

#if defined(__riscv_float_abi_single) && (!defined(__riscv_flen) || (__riscv_flen < 32))
#error "The ThreadX RISC-V64 LP64F port requires FLEN>=32."
#endif

#if defined(__riscv_float_abi_double) && (!defined(__riscv_flen) || (__riscv_flen < 64))
#error "The ThreadX RISC-V64 LP64D port requires FLEN>=64."
#endif

#if defined(__riscv_flen) && (__riscv_flen != 32) && (__riscv_flen != 64)
#error "The ThreadX RISC-V64 port supports only FLEN=32 or FLEN=64."
#endif

/* Every port .S file uses CSR instructions, so the ISA string must include
   Zicsr.  Catch its absence here rather than in a wall of assembler
   "unrecognized opcode" errors.  */
#if !defined(__riscv_zicsr)
#error "The ThreadX RISC-V64 port requires the Zicsr extension. Add it to the ISA string, for example rv64imac_zicsr."
#endif

/* Publish the interrupt frame contract to GNU BSP assembly files. */
#if defined(__riscv_float_abi_single) || defined(__riscv_float_abi_double)
#define TX_RISCV_TRAP_FRAME_SIZE                528
#else
#define TX_RISCV_TRAP_FRAME_SIZE                256
#endif

/* Bytes a trap entry reserves around a call into C.  The RISC-V psABI
   requires sp to stay 16-byte aligned at a call boundary, so this is 16
   rather than one register slot.  */
#define TX_RISCV_TRAP_CALL_FRAME_SIZE           16


#if defined(__riscv_float_abi_single) || defined(__riscv_float_abi_double)
#define TX_RISCV_SOL_FRAME_SIZE                 240
#else
#define TX_RISCV_SOL_FRAME_SIZE                 128
#endif


#ifdef TX_RISCV_SMODE
#error "The RISC-V SMP port requires machine mode."
#endif

#ifdef TX_INCLUDE_USER_DEFINE_FILE
#include "tx_user.h"
#endif

/* Assembly atomically updates this byte displacement in TX_THREAD. Recheck
   it when ULONG, preceding members, or thread and timer extensions change.
   tx_port_offset_check.c verifies it against the target C layout. */
#define TX_THREAD_SMP_LOCK_READY_BIT_OFFSET    260
#define TX_RISCV_TCB_STACK_END                 24
#define TX_RISCV_TCB_TIME_SLICE                36

#include "../../../risc-v-common/tx_port_riscv_smp.h"

#endif /* TX_PORT_H */
