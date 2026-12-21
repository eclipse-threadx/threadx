@/***************************************************************************
@ * Copyright (c) 2024 Microsoft Corporation
@ * Copyright (c) 2026 Eclipse ThreadX contributors
@ *
@ * This program and the accompanying materials are made available under the
@ * terms of the MIT License which is available at
@ * https://opensource.org/licenses/MIT.
@ *
@ * SPDX-License-Identifier: MIT
@ **************************************************************************/
@ Portions of this file were generated with AI assistance.
@
@
@/**************************************************************************/
@/**************************************************************************/
@/**                                                                       */
@/** ThreadX Component                                                     */
@/**                                                                       */
@/**   Thread                                                              */
@/**                                                                       */
@/**************************************************************************/
@/**************************************************************************/
#ifdef TX_INCLUDE_USER_DEFINE_FILE
#include "tx_user.h"
#endif

@ Offsets into TX_THREAD and TXM_MODULE_INSTANCE.  Hard-coded offsets in port
@ assembly are a standing hazard -- see issue #577 -- so these are checked
@ against offsetof at compile time in txm_module_manager_offset_check.c, and a
@ mismatch is a build failure rather than a fault at run time.
@
@ They are not the same as the Armv8-M port's: there the module instance pointer
@ sits at 0x90, and here it is 0x94 because the Cortex-R52 port keeps
@ tx_thread_vfp_enable ahead of the module fields in TX_THREAD_EXTENSION_2.

    .equ    TXM_THREAD_MODULE_INSTANCE,     0x94
    .equ    TXM_INSTANCE_PROPERTY_FLAGS,    0x0C
    .equ    TXM_INSTANCE_MPU_REGISTERS,     0x64

@ The property bits that say a module's region table was programmed:
@ TXM_MODULE_USER_MODE and TXM_MODULE_MEMORY_PROTECTION, which
@ TXM_MODULE_MANAGER_MODULE_SETUP requires together before it calls
@ _txm_module_manager_mm_register_setup.  The instance carries the whole
@ preamble word, compiler field included, so the two bits are masked out rather
@ than compared against.

    .equ    TXM_MODULE_PROTECTED_MASK,      0x03

@ Every thread in this port runs on the User-banked stack pointer: kernel threads
@ in System mode, module threads in User mode, and those two modes share SP_usr
@ and LR_usr.  That shared bank is what lets one save and restore path reach any
@ thread's stack without first asking who owns it.
@
@ So the scheduler has to run in System mode rather than SVC.  It is already in
@ System mode when it is reached from the context restore, from the system return
@ and from the idle path, but it is in SVC mode on the very first dispatch out of
@ the kernel enter, so the mode is forced below instead of assumed.  Getting this
@ wrong is silent rather than loud: writing sp in SVC mode sets SP_svc, the
@ exception return then switches to System mode, and the thread starts life on
@ whatever SP_usr happened to hold.
@
@ The return itself needs a mode that has an SPSR, which System mode has not got,
@ so the frame is popped in System mode and only the final exception return
@ borrows SVC.

    .equ    SVC_MODE_BITS,                  0x13
    .equ    SYS_MODE_BITS,                  0x1F

@ Offsets from the saved r0 word of an interrupt frame, which is where sp points
@ once the stack type, the saved CPSR and any VFP state have been popped.  The
@ frame itself is built by tx_thread_stack_build.S and the context restore.

    .equ    FRAME_PC_FROM_R0,               56

@ The kernel's window over the module area.  Must match MPU_MODULE_LOAD_REGION
@ in mpu.h; the offset check asserts the two agree.

    .equ    MPU_MODULE_WINDOW_REGION,       16

    .global     mpu_module_window_prbar
    .global     mpu_module_window_prlar

    .global     _tx_thread_execute_ptr
    .global     _tx_thread_current_ptr
    .global     _tx_timer_time_slice
    .global     _tx_execution_thread_enter
@
@
@/* Define the 16-bit Thumb mode veneer for _tx_thread_schedule for
@   applications calling this function from to 16-bit Thumb mode.  */
@
    .text
    .align  2
    .global $_tx_thread_schedule
    .type   $_tx_thread_schedule,function
