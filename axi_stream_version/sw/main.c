/******************************************************************************
 * @file    main.c
 * @brief   Simple, reusable bare-metal Vitis template for Zynq-7000 AXI4-Stream
 *          accelerators using AXI DMA (Simple Polling Mode).
 *
 * @note    Requires "input_data.h" defining a 64-byte aligned tx_buffer[] array.
 ******************************************************************************/

#include "xparameters.h"
#include "xaxidma.h"
#include "xil_cache.h"
#include "xil_printf.h"
#include "xtime_l.h"
#include "input_data.h"   /* Provides: static u8 tx_buffer[...] */

/* ============================================================================
 * 1. CONFIGURATION (Edit only this section when reusing for other IPs)
 * ============================================================================ */
#define DMA_DEV_ID          XPAR_AXIDMA_0_DEVICE_ID

/* Output word type matching M00_AXIS_TDATA width (e.g., u8, u16, u32) */
typedef u32                 out_t;

/* Sample counts & byte sizes (automatically inferred from tx_buffer) */
#define NUM_IN_SAMPLES      (sizeof(tx_buffer) / sizeof(tx_buffer[0]))
#define NUM_OUT_SAMPLES     NUM_IN_SAMPLES

#define TX_BYTES            (sizeof(tx_buffer))
#define RX_BYTES            (NUM_OUT_SAMPLES * sizeof(out_t))

/* 64-byte aligned DDR buffer to match ARM Cortex-A9 cache line size */
static out_t rx_buffer[NUM_OUT_SAMPLES] __attribute__((aligned(64)));

/* ============================================================================
 * 2. MAIN APPLICATION
 * ============================================================================ */
int main(void)
{
    XAxiDma dma;
    XAxiDma_Config *cfg;
    XTime t_start, t_end;
    u32 timeout = 10000000U;
    int status;

    xil_printf("\r\n--- Zynq AXI4-Stream Accelerator (%u samples) ---\r\n",
               (unsigned int)NUM_IN_SAMPLES);

    /* ------------------------------------------------------------------------
     * STEP 1: Initialize and reset AXI DMA (Polling Mode)
     * ------------------------------------------------------------------------ */
    cfg = XAxiDma_LookupConfig(DMA_DEV_ID);
    if (!cfg) {
        xil_printf("[ERROR] DMA hardware config not found.\r\n");
        return XST_FAILURE;
    }

    status = XAxiDma_CfgInitialize(&dma, cfg);
    if (status != XST_SUCCESS || XAxiDma_HasSg(&dma)) {
        xil_printf("[ERROR] DMA init failed or Scatter-Gather is enabled.\r\n");
        return XST_FAILURE;
    }

    /* Reset DMA to clear any leftover state from previous JTAG runs */
    XAxiDma_Reset(&dma);
    while (!XAxiDma_ResetIsDone(&dma));

    /* Disable interrupts (we use simple polling) */
    XAxiDma_IntrDisable(&dma, XAXIDMA_IRQ_ALL_MASK, XAXIDMA_DEVICE_TO_DMA);
    XAxiDma_IntrDisable(&dma, XAXIDMA_IRQ_ALL_MASK, XAXIDMA_DMA_TO_DEVICE);

    /* ------------------------------------------------------------------------
     * STEP 2: Flush CPU Data Cache before DMA access
     * ------------------------------------------------------------------------ */
    Xil_DCacheFlushRange((UINTPTR)tx_buffer, TX_BYTES);
    Xil_DCacheFlushRange((UINTPTR)rx_buffer, RX_BYTES);

    /* ------------------------------------------------------------------------
     * STEP 3: Start DMA transfers (Arm S2MM receive FIRST, then MM2S send)
     * ------------------------------------------------------------------------ */
    XTime_GetTime(&t_start);

    /* PL -> DDR (Receive) */
    status = XAxiDma_SimpleTransfer(&dma, (UINTPTR)rx_buffer, RX_BYTES, XAXIDMA_DEVICE_TO_DMA);
    if (status != XST_SUCCESS) {
        xil_printf("[ERROR] S2MM transfer failed.\r\n");
        return XST_FAILURE;
    }

    /* DDR -> PL (Send) */
    status = XAxiDma_SimpleTransfer(&dma, (UINTPTR)tx_buffer, TX_BYTES, XAXIDMA_DMA_TO_DEVICE);
    if (status != XST_SUCCESS) {
        xil_printf("[ERROR] MM2S transfer failed.\r\n");
        return XST_FAILURE;
    }

    /* ------------------------------------------------------------------------
     * STEP 4: Wait until both DMA channels finish (requires TLAST from IP)
     * ------------------------------------------------------------------------ */
    while (XAxiDma_Busy(&dma, XAXIDMA_DMA_TO_DEVICE) ||
           XAxiDma_Busy(&dma, XAXIDMA_DEVICE_TO_DMA)) {
        if (--timeout == 0) {
            xil_printf("[ERROR] DMA timeout! Check M00_AXIS TLAST signal.\r\n");
            return XST_FAILURE;
        }
    }

    XTime_GetTime(&t_end);

    /* ------------------------------------------------------------------------
     * STEP 5: Invalidate RX Cache so CPU reads fresh results from DDR
     * ------------------------------------------------------------------------ */
    Xil_DCacheInvalidateRange((UINTPTR)rx_buffer, RX_BYTES);

    u32 elapsed_us = (u32)(((t_end - t_start) * 1000000ULL) / COUNTS_PER_SECOND);
    xil_printf("[PASS] Done in %lu us.\r\n\r\n", (unsigned long)elapsed_us);

    /* ------------------------------------------------------------------------
     * STEP 6: Unpack and print the entire output image
     *         Format: 0x00RRGGBB -> R[23:16], G[15:8], B[7:0]
     *         (Adapt bit shifts here if your future IP packs data differently)
     * ------------------------------------------------------------------------ */
    for (u32 i = 0; i < NUM_OUT_SAMPLES; i++) {
        u32 pixel = rx_buffer[i];
        u8 r = (pixel >> 16) & 0xFFU;
        u8 g = (pixel >> 8)  & 0xFFU;
        u8 b =  pixel        & 0xFFU;

        xil_printf("Pixel %4u -> R: %3u, G: %3u, B: %3u\r\n",
                   (unsigned int)i, r, g, b);
    }

    return XST_SUCCESS;
}
