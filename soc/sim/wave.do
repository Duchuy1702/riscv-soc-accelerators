onerror {resume}

add wave -noupdate -divider {CPU pipeline}
add wave -noupdate vsim:/test_bench/i_clk
add wave -noupdate vsim:/test_bench/i_reset
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/u_cpu/pc_now
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/u_cpu/instr_ID_tmp
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/u_cpu/instr_EX_tmp
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/u_cpu/instr_M
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/u_cpu/alu_M
add wave -noupdate vsim:/test_bench/dut/u_cpu/mem_wren_M
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/u_cpu/rs2_data_M
add wave -noupdate -radix hexadecimal vsim:/test_bench/o_pc_debug
add wave -noupdate vsim:/test_bench/dut/u_cpu/flush_pre
add wave -noupdate vsim:/test_bench/dut/u_cpu/flush_EX
add wave -noupdate -divider {APB (CPU -> CSR)}
add wave -noupdate vsim:/test_bench/dut/psel
add wave -noupdate vsim:/test_bench/dut/pwrite
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/paddr
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/pwdata
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/prdata
add wave -noupdate -divider {GPIO / LED}
add wave -noupdate -radix hexadecimal vsim:/test_bench/i_io_sw
add wave -noupdate -radix hexadecimal vsim:/test_bench/o_io_ledr
add wave -noupdate -divider {DMA AXI4 master}
add wave -noupdate vsim:/test_bench/dut/u_dma/u_engine/state
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/m_araddr
add wave -noupdate -radix unsigned vsim:/test_bench/dut/m_arlen
add wave -noupdate vsim:/test_bench/dut/m_arvalid
add wave -noupdate vsim:/test_bench/dut/m_arready
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/m_rdata
add wave -noupdate vsim:/test_bench/dut/m_rvalid
add wave -noupdate vsim:/test_bench/dut/m_rlast
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/m_awaddr
add wave -noupdate vsim:/test_bench/dut/m_awvalid
add wave -noupdate vsim:/test_bench/dut/m_awready
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/m_wdata
add wave -noupdate vsim:/test_bench/dut/m_wvalid
add wave -noupdate vsim:/test_bench/dut/m_wlast
add wave -noupdate vsim:/test_bench/dut/m_bvalid
add wave -noupdate -radix unsigned vsim:/test_bench/dut/u_router/r_sel_q
add wave -noupdate -radix unsigned vsim:/test_bench/dut/u_router/w_sel_q
add wave -noupdate -divider {CONV ACCEL}
add wave -noupdate vsim:/test_bench/dut/u_conv/start
add wave -noupdate vsim:/test_bench/dut/u_conv/busy
add wave -noupdate vsim:/test_bench/dut/u_conv/done
add wave -noupdate -radix unsigned vsim:/test_bench/dut/u_conv/u_core/state
add wave -noupdate -radix unsigned vsim:/test_bench/dut/u_conv/u_core/r
add wave -noupdate -radix unsigned vsim:/test_bench/dut/u_conv/u_core/c
add wave -noupdate -radix unsigned vsim:/test_bench/dut/u_conv/u_core/tap
add wave -noupdate -radix unsigned vsim:/test_bench/dut/u_conv/u_core/o_img_raddr
add wave -noupdate -radix unsigned vsim:/test_bench/dut/u_conv/u_core/i_img_rdata
add wave -noupdate -radix decimal vsim:/test_bench/dut/u_conv/u_core/ker_q
add wave -noupdate -radix decimal vsim:/test_bench/dut/u_conv/u_core/prod
add wave -noupdate -radix decimal vsim:/test_bench/dut/u_conv/u_core/acc
add wave -noupdate vsim:/test_bench/dut/u_conv/u_core/o_out_we
add wave -noupdate -radix unsigned vsim:/test_bench/dut/u_conv/u_core/o_idx
add wave -noupdate -divider {MATRIX ACCEL}
add wave -noupdate vsim:/test_bench/dut/u_mat/start_pulse
add wave -noupdate vsim:/test_bench/dut/u_mat/eng_busy
add wave -noupdate vsim:/test_bench/dut/u_mat/done_q
add wave -noupdate vsim:/test_bench/dut/u_mat/u_core/u_da2/u_ctrl/state
add wave -noupdate -divider {IRQ}
add wave -noupdate vsim:/test_bench/dut/u_irq/i_irq_src
add wave -noupdate vsim:/test_bench/dut/mie
add wave -noupdate vsim:/test_bench/dut/u_cpu/irq_take
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/u_irq/epc_q
add wave -noupdate -radix hexadecimal vsim:/test_bench/dut/u_irq/mtvec_q
add wave -noupdate -divider {Testbench counters}
add wave -noupdate -radix unsigned vsim:/test_bench/cyc
add wave -noupdate vsim:/test_bench/in_e2e
add wave -noupdate -radix unsigned vsim:/test_bench/mmio_rd
add wave -noupdate -radix unsigned vsim:/test_bench/mmio_wr
configure wave -signalnamewidth 2
configure wave -namecolwidth 260
update
wave zoom full
