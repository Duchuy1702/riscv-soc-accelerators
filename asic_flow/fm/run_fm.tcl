source ../setup.tcl
file mkdir rpt

set_app_var synopsys_auto_setup true
set_svf ../dc/out/$TOP.svf

read_db -technology_library $NANGATE_DB_DIR/$TARGET_DB

source $FLOW_ROOT/rtl/filelist.tcl
read_sverilog -r -libname WORK $RTL_FILES
set_top r:/WORK/$TOP

read_verilog -i -libname WORK ../dc/out/$TOP.v
set_top i:/WORK/$TOP

match
report_unmatched_points > rpt/unmatched.rpt

if {[verify]} {
    echo "===== FORMALITY: Verification SUCCEEDED ====="
} else {
    echo "===== FORMALITY: FAILED -> xem rpt/failing.rpt ====="
    report_failing_points > rpt/failing.rpt
    analyze_points -all   > rpt/analyze.rpt
}
report_status > rpt/status.rpt
exit
