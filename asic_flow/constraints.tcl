create_clock -name clk -period $CLK_PERIOD [get_ports $CLK_PORT]
set_clock_uncertainty $CLK_UNCERT [get_clocks clk]
set_clock_transition  $CLK_TRAN   [get_clocks clk]

set in_ports [remove_from_collection [all_inputs] [get_ports [list $CLK_PORT]]]
set io_max   [expr {$IO_DLY_RATIO * $CLK_PERIOD}]

set_input_delay  -max $io_max -clock clk $in_ports
set_input_delay  -min 0.1     -clock clk $in_ports
set_output_delay -max $io_max -clock clk [all_outputs]
set_output_delay -min 0.0     -clock clk [all_outputs]

set_false_path -from [get_ports $RST_PORT]

set_driving_cell -lib_cell $DRIVE_CELL -pin Z $in_ports
set_load [load_of [index_collection [get_lib_pins */$LOAD_CELL/A] 0]] [all_outputs]

set_max_fanout     20  [current_design]
set_max_transition 0.5 [current_design]