$_tx_thread_schedule:
         .thumb
     BX        pc                                   @ Switch to 32-bit mode
     NOP                                            @
    .arm
     STMFD     sp!, {lr}                            @ Save return address
     BL        _tx_thread_schedule                  @ Call _tx_thread_schedule function
     LDMFD     sp!, {lr}                            @ Recover saved return address
     BX        lr                                   @ Return to 16-bit caller
@
@
    .text
    .align 2
@/**************************************************************************/
@/*                                                                        */
@/*  FUNCTION                                               RELEASE        */
@/*                                                                        */
@/*    _tx_thread_schedule                              Cortex-R52/GNU     */
@/*                                                           6.5.2        */
@/*  AUTHOR                                                                */
@/*                                                                        */
@/*    Frédéric Desbiens, Eclipse Foundation                               */
@/*                                                                        */
@/*    Derived from the Cortex-R5/GNU port originally written by           */
@/*    William E. Lamie, Microsoft Corporation.                            */
@/*                                                                        */
@/*  DESCRIPTION                                                           */
@/*                                                                        */
@/*    This function waits for a thread control block pointer to appear in */
@/*    the _tx_thread_execute_ptr variable.  Once a thread pointer appears */
@/*    in the variable, the corresponding thread is resumed.               */
@/*                                                                        */
@/*  INPUT                                                                 */
@/*                                                                        */
@/*    None                                                                */
@/*                                                                        */
@/*  OUTPUT                                                                */
@/*                                                                        */
@/*    None                                                                */
@/*                                                                        */
@/*  CALLS                                                                 */
@/*                                                                        */
@/*    None                                                                */
@/*                                                                        */
@/*  CALLED BY                                                             */
@/*                                                                        */
@/*    _tx_initialize_kernel_enter          ThreadX entry function         */
@/*    _tx_thread_system_return             Return to system from thread   */
@/*    _tx_thread_context_restore           Restore thread's context       */
@/*                                                                        */
@/**************************************************************************/
@VOID   _tx_thread_schedule(VOID)
@{
    .global _tx_thread_schedule
        .type  _tx_thread_schedule,function
_tx_thread_schedule:
@
@    /* Enable interrupts.  */
@
#ifdef TX_ENABLE_FIQ_SUPPORT
    CPSIE   if                                  @ Enable IRQ and FIQ interrupts
#else
    CPSIE   i                                   @ Enable IRQ interrupts
#endif
@
@    /* Wait for a thread to execute.  */
@    do
@    {
    LDR     r1, =_tx_thread_execute_ptr         @ Address of thread execute ptr
@
__tx_thread_schedule_loop:
@
    LDR     r0, [r1]                            @ Pickup next thread to execute
    CMP     r0, #0                              @ Is it NULL?
    BEQ     __tx_thread_schedule_loop           @ If so, keep looking for a thread
@
@    }
@    while(_tx_thread_execute_ptr == TX_NULL);
@
@    /* Yes! We have a thread to execute.  Lockout interrupts and
@       transfer control to it.  */
@
#ifdef TX_ENABLE_FIQ_SUPPORT
    CPSID   if                                  @ Disable IRQ and FIQ interrupts
#else
    CPSID   i                                   @ Disable IRQ interrupts
#endif
@
@    /* Setup the current thread pointer.  */
@    _tx_thread_current_ptr =  _tx_thread_execute_ptr;
@
    LDR     r1, =_tx_thread_current_ptr         @ Pickup address of current thread
    STR     r0, [r1]                            @ Setup current thread pointer
@
@    /* Increment the run count for this thread.  */
@    _tx_thread_current_ptr -> tx_thread_run_count++;
@
    LDR     r2, [r0, #4]                        @ Pickup run counter
    LDR     r3, [r0, #24]                       @ Pickup time-slice for this thread
    ADD     r2, r2, #1                          @ Increment thread run-counter
    STR     r2, [r0, #4]                        @ Store the new run counter
@
@    /* Setup time-slice, if present.  */
@    _tx_timer_time_slice =  _tx_thread_current_ptr -> tx_thread_time_slice;
@
    LDR     r2, =_tx_timer_time_slice           @ Pickup address of time-slice
                                                @   variable
@
@    /* Enter System mode before touching sp, so that the stack pointer written
@       below is the User-banked one every thread in this port actually runs on.
@       Nothing between here and the write uses the stack, which matters because
@       sp is undefined for this mode until it is set.  */
@
    CPS     #SYS_MODE_BITS                      @ Threads run on SP_usr
@
    LDR     sp, [r0, #8]                        @ Switch stack pointers
    STR     r3, [r2]                            @ Setup time-slice
@
@    /* Load this thread's MPU regions, if it belongs to a module.  */
@
    LDR     r1, [r0, #TXM_THREAD_MODULE_INSTANCE]   @ Pickup module instance pointer
    CMP     r1, #0                                  @ Is this a module thread?
    BEQ     __tx_module_regions_off                 @ No, close the module regions
@
@    /* Ask the PROPERTY FLAGS whether this module has a region table, not the
@       data start.  The data start is set for every module the loader accepts,
@       protected or not, so testing it says only "a module was loaded" -- and
@       the branch not taken here is the branch that closes the kernel's window
@       over module memory.  Programming a zeroed table and then closing the
@       window leaves an unprotected module with no mapping at all rather than
@       with a weaker one.
@
@       TXM_MODULE_MANAGER_REQUIRED_OPTIONS makes this test redundant: the loader
@       refuses anything that does not have both bits.  It is written anyway so
@       that the scheduler depends on a field it can see rather than on a loader
@       invariant it cannot, and so that relaxing REQUIRED_OPTIONS degrades to
@       "the module runs under the kernel's window" instead of to a fault on its
@       first instruction.  */
@
    LDR     r2, [r1, #TXM_INSTANCE_PROPERTY_FLAGS]  @ Pickup module property flags
    AND     r2, r2, #TXM_MODULE_PROTECTED_MASK      @ Keep user mode and protection
    CMP     r2, #TXM_MODULE_PROTECTED_MASK          @ Both asked for?
    BNE     __tx_module_regions_off                 @ No, close the module regions
@
@    /* Eight regions, written directly rather than through PRSELR.  CRm and opc2
@       are encoded in the instruction, not held in a register, so this cannot be
@       a loop -- and unrolled is what we want anyway: sixteen writes with one
@       barrier pair at the end, where PRSELR would need an ISB per region.
@
@       Regions 8 and 9 are CRm c12, 10 and 11 are c13, 12 and 13 are c14, 14 and
@       15 are c15.  Even regions use opc2 0 and 1, odd ones 4 and 5.
@
@       ON THE ORDER, which is worth stating because it looks wrong.  These eight
@       regions describe memory the kernel's window over the module area also
@       describes, and that window is not closed until after the last write below.
@       Between the two, the programmed map holds an overlap -- the thing the
@       whole design exists to avoid, and an access hitting two enabled regions
@       is an architected translation fault on this core (TRM 8.1), not something
@       left to the implementation.
@
@       So the window has to be bounded exactly rather than waved at.  It is not
@       shortened by the barriers: the ISB that PRSELR needs before the window's
@       PRLAR can be written comes first, so from that ISB to the closing ISB the
@       eight regions and the window are both architecturally in force.  What
@       makes the overlap harmless is that no access inside it can hit both.
@
@         - Every instruction fetched from the first MCR below to the closing ISB
@           comes from this function, which lives in the kernel's own code region
@           and not in the module area.
@         - The only data read is the region table walked by the LDMIAs, which
@           lives in the TXM_MODULE_INSTANCE the application supplied.
@         - The thread's stack is module memory, and nothing here touches it: sp
@           was loaded above, and the first access through it is the frame pop
@           after __tx_module_regions_done, past the closing ISB.
@         - IRQ, and FIQ where it is built in, have been masked since the CPSID
@           taken once a thread was picked, so no exception entry can insert an
@           access of its own.
@
@       Speculation does not reopen it either: the MPU stops a speculative access
@       from reaching the bus but raises no translation or permission fault for
@       it (TRM 8.1).  Only committed accesses fault, and the list above is all of
@       them.  The barrier pair at the end is therefore placed for the transition
@       as a whole rather than to shorten this window.
@
@       That does put one requirement on the application: a TXM_MODULE_INSTANCE
@       must not live inside the module area.  Both examples keep theirs in .bss,
@       which is inside the kernel's data region and outside every region a
@       module is given.  */
@
    ADD     r1, r1, #TXM_INSTANCE_MPU_REGISTERS     @ Address of the region table
@
    LDMIA   r1!, {r2, r3}                           @ Region 8: base, limit
    MCR     p15, 0, r2, c6, c12, 0                  @ PRBAR8
    MCR     p15, 0, r3, c6, c12, 1                  @ PRLAR8
    LDMIA   r1!, {r2, r3}                           @ Region 9
    MCR     p15, 0, r2, c6, c12, 4                  @ PRBAR9
    MCR     p15, 0, r3, c6, c12, 5                  @ PRLAR9
    LDMIA   r1!, {r2, r3}                           @ Region 10
    MCR     p15, 0, r2, c6, c13, 0                  @ PRBAR10
    MCR     p15, 0, r3, c6, c13, 1                  @ PRLAR10
    LDMIA   r1!, {r2, r3}                           @ Region 11
    MCR     p15, 0, r2, c6, c13, 4                  @ PRBAR11
    MCR     p15, 0, r3, c6, c13, 5                  @ PRLAR11
    LDMIA   r1!, {r2, r3}                           @ Region 12
    MCR     p15, 0, r2, c6, c14, 0                  @ PRBAR12
    MCR     p15, 0, r3, c6, c14, 1                  @ PRLAR12
    LDMIA   r1!, {r2, r3}                           @ Region 13
    MCR     p15, 0, r2, c6, c14, 4                  @ PRBAR13
    MCR     p15, 0, r3, c6, c14, 5                  @ PRLAR13
    LDMIA   r1!, {r2, r3}                           @ Region 14
    MCR     p15, 0, r2, c6, c15, 0                  @ PRBAR14
    MCR     p15, 0, r3, c6, c15, 1                  @ PRLAR14
    LDMIA   r1!, {r2, r3}                           @ Region 15
    MCR     p15, 0, r2, c6, c15, 4                  @ PRBAR15
    MCR     p15, 0, r3, c6, c15, 5                  @ PRLAR15
@
@
@    /* Close the kernel's window over the module area.  It covers the same
@       memory the regions just loaded do, and PMSAv8-R has no region priority:
@       an access hitting more than one enabled region takes a translation fault
@       (TRM 8.1).  The abort seen on this part is that architected result, not a
@       part-specific resolution of unpredictable behaviour.  A module thread
@       reaches its own memory through the regions above and needs nothing else.
@
@       Region 16 is programmed through PRSELR here, and not because it has no
@       direct encoding: TRM 8.4 and Table 8-9 give PRBAR16 and PRLAR16 at CP15
@       op1 1, CRm c8, opc2 0 and 1.  The register descriptions at 3.3.85 and
@       3.3.86 contradict that and say direct access stops at PRBAR15.  The
@       selector sequence is the one proven on silicon, so it stays until the
@       op1 1 form has been measured on both targets; do not "correct" this back
@       to the 3.3.85 claim.  Clearing PRLAR is what disables the region.  */
@
    MOV     r2, #MPU_MODULE_WINDOW_REGION
    MCR     p15, 0, r2, c6, c2, 1                   @ PRSELR
    ISB
    MOV     r2, #0
    MCR     p15, 0, r2, c6, c3, 1                   @ PRLAR, region disabled
@
    DSB     sy                                      @ One barrier pair for the block
    ISB
    B       __tx_module_regions_done
@
__tx_module_regions_off:
@
@    /* Not a module thread, or a module without protection.  Close all eight
@       regions rather than leaving the previous module's windows open: a thread
@       that owns nothing must reach nothing, and the alternative is that whatever
@       ran last silently lends its memory to whatever runs next.
@
@       Only PRLAR is written, because clearing its enable bit is what closes the
@       region; the base is irrelevant while it is disabled.  */
@
    MOV     r2, #0                                  @ Region disabled
    MCR     p15, 0, r2, c6, c12, 1                  @ PRLAR8
    MCR     p15, 0, r2, c6, c12, 5                  @ PRLAR9
    MCR     p15, 0, r2, c6, c13, 1                  @ PRLAR10
    MCR     p15, 0, r2, c6, c13, 5                  @ PRLAR11
    MCR     p15, 0, r2, c6, c14, 1                  @ PRLAR12
    MCR     p15, 0, r2, c6, c14, 5                  @ PRLAR13
    MCR     p15, 0, r2, c6, c15, 1                  @ PRLAR14
    MCR     p15, 0, r2, c6, c15, 5                  @ PRLAR15
@
@    /* Open the kernel's window over the module area, now that no module region
@       is enabled to overlap it.  This is the only thing that lets privileged
@       code reach module memory: no boot region covers it, so without this the
@       manager cannot read a module's preamble to load it.
@
@       Turning it on here, rather than leaving it on permanently, is what keeps
@       it and the module's own regions mutually exclusive without anyone having
@       to remember to bracket a call.  A thread that owns no module gets the
@       window; a thread that owns one gets its regions instead.
@
@       The two register words are computed once by mpu_module_window_init and
@       read from memory here, so this code holds no register layout.  */
@
    MOV     r2, #MPU_MODULE_WINDOW_REGION
    MCR     p15, 0, r2, c6, c2, 1                   @ PRSELR
    ISB
    LDR     r2, =mpu_module_window_prbar
    LDR     r3, [r2]
    MCR     p15, 0, r3, c6, c3, 0                   @ PRBAR
    LDR     r2, =mpu_module_window_prlar
    LDR     r3, [r2]
    MCR     p15, 0, r3, c6, c3, 1                   @ PRLAR, region enabled
@
    DSB     sy
    ISB
@
__tx_module_regions_done:
@
@    /* Switch to the thread's stack.  */
@    sp =  _tx_thread_execute_ptr -> tx_thread_stack_ptr;
@
#ifdef TX_ENABLE_EXECUTION_CHANGE_NOTIFY
@
@    /* Call the thread entry function to indicate the thread is executing.  */
@
#ifdef TX_ENABLE_VFP_SUPPORT
    MOV     r5, r0                          @ Preserve thread pointer for VFP restore
#endif
    BL      _tx_execution_thread_enter      @ Call the thread execution enter function
#ifdef TX_ENABLE_VFP_SUPPORT
    MOV     r0, r5                          @ Recover thread pointer before restoring r5
#endif
#endif
@
@    /* Determine if an interrupt frame or a synchronous task suspension frame
@   is present.  */
@
    LDMIA   sp!, {r4, r5}                       @ Pickup the stack type and saved CPSR
    CMP     r4, #0                              @ Check for synchronous context switch
    BEQ     _tx_solicited_return
@
@    /* r5 holds the thread's CPSR.  It cannot go into SPSR yet: this is System
@       mode, which has no SPSR, so it is carried to the SVC borrow below.  */
@
#ifdef TX_ENABLE_VFP_SUPPORT
    LDR     r1, [r0, #144]                      @ Pickup the VFP enabled flag
    CMP     r1, #0                              @ Is the VFP enabled?
    BEQ     _tx_skip_interrupt_vfp_restore      @ No, skip VFP interrupt restore
    VLDMIA  sp!, {D0-D15}                       @ Recover D0-D15
    LDR     r4, [sp], #4                        @ Pickup FPSCR
    VMSR    FPSCR, r4                           @ Restore FPSCR
_tx_skip_interrupt_vfp_restore:
#endif
@
@    /* sp now points at the saved r0, whether or not VFP state was in the way,
@       which is why the frame position is captured here rather than computed from
@       the thread's stack pointer.  r1 survives the mode change: r0-r7 are common
@       to every mode.
@
@       The two halves of the return have to be prepared in different modes.  SVC
@       holds the SPSR and the return address; System mode holds the sp and lr the
@       thread itself will use.  Preparing SVC first means the frame pop can end in
@       System mode with nothing left to do but the return.  */
@
    MOV     r1, sp                              @ Frame position, at the saved r0
    CPS     #SVC_MODE_BITS                      @ Borrow a mode that has an SPSR
    MSR     SPSR_cxsf, r5                       @ Thread's CPSR, applied by the return
    LDR     lr, [r1, #FRAME_PC_FROM_R0]         @ Thread's resume address
    CPS     #SYS_MODE_BITS                      @ Back to the thread's own bank
@
    LDMIA   sp!, {r0-r12, lr}                   @ Restore, LR_usr included
    ADD     sp, sp, #4                          @ Step over the saved pc
@
@    /* SP_usr and LR_usr are now the thread's.  Only the exception return is left,
@       and it must happen in the mode holding the SPSR -- switching back does not
@       disturb either, because SVC banks its own sp and lr.  */
@
    CPS     #SVC_MODE_BITS                      @ Mode holding SPSR and the address
    MOVS    pc, lr                              @ Return to point of thread interrupt
@
_tx_solicited_return:
#ifdef TX_ENABLE_VFP_SUPPORT
    LDR     r1, [r0, #144]                      @ Pickup the VFP enabled flag
    CMP     r1, #0                              @ Is the VFP enabled?
    BEQ     _tx_skip_solicited_vfp_restore      @ No, skip VFP solicited restore
    VLDMIA  sp!, {D8-D15}                       @ Recover D8-D15
    LDR     r4, [sp], #4                        @ Pickup FPSCR
    VMSR    FPSCR, r4                           @ Restore FPSCR
_tx_skip_solicited_vfp_restore:
#endif
    MOV     r0, r5                              @ Move CPSR to scratch register
    LDMIA   sp!, {r4-r11, lr}                   @ Return to thread synchronously
    MSR     CPSR_cxsf, r0                       @ Recover CPSR
@
#ifdef __THUMB_INTERWORK
    BX      lr                                  @ Return to caller
#else
    MOV     pc, lr                              @ Return to caller
#endif
@
@}
@
@
#ifdef TX_ENABLE_VFP_SUPPORT
    .global tx_thread_vfp_enable
    .type  tx_thread_vfp_enable,function
tx_thread_vfp_enable:
    MRS     r2, CPSR                            @ Pickup the CPSR
#ifdef TX_ENABLE_FIQ_SUPPORT
    CPSID   if                                  @ Disable IRQ and FIQ interrupts
#else
    CPSID   i                                   @ Disable IRQ interrupts
#endif
    LDR     r0, =_tx_thread_current_ptr         @ Build current thread pointer address
    LDR     r1, [r0]                            @ Pickup current thread pointer
    CMP     r1, #0                              @ Check for NULL thread pointer
    BEQ     __tx_no_thread_to_enable            @ If NULL, skip VFP enable
    MOV     r0, #1                              @ Build enable value
    STR     r0, [r1, #144]                      @ Set the VFP enable flag (tx_thread_vfp_enable field in TX_THREAD)
__tx_no_thread_to_enable:
    MSR     CPSR_cxsf, r2                       @ Recover CPSR
    BX      LR                                  @ Return to caller
@
    .global tx_thread_vfp_disable
    .type  tx_thread_vfp_disable,function
tx_thread_vfp_disable:
    MRS     r2, CPSR                            @ Pickup the CPSR
#ifdef TX_ENABLE_FIQ_SUPPORT
    CPSID   if                                  @ Disable IRQ and FIQ interrupts
#else
    CPSID   i                                   @ Disable IRQ interrupts
#endif
    LDR     r0, =_tx_thread_current_ptr         @ Build current thread pointer address
    LDR     r1, [r0]                            @ Pickup current thread pointer
    CMP     r1, #0                              @ Check for NULL thread pointer
    BEQ     __tx_no_thread_to_disable           @ If NULL, skip VFP disable
    MOV     r0, #0                              @ Build disable value
    STR     r0, [r1, #144]                      @ Clear the VFP enable flag (tx_thread_vfp_enable field in TX_THREAD)
__tx_no_thread_to_disable:
    MSR     CPSR_cxsf, r2                       @ Recover CPSR
    BX      LR                                  @ Return to caller
#endif

