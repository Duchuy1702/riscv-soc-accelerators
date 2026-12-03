set FLOW_ROOT [file normalize [file dirname [info script]]]

set TOP        "cpu_core"
set CLK_PORT   "i_clk"
set RST_PORT   "i_reset"

set CLK_PERIOD   10.0
set CLK_UNCERT   0.1
set CLK_TRAN     0.1
set IO_DLY_RATIO 0.2

set CORE_UTIL    0.5
set ASPECT       1.0
set IO2CORE      10.0

set PWR_NET      "VDD"
set GND_NET      "VSS"
set RING_H_LAYER "metal9"
set RING_V_LAYER "metal10"
set RING_WIDTH   2.0
set RING_OFFSET  1.0
set STRAP_LAYER  "metal8"
set STRAP_WIDTH  2.0
set STRAP_STEP   30.0

set LAB "/home/hoangtrang/Desktop/icc_lab"

set NANGATE_DB_DIR "$LAB/logical_lib"
set TARGET_DB      "NangateOpenCellLibrary_typical.db"
set LIB_NAME       "NangateOpenCellLibrary"

set MW_REF_LIB "$LAB/physical_lib/NangateOpenCellLibrary"
set TECH_FILE  "$LAB/tech/NangateOpenCellLibrary.tf"
set TLUP_MAX   "$LAB/tluplus/NangateOpenCellLibrary.tluplus"
set TLUP_MIN   "$LAB/tluplus/NangateOpenCellLibrary.tluplus"
set TLUP_MAP   "$LAB/tluplus/NangateOpenCellLibrary.map"

set DRIVE_CELL "BUF_X2"
set LOAD_CELL  "BUF_X4"
set FILLERS    {FILLCELL_X32 FILLCELL_X16 FILLCELL_X8 FILLCELL_X4 FILLCELL_X2 FILLCELL_X1}
