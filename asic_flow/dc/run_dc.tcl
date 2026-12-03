source ../setup.tcl
file mkdir out rpt WORK

set_app_var search_path    ". $NANGATE_DB_DIR $search_path"
set_app_var target_library $TARGET_DB
set_app_var link_library   "* $TARGET_DB"
define_design_lib WORK -path ./WORK

set_svf out/$TOP.svf

source $FLOW_ROOT/rtl/filelist.tcl
analyze -format sverilog $RTL_FILES
elaborate $TOP
current_design $TOP
link
uniquify

check_design > rpt/check_design.rpt

source $FLOW_ROOT/constraints.tcl

set_fix_multiple_port_nets -all -buffer_constants
set_app_var verilogout_no_tri true

compile_ultra -no_autoungroup

report_qor                          > rpt/qor.rpt
report_area -hierarchy              > rpt/area.rpt
report_timing -delay_type max -max_paths 5 > rpt/timing_setup.rpt
report_timing -delay_type min -max_paths 5 > rpt/timing_hold.rpt
report_constraint -all_violators    > rpt/constraint.rpt
report_power                        > rpt/power.rpt
report_reference -hierarchy         > rpt/reference.rpt

change_names -rules verilog -hierarchy
write -format ddc     -hierarchy -output out/$TOP.ddc
write -format verilog -hierarchy -output out/$TOP.v
write_sdc out/$TOP.sdc
write_sdf out/$TOP.sdf
set_svf -off

echo "===== DC DONE: xem rpt/qor.rpt (WNS/TNS, area, so cell) ====="
exit
