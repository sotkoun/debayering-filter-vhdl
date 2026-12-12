`timescale 1ns / 1ps

module tb_filter_system;

    reg  clk_gen   = 1'b0;
    wire ps_clk_w;
    wire ps_porb_w;
    wire ps_srstb_w;

    reg  porb_r    = 1'b0;
    reg  srstb_r   = 1'b0;

    always #15 clk_gen = ~clk_gen;

    assign ps_clk_w   = clk_gen;
    assign ps_porb_w  = porb_r;
    assign ps_srstb_w = srstb_r;

    filter_system_wrapper dut (
        .FIXED_IO_ps_clk   (ps_clk_w),
        .FIXED_IO_ps_porb  (ps_porb_w),
        .FIXED_IO_ps_srstb (ps_srstb_w)
    );

    localparam [31:0] DMA_BASE    = 32'h4040_0000;
    localparam [31:0] MM2S_DMACR  = DMA_BASE + 32'h00;
    localparam [31:0] MM2S_DMASR  = DMA_BASE + 32'h04;
    localparam [31:0] MM2S_SA     = DMA_BASE + 32'h18;
    localparam [31:0] MM2S_LENGTH = DMA_BASE + 32'h28;

    localparam [31:0] S2MM_DMACR  = DMA_BASE + 32'h30;
    localparam [31:0] S2MM_DMASR  = DMA_BASE + 32'h34;
    localparam [31:0] S2MM_DA     = DMA_BASE + 32'h48;
    localparam [31:0] S2MM_LENGTH = DMA_BASE + 32'h58;

    localparam [31:0] SRC_ADDR    = 32'h0100_0000;
    localparam [31:0] DST_ADDR    = 32'h0200_0000;
    localparam integer IN_BYTES    = 1024;
    localparam integer OUT_BYTES   = 4096;
    localparam integer NUM_PIXELS  = OUT_BYTES / 4;
    localparam integer BURST_BYTES = 64;
    localparam integer NUM_BURSTS  = IN_BYTES / BURST_BYTES;

    reg [7:0]    raw_mem [0:IN_BYTES-1];
    reg [1:0]    resp;
    reg [31:0]   read_val;
    reg [31:0]   mm2s_val;
    reg [1023:0] mem_rd_data;
    reg [31:0]   word_val;
    integer      i;
    integer      burst_idx;
    integer      timeout;
    integer      mm2s_to;
    integer      fd_in;
    integer      fd_out;
    integer      dec_val;
    integer      scan_cnt;

    task display_pixel(input integer idx);
        reg [1023:0] tmp_data;
        reg [31:0]   px_val;
        begin
            dut.filter_system_i.processing_system7_0.inst.read_mem(DST_ADDR + (idx * 4), 4, tmp_data);
            px_val = tmp_data[31:0];
            $display("Pixel[%0d]: 0x%08h (R=%0d, G=%0d, B=%0d)",
                     idx, px_val, px_val[23:16], px_val[15:8], px_val[7:0]);
        end
    endtask

    initial begin
        dut.filter_system_i.processing_system7_0.inst.set_debug_level_info(0);

        porb_r  = 1'b0;
        srstb_r = 1'b0;
        #200;
        porb_r  = 1'b1;
        srstb_r = 1'b1;
        #200;

        dut.filter_system_i.processing_system7_0.inst.fpga_soft_reset(32'h1);
        #500;
        dut.filter_system_i.processing_system7_0.inst.fpga_soft_reset(32'h0);
        #500;

        $display("=== [1] Loading 32x32 decimal Bayer image from input.txt into DDR @ 0x%08h ===", SRC_ADDR);
        for (i = 0; i < IN_BYTES; i = i + 1) begin
            raw_mem[i] = 8'h00;
        end

        fd_in = $fopen("input.txt", "r");
        if (fd_in == 0) begin
            $display("=== [ERROR] Could not open input.txt in current simulation directory! ===");
        end else begin
            i = 0;
            while ((i < IN_BYTES) && !$feof(fd_in)) begin
                scan_cnt = $fscanf(fd_in, "%d\n", dec_val);
                if (scan_cnt == 1) begin
                    raw_mem[i] = dec_val[7:0];
                    i = i + 1;
                end
            end
            $fclose(fd_in);
            $display("Loaded %0d decimal bytes from input.txt", i);
        end

        for (i = 0; i < (IN_BYTES / 4); i = i + 1) begin
            word_val = { raw_mem[i*4+3], raw_mem[i*4+2], raw_mem[i*4+1], raw_mem[i*4+0] };
            dut.filter_system_i.processing_system7_0.inst.write_mem(word_val, SRC_ADDR + (i * 4), 4);
        end

        for (i = 0; i < NUM_PIXELS; i = i + 1) begin
            dut.filter_system_i.processing_system7_0.inst.write_mem(32'h0000_0000, DST_ADDR + (i * 4), 4);
        end

        dut.filter_system_i.processing_system7_0.inst.read_mem(SRC_ADDR, 4, mem_rd_data);
        $display("Check SRC @ 0x%08h = 0x%08h (bytes: %0d, %0d, %0d, %0d)",
                 SRC_ADDR, mem_rd_data[31:0],
                 mem_rd_data[7:0], mem_rd_data[15:8], mem_rd_data[23:16], mem_rd_data[31:24]);

        $display("=== [2] Resetting AXI DMA ===");
        dut.filter_system_i.processing_system7_0.inst.write_data(MM2S_DMACR, 4, 32'h0000_0004, resp);
        dut.filter_system_i.processing_system7_0.inst.write_data(S2MM_DMACR, 4, 32'h0000_0004, resp);
        #200;

        $display("=== [3] Sending MM2S in %0d bursts of %0d bytes (with TVALID gaps & delayed S2MM backpressure) ===",
                 NUM_BURSTS, BURST_BYTES);
        dut.filter_system_i.processing_system7_0.inst.write_data(MM2S_DMACR, 4, 32'h0000_0001, resp);

        for (burst_idx = 0; burst_idx < NUM_BURSTS; burst_idx = burst_idx + 1) begin
            // Μετά το 10ο burst (640 bytes) ξεκινάμε το S2MM, αφού πρώτα γέμισε το output FIFO (TREADY=0)
            if (burst_idx == 10) begin
                $display("=== [4] Starting S2MM (Write to DDR) after output FIFO backpressure ===");
                dut.filter_system_i.processing_system7_0.inst.write_data(S2MM_DMACR,  4, 32'h0000_0001, resp);
                dut.filter_system_i.processing_system7_0.inst.write_data(S2MM_DA,     4, DST_ADDR,      resp);
                dut.filter_system_i.processing_system7_0.inst.write_data(S2MM_LENGTH, 4, OUT_BYTES,     resp);
            end

            dut.filter_system_i.processing_system7_0.inst.write_data(MM2S_SA,     4, SRC_ADDR + (burst_idx * BURST_BYTES), resp);
            dut.filter_system_i.processing_system7_0.inst.write_data(MM2S_LENGTH, 4, BURST_BYTES, resp);

            mm2s_val = 32'h0;
            mm2s_to  = 0;
            while (((mm2s_val & 32'h0000_0002) == 0) && (mm2s_to < 100)) begin
                #200;
                dut.filter_system_i.processing_system7_0.inst.read_data(MM2S_DMASR, 4, mm2s_val, resp);
                mm2s_to = mm2s_to + 1;
            end
            dut.filter_system_i.processing_system7_0.inst.write_data(MM2S_DMASR, 4, 32'h0000_1000, resp);

            // Παύση DDR ώστε το S00_AXIS_TVALID να πέφτει στο 0 ανάμεσα στα bursts των 64 bytes
            #800;
        end

        $display("=== [5] Waiting for S2MM completion... ===");
        read_val = 32'h0;
        timeout  = 0;
        while (((read_val & 32'h0000_0002) == 0) && (timeout < 300)) begin
            #1000;
            dut.filter_system_i.processing_system7_0.inst.read_data(S2MM_DMASR, 4, read_val, resp);
            timeout = timeout + 1;
        end

        if ((read_val & 32'h0000_0002) != 0) begin
            $display("=== [SUCCESS] S2MM Transfer Complete! S2MM_DMASR = 0x%08h ===", read_val);
        end else begin
            $display("=== [TIMEOUT] S2MM did not finish! S2MM_DMASR = 0x%08h ===", read_val);
            dut.filter_system_i.processing_system7_0.inst.read_data(MM2S_DMASR, 4, read_val, resp);
            $display("    MM2S_DMASR = 0x%08h", read_val);
        end

        $display("=== [6] Key RGB Pixels (Start, Line Boundary, 63..66, End) ===");
        display_pixel(0);
        display_pixel(31);
        display_pixel(32);
        display_pixel(63);
        display_pixel(64);
        display_pixel(65);
        display_pixel(66);
        display_pixel(1023);

        fd_out = $fopen("rgb_out_32x32.txt", "w");
        if (fd_out != 0) begin
            for (i = 0; i < NUM_PIXELS; i = i + 1) begin
                dut.filter_system_i.processing_system7_0.inst.read_mem(DST_ADDR + (i * 4), 4, mem_rd_data);
                word_val = mem_rd_data[31:0];
                $fwrite(fd_out, "%0d %0d %0d\n", word_val[23:16], word_val[15:8], word_val[7:0]);
            end
            $fclose(fd_out);
            $display("=== [7] Saved %0d RGB decimal triplets to rgb_out_32x32.txt ===", NUM_PIXELS);
        end else begin
            $display("=== [WARN] Could not open rgb_out_32x32.txt for writing ===");
        end

        $stop;
    end

endmodule