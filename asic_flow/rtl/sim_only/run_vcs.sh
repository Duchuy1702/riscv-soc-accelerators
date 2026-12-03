#!/bin/bash

set -e
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$HERE/run" && cd "$HERE/run"

vcs -full64 -sverilog -timescale=1ns/1ps +lint=TFIPC-L \
    +incdir+"$HERE/bench" \
    "$HERE"/../*.sv \
    "$HERE/imem.sv" "$HERE/dmem.sv" "$HERE/pipelined_wrap.sv" \
    "$HERE/bench/tlib.svh" "$HERE/bench/driver.sv" "$HERE/bench/scoreboard.sv" "$HERE/bench/tbench.sv" \
    -top tbench -o simv -l compile.log

./simv -l sim.log
echo "===== Xem ket qua PASS/FAIL trong run/sim.log ====="
