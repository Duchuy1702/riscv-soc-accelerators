task automatic tsk_clock_gen(ref logic i_clk, input int CLOCK_PERIOD);
  begin
    i_clk = 1'b0;
    forever #(CLOCK_PERIOD) i_clk = !i_clk;
  end
endtask

task automatic tsk_reset(ref logic i_reset, input int RESET_PERIOD);
  begin
    i_reset = 1'b0;
    #(RESET_PERIOD);
    i_reset = 1'b1;
  end
endtask

task automatic tsk_timeout(input int TIMEOUT);
  begin
    #TIMEOUT;
    $display("\nTimeout...\n");
    $finish;
  end
endtask
