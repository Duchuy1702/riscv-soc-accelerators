source ../setup.tcl
file mkdir rpt

set_app_var search_path ". $NANGATE_DB_DIR"
set_app_var link_path   "* $TARGET_DB"

read_verilog ../icc/out/${TOP}_pnr.v
current_design $TOP
link_design

source $FLOW_ROOT/constraints.tcl
set_propagated_clock [all_clocks]

read_parasitics -format SPEF ../icc/out/${TOP}.spef
report_annotated_parasitics > rpt/annotated.rpt

update_timing -full
check_timing -verbose            > rpt/check_timing.rpt
report_global_timing             > rpt/global_timing.rpt
report_timing -delay_type max -max_paths 10 -path_type full_clock_expanded -input_pins -nets > rpt/setup.rpt
report_timing -delay_type min -max_paths 10 -path_type full_clock_expanded -input_pins -nets > rpt/hold.rpt
report_constraint -all_violators > rpt/violators.rpt
report_clock_timing -type skew   > rpt/clock_skew.rpt

echo "===== PT DONE: setup slack/hold slack trong rpt/setup.rpt, rpt/hold.rpt ====="
exit
