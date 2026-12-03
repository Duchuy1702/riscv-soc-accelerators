`timescale 1ns/100ps

module test_bench;

    `include "run_test.v"

    localparam TIMEOUT  = 2000000;
    localparam D_NOUT   = 'h008;
    localparam OUT_BASE = 'h430;
    localparam M_C      = 'h980;
    localparam V_BASE   = 'hA80;
    localparam [11:0] ST_E2E_B = 12'h001, ST_COMP_B = 12'h003,
                      ST_COMP_E = 12'h007, ST_E2E_E = 12'h00F;

    reg i_clk   = 1'b0;
    reg i_reset = 1'b0;
    always #5 i_clk = ~i_clk;

    reg  [31:0] i_io_sw = 32'h0;
    wire [31:0] o_io_ledr, o_io_ledg, o_io_lcd, o_pc_debug;
    wire [6:0]  o_io_hex0, o_io_hex1, o_io_hex2, o_io_hex3;
    wire [6:0]  o_io_hex4, o_io_hex5, o_io_hex6, o_io_hex7;
    wire        o_insn_vld, o_ctrl, o_mispred;

    soc_top dut (
        .i_clk(i_clk), .i_reset(i_reset), .i_io_sw(i_io_sw),
        .o_io_ledr(o_io_ledr), .o_io_ledg(o_io_ledg), .o_io_lcd(o_io_lcd),
        .o_io_hex0(o_io_hex0), .o_io_hex1(o_io_hex1), .o_io_hex2(o_io_hex2),
        .o_io_hex3(o_io_hex3), .o_io_hex4(o_io_hex4), .o_io_hex5(o_io_hex5),
        .o_io_hex6(o_io_hex6), .o_io_hex7(o_io_hex7),
        .o_pc_debug(o_pc_debug), .o_insn_vld(o_insn_vld),
        .o_ctrl(o_ctrl), .o_mispred(o_mispred)
    );

    integer zi;
    initial begin
        #1;
        $display("==================================================");
        $display("  TEST: %0s   (%0s, mode %0s)  - SoC pipeline + DMA/AXI", TC_NAME, TC_IMPL, TC_MODE);
        $display("==================================================");
        $readmemh(TC_IMEM, dut.u_cpu.imem_dut.mem);
        for (zi = 0; zi < 4096; zi = zi + 1) dut.u_dmem.d_mem[zi] = 8'h00;
        if (TC_DMEM != "") $readmemh(TC_DMEM, dut.u_dmem.d_mem);
        if (TC_MODE == "isa") i_io_sw = 32'h12345678;
        repeat (5) @(posedge i_clk);
        #1 i_reset = 1'b1;
    end

