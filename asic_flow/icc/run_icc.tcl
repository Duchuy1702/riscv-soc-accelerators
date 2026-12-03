source ../setup.tcl
file mkdir out rpt

set_app_var search_path    ". $NANGATE_DB_DIR $search_path"
set_app_var target_library $TARGET_DB
set_app_var link_library   "* $TARGET_DB"

set MW_LIB ${TOP}.mw
if {[file exists $MW_LIB]} { file delete -force $MW_LIB }

create_mw_lib -technology $TECH_FILE \
              -mw_reference_library $MW_REF_LIB \
              -bus_naming_style {[%d]} \
              -open $MW_LIB

set_tlu_plus_files -max_tluplus $TLUP_MAX -min_tluplus $TLUP_MIN -tech2itf_map $TLUP_MAP
check_tlu_plus_files

import_designs -format verilog -top $TOP -cel $TOP ../dc/out/$TOP.v
read_sdc ../dc/out/$TOP.sdc
check_timing > rpt/check_timing.rpt

catch { create_net -power  $PWR_NET }
catch { create_net -ground $GND_NET }
derive_pg_connection -power_net $PWR_NET -ground_net $GND_NET -power_pin VDD -ground_pin VSS
derive_pg_connection -power_net $PWR_NET -ground_net $GND_NET -tie
save_mw_cel -as ${TOP}_init

create_floorplan -control_type aspect_ratio \
                 -core_aspect_ratio $ASPECT \
                 -core_utilization  $CORE_UTIL \
                 -start_first_row -flip_first_row \
                 -left_io2core  $IO2CORE -right_io2core $IO2CORE \
                 -bottom_io2core $IO2CORE -top_io2core  $IO2CORE
report_fp_placement > rpt/floorplan.rpt
save_mw_cel -as ${TOP}_fp

create_rectangular_rings -nets [list $PWR_NET $GND_NET] \
    -left_offset   $RING_OFFSET -left_segment_layer   $RING_V_LAYER -left_segment_width   $RING_WIDTH \
    -right_offset  $RING_OFFSET -right_segment_layer  $RING_V_LAYER -right_segment_width  $RING_WIDTH \
    -bottom_offset $RING_OFFSET -bottom_segment_layer $RING_H_LAYER -bottom_segment_width $RING_WIDTH \
    -top_offset    $RING_OFFSET -top_segment_layer    $RING_H_LAYER -top_segment_width    $RING_WIDTH

set n_strap 3
set x0 [expr {$IO2CORE + $STRAP_STEP / 2.0}]
if {![catch {set bb [get_attribute [get_die_area] bbox]}]} {
    set llx [lindex [lindex $bb 0] 0]
    set urx [lindex [lindex $bb 1] 0]
    set core_w [expr {$urx - $llx - 2*$IO2CORE}]
    set n_strap [expr {int($core_w / $STRAP_STEP)}]
    if {$n_strap < 1} { set n_strap 1 }
    set x0 [expr {$llx + $IO2CORE + ($core_w - ($n_strap-1)*$STRAP_STEP)/2.0}]
}
echo "== Power straps: $n_strap strap, start_at $x0, step $STRAP_STEP"

create_power_straps -direction vertical -start_at $x0 \
    -num_placement_strap $n_strap -increment_x_or_y $STRAP_STEP \
    -nets [list $PWR_NET $GND_NET] -layer $STRAP_LAYER -width $STRAP_WIDTH

preroute_standard_cells -nets [list $PWR_NET $GND_NET] -connect horizontal -fill_empty_rows \
    -port_filter_mode off -cell_master_filter_mode off \
    -cell_instance_filter_mode off -voltage_area_filter_mode off

verify_pg_nets > rpt/pg_nets.rpt
save_mw_cel -as ${TOP}_pp

place_opt -effort low
derive_pg_connection -power_net $PWR_NET -ground_net $GND_NET -power_pin VDD -ground_pin VSS
report_placement_utilization > rpt/place_util.rpt
report_qor                   > rpt/place_qor.rpt
save_mw_cel -as ${TOP}_place

set_fix_hold [all_clocks]
clock_opt -fix_hold_all_clocks
derive_pg_connection -power_net $PWR_NET -ground_net $GND_NET -power_pin VDD -ground_pin VSS
report_clock_tree -summary > rpt/cts.rpt
report_qor                 > rpt/cts_qor.rpt
save_mw_cel -as ${TOP}_cts

route_opt -effort low
route_zrt_detail -incremental true

write_verilog out/${TOP}_pnr.v
save_mw_cel -as ${TOP}_route

insert_stdcell_filler -cell_without_metal $FILLERS \
    -connect_to_power $PWR_NET -connect_to_ground $GND_NET
derive_pg_connection -power_net $PWR_NET -ground_net $GND_NET -power_pin VDD -ground_pin VSS

verify_zrt_route            > rpt/drc.rpt
verify_lvs -max_error 500   > rpt/lvs.rpt
report_constraint -all_violators > rpt/constraint.rpt
report_timing -delay_type max -max_paths 5 > rpt/timing_setup.rpt
report_timing -delay_type min -max_paths 5 > rpt/timing_hold.rpt
report_qor   > rpt/final_qor.rpt
report_area  > rpt/final_area.rpt
report_power > rpt/final_power.rpt

extract_rc
write_parasitics -format SPEF -output out/${TOP}.spef
write_def -output out/${TOP}.def
save_mw_cel -as ${TOP}_final
catch { write_stream -format gds -lib_name $MW_LIB -cells ${TOP}_final out/${TOP}.gds }

echo "===== ICC DONE: layout = cel ${TOP}_final; xem rpt/drc.rpt, rpt/lvs.rpt ====="
