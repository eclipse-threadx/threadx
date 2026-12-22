/***************************************************************************/
/* Copyright (c) 2024 Microsoft Corporation                                */
/* Copyright (c) 2026 Eclipse ThreadX contributors                         */
/*                                                                         */
/* This program and the accompanying materials are made available under    */
/* the terms of the MIT License which is available at                      */
/* https://opensource.org/licenses/MIT.                                    */
/*                                                                         */
/* SPDX-License-Identifier: MIT                                            */
/***************************************************************************/
/* Portions of this file were generated with AI assistance. */

#include "plic.h"
#include "hwtimer.h"
#include "uart.h"
#include <stdint.h>
#include <stddef.h>

void *memset(void *des, int c, size_t n)
{
    volatile unsigned char *target = (volatile unsigned char *)des;

    for (size_t i = 0; i < n; i++)
        target[i] = (unsigned char)c;
    return des;
}


int board_init(void)
{
	int ret;
	ret = plic_init();
	if(ret)
		return ret;
	ret = uart_init();
	if(ret)
		return ret;
	ret = hwtimer_init();
	if(ret)
		return ret;
	return 0;
}