`ifdef __ICARUS__
    initial if ($test$plusargs("WAVE")) begin $dumpfile("wave.vcd"); $dumpvars(0, test_bench); end
`endif

    integer cyc = 0;
    integer t_e2e_b = -1, t_comp_b = -1, t_comp_e = -1, t_e2e_e = -1;
    integer mmio_rd = 0, mmio_wr = 0, poll_rd = 0;
    integer hw_busy = 0, dma_busy = 0, mat_busy = 0, n_irq = 0, n_instr = 0;
    reg     in_e2e = 1'b0;

    wire [31:0] instr_M  = dut.u_cpu.instr_M;
    wire [31:0] mem_addr = dut.u_cpu.alu_M;
    wire [31:0] st_data  = dut.u_cpu.rs2_data_M;
    wire        is_load  = (instr_M[6:0] == 7'b0000011);
    wire        is_store = dut.u_cpu.mem_wren_M;

    wire        acc_hw   = (mem_addr[31:8] == 24'h4000_01) || (mem_addr[31:8] == 24'h4000_02) ||
                           (mem_addr[31:12] == 20'h4000_1) || (mem_addr[31:16] == 16'h2001);
    wire        is_poll  = (mem_addr == 32'h4000_010C) || (mem_addr == 32'h4000_0204) ||
                           (mem_addr == 32'h4000_1010) || (mem_addr == 32'h2001_0008);

    always @(posedge i_clk) begin
        if (i_reset) begin
            cyc <= cyc + 1;
            if (o_insn_vld) n_instr <= n_instr + 1;
            if (is_store && mem_addr == 32'h4000_0004) begin
                case (st_data[11:0])
                    ST_E2E_B : begin t_e2e_b  <= cyc; in_e2e <= 1'b1; end
                    ST_COMP_B:       t_comp_b <= cyc;
                    ST_COMP_E:       t_comp_e <= cyc;
                    ST_E2E_E : begin t_e2e_e  <= cyc; in_e2e <= 1'b0; end
                    default: ;
                endcase
            end
            if (in_e2e && acc_hw && is_load)  mmio_rd <= mmio_rd + 1;
            if (in_e2e && acc_hw && is_store) mmio_wr <= mmio_wr + 1;
            if (in_e2e && is_poll && is_load) poll_rd <= poll_rd + 1;
            if (dut.u_conv.busy)              hw_busy  <= hw_busy  + 1;
            if (dut.u_dma.u_engine.busy)      dma_busy <= dma_busy + 1;
            if (dut.u_mat.eng_busy)           mat_busy <= mat_busy + 1;
            if (dut.u_cpu.irq_take)           n_irq    <= n_irq    + 1;
            if (cyc >= TIMEOUT) begin
                $display("[TB] *** TIMEOUT after %0d cycles (pc_WB=%h) ***", cyc, o_pc_debug);
                $finish;
            end
        end
    end

    always @(negedge i_clk) begin
        if (TC_MODE == "isa" && i_reset) begin
            if (o_pc_debug == 32'h18) $write("%s", o_io_ledr[7:0]);
            if (o_pc_debug == 32'h1c) begin
                $display("\nEND of ISA test (%0d cycles, %0d instr, IPC = %0.2f)\n",
                         cyc, n_instr, (1.0 * n_instr) / cyc);
                $finish;
            end
        end
    end

    integer gi, gerr;
    reg [31:0] gpat [0:5];
    initial begin
        gpat[0] = 32'h0000_0000; gpat[1] = 32'h0001_FFFF; gpat[2] = 32'h0000_A5A5;
        gpat[3] = 32'h0001_5A5A; gpat[4] = 32'h0000_0001; gpat[5] = 32'h0001_0000;
        gerr = 0;
        wait (i_reset);
        #1;
        if (TC_MODE == "gpio") begin
            $display("[TB] GPIO demo: SW -> lw GPIO_IN -> sw LED_OUT -> LEDR");
            for (gi = 0; gi < 6; gi = gi + 1) begin
                @(negedge i_clk) i_io_sw = gpat[gi];
                repeat (20) @(posedge i_clk);
                #1;
                if (o_io_ledr[16:0] !== gpat[gi][16:0]) begin
                    gerr = gerr + 1;
                    $display("  SW=%h  LEDR=%h  <-- MISMATCH", gpat[gi], o_io_ledr);
                end else
                    $display("  SW=%h  LEDR=%h  ok", gpat[gi], o_io_ledr);
            end
            $display("[TB] GPIO/LED demo: %s", (gerr == 0) ? "PASS" : "FAIL");
            $finish;
        end
    end

    reg   [31:0] gold [0:255];
    reg   [31:0] refo [0:255];
    reg   [31:0] outw [0:255];
    reg   [31:0] mgold [0:63];
    reg   [31:0] mout  [0:63];
    integer nout, i, err_gold, err_ref, err_mat, fd;
    string  s_self, s_gold, s_ref, s_mat;

    function automatic [31:0] dmem_word(input integer a);
        dmem_word = {dut.u_dmem.d_mem[a+3], dut.u_dmem.d_mem[a+2],
                     dut.u_dmem.d_mem[a+1], dut.u_dmem.d_mem[a]};
    endfunction

    initial begin
        wait (i_reset);
        if (TC_MODE == "conv" || TC_MODE == "mmio" || TC_MODE == "mat" || TC_MODE == "app") begin
            wait (o_io_ledr[9:8] != 2'b00);
            repeat (2) @(posedge i_clk);
            if (TC_MODE == "mmio") begin
                $display("[TB] MMIO/SoC register test: %s (LEDG = %0d errors, %0d interrupts, %0d cycles)",
                         o_io_ledr[8] ? "PASS" : "FAIL", o_io_ledg[7:0], n_irq, cyc);
                $finish;
            end

            nout = 0; err_gold = 0; err_ref = 0; err_mat = 0;
            if (TC_GOLD != "") begin
                nout = dmem_word(D_NOUT);
                $readmemh(TC_GOLD, gold, 0, nout - 1);
                if (TC_REF != "") $readmemh(TC_REF, refo, 0, nout - 1);
                for (i = 0; i < nout; i = i + 1) begin
                    outw[i] = dmem_word(OUT_BASE + 4*i);
                    if (outw[i] !== gold[i]) begin
                        if (err_gold < 5) $display("  [GOLD]  Y[%0d] = %0d, expect %0d", i, $signed(outw[i]), $signed(gold[i]));
                        err_gold = err_gold + 1;
                    end
                    if (TC_REF != "" && outw[i] !== refo[i]) begin
                        if (err_ref < 5) $display("  [REF-A] Y[%0d] = %0d, Impl.A = %0d", i, $signed(outw[i]), $signed(refo[i]));
                        err_ref = err_ref + 1;
                    end
                end
                $writememh({"../results/out/", TC_NAME, "_out_", TC_IMPL, ".hex"}, outw, 0, nout - 1);
            end

            if (TC_MGOLD != "") begin
                $readmemh(TC_MGOLD, mgold);
                for (i = 0; i < 64; i = i + 1) begin
                    mout[i] = dmem_word(M_C + 4*i);
                    if (mout[i] !== mgold[i]) begin
                        if (err_mat < 5) $display("  [MAT]   C[%0d][%0d] = %0d, expect %0d", i/8, i%8, mout[i], mgold[i]);
                        err_mat = err_mat + 1;
                    end
                end
                $writememh({"../results/out/", TC_NAME, "_C_", TC_IMPL, ".hex"}, mout);
                if (nout == 0) nout = 64;
            end

            $display("  self-check (asm, LEDR)      : %s", o_io_ledr[8] ? "PASS" : "FAIL");
            if (TC_GOLD  != "") $display("  conv vs Python golden (%0d px): %s (%0d mismatches)", dmem_word(D_NOUT), err_gold ? "FAIL" : "PASS", err_gold);
            if (TC_REF   != "") $display("  conv vs Implementation A     : %s (%0d mismatches)", err_ref ? "FAIL" : "PASS", err_ref);
            if (TC_MGOLD != "") $display("  matrix C vs golden (64)      : %s (%0d mismatches)", err_mat ? "FAIL" : "PASS", err_mat);
            if (t_comp_b >= 0 && t_comp_e >= 0)
                $display("  compute latency    (cycles) : %0d", t_comp_e - t_comp_b);
            $display("  end-to-end latency (cycles) : %0d", t_e2e_e - t_e2e_b);
            $display("  CPU<->IP accesses (rd / wr) : %0d / %0d  (total %0d)", mmio_rd, mmio_wr, mmio_rd + mmio_wr);
            $display("  status poll reads           : %0d", poll_rd);
            $display("  HW busy: conv / DMA / matrix: %0d / %0d / %0d cycles", hw_busy, dma_busy, mat_busy);
            $display("  interrupts taken            : %0d", n_irq);
            if (TC_MODE == "app") begin
                $display("  CPU free-loop iterations    : %0d  (CPU work done while waiting)", dmem_word(V_BASE + 'h10));
                $display("  Timer-measured E2E (cycles) : %0d", dmem_word(V_BASE + 'h14));
                $display("  ISR entries (software count): %0d", dmem_word(V_BASE + 'h18));
            end
            $display("  total cycles / instr / IPC  : %0d / %0d / %0.2f", cyc, n_instr, (1.0 * n_instr) / cyc);
            $display("==================================================");

            s_self = o_io_ledr[8] ? "PASS" : "FAIL";
            if (TC_GOLD  == "") s_gold = "NA"; else if (err_gold) s_gold = "FAIL"; else s_gold = "PASS";
            if (TC_REF   == "") s_ref  = "NA"; else if (err_ref)  s_ref  = "FAIL"; else s_ref  = "PASS";
            if (TC_MGOLD == "") s_mat  = "NA"; else if (err_mat)  s_mat  = "FAIL"; else s_mat  = "PASS";
            fd = $fopen("../results/results.csv", "a");
            if (fd) begin
                $fdisplay(fd, "%s,%s,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%s,%s,%s,%0d,%0d,%0d,%s",
                          TC_IMPL, TC_NAME, nout,
                          (t_comp_b >= 0 && t_comp_e >= 0) ? t_comp_e - t_comp_b : -1, t_e2e_e - t_e2e_b,
                          mmio_rd, mmio_wr, poll_rd, hw_busy, cyc, s_self, s_gold, s_ref,
                          dma_busy, mat_busy, n_irq, s_mat);
                $fclose(fd);
            end
            $finish;
        end
    end
endmodule
