/***************************************************************************
 * Copyright (c) 2025 10xEngineers
 *
 * This program and the accompanying materials are made available under the
 * terms of the MIT License which is available at
 * https://opensource.org/licenses/MIT.
 *
 * SPDX-License-Identifier: MIT
 **************************************************************************/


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
/*    tx_port.h                                          RISC-V32/GNU     */
/*                                                       6.5.1.202602a    */
/*                                                                        */
/*  AUTHOR                                                                */
/*                                                                        */
/*    Akif Ejaz, 10xEngineers                                             */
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
#error "The ThreadX RISC-V32 GNU port does not save or restore vector state. Build without the V extension."
#endif

#ifdef __riscv_32e
#error "The ThreadX RISC-V32 GNU port requires the RV32I register set. RV32E is not supported."
#endif

#ifdef __riscv_float_abi_single
#error "The ThreadX RISC-V32 GNU port does not support ILP32F. Use ILP32D or a soft-float ABI."
#endif

#ifdef __riscv_float_abi_quad
#error "The ThreadX RISC-V32 GNU port does not support ILP32Q."
#endif

#if defined(__riscv_flen) && !defined(__riscv_float_abi_double)
#error "The ThreadX RISC-V32 GNU port requires ILP32D when the ISA enables floating-point state."
#endif

#if defined(__riscv_float_abi_double) && (!defined(__riscv_flen) || (__riscv_flen != 64))
#error "The ThreadX RISC-V32 GNU ILP32D port requires FLEN=64."
#endif

/* Publish the interrupt frame contract to GNU BSP assembly files. */
#if defined(__riscv_float_abi_double)
#define TX_RISCV_TRAP_FRAME_SIZE                400
#else
#define TX_RISCV_TRAP_FRAME_SIZE                128
#endif
#define TX_RISCV_TRAP_CALL_FRAME_SIZE           16

/* Solicited (cooperative) frame built by _tx_thread_system_return: fs0-fs11
   as doubles plus fcsr with FP, callee-saved integer state without.  */
#if defined(__riscv_float_abi_double)
#define TX_RISCV_SOL_FRAME_SIZE                 176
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
#define TX_THREAD_SMP_LOCK_READY_BIT_OFFSET    152
#define TX_RISCV_TCB_STACK_END                 16
#define TX_RISCV_TCB_TIME_SLICE                24

#include "../../../risc-v-common/tx_port_riscv_smp.h"

#endif /* TX_PORT_H */
