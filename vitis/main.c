/******************************************************************************
*
* Copyright (C) 2009 - 2014 Xilinx, Inc.  All rights reserved.
*
* Permission is hereby granted, free of charge, to any person obtaining a copy
* of this software and associated documentation files (the "Software"), to deal
* in the Software without restriction, including without limitation the rights
* to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
* copies of the Software, and to permit persons to whom the Software is
* furnished to do so, subject to the following conditions:
*
* The above copyright notice and this permission notice shall be included in
* all copies or substantial portions of the Software.
*
* Use of the Software is limited solely to applications:
* (a) running on a Xilinx device, or
* (b) that interact with a Xilinx device through a bus or interconnect.
*
* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
* IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
* FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
* XILINX  BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
* WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF
* OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
* SOFTWARE.
*
* Except as contained in this notice, the name of the Xilinx shall not be used
* in advertising or otherwise to promote the sale, use or other dealings in
* this Software without prior written authorization from Xilinx.
*
******************************************************************************/

/*
 * helloworld.c: simple test application
 *
 * This application configures UART 16550 to baud rate 9600.
 * PS7 UART (Zynq) is not initialized by this application, since
 * bootrom/bsp configures it to baud rate 115200
 *
 * ------------------------------------------------
 * | UART TYPE   BAUD RATE                        |
 * ------------------------------------------------
 *   uartns550   9600
 *   uartlite    Configurable only in HW design
 *   ps7_uart    115200 (configured by bootrom/bsp)
 */


#include "xparameters.h"
#include "xil_io.h"
#include "xil_printf.h"
#include "xuartlite_l.h"
#include <stdint.h>
#include <stdio.h>

#define LOGREG_BASE     XPAR_LOGREG_IP_0_S00_AXI_BASEADDR
#define UART_BASE       XPAR_AXI_UARTLITE_0_BASEADDR

#define REG_CONTROL     0x00 //kich hoat suy luan
#define REG_STATUS      0x04 //trang thai busy, done
#define REG_FEATURES    0x08 //4 dac trung
#define REG_THRESHOLD   0x0C //nguong phan lop
#define REG_RESULT      0x10 //sigmoid, class
#define REG_LOGIT       0x14 //MAC
#define REG_ID          0x18 //ma nhan dang IP

#define STATUS_BUSY     0x01
#define STATUS_DONE     0x02
#define TIMEOUT         100000U //gioi han so lan kiem tra trang thai

// Ghi thanh ghi IP
static void logreg_write(uint32_t offset, uint32_t data)
{
    Xil_Out32(LOGREG_BASE + offset, data);
}

// Doc thanh ghi IP
static uint32_t logreg_read(uint32_t offset)
{
    return Xil_In32(LOGREG_BASE + offset);
}

// Dong goi 4 dac trung INT8
static uint32_t pack_features(
    int8_t x0, int8_t x1,
    int8_t x2, int8_t x3)
{
    return ((uint32_t)(uint8_t)x0)
         | ((uint32_t)(uint8_t)x1 << 8)
         | ((uint32_t)(uint8_t)x2 << 16)
         | ((uint32_t)(uint8_t)x3 << 24);
}

// Nhan mot dong du lieu qua UART
static void uart_readline(char *buf, int size)
{
    int index = 0;
    int overflow = 0;
    char c;

    while (1)
    {
        c = XUartLite_RecvByte(UART_BASE);

        if (c == '\n' || c == '\r')
        {
            if (index > 0)
                break;
            else
                continue;
        }

        if (index < size - 1)
            buf[index++] = c;
        else
            overflow = 1;
    }

    buf[index] = '\0';

    if (overflow)
        buf[0] = '\0';
}

// Dieu khien IP thuc hien suy luan
static void logreg_predict(
    int8_t x0, int8_t x1,
    int8_t x2, int8_t x3)
{
    uint32_t result;
    uint32_t timeout;
    int32_t acc;
    uint32_t probability;
    uint32_t class_out;

    // Cho IP san sang
    timeout = TIMEOUT;

    while (logreg_read(REG_STATUS) & STATUS_BUSY)
    {
        if (--timeout == 0)
        {
            xil_printf("ERROR,BUSY_TIMEOUT\r\n");
            return;
        }
    }

    // Ghi du lieu dau vao
    logreg_write(REG_FEATURES,
                 pack_features(x0, x1, x2, x3));

    // Thiet lap nguong phan lop
    logreg_write(REG_THRESHOLD, 128);

    // Bat dau suy luan
    logreg_write(REG_CONTROL, 1);

    // Cho IP hoan thanh
    timeout = TIMEOUT;

    while (!(logreg_read(REG_STATUS) & STATUS_DONE))
    {
        if (--timeout == 0)
        {
            xil_printf("ERROR,DONE_TIMEOUT\r\n");
            return;
        }
    }

    // Doc ket qua
    result = logreg_read(REG_RESULT); //1 bit class & 8 bit probability
    acc = (int32_t)logreg_read(REG_LOGIT);

    probability = result & 0xFF;
    class_out = (result >> 8) & 0x01;

    // Gui ket qua ve Python
    xil_printf("RESULT,%d,%d,%d\r\n",
               acc, probability, class_out);
}

// Tach 4 dac trung INT8 tu chuoi UART
static int parse_features(const char *buf, int *x)
{
    int i, sign, value;

    for (i = 0; i < 4; i++)
    {
        sign = 1;
        value = 0;

        // Xu ly so am
        if (*buf == '-')
        {
            sign = -1;
            buf++;
        }

        // Kiem tra ky tu dau tien
        if (*buf < '0' || *buf > '9')
            return 0;

        // Chuyen ky tu ASCII thanh so nguyen
        while (*buf >= '0' && *buf <= '9')
        {
            value = value * 10 + (*buf - '0');
            buf++;
            if (value > 128)
                return 0;
        }
        x[i] = sign * value;

        // Kiem tra mien gia tri INT8
        if (x[i] < -128 || x[i] > 127)
            return 0;

        // Kiem tra dau phay giua cac dac trung
        if (i < 3)
        {
            if (*buf != ',')
                return 0;
            buf++;
        }
    }

    // Kiem tra ket thuc chuoi
    return (*buf == '\0');
}

int main(void)
{
    char rx_buffer[64];
    int x[4];

    // Kiem tra ID cua IP (LRG1)
    if (logreg_read(REG_ID) != 0x4C524731U)
    {
        xil_printf("ERROR,INVALID_IP_ID\r\n");
        return -1;
    }

    xil_printf("LOGREG_READY\r\n");

    while (1)
    {
        xil_printf("WAITING_DATA\r\n");

        // Nhan du lieu tu may tinh
        uart_readline(rx_buffer, sizeof(rx_buffer));

        // Hien thi du lieu vua nhan
        xil_printf("DATA: %s\r\n", rx_buffer);

        // Tach va kiem tra 4 dac trung INT8
        if (!parse_features(rx_buffer, x))
        {
            xil_printf("ERROR,INVALID_DATA\r\n");
            continue;
        }

        // Thuc hien suy luan
        logreg_predict(
            (int8_t)x[0],
            (int8_t)x[1],
            (int8_t)x[2],
            (int8_t)x[3]
        );
    }

    return 0;
}
